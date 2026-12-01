import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/status_badge.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import '../../attendance/attendance.dart' show minuteTickerProvider;
import 'hr_data.dart';
import 'hr_domain.dart';
import 'hr_widgets.dart';

/// "আমার weekly off" (FR-M-092 screen 2, contract 1.59.0 GET/PUT /hr/me/off-day-plans): the off days that are
/// coming, and on each one the choice "I will work" / "I will stay off" while the window is open (00:00 Dhaka
/// two days before until 12:00 Dhaka on the day). The choice goes to the ERP at once — it is online only, so
/// without network the user is told to try again (ADR-M53).
class HrOffDayScreen extends ConsumerStatefulWidget {
  const HrOffDayScreen({super.key, this.month});
  final String? month;

  @override
  ConsumerState<HrOffDayScreen> createState() => _HrOffDayScreenState();
}

class _HrOffDayScreenState extends ConsumerState<HrOffDayScreen> {
  late String _month = widget.month ?? ref.read(clockProvider).businessDate().substring(0, 7);
  String? _saving;

  Future<void> _choose(String date, bool work) async {
    setState(() => _saving = date);
    final (plan, err, rule) = await ref.read(hrServiceProvider).setOffDayPlan(date: date, work: work);
    if (!mounted) return;
    setState(() => _saving = null);
    final l = AppLocalizations.of(context);
    if (plan != null) {
      // The service has already stored it; the list is read again so the ERP's own window comes back with it.
      ref.invalidate(hrRefreshProvider((what: HrWhat.offDays, month: _month)));
      showAppSnack(context, work ? l.hrOffDaySavedWork : l.hrOffDaySavedOff, icon: Icons.check_circle_rounded);
      return;
    }
    final text = switch (rule) {
      'OFF_DAY_PLAN_WINDOW' => l.hrOffDayWindowRefused,
      'ERP_REJECTED' => l.hrOffDayErpRefused,
      _ => err == HrError.offline ? l.hrOffDayNeedsNet : hrErrorText(l, err ?? HrError.failed),
    };
    showAppSnack(context, text, icon: Icons.error_outline_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ask = (what: HrWhat.offDays, month: _month);
    final plans = ref.watch(hrOffDayPlansViewProvider(_month));
    final schedule = ref.watch(hrScheduleViewProvider(_month));
    // The countdown ticks on the minute.
    ref.watch(minuteTickerProvider);
    final now = ref.watch(clockProvider).nowUtc();
    final today = ref.watch(clockProvider).businessDate();
    final days = offDaysOfMonth(
      month: _month,
      from: _month == today.substring(0, 7) ? today : '$_month-01',
      weeklyOffs: schedule.data?.weeklyOffs ?? const [],
      holidays: {for (final h in schedule.data?.holidays ?? const <HrHoliday>[]) h.date},
      plans: plans.data ?? const [],
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.hrOffDayTitle)),
      body: PullToRefresh(
        onRefresh: () async {
          // Both lists: the schedule says which days are off, the plans what was chosen.
          await Future.wait([
            ref.refresh(hrRefreshProvider((what: HrWhat.schedule, month: _month)).future),
            ref.refresh(hrRefreshProvider(ask).future),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s32),
          children: [
            HrMonthSwitcher(month: _month, onChange: (m) => setState(() => _month = m)),
            const SizedBox(height: Space.s8),
            if (plans.loading && schedule.loading)
              const Padding(padding: EdgeInsets.all(Space.s48), child: Center(child: CircularProgressIndicator()))
            else if (plans.isEmpty && plans.error != null && plans.error != HrError.offline)
              HrEmpty(error: plans.error!, onRetry: () => ref.invalidate(hrRefreshProvider(ask)))
            else ...[
              if (plans.error == HrError.offline || schedule.error == HrError.offline)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.cardGap),
                  child: InfoBanner(icon: Icons.cloud_off_rounded, tone: BannerTone.warning, text: l.hrOffDayOfflineBanner),
                ),
              // The owner's rule, in his own words.
              InfoBanner(key: const Key('hr-off-day-duty-hint'), icon: Icons.volunteer_activism_rounded, tone: BannerTone.info, text: l.hrOffDayDutyHint),
              const SizedBox(height: Space.cardGap),
              if (days.isEmpty)
                EmptyState(icon: Icons.event_available_rounded, title: l.hrNoOffDays, body: l.hrNoOffDaysBody)
              else
                for (final d in days) ...[
                  _OffDayCard(
                    day: d,
                    now: now,
                    saving: _saving == d.date,
                    onChoose: (work) => _choose(d.date, work),
                  ),
                  const SizedBox(height: Space.cardGap),
                ],
              if (schedule.data != null)
                Padding(
                  padding: const EdgeInsets.only(top: Space.s8),
                  child: HrSourceLine(
                    source: schedule.data!.source,
                    reason: schedule.data!.reason,
                    erpFetchedAt: schedule.data!.erpFetchedAt,
                    stale: schedule.data!.stale,
                    savedAt: schedule.savedAt,
                    offline: schedule.error != null,
                  ),
                )
              else
                const SizedBox.shrink(),
            ],
          ],
        ),
      ),
    );
  }
}

/// One off day of the month: the date, what was chosen, and whether it can still be changed.
class OffDayRow {
  const OffDayRow({required this.date, required this.plan, required this.isHoliday, this.holidayName});
  final String date;

  /// null = nothing chosen yet (the ERP's default is to stay off).
  final HrOffDayPlan? plan;
  final bool isHoliday;
  final String? holidayName;

  bool get willWork => plan?.willWork ?? false;
}

/// The off days of [month] from [from] onwards: every weekly off ([weeklyOffs], 0 = Sunday) and every holiday,
/// with the plan the ERP has for it. Days the ERP named but the schedule does not know are kept as well, so a
/// plan is never hidden.
List<OffDayRow> offDaysOfMonth({
  required String month,
  required String from,
  required List<int> weeklyOffs,
  required Set<String> holidays,
  required List<HrOffDayPlan> plans,
}) {
  final byDate = {for (final p in plans) p.date: p};
  final last = lastDayOfMonth(month);
  final rows = <OffDayRow>[];
  if (from.compareTo(last) <= 0) {
    for (var d = from.compareTo('$month-01') < 0 ? '$month-01' : from; d.compareTo(last) <= 0; d = shiftBusinessDate(d, 1)) {
      final weekday = parseBusinessDate(d).weekday % 7;
      final holiday = holidays.contains(d);
      if (!weeklyOffs.contains(weekday) && !holiday && !byDate.containsKey(d)) continue;
      rows.add(OffDayRow(date: d, plan: byDate[d], isHoliday: holiday));
    }
  }
  // A plan for a day outside the window above (e.g. the ERP knows an off day the schedule does not).
  for (final p in plans) {
    if (p.date.startsWith('$month-') && p.date.compareTo(from) >= 0 && !rows.any((r) => r.date == p.date)) {
      rows.add(OffDayRow(date: p.date, plan: p, isHoliday: holidays.contains(p.date)));
    }
  }
  rows.sort((a, b) => a.date.compareTo(b.date));
  return rows;
}

class _OffDayCard extends ConsumerWidget {
  const _OffDayCard({required this.day, required this.now, required this.onChoose, this.saving = false});
  final OffDayRow day;
  final DateTime now;
  final void Function(bool work) onChoose;
  final bool saving;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    // The phone works the window out itself, so the card is right offline too; the server's own verdict wins
    // whenever it has answered (it may close the window for its own reasons).
    final window = OffDayWindow.of(day.date, now);
    final open = window.isOpen && (day.plan?.editable ?? true);
    final chosen = day.plan != null;
    final weekday = weekdayNameOf(l, parseBusinessDate(day.date).weekday % 7);

    return AppCard(
      key: Key('hr-off-day-${day.date}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.date(day.date), style: t.titleMedium),
              Text(
                day.isHoliday ? l.hrHolidayOn(weekday) : weekday,
                style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
              ),
            ]),
          ),
          if (chosen)
            StatusPill(
              icon: day.willWork ? Icons.work_rounded : Icons.weekend_rounded,
              label: day.willWork ? l.hrOffDayWillWork : l.hrOffDayWillRest,
              status: day.willWork ? AppStatus.paid : AppStatus.pending,
            ),
        ]),
        const SizedBox(height: Space.s12),
        // What the user can still do, and until when.
        Text(
          switch (window.state) {
            OffDayWindowState.notOpenYet => l.hrOffDayOpensOn(f.date(businessDateOf(window.opensAt.add(const Duration(hours: 6))))),
            OffDayWindowState.open => l.hrOffDayWindowOpen,
            OffDayWindowState.closed => l.hrOffDayWindowClosed,
          },
          style: t.bodyMedium!.copyWith(color: open ? cs.onSurface : cs.onSurfaceVariant),
        ),
        if (open) ...[
          const SizedBox(height: Space.s4),
          // The countdown only in the last day: "আর ৫০ ঘ বাকি" two days ahead says nothing useful.
          if (window.leftFrom(now) < const Duration(hours: 24))
            Text(
              l.hrOffDayTimeLeft(f.duration(window.leftFrom(now))),
              style: t.bodySmall!.copyWith(color: context.statusColors.of(AppStatus.dueToday).fg),
            ),
          const SizedBox(height: Space.s12),
          Row(children: [
            Expanded(
              child: _ChoiceButton(
                key: Key('hr-off-day-work-${day.date}'),
                label: l.hrOffDayChooseWork,
                icon: Icons.work_rounded,
                selected: chosen && day.willWork,
                busy: saving,
                onTap: () => onChoose(true),
              ),
            ),
            const SizedBox(width: Space.s8),
            Expanded(
              child: _ChoiceButton(
                key: Key('hr-off-day-off-${day.date}'),
                label: l.hrOffDayChooseOff,
                icon: Icons.weekend_rounded,
                selected: chosen && !day.willWork,
                busy: saving,
                onTap: () => onChoose(false),
              ),
            ),
          ]),
        ],
      ]),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({super.key, required this.label, required this.icon, required this.selected, required this.onTap, this.busy = false});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    const style = ButtonStyle(minimumSize: WidgetStatePropertyAll(Size.fromHeight(Sizes.minTarget)));
    final child = busy
        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
        : Text(label, maxLines: 2, textAlign: TextAlign.center);
    return selected
        ? FilledButton.icon(onPressed: busy ? null : onTap, icon: Icon(icon), label: child, style: style)
        : OutlinedButton.icon(onPressed: busy ? null : onTap, icon: Icon(icon), label: child, style: style);
  }
}

/// Sunday = 0 … Saturday = 6 (the contract's numbering).
String weekdayNameOf(AppLocalizations l, int weekday) => switch (weekday) {
      0 => l.weekdaySun,
      1 => l.weekdayMon,
      2 => l.weekdayTue,
      3 => l.weekdayWed,
      4 => l.weekdayThu,
      5 => l.weekdayFri,
      _ => l.weekdaySat,
    };

/// Home card (FR-M-092): an off day whose window is open and nothing chosen yet. It leads to the screen.
class HrOffDayTodayCard extends ConsumerWidget {
  const HrOffDayTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    // Nothing here until the phone has seen the ERP HR link work: Home must not fetch for an office that does
    // not use it (the screens themselves are what ask the server).
    if (!ref.watch(hrKnownOnProvider)) return const SizedBox.shrink();
    final today = ref.watch(clockProvider).businessDate();
    final month = today.substring(0, 7);
    // No minute ticker here: the card shows no countdown, only whether a day can still be chosen, and it is
    // rebuilt whenever the plans or the schedule change. A timer on Home would tick for nothing.
    final now = ref.watch(clockProvider).nowUtc();
    final plans = ref.watch(hrOffDayPlansViewProvider(month)).data ?? const <HrOffDayPlan>[];
    final schedule = ref.watch(hrScheduleViewProvider(month)).data;
    final days = offDaysOfMonth(
      month: month,
      from: today,
      weeklyOffs: schedule?.weeklyOffs ?? const [],
      holidays: {for (final h in schedule?.holidays ?? const <HrHoliday>[]) h.date},
      plans: plans,
    );
    // The nearest off day that can still be chosen and has no choice yet.
    final waiting = days.where((d) => d.plan == null && OffDayWindow.of(d.date, now).isOpen).toList();
    if (waiting.isEmpty) return const SizedBox.shrink();
    final d = waiting.first;
    return AppCard(
      key: const Key('hr-off-day-home-card'),
      onTap: () => context.push('/hr/off-days'),
      child: Row(children: [
        Icon(Icons.beach_access_rounded, color: context.statusColors.of(AppStatus.dueToday).fg),
        const SizedBox(width: Space.s12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.hrOffDayCardTitle(f.date(d.date)), style: Theme.of(context).textTheme.titleSmall),
            Text(l.hrOffDayWindowOpen, style: Theme.of(context).textTheme.bodySmall!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded),
      ]),
    );
  }
}
