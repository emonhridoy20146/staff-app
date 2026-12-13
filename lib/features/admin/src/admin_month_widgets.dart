import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_att_summary_domain.dart' show attSummaryMonth;
import 'admin_data.dart';
import 'admin_day_screen.dart' show overrideRawLabel;
import 'admin_domain.dart';
import 'admin_month_domain.dart';
import 'admin_more_domain.dart' show shiftMonth;
import 'admin_ops_screens.dart' show RowsCard;
import 'admin_widgets.dart';

/// A staff member's attendance month on the admin's staff page (FR-M-098 amendment): month arrows (never past the
/// current month), a Saturday-first calendar coloured by what each day counts as, a mark on days an admin changed,
/// the month's counts, a legend, and the month's override changes. A day opens the day screen (where it can be
/// changed by a holder of `attendance.override`). [month] opens another month than the current one (FR-M-137: a row
/// of the branch's month summary opens the person on that month).
class AdminStaffMonth extends ConsumerStatefulWidget {
  const AdminStaffMonth({super.key, required this.userId, required this.name, this.month});
  final String userId;
  final String name;
  final String? month;

  @override
  ConsumerState<AdminStaffMonth> createState() => _AdminStaffMonthState();
}

class _AdminStaffMonthState extends ConsumerState<AdminStaffMonth> {
  late String _month = attSummaryMonth(widget.month, ref.read(clockProvider).businessDate().substring(0, 7));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final today = ref.read(clockProvider).businessDate();
    final current = today.substring(0, 7);
    final ask = (userId: widget.userId, month: _month);
    final value = ref.watch(adminStaffMonthProvider(ask));
    final r = value.value;
    final days = r?.data;
    return Column(key: const Key('admin-month'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(l.adminMonthTitle),
      AppCard(
        padding: const EdgeInsets.fromLTRB(Space.s8, Space.s8, Space.s8, Space.s12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            IconButton(
              key: const Key('admin-month-prev'),
              tooltip: l.adminPrevMonth,
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () => setState(() => _month = shiftMonth(_month, -1)),
            ),
            Expanded(child: Text(f.month(_month), key: const Key('admin-month-label'), style: t.titleMedium, textAlign: TextAlign.center)),
            IconButton(
              key: const Key('admin-month-next'),
              tooltip: l.adminNextMonth,
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: _month.compareTo(current) >= 0 ? null : () => setState(() => _month = shiftMonth(_month, 1)),
            ),
          ]),
          if (r != null && (r.failure != null || r.refreshing || r.at != null))
            Padding(padding: const EdgeInsets.symmetric(horizontal: Space.s8), child: AdminStateLine(result: r)),
          if (r?.refreshing ?? value.isLoading) const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: Space.s8),
          if (days == null && r?.failure != null)
            AdminErrorView(failure: r!.failure!, onRetry: () => ref.invalidate(adminStaffMonthProvider(ask)))
          else ...[
            MonthCalendar(
              month: _month,
              days: days ?? const {},
              today: today,
              onDay: (date) => context.push(Uri(path: '/admin/attendance/${widget.userId}/$date', queryParameters: {'name': widget.name}).toString()),
            ),
            const SizedBox(height: Space.s8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s8),
              child: Text(l.adminCalTapHint, style: t.bodySmall!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ),
            if (days != null) ...[
              const SizedBox(height: Space.s12),
              Padding(padding: const EdgeInsets.symmetric(horizontal: Space.s8), child: _Tally(tally: tallyMonth(_month, days, today))),
            ],
          ],
        ]),
      ),
      if (days != null) ...[
        SectionHeader(l.adminMonthLog),
        _MonthLog(days: days, userId: widget.userId, name: widget.name, month: _month),
      ],
    ]);
  }
}

/// The tone of a calendar kind: semantic colours with a word in the legend and in the TalkBack label.
({Color bg, Color fg, Color border}) calTone(BuildContext context, CalKind k) {
  final sem = context.semanticColors;
  final cs = Theme.of(context).colorScheme;
  return switch (k) {
    CalKind.present => (bg: sem.success.bg, fg: sem.success.fg, border: sem.success.fg),
    CalKind.late => (bg: sem.warning.bg, fg: sem.warning.fg, border: sem.warning.fg),
    CalKind.halfDay => (bg: sem.warning.bg, fg: sem.warning.fg, border: sem.warning.fg),
    CalKind.absent => (bg: sem.danger.bg, fg: sem.danger.fg, border: sem.danger.fg),
    CalKind.leave => (bg: sem.info.bg, fg: sem.info.fg, border: sem.info.fg),
    CalKind.off => (bg: cs.surfaceContainerHighest, fg: cs.onSurfaceVariant, border: cs.outlineVariant),
    CalKind.open => (bg: cs.surface, fg: cs.primary, border: cs.primary),
    CalKind.noRecord => (bg: cs.surface, fg: cs.onSurfaceVariant, border: cs.outlineVariant),
    CalKind.future => (bg: Colors.transparent, fg: cs.outline, border: Colors.transparent),
  };
}

String calLabel(AppLocalizations l, CalKind k) => switch (k) {
      CalKind.present => l.adminCalPresent,
      CalKind.late => l.adminCalLate,
      CalKind.halfDay => l.adminCalHalfDay,
      CalKind.absent => l.adminCalAbsent,
      CalKind.leave => l.adminCalLeave,
      CalKind.off => l.adminCalOff,
      CalKind.open => l.adminCalOpen,
      CalKind.noRecord => l.adminCalNoRecord,
      CalKind.future => '',
    };

/// The month grid: weekday heads, then one 48 dp cell per day.
class MonthCalendar extends ConsumerWidget {
  const MonthCalendar({super.key, required this.month, required this.days, required this.today, required this.onDay});
  final String month;
  final Map<String, AdminDay> days;
  final String today;
  final void Function(String date) onDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final heads = [l.adminWdSat, l.adminWdSun, l.adminWdMon, l.adminWdTue, l.adminWdWed, l.adminWdThu, l.adminWdFri];
    final cells = monthCells(month);
    return Column(children: [
      ExcludeSemantics(
        child: Row(children: [
          for (final h in heads)
            Expanded(child: Text(h, textAlign: TextAlign.center, style: t.labelSmall!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant))),
        ]),
      ),
      const SizedBox(height: Space.s4),
      for (var w = 0; w < cells.length; w += 7)
        Row(children: [
          for (final date in cells.sublist(w, w + 7))
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(Space.s2),
                child: date == null
                    ? const SizedBox(height: 48)
                    : _DayCell(date: date, day: days[date], kind: calKindOf(days[date], date, today), today: date == today, f: f, onTap: () => onDay(date)),
              ),
            ),
        ]),
    ]);
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.date, required this.day, required this.kind, required this.today, required this.f, required this.onTap});
  final String date;
  final AdminDay? day;
  final CalKind kind;
  final bool today;
  final Fmt f;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tone = calTone(context, kind);
    final overridden = day?.override != null;
    final future = kind == CalKind.future;
    final label = [
      if (!future) l.adminCalDay(f.date(date), calLabel(l, kind)) else f.date(date),
      if (overridden) day!.override!.fromErp ? l.adminErpSource(day!.override!.byName) : l.adminCalOverridden,
    ].join('. ');
    return Semantics(
      button: !future,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: tone.bg,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.brMd,
          side: BorderSide(color: today ? Theme.of(context).colorScheme.primary : tone.border, width: today ? 2 : (kind == CalKind.noRecord ? 1 : 1.2)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('admin-cal-$date'),
          onTap: future ? null : onTap,
          child: SizedBox(
            height: 48,
            child: Stack(children: [
              Center(
                child: Text(
                  f.num(int.parse(date.substring(8))),
                  style: Theme.of(context).textTheme.titleSmall!.copyWith(color: tone.fg, fontWeight: kind == CalKind.noRecord || future ? FontWeight.w400 : FontWeight.w700),
                ),
              ),
              if (kind == CalKind.halfDay)
                Positioned(left: 3, bottom: 3, child: Icon(Icons.timelapse_rounded, size: 12, color: tone.fg)),
              if (overridden)
                Positioned(
                  key: Key('admin-cal-mark-$date'),
                  right: 2,
                  top: 2,
                  child: Icon(day!.override!.fromErp ? Icons.cloud_sync_rounded : Icons.admin_panel_settings_rounded, size: 13, color: Theme.of(context).colorScheme.primary),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The month's counts as words with their colour dot (the legend and the summary in one).
class _Tally extends ConsumerWidget {
  const _Tally({required this.tally});
  final MonthTally tally;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    Widget item(CalKind k, int? n, {Widget? lead}) {
      final tone = calTone(context, k);
      return Row(mainAxisSize: MainAxisSize.min, children: [
        lead ?? Container(width: 12, height: 12, decoration: BoxDecoration(color: tone.bg, border: Border.all(color: tone.border, width: 1.5), borderRadius: Radii.brXs)),
        const SizedBox(width: Space.s4),
        Text(n == null ? calLabel(l, k) : '${calLabel(l, k)} ${f.num(n)}', style: t.bodySmall),
      ]);
    }

    return Wrap(key: const Key('admin-month-tally'), spacing: Space.s12, runSpacing: Space.s8, children: [
      item(CalKind.present, tally.present),
      item(CalKind.late, tally.late),
      item(CalKind.halfDay, tally.halfDay),
      item(CalKind.absent, tally.absent),
      item(CalKind.leave, tally.leave),
      item(CalKind.off, tally.off),
      item(CalKind.noRecord, null),
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.admin_panel_settings_rounded, size: 14, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: Space.s4),
        Text('${l.adminCalOverridden} ${f.num(tally.overridden)}', style: t.bodySmall),
      ]),
    ]);
  }
}

class _MonthLog extends ConsumerWidget {
  const _MonthLog({required this.days, required this.userId, required this.name, required this.month});
  final Map<String, AdminDay> days;
  final String month;
  final String userId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    // 1.63.0: the server's log of the month (with ERP users' corrections); the days' own history on an older server.
    final served = ref.watch(adminOverrideLogProvider((userId: userId, month: month))).value;
    final log = served?.data ?? monthOverrideLog(days);
    if (log.isEmpty) {
      return AppCard(key: const Key('admin-month-log-empty'), child: Text(l.adminMonthLogEmpty));
    }
    return RowsCard(key: const Key('admin-month-log'), children: [
      for (final e in log)
        ListTile(
          key: Key('admin-month-log-${e.date}-${e.change.at?.millisecondsSinceEpoch ?? 0}'),
          leading: Icon(e.change.fromErp ? Icons.cloud_sync_rounded : Icons.admin_panel_settings_rounded),
          title: Text(l.adminMonthLogLine(f.date(e.date), overrideRawLabel(l, e.change.from), overrideRawLabel(l, e.change.to))),
          subtitle: Text([
            if (e.change.reason.trim().isNotEmpty) e.change.reason.trim(),
            [
              if (e.change.byName.isNotEmpty) e.change.fromErp ? l.adminErpSource(e.change.byName) : e.change.byName,
              if (e.change.at != null) f.dateTime(e.change.at!),
            ].join(' · '),
          ].join('\n')),
          isThreeLine: e.change.reason.trim().isNotEmpty,
          onTap: () => context.push(Uri(path: '/admin/attendance/$userId/${e.date}', queryParameters: {'name': name}).toString()),
        ),
    ]);
  }
}
