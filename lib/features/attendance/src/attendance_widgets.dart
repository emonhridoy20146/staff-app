import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/media/media.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/time/clock.dart';
import '../../../core/settings/duty_settings.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/busy.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/expand_hint.dart';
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

/// Records an attendance event; opens the front camera first when the
/// event needs a photo (`attendance.selfieEvents`). Camera only, never the
/// gallery. Returns false when nothing was recorded.
///
/// FR-M-096: a blocking overlay covers the wait after the camera; on success a snack says it was saved, unless
/// [savedSnack] is false (the caller says it together with more, e.g. today's late).
Future<bool> recordAttendance(BuildContext context, WidgetRef ref, AttendanceEventType type, {bool savedSnack = true}) async {
  unawaited(HapticFeedback.mediumImpact());
  final service = ref.read(attendanceServiceProvider);
  final l = AppLocalizations.of(context);

  // Check GPS is on before anything else.
  if (!await Geolocator.isLocationServiceEnabled()) {
    if (context.mounted) showAppSnack(context, l.attendanceNeedsLocation, icon: Icons.location_off_rounded);
    return false;
  }

  if (!context.mounted) return false;
  final fixFuture = ref.read(locationEngineProvider).currentFix(timeout: const Duration(seconds: 10));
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
      if (fix == null) return (text: l.attendanceNeedsLocation, icon: Icons.location_off_rounded);
      // Block fake/mock GPS.
      if (fix.mock) return (text: l.gpsMockWarning, icon: Icons.gps_off_rounded);
      try {
        await service.record(type, fix: fix, selfie: selfie);
        return null;
      } on InvalidAttendanceTransition {
        return (text: l.errorGeneric, icon: Icons.error_rounded);
      }
    },
  );
  if (!context.mounted) return failure == null;
  if (failure != null) {
    showAppSnack(context, failure.text, icon: failure.icon);
    return false;
  }
  if (savedSnack) showAppSnack(context, type == AttendanceEventType.workOut ? l.attendanceSavedOut : l.attendanceSavedIn, icon: Icons.check_circle_rounded);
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

/// Duty summary on Today (FR-M-004): one line while closed; tap to open the
/// day's shift and attendance facts. It has no buttons: start work, break and
/// end work live on the Attendance screen. Tapping outside closes it.
class DutyCard extends ConsumerStatefulWidget {
  const DutyCard({super.key});

  @override
  ConsumerState<DutyCard> createState() => _DutyCardState();
}

class _DutyCardState extends ConsumerState<DutyCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    ref.watch(minuteTickerProvider);
    final day = ref.watch(todayAttendanceProvider).value;
    if (day == null) return const SizedBox.shrink();
    final now = ref.read(clockProvider).nowUtc();
    final duty = DutySettings.of(ref.watch(serverSettingsProvider));
    final businessDate = ref.watch(clockProvider).businessDate();
    final midnight = businessDayStartUtc(businessDate);

    final started = day.status != DayStatus.notStarted;
    final onDuty = day.status == DayStatus.onDuty;
    final onBreak = day.status == DayStatus.onBreak;
    final ended = day.status == DayStatus.offDuty;
    final br = day.openBreak;
    final spans = [for (final b in day.breaks) (start: b.start, end: b.end)];
    final overBreakMin = duty.overBreakMin(spans, businessDate: businessDate, dhakaMidnightUtc: midnight, now: now);
    final overtimeMin = duty.overtimeMin(firstIn: day.firstIn, lastOut: day.lastOut, dhakaMidnightUtc: midnight, now: now);
    final officeOver = (onDuty || onBreak) && now.isAfter(duty.endAt(midnight));
    final tone = onBreak ? sem.warning : (onDuty ? sem.success : null);
    final fg = tone?.fg ?? cs.onSurfaceVariant;
    final breakTaken = f.minutes(day.breakTotal(now).inMinutes);
    final breakText = l.dutyBreakOf(breakTaken, f.minutes(duty.maxBreakMin));

    final title = onBreak
        ? l.dutyBreakSince(f.duration(br!.length(now)))
        : onDuty
            ? l.dutyOnSince(f.time(day.firstIn!))
            : (ended && day.lastOut != null ? l.dutyEnded(f.time(day.lastOut!)) : l.dutyNotStarted);

    Widget row(IconData icon, String label, String value, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.s4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 18, color: color ?? cs.onSurfaceVariant),
            const SizedBox(width: Space.s8),
            Expanded(child: Text(label, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant))),
            const SizedBox(width: Space.s8),
            Flexible(child: Text(value, textAlign: TextAlign.end, style: t.bodyMedium!.copyWith(color: color, fontWeight: FontWeight.w600))),
          ]),
        );

    return TapRegion(
      onTapOutside: (_) {
        if (_open) setState(() => _open = false);
      },
      child: Container(
        decoration: BoxDecoration(color: tone?.bg ?? cs.surfaceContainer, borderRadius: Radii.brXl),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(
            button: true,
            expanded: _open,
            label: l.dutyDetails,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.s16, Space.s12, Space.s12, Space.s12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: Sizes.minTarget),
                  child: Row(children: [
                    if (onDuty || onBreak)
                      _PulseDot(color: fg, animate: onDuty)
                    else
                      Icon(started ? Icons.check_circle_outline_rounded : Icons.wb_twilight_rounded, color: fg),
                    const SizedBox(width: Space.s12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: t.titleSmall!.copyWith(color: tone == null ? cs.onSurface : fg)),
                        Text(f.date(businessDate, withYear: true), style: t.bodySmall!.copyWith(color: tone == null ? cs.onSurfaceVariant : fg)),
                      ]),
                    ),
                    ExpandHint(open: _open, color: tone == null ? null : fg),
                  ]),
                ),
              ),
            ),
          ),
          if (officeOver)
            InkWell(
              onTap: () => context.push('/attendance'),
              child: Container(
                color: sem.warning.bg,
                padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s8),
                child: Row(children: [
                  Icon(Icons.nights_stay_rounded, size: 18, color: sem.warning.fg),
                  const SizedBox(width: Space.s8),
                  Expanded(child: Text(l.dutyOfficeOver, style: t.bodySmall!.copyWith(color: sem.warning.fg, fontWeight: FontWeight.w600))),
                ]),
              ),
            ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(Space.s16, 0, Space.s16, Space.s12),
                    child: Column(children: [
                      const Divider(height: Space.s16),
                      row(Icons.schedule_rounded, l.dutyRowShift, '${f.time(duty.startAt(midnight))} – ${f.time(duty.endAt(midnight))}'),
                      row(
                        Icons.login_rounded,
                        l.dutyRowIn,
                        day.firstIn == null
                            ? l.dutyNotYet
                            : '${f.time(day.firstIn!)} · ${day.lateKind != LateKind.none ? lateText(l, f, lateMin: day.lateMin, kind: day.lateKind) : l.dutyOnTime}',
                        color: day.lateKind != LateKind.none ? lateTone(context, day.lateKind).fg : null,
                      ),
                      row(
                        Icons.coffee_rounded,
                        l.dutyRowBreak,
                        overBreakMin > 0 ? '$breakText · ${l.attHubOverBreak(f.minutes(overBreakMin))}' : breakText,
                        color: overBreakMin > 0 ? sem.warning.fg : null,
                      ),
                      row(Icons.logout_rounded, l.dutyRowOut, day.lastOut == null ? l.dutyNotYet : f.time(day.lastOut!)),
                      if (overtimeMin > 0) row(Icons.more_time_rounded, l.dutyRowOvertime, f.minutes(overtimeMin), color: sem.info.fg),
                      if (onBreak) ...[
                        const SizedBox(height: Space.s8),
                        Row(children: [
                          Icon(Icons.info_outline_rounded, size: 18, color: sem.warning.fg),
                          const SizedBox(width: Space.s8),
                          Expanded(child: Text(l.dutyEndBreakFirst, style: t.bodySmall!.copyWith(color: sem.warning.fg))),
                        ]),
                      ],
                    ]),
                  ),
          ),
        ]),
      ),
    );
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
                          final ok = await recordAttendance(context, ref, AttendanceEventType.workIn, savedSnack: false);
                          if (!context.mounted) return;
                          if (ok) {
                            // FR-M-087: right after work-in, say how late it was and whether it is a half duty day,
                            // in the same snack as "saved" (FR-M-096).
                            final day = await ref.read(todayAttendanceProvider.future);
                            if (!context.mounted) return;
                            final late = day.lateKind != LateKind.none;
                            showAppSnack(
                              context,
                              late ? '${l.attendanceSavedIn} ${lateText(l, ref.read(fmtProvider), lateMin: day.lateMin, kind: day.lateKind, today: true)}' : l.attendanceSavedIn,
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
