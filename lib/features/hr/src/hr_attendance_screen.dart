import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/status_badge.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'hr_data.dart';
import 'hr_domain.dart';
import 'hr_widgets.dart';

/// "আমার হাজিরা (ERP)" (FR-M-092 screen 1, contract 1.59.0 GET /hr/me/attendance): the month's days as the ERP
/// graded them (late kind, half day, off-day duty, overtime, a correction the office made) and the month
/// summary with the days that will be paid and the days that will be cut. While the ERP link is off or the ERP
/// is quiet the answer is the app's own count (`source: local`) and says so.
class HrAttendanceScreen extends ConsumerStatefulWidget {
  const HrAttendanceScreen({super.key, this.month});
  final String? month;

  @override
  ConsumerState<HrAttendanceScreen> createState() => _HrAttendanceScreenState();
}

class _HrAttendanceScreenState extends ConsumerState<HrAttendanceScreen> {
  late String _month = widget.month ?? ref.read(clockProvider).businessDate().substring(0, 7);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ask = (what: HrWhat.month, month: _month);
    // Watching the fetch starts it; what it stores reaches the screen through the phone's database.
    final view = ref.watch(hrMonthViewProvider(_month));
    final data = view.data;

    return Scaffold(
      appBar: AppBar(title: Text(l.hrAttendanceTitle)),
      body: PullToRefresh(
        onRefresh: () => ref.refresh(hrRefreshProvider(ask).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s32),
          children: [
            HrMonthSwitcher(month: _month, onChange: (m) => setState(() => _month = m)),
            const SizedBox(height: Space.s8),
            if (view.loading)
              const Padding(padding: EdgeInsets.all(Space.s48), child: Center(child: CircularProgressIndicator()))
            else if (data == null)
              HrEmpty(error: view.error ?? HrError.failed, onRetry: () => ref.invalidate(hrRefreshProvider(ask)))
            else ...[
              if (view.fromCache && view.error == HrError.offline)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.cardGap),
                  child: InfoBanner(icon: Icons.cloud_off_rounded, tone: BannerTone.warning, text: l.hrOfflineShowingSaved),
                )
              else if (view.error != null && view.error != HrError.offline)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.cardGap),
                  child: InfoBanner(icon: hrErrorIcon(view.error!), tone: BannerTone.warning, text: hrErrorText(l, view.error!)),
                ),
              _SummaryCard(month: data, savedAt: view.savedAt, offline: view.error != null),
              const SizedBox(height: Space.cardGap),
              if (data.days.isEmpty)
                EmptyState(icon: Icons.event_busy_rounded, title: l.hrNoDays, body: '')
              else
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(children: [
                    for (var i = 0; i < data.daysNewestFirst.length; i++) ...[
                      if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
                      HrDayTile(day: data.daysNewestFirst[i]),
                    ],
                  ]),
                ),
              const SizedBox(height: Space.cardGap),
              HrRulesCard(offDayDutyPayPoisha: data.summary?.offDayDutyPayPoisha),
            ],
          ],
        ),
      ),
    );
  }
}

/// The month as the office counts it: the days that will be paid, the days that will be cut, and what made them.
class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({required this.month, this.savedAt, this.offline = false});
  final HrMonth month;
  final DateTime? savedAt;
  final bool offline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final s = month.summary;
    return AppCard(
      key: const Key('hr-month-summary'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(l.hrMonthSummaryTitle, style: t.titleSmall)),
          if (s?.locked ?? false) const HrLockedChip(),
        ]),
        const SizedBox(height: Space.s8),
        if (s == null)
          Text(l.hrNoSummary, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant))
        else ...[
          if (s.payableDays != null)
            HrKV(label: l.hrPayableDays, value: l.hrDays(f.dec(s.payableDays!)), strong: true, color: context.semanticColors.success.fg),
          HrKV(
            label: l.hrDeductionDays,
            value: l.hrDays(f.dec(s.deductionDays)),
            strong: true,
            color: s.deductionDays > 0 ? context.statusColors.of(AppStatus.overdue).fg : null,
          ),
          const Divider(height: Space.s24),
          HrKV(label: l.hrPresentDays, value: l.hrDays(f.dec(s.presentDays))),
          if (s.absentDays > 0) HrKV(label: l.hrAbsentDays, value: l.hrDays(f.dec(s.absentDays))),
          if (s.halfDays > 0) HrKV(label: l.hrHalfDays, value: l.hrDays(f.dec(s.halfDays))),
          if (s.smallLates > 0 || s.bigLates > 0)
            HrKV(label: l.hrLates, value: l.hrLateCounts(f.dec(s.smallLates), f.dec(s.bigLates))),
          if (s.offDayDuties > 0)
            HrKV(
              label: l.hrOffDayDuties,
              value: s.offDayDutyPayPoisha != null && s.offDayDutyPayPoisha! > 0
                  ? l.hrOffDayDutyWithPay(f.dec(s.offDayDuties), f.money(s.offDayDutyPayPoisha!))
                  : l.hrDays(f.dec(s.offDayDuties)),
            ),
          if (s.overtimeNormalMin + s.overtimeOffDayMin > 0)
            HrKV(label: l.hrOvertime, value: f.minutesLong(s.overtimeNormalMin + s.overtimeOffDayMin)),
          if (s.weeklyOffs > 0 || s.holidays > 0)
            HrKV(label: l.hrOffDaysLabel, value: l.hrOffsAndHolidays(f.dec(s.weeklyOffs), f.dec(s.holidays))),
          if (s.pendingDays > 0) HrKV(label: l.hrPendingDays, value: l.hrDays(f.dec(s.pendingDays))),
        ],
        const SizedBox(height: Space.s8),
        HrSourceLine(
          source: month.source,
          reason: month.reason,
          erpFetchedAt: month.erpFetchedAt,
          stale: month.stale,
          savedAt: savedAt,
          offline: offline,
        ),
      ]),
    );
  }
}

/// One day: its date, what the ERP made of it, the times, and its marks.
class HrDayTile extends ConsumerWidget {
  const HrDayTile({super.key, required this.day});
  final HrDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final times = [
      if (day.firstIn != null) l.meInToday(f.time(day.firstIn!)),
      if (day.lastOut != null) l.attHubOut(f.time(day.lastOut!)),
    ].join(' · ');
    final late = day.lateMin > 0;
    final status = hrDayStatusText(l, day);
    final semantics = [
      f.date(day.businessDate),
      status,
      if (late) l.hrDayLate(f.minutesLong(day.lateMin)),
      if (day.halfDay) l.hrHalfDay,
      if (day.offDayDuty) l.hrOffDayDutyBadge,
      if (day.overtimeMin > 0) l.hrOvertimeOf(f.minutesLong(day.overtimeMin)),
      if (day.corrected) l.hrCorrected,
    ].join('. ');

    return Semantics(
      label: semantics,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.minTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 76,
                child: Text(f.date(day.businessDate), key: Key('hr-day-${day.businessDate}'), style: t.bodyLarge),
              ),
              const SizedBox(width: Space.s8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(status, style: t.bodyMedium),
                  if (times.isNotEmpty) Text(times, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                  if (late)
                    Text(
                      l.hrDayLate(f.minutesLong(day.lateMin)),
                      style: t.bodySmall!.copyWith(
                        color: context.statusColors.of(day.lateKind == HrLateKind.big ? AppStatus.overdue : AppStatus.dueToday).fg,
                      ),
                    ),
                  if (day.overtimeMin > 0)
                    Text(l.hrOvertimeOf(f.minutesLong(day.overtimeMin)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                  if (day.corrected)
                    Text(
                      day.correctionReason?.isNotEmpty ?? false
                          ? l.hrCorrectedBy(day.correctionReason!)
                          : l.hrCorrected,
                      style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                    ),
                ]),
              ),
              const SizedBox(width: Space.s8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (day.halfDay)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.s4),
                    child: StatusPill(key: const Key('hr-half-day'), icon: Icons.hourglass_bottom_rounded, label: l.hrHalfDay, status: AppStatus.dueToday),
                  ),
                if (day.offDayDuty)
                  StatusPill(key: const Key('hr-off-day-duty'), icon: Icons.volunteer_activism_rounded, label: l.hrOffDayDutyBadge, status: AppStatus.paid),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The ERP's day status in the user's words.
String hrDayStatusText(AppLocalizations l, HrDay day) {
  if (day.status == 'holiday' && (day.holidayName?.isNotEmpty ?? false)) return day.holidayName!;
  return switch (day.status) {
    'present' => l.hrStatusPresent,
    'half_day' => l.hrStatusHalfDay,
    'absent' => l.hrStatusAbsent,
    'holiday' => l.hrStatusHoliday,
    'weekly_off' => l.hrStatusWeeklyOff,
    'off_day_duty' => l.hrStatusOffDayDuty,
    'pending' => l.hrStatusPending,
    'not_employed' => l.hrStatusNotEmployed,
    // FR-M-130: a day from the app's own attendance (`source: local`) may be late or on leave.
    'late' => l.attOverrideLate,
    'leave' => l.attOverrideLeave,
    _ => day.status,
  };
}
