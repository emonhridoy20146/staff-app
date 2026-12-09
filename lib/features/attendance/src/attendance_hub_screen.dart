import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/time/clock.dart';
import '../../../core/settings/duty_settings.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'attendance_data.dart';
import 'attendance_domain.dart';
import 'attendance_month_view.dart';
import 'attendance_widgets.dart' show recordAttendance;
import 'late_widgets.dart';
import 'override_widgets.dart';

/// Attendance hub: today's duty header with the start-work / break / end-work buttons (pinned), then the month
/// (FR-M-107, owner request 2026-12-09): every date of the month with in, out, breaks, late and absent / leave /
/// holiday / weekly off, dates still to come muted, previous / next month by arrows or a swipe. Navigates to
/// WorkInScreen / WorkOutScreen for the selfie + GPS step (that flow is unchanged).
/// `/attendance/month?month=&day=` opens this screen on that month (FR-M-093: a tapped "attendance changed"
/// notification marks and scrolls to the day).
class AttendanceHubScreen extends ConsumerStatefulWidget {
  const AttendanceHubScreen({super.key, this.month, this.day});

  /// `YYYY-MM`; the current Dhaka month when null.
  final String? month;

  /// `YYYY-MM-DD` to open: its month is shown, the day is scrolled into view and marked.
  final String? day;

  @override
  ConsumerState<AttendanceHubScreen> createState() => _AttendanceHubState();
}

class _AttendanceHubState extends ConsumerState<AttendanceHubScreen> with WidgetsBindingObserver {
  late String _month = widget.month ?? widget.day?.substring(0, 7) ?? ref.read(clockProvider).businessDate().substring(0, 7);
  final _dayKey = GlobalKey();
  bool _scrolled = false;
  bool _gpsOn = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkGps();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkGps();
  }

  Future<void> _checkGps() async {
    final on = await Geolocator.isLocationServiceEnabled();
    if (mounted && on != _gpsOn) setState(() => _gpsOn = on);
  }

  Future<void> _doBreak(AttendanceEventType type) async {
    setState(() => _busy = true);
    await recordAttendance(context, ref, type);
    if (mounted) setState(() => _busy = false);
  }

  void _scrollToDay() {
    if (_scrolled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _dayKey.currentContext;
      if (c == null || !mounted) return;
      _scrolled = true;
      unawaited(Scrollable.ensureVisible(c, alignment: 0.3));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    if (!ref.watch(attendanceRequiredProvider)) {
      // FR-M-070: a user who gives no attendance (super admin) never sees the work-in button, even by a link.
      return Scaffold(
        appBar: AppBar(title: Text(l.attHubTitle)),
        body: Padding(padding: const EdgeInsets.all(Space.screen), child: InfoBanner(icon: Icons.info_rounded, tone: BannerTone.info, text: l.attNotRequired)),
      );
    }
    ref.watch(minuteTickerProvider);
    final day = ref.watch(todayAttendanceProvider).value;
    final now = ref.read(clockProvider).nowUtc();
    final settings = ref.watch(serverSettingsProvider);
    final duty = DutySettings.of(settings);
    final businessDate = ref.watch(clockProvider).businessDate();

    final onDuty = day?.status == DayStatus.onDuty;
    final onBreak = day?.status == DayStatus.onBreak;
    final notStarted = day == null || day.status == DayStatus.notStarted;
    final ended = day?.status == DayStatus.offDuty;
    final isLate = (day?.lateMin ?? 0) > 0 && day?.lateKind != LateKind.none;
    // Break time inside the day's window (the Friday break) is not held against the limit.
    final overBreak = onBreak &&
        day != null &&
        duty.overBreakMin([for (final b in day.breaks) (start: b.start, end: b.end)], businessDate: businessDate, dhakaMidnightUtc: businessDayStartUtc(businessDate), now: now) > 0;

    // FR-M-093: the day a tapped "attendance changed" push opened, in one sentence, first under the header.
    final view = ref.watch(attendanceMonthProvider(_month));
    if (widget.day != null && _month == widget.day!.substring(0, 7) && view != null) _scrollToDay();
    final opened = widget.day == null ? null : view?.days.where((d) => d.date == widget.day).firstOrNull?.override;

    final bgColor = onDuty ? sem.success.bg : (onBreak ? sem.warning.bg : cs.surfaceContainer);
    final fgColor = onDuty ? sem.success.fg : (onBreak ? sem.warning.fg : cs.onSurface);

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      // A pull syncs (today's events) and fetches the month on screen again.
      body: PullToRefresh(
        onRefresh: () async {
          await syncNowFromPull(ref);
          ref.invalidate(attendanceMonthRefreshProvider(_month));
          await ref.read(attendanceMonthRefreshProvider(_month).future);
        },
        child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            // Top inset, buttons and padding are fixed; the text rows grow with the font scale. A fixed 230 cut the
            // buttons on duty (found by FR-M-087's tests).
            expandedHeight: 72 + Space.s16 + Space.s12 + Sizes.minTarget + MediaQuery.textScalerOf(context).scale(onBreak ? 150 : 108),
            backgroundColor: bgColor,
            foregroundColor: fgColor,
            title: Text(l.attHubTitle, style: t.titleMedium),
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: _HubHeader(
                day: day,
                now: now,
                gpsOn: _gpsOn,
                busy: _busy,
                onBreak: onBreak,
                onDuty: onDuty,
                notStarted: notStarted,
                ended: ended,
                overBreak: overBreak,
                onDoBreak: _doBreak,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.screen, Space.s16, Space.screen, Space.s32),
            sliver: SliverToBoxAdapter(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (opened != null) ...[
                  OverrideSentence(date: widget.day!, change: opened),
                  const SizedBox(height: Space.s16),
                ],
                // FR-M-093: an admin changed today's result: who, why, and the result, first under the header.
                if (day?.override != null) ...[
                  OverrideNote(change: day!.override!),
                  const SizedBox(height: Space.s16),
                ],
                // FR-M-087: "আজ ২ ঘণ্টা ১০ মিনিট late · অর্ধেক duty" with the small / big badge, first under the header.
                if (isLate && day != null) ...[
                  Container(
                    padding: const EdgeInsets.all(Space.s12),
                    decoration: BoxDecoration(color: lateTone(context, day.lateKind).bg, borderRadius: Radii.brMd),
                    child: LateTodayLine(day: day),
                  ),
                  const SizedBox(height: Space.s16),
                ],
                Text(l.attHubHistory, style: t.titleSmall),
                MonthSection(
                  month: _month,
                  onMonth: (m) => setState(() => _month = m),
                  selectedDay: widget.day,
                  dayKey: _dayKey,
                  today: day,
                ),
              ]),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _HubHeader extends ConsumerWidget {
  const _HubHeader({
    required this.day,
    required this.now,
    required this.gpsOn,
    required this.busy,
    required this.onBreak,
    required this.onDuty,
    required this.notStarted,
    required this.ended,
    required this.overBreak,
    required this.onDoBreak,
  });
  final AttendanceDay? day;
  final DateTime now;
  final bool gpsOn, busy, onBreak, onDuty, notStarted, ended, overBreak;
  final Future<void> Function(AttendanceEventType) onDoBreak;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    final fgColor = onDuty ? sem.success.fg : (onBreak ? sem.warning.fg : cs.onSurfaceVariant);

    return Container(
      color: onDuty ? sem.success.bg : (onBreak ? sem.warning.bg : cs.surfaceContainer),
      padding: const EdgeInsets.fromLTRB(Space.screen, 72, Space.screen, Space.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status line
          Row(children: [
            Container(
              width: 10, height: 10,
              decoration: BoxDecoration(color: fgColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: Space.s8),
            Text(
              notStarted
                  ? l.attHubStatusNotStarted
                  : (ended
                      ? l.attHubStatusOffDuty
                      : (onBreak ? l.attHubStatusOnBreak : l.attHubStatusOnDuty)),
              style: t.titleSmall!.copyWith(color: fgColor),
            ),
          ]),
          const SizedBox(height: Space.s8),
          if (day?.firstIn != null) ...[
            Row(children: [
              Icon(Icons.login_rounded, size: 18, color: fgColor),
              const SizedBox(width: Space.s4),
              Text(l.meInToday(f.time(day!.firstIn!)), style: t.bodyMedium!.copyWith(color: fgColor)),
              if (day!.lastOut != null) ...[
                const SizedBox(width: Space.s12),
                Icon(Icons.logout_rounded, size: 18, color: fgColor),
                const SizedBox(width: Space.s4),
                Text(l.attHubOut(f.time(day!.lastOut!)), style: t.bodyMedium!.copyWith(color: fgColor)),
              ],
            ]),
            const SizedBox(height: Space.s4),
            Row(children: [
              Icon(Icons.work_rounded, size: 18, color: fgColor),
              const SizedBox(width: Space.s4),
              Text('${l.attHubWorkTime}: ${f.duration(day!.dutyTotal(now))}', style: t.bodyMedium!.copyWith(color: fgColor)),
              if (day!.breaks.isNotEmpty) ...[
                const SizedBox(width: Space.s12),
                Icon(Icons.coffee_rounded, size: 18, color: fgColor),
                const SizedBox(width: Space.s4),
                Text(l.meBreakTotal(f.duration(day!.breakTotal(now))), style: t.bodyMedium!.copyWith(color: fgColor)),
              ],
            ]),
          ],
          if (overBreak) ...[
            const SizedBox(height: Space.s4),
            Row(children: [
              Icon(Icons.timer_off_rounded, size: 18, color: sem.warning.fg),
              const SizedBox(width: Space.s4),
              Text(l.meBreakTotal(f.duration(day!.breakTotal(now))), style: t.bodySmall!.copyWith(color: sem.warning.fg, fontWeight: FontWeight.w600)),
            ]),
          ],
          const SizedBox(height: Space.s12),
          // GPS warning
          if (!gpsOn)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: Space.s12, vertical: Space.s8),
                decoration: BoxDecoration(color: sem.danger.bg, borderRadius: Radii.brMd),
                child: Row(children: [
                  Icon(Icons.location_off_rounded, size: 16, color: sem.danger.fg),
                  const SizedBox(width: Space.s4),
                  Expanded(child: Text(l.gpsStatusOff, style: t.labelSmall!.copyWith(color: sem.danger.fg))),
                  GestureDetector(
                    onTap: Geolocator.openLocationSettings,
                    child: Text(l.gpsTurnOn, style: t.labelSmall!.copyWith(color: sem.danger.fg, decoration: TextDecoration.underline)),
                  ),
                ]),
              ),
            ),
          // Action buttons
          Row(children: [
            if (notStarted || ended)
              Expanded(
                child: FilledButton.icon(
                  onPressed: gpsOn && !busy ? () => context.push('/attendance/work-in') : null,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l.dutyStartWork),
                ),
              ),
            if (onDuty || onBreak) ...[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: (gpsOn && !busy) ? () => onDoBreak(onBreak ? AttendanceEventType.breakEnd : AttendanceEventType.breakStart) : null,
                  icon: Icon(onBreak ? Icons.play_circle_rounded : Icons.coffee_rounded),
                  label: Text(onBreak ? l.dutyEndBreak : l.dutyStartBreak),
                ),
              ),
              const SizedBox(width: Space.s8),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError),
                  onPressed: (gpsOn && !busy && onDuty) ? () => context.push('/attendance/work-out') : null,
                  icon: const Icon(Icons.stop_rounded),
                  label: Text(l.dutyEndWork),
                ),
              ),
            ],
          ]),
          if (onBreak) ...[
            const SizedBox(height: Space.s8),
            Row(children: [
              Icon(Icons.info_outline_rounded, size: 18, color: sem.warning.fg),
              const SizedBox(width: Space.s4),
              Expanded(child: Text(l.dutyEndBreakFirst, style: t.bodySmall!.copyWith(color: sem.warning.fg, fontWeight: FontWeight.w600))),
            ]),
          ],
        ],
      ),
    );
  }
}
