import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/location/action_location.dart';
import '../../../core/media/media.dart';
import '../../../core/location/location_engine.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/time/clock.dart';
import '../../../core/settings/duty_settings.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/busy.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/fix_quality_view.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/money_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../collections/collections.dart';
import 'attendance_data.dart';
import 'attendance_domain.dart';
import 'late_widgets.dart';
import 'override_widgets.dart';

DutyState dutyStateOf(AttendanceDay d) => switch (d.status) {
  DayStatus.onDuty => DutyState.on,
  DayStatus.onBreak => DutyState.onBreak,
  _ => DutyState.off,
};

/// Stands for "no location fix" between the blocking task and the dialog that explains it.
const _noFixMarker = '\u0000no-fix';

/// Records an attendance event; opens the front camera first when the
/// event needs a photo (`attendance.selfieEvents`). Camera only, never the
/// gallery. Returns false when nothing was recorded.
///
/// FR-M-096: a blocking overlay covers the wait after the camera; on success a snack says it was saved, unless
/// [savedSnack] is false (the caller says it together with more, e.g. today's late).
///
/// FR-M-143: the saved snack says the fix's grade and ±m; [onFix] hands the fix to a caller that says "saved" itself.
Future<bool> recordAttendance(BuildContext context, WidgetRef ref, AttendanceEventType type, {bool savedSnack = true, void Function(GeoFix fix)? onFix}) async {
  unawaited(HapticFeedback.mediumImpact());
  final service = ref.read(attendanceServiceProvider);
  final l = AppLocalizations.of(context);

  // Check GPS is on before anything else.
  if (!await Geolocator.isLocationServiceEnabled()) {
    // FR-M-119: with the one-tap "turn on GPS" step, not only a message.
    if (context.mounted) await showActionLocationDialog(context, ActionLocationBlock.locationOff);
    return false;
  }

  if (!context.mounted) return false;
  final fixFuture = ref.read(locationEngineProvider).currentFix(timeout: const Duration(seconds: 10));
  GeoFix? used;
  Uint8List? selfie;
  if (service.needsSelfie(type)) {
    selfie = await ref.read(photoCapturerProvider).capture(context, front: true);
    if (selfie == null) {
      if (context.mounted) showAppSnack(context, l.attendanceSelfieNeeded, icon: Icons.photo_camera_front_rounded);
      return false;
    }
  }
  if (!context.mounted) return false;
  // FR-M-096: from here (waiting for the location fix, the photo and the local save) a blocking overlay says
  // "হাজিরা দেওয়া হচ্ছে…", then a tick; the screen never looks frozen and nothing can be tapped twice.
  final failure = await runBlocking<({String text, IconData icon})?>(
    context,
    message: l.attendanceSaving,
    doneMessage: l.attendanceSavedTick,
    succeeded: (f) => f == null,
    task: () async {
      final fix = await fixFuture;
      // FR-M-119: why there is no location decides what is said and which step is offered (below).
      if (fix == null) return (text: _noFixMarker, icon: Icons.location_off_rounded);
      // Block fake/mock GPS.
      if (fix.mock) return (text: l.gpsMockWarning, icon: Icons.gps_off_rounded);
      try {
        await service.record(type, fix: fix, selfie: selfie);
        used = fix;
        return null;
      } on InvalidAttendanceTransition {
        return (text: l.errorGeneric, icon: Icons.error_rounded);
      } on PhotoNotSaved {
        // FR-M-126: nothing was saved; say why instead of keeping the photo in memory only.
        return (text: l.photoNotSaved, icon: Icons.sd_card_alert_rounded);
      }
    },
  );
  if (!context.mounted) return failure == null;
  if (failure != null && failure.text == _noFixMarker) {
    // FR-M-119: it used to say "turn on GPS" for every cause (permission taken away, indoors with no fix) and
    // offered nothing; a break could then not be ended indoors. Same dialog and steps as a visit or a collection.
    final reason = ref.read(locationEngineProvider).lastFailureReason;
    await showActionLocationDialog(context, actionLocationBlock(required: true, fix: null, reason: reason)!);
    return false;
  }
  if (failure != null) {
    showAppSnack(context, failure.text, icon: failure.icon);
    return false;
  }
  if (used != null) onFix?.call(used!);
  if (savedSnack) {
    final saved = type == AttendanceEventType.workOut ? l.attendanceSavedOut : l.attendanceSavedIn;
    showAppSnack(context, savedWithFix(l, ref.read(fmtProvider), saved, used), icon: Icons.check_circle_rounded);
  }
  // FR-M-103: after work-out the user is told how the upload ended. Never awaited: check-out never waits for the network.
  final flush = service.lastFlush;
  if (type == AttendanceEventType.workOut && flush != null) unawaited(showCheckOutUploadResult(context, flush, service.flushNow, ref.read(fmtProvider).count));
  return true;
}

/// FR-M-103: waits for the upload that follows check-out, then says "all uploaded" or how many items still wait,
/// with "আবার চেষ্টা" (runs the upload again and says the new result). A snack, never a dialog; unknown count: silent.
Future<void> showCheckOutUploadResult(BuildContext context, Future<int> upload, Future<int> Function() retry, String Function(int) count) async {
  final left = await upload;
  if (!context.mounted || left < 0) return;
  final l = AppLocalizations.of(context);
  if (left == 0) {
    showAppSnack(context, l.attendanceUploadedAll, icon: Icons.cloud_done_rounded);
    return;
  }
  showAppSnack(
    context,
    l.attendanceUploadLeft(count(left)),
    icon: Icons.cloud_off_rounded,
    actionLabel: l.attendanceUploadRetry,
    onAction: () => unawaited(showCheckOutUploadResult(context, retry(), retry, count)),
  );
}

/// Today's duty facts, worked out once for Home's attendance overview (FR-M-004) and its details.
typedef _Duty = ({
  AttendanceDay day,
  DutySettings rules,
  DateTime now,
  DateTime midnight,
  String businessDate,
  bool onDuty,
  bool onBreak,
  bool ended,
  bool officeOver,
});

_Duty? _dutyOf(WidgetRef ref) {
  ref.watch(minuteTickerProvider);
  final day = ref.watch(todayAttendanceProvider).value;
  if (day == null) return null;
  final clock = ref.watch(clockProvider);
  final now = clock.nowUtc();
  final rules = DutySettings.of(ref.watch(serverSettingsProvider));
  final businessDate = clock.businessDate();
  final midnight = businessDayStartUtc(businessDate);
  final onDuty = day.status == DayStatus.onDuty;
  final onBreak = day.status == DayStatus.onBreak;
  return (
    day: day,
    rules: rules,
    now: now,
    midnight: midnight,
    businessDate: businessDate,
    onDuty: onDuty,
    onBreak: onBreak,
    ended: day.status == DayStatus.offDuty,
    officeOver: (onDuty || onBreak) && now.isAfter(rules.endAt(midnight)),
  );
}

/// The compact attendance overview on Home (owner request 2026-12-09, FR-M-004): the key figure (since when on
/// duty, how long on break, when work ended, or "—") over a toned state word with its dot. One line each; the
/// figure shrinks rather than wraps at large text. Nothing before today's attendance has loaded.
class DutyGlance extends ConsumerWidget {
  const DutyGlance({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = _dutyOf(ref);
    if (d == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    final day = d.day;
    final tone = d.officeOver ? sem.warning : (d.onBreak ? sem.warning : (d.onDuty ? sem.success : null));
    final fg = tone?.fg ?? cs.onSurfaceVariant;
    final figure = d.onBreak
        ? f.duration(day.openBreak!.length(d.now))
        : d.onDuty
            ? f.time(day.firstIn!)
            : (d.ended && day.lastOut != null ? f.time(day.lastOut!) : '—');
    final state = d.onBreak ? l.dutyOnBreak : (d.onDuty ? l.dutyOn : (d.ended ? l.dutyGlanceEnded : l.dutyGlanceNotStarted));
    return Semantics(
      label: '$state, $figure',
      excludeSemantics: true,
      child: Column(key: const Key('duty-glance'), crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(figure, maxLines: 1, style: AppTheme.tabular(t.titleLarge!).copyWith(fontWeight: FontWeight.w700)),
        ),
        Row(children: [
          if (d.onDuty || d.onBreak) _PulseDot(color: fg, animate: d.onDuty) else Icon(d.ended ? Icons.check_circle_outline_rounded : Icons.wb_twilight_rounded, size: 16, color: fg),
          const SizedBox(width: Space.s4),
          Flexible(child: Text(state, style: t.labelMedium!.copyWith(color: fg, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      ]),
    );
  }
}

/// "Office time is over" (FR-M-004): a thin warning strip that opens Attendance, shown under Home's overview only
/// while someone on duty is past the office end. Nothing otherwise.
class DutyOfficeOverStrip extends ConsumerWidget {
  const DutyOfficeOverStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = _dutyOf(ref);
    if (d == null || !d.officeOver) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    final w = context.semanticColors.warning;
    return Material(
      key: const Key('duty-office-over'),
      color: w.bg,
      borderRadius: Radii.brLg,
      child: InkWell(
        borderRadius: Radii.brLg,
        onTap: () => context.push('/attendance'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.minTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s12, vertical: Space.s8),
            child: Row(children: [
              Icon(Icons.nights_stay_rounded, size: 18, color: w.fg),
              const SizedBox(width: Space.s8),
              Expanded(child: Text(AppLocalizations.of(context).dutyOfficeOver, style: t.bodySmall!.copyWith(color: w.fg, fontWeight: FontWeight.w600))),
              Icon(Icons.chevron_right_rounded, size: 18, color: w.fg),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The day's duty facts under Home's attendance overview (FR-M-004): office time, attendance (with late / on time
/// under it), break (taken of allowed, over-break under it), work end and overtime. Labels on the left, times on
/// the right in tabular figures: a time never breaks onto a second line; at large text it shrinks instead.
/// No buttons: start work, break and end work live on the Attendance screen.
class DutyDetails extends ConsumerWidget {
  const DutyDetails({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = _dutyOf(ref);
    if (d == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    final day = d.day;
    final spans = [for (final b in day.breaks) (start: b.start, end: b.end)];
    final overBreakMin = d.rules.overBreakMin(spans, businessDate: d.businessDate, dhakaMidnightUtc: d.midnight, now: d.now);
    final overtimeMin = d.rules.overtimeMin(firstIn: day.firstIn, lastOut: day.lastOut, dhakaMidnightUtc: d.midnight, now: d.now);
    final late = day.lateKind != LateKind.none;

    return LayoutBuilder(builder: (context, box) {
      // The time column may take up to 55 % of the row; the label gives way first (one line, then "…").
      final valueMax = box.maxWidth * 0.55;
      Widget row(String id, IconData icon, String label, String value, {Color? color, String? note, Color? noteColor}) => Semantics(
            container: true,
            label: [label, value, ?note].join(', '),
            excludeSemantics: true,
            child: Padding(
              key: Key('duty-row-$id'),
              padding: const EdgeInsets.symmetric(vertical: Space.s4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 18, color: color ?? cs.onSurfaceVariant)),
                const SizedBox(width: Space.s8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (note != null) Text(note, style: t.bodySmall!.copyWith(color: noteColor ?? cs.onSurfaceVariant, fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                const SizedBox(width: Space.s8),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: valueMax),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(value, maxLines: 1, softWrap: false, style: AppTheme.tabular(t.bodyMedium!).copyWith(color: color, fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
            ),
          );

      return Column(key: const Key('duty-details'), crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        row('shift', Icons.schedule_rounded, l.dutyRowShift, '${f.time(d.rules.startAt(d.midnight))} – ${f.time(d.rules.endAt(d.midnight))}'),
        row(
          'in',
          Icons.login_rounded,
          l.dutyRowIn,
          day.firstIn == null ? l.dutyNotYet : f.time(day.firstIn!),
          color: late ? lateTone(context, day.lateKind).fg : null,
          note: day.firstIn == null ? null : (late ? lateText(l, f, lateMin: day.lateMin, kind: day.lateKind) : l.dutyOnTime),
          noteColor: late ? lateTone(context, day.lateKind).fg : sem.success.fg,
        ),
        row(
          'break',
          Icons.coffee_rounded,
          l.dutyRowBreak,
          l.dutyBreakOf(f.minutes(day.breakTotal(d.now).inMinutes), f.minutes(d.rules.maxBreakMin)),
          color: overBreakMin > 0 ? sem.warning.fg : null,
          note: overBreakMin > 0 ? l.attHubOverBreak(f.minutes(overBreakMin)) : null,
          noteColor: sem.warning.fg,
        ),
        row('out', Icons.logout_rounded, l.dutyRowOut, day.lastOut == null ? l.dutyNotYet : f.time(day.lastOut!)),
        if (overtimeMin > 0) row('overtime', Icons.more_time_rounded, l.dutyRowOvertime, f.minutes(overtimeMin), color: sem.info.fg),
        if (d.onBreak) ...[
          const SizedBox(height: Space.s4),
          Row(children: [
            Icon(Icons.info_outline_rounded, size: 18, color: sem.warning.fg),
            const SizedBox(width: Space.s8),
            Expanded(child: Text(l.dutyEndBreakFirst, style: t.bodySmall!.copyWith(color: sem.warning.fg))),
          ]),
        ],
      ]);
    });
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.color, required this.animate});
  final Color color;
  final bool animate;
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.of(context).disableAnimations;
    if (widget.animate && !reduce && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 20,
    height: 20,
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 8 + 12 * _c.value,
            height: 8 + 12 * _c.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color.withValues(alpha: 0.35 * (1 - _c.value)),
            ),
          ),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
          ),
        ],
      ),
    ),
  );
}

/// Attendance summary card on Me.
class AttendanceCard extends ConsumerWidget {
  const AttendanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    ref.watch(minuteTickerProvider);
    final day = ref.watch(todayAttendanceProvider).value;
    if (day == null) return const SizedBox.shrink();
    final now = ref.read(clockProvider).nowUtc();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_available_rounded, color: cs.primary),
              const SizedBox(width: Space.s8),
              Expanded(child: Text(l.meAttendance, style: t.titleMedium)),
              DutyChip(state: dutyStateOf(day)),
            ],
          ),
          const SizedBox(height: Space.s12),
          Wrap(
            spacing: Space.s16,
            runSpacing: Space.s8,
            children: [
              if (day.firstIn != null) _Fact(icon: Icons.login_rounded, text: l.meInToday(f.time(day.firstIn!))),
              _Fact(icon: Icons.coffee_rounded, text: l.meBreakTotal(f.duration(day.breakTotal(now)))),
            ],
          ),
          // FR-M-087: today's late with its small / big badge.
          if (day.lateKind != LateKind.none) ...[
            const SizedBox(height: Space.s8),
            LateTodayLine(day: day),
          ],
          // FR-M-093: an admin changed today's result.
          if (day.override != null) ...[
            const SizedBox(height: Space.s8),
            OverrideNote(change: day.override!),
          ],
          const SizedBox(height: Space.s12),
          _Timeline(day: day),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: c),
        const SizedBox(width: Space.s4),
        Text(text, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: c)),
      ],
    );
  }
}

/// Horizontal day bar: duty (primary) with break gaps (warning).
class _Timeline extends ConsumerWidget {
  const _Timeline({required this.day});
  final AttendanceDay day;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    if (day.firstIn == null) return const SizedBox.shrink();
    final now = ref.read(clockProvider).nowUtc();
    final start = day.firstIn!;
    final end = day.lastOut ?? now;
    final total = end.difference(start).inSeconds.clamp(1, 1 << 30);
    return SizedBox(
      height: 10,
      child: LayoutBuilder(
        builder: (context, c) {
          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(color: cs.primary, borderRadius: Radii.brXs),
              ),
              for (final b in day.breaks)
                Positioned(
                  left: c.maxWidth * b.start.difference(start).inSeconds / total,
                  width: (c.maxWidth * b.length(end).inSeconds / total).clamp(2, c.maxWidth),
                  top: 0,
                  bottom: 0,
                  child: Container(color: sem.warning.fg),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Live GPS status banner with green/red indicator and turn-on button.
class _GpsStatusBanner extends StatefulWidget {
  const _GpsStatusBanner({required this.onStatusChanged});
  final ValueChanged<bool> onStatusChanged;
  @override
  State<_GpsStatusBanner> createState() => _GpsStatusBannerState();
}

class _GpsStatusBannerState extends State<_GpsStatusBanner> with WidgetsBindingObserver {
  bool _gpsOn = true;
  bool _mockDetected = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final on = await Geolocator.isLocationServiceEnabled();
    bool mock = false;
    if (on) {
      try {
        final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(timeLimit: Duration(seconds: 5)));
        mock = pos.isMocked;
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _gpsOn = on;
      _mockDetected = mock;
    });
    widget.onStatusChanged(on && !mock);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sem = context.semanticColors;

    if (_mockDetected) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
        decoration: BoxDecoration(color: sem.danger.bg, borderRadius: Radii.brLg),
        child: Row(
          children: [
            Icon(Icons.gps_off_rounded, color: sem.danger.fg),
            const SizedBox(width: Space.s12),
            Expanded(child: Text(l.gpsMockWarning, style: TextStyle(color: sem.danger.fg))),
          ],
        ),
      );
    }

    if (!_gpsOn) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
        decoration: BoxDecoration(color: sem.danger.bg, borderRadius: Radii.brLg),
        child: Row(
          children: [
            Icon(Icons.location_off_rounded, color: sem.danger.fg),
            const SizedBox(width: Space.s12),
            Expanded(child: Text(l.gpsStatusOff, style: TextStyle(color: sem.danger.fg, fontWeight: FontWeight.w600))),
            const SizedBox(width: Space.s8),
            FilledButton.tonal(
              onPressed: () async {
                await Geolocator.openLocationSettings();
              },
              child: Text(l.gpsTurnOn),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
      decoration: BoxDecoration(color: sem.success.bg, borderRadius: Radii.brLg),
      child: Row(
        children: [
          Icon(Icons.location_on_rounded, color: sem.success.fg),
          const SizedBox(width: Space.s12),
          Text(l.gpsStatusOn, style: TextStyle(color: sem.success.fg, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Work-in: date, GPS status, big button (design guide §5.8).
class WorkInScreen extends ConsumerStatefulWidget {
  const WorkInScreen({super.key});
  @override
  ConsumerState<WorkInScreen> createState() => _WorkInScreenState();
}

class _WorkInScreenState extends ConsumerState<WorkInScreen> {
  bool _busy = false;
  bool _gpsReady = true;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final settings = ref.watch(serverSettingsProvider);
    final today = ref.read(clockProvider).businessDate();
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(Icons.wb_sunny_rounded, size: 64, color: context.semanticColors.warning.fg),
              const SizedBox(height: Space.s16),
              Text(l.workInTitle, style: t.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: Space.s4),
              Text(
                '${f.date(today, withYear: true)} · ${f.num(DutySettings.of(settings).start)}–${f.num(DutySettings.of(settings).end)}',
                style: t.bodyLarge!.copyWith(color: cs.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.s24),
              _GpsStatusBanner(onStatusChanged: (ok) => setState(() => _gpsReady = ok)),
              const SizedBox(height: Space.s12),
              if (ref.read(attendanceServiceProvider).needsSelfie(AttendanceEventType.workIn)) ...[
                InfoBanner(icon: Icons.photo_camera_front_rounded, text: l.attendanceSelfieHint),
                const SizedBox(height: Space.s12),
              ],
              const Spacer(),
              SizedBox(
                height: 64,
                child: FilledButton.icon(
                  onPressed: (_busy || !_gpsReady)
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          GeoFix? fix;
                          final ok = await recordAttendance(context, ref, AttendanceEventType.workIn, savedSnack: false, onFix: (f) => fix = f);
                          if (!context.mounted) return;
                          if (ok) {
                            // FR-M-087: right after work-in, say how late it was and whether it is a half duty day,
                            // in the same snack as "saved" (FR-M-096).
                            final day = await ref.read(todayAttendanceProvider.future);
                            if (!context.mounted) return;
                            final late = day.lateKind != LateKind.none;
                            final saved = late ? '${l.attendanceSavedIn} ${lateText(l, ref.read(fmtProvider), lateMin: day.lateMin, kind: day.lateKind, today: true)}' : l.attendanceSavedIn;
                            showAppSnack(
                              context,
                              // FR-M-143: then the fix's grade and ±m.
                              savedWithFix(l, ref.read(fmtProvider), saved, fix),
                              icon: !late ? Icons.check_circle_rounded : (day.lateKind == LateKind.big ? Icons.timelapse_rounded : Icons.schedule_rounded),
                            );
                            context.pop();
                          } else {
                            setState(() => _busy = false);
                          }
                        },
                  icon: _busy ? const ButtonSpinner(size: 24) : const Icon(Icons.play_arrow_rounded, size: 28),
                  label: Text(l.dutyStartWork, style: t.titleMedium!.copyWith(color: cs.onPrimary)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Work-out with end-of-day summary and unsynced warning (M-E10).
class WorkOutScreen extends ConsumerStatefulWidget {
  const WorkOutScreen({super.key});
  @override
  ConsumerState<WorkOutScreen> createState() => _WorkOutScreenState();
}

class _WorkOutScreenState extends ConsumerState<WorkOutScreen> {
  bool _busy = false;
  bool _gpsReady = true;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final totals = ref.watch(todayTotalsProvider).value ?? const DayTotals();
    final cash = ref.watch(cashOnHandProvider).value;
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    final failed = ref.watch(failedCountProvider).value ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(l.workOutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          _GpsStatusBanner(onStatusChanged: (ok) => setState(() => _gpsReady = ok)),
          const SizedBox(height: Space.cardGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.workOutCollections, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
                MoneyText(totals.total, style: t.headlineMedium),
                Text(f.num(totals.count), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: Space.s12),
                const Divider(height: 1),
                KeyValueRow(
                  label: l.workOutCash,
                  value: MoneyText(totals.cash, style: t.bodyLarge),
                ),
                KeyValueRow(
                  label: l.workOutMobile,
                  value: MoneyText(totals.mobile, style: t.bodyLarge),
                ),
                if (cash != null)
                  KeyValueRow(
                    label: l.todayCashOnHand,
                    value: MoneyText(cash.onHand, style: t.bodyLarge),
                  ),
              ],
            ),
          ),
          if (pending + failed > 0) ...[
            const SizedBox(height: Space.cardGap),
            InfoBanner(
              icon: Icons.cloud_upload_rounded,
              text: l.workOutUnsynced(f.num(pending + failed)),
              tone: BannerTone.warning,
              onTap: () => context.push('/sync'),
            ),
          ],
          const SizedBox(height: Space.s24),
          SizedBox(
            height: 64,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: cs.inverseSurface, foregroundColor: cs.onInverseSurface),
              onPressed: (_busy || !_gpsReady)
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      final ok = await recordAttendance(context, ref, AttendanceEventType.workOut);
                      if (!context.mounted) return;
                      if (ok) {
                        context.pop();
                      } else {
                        setState(() => _busy = false);
                      }
                    },
              icon: _busy ? const ButtonSpinner(size: 24) : const Icon(Icons.stop_circle_rounded, size: 28),
              label: Text(l.dutyEndWork),
            ),
          ),
        ],
      ),
    );
  }
}
