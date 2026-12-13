import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_att_summary_data.dart';
import 'admin_att_summary_domain.dart';
import 'admin_data.dart';
import 'admin_more_domain.dart' show shiftMonth;
import 'admin_ops_screens.dart' show AdminGate, RowsCard, emptyLine;
import 'admin_widgets.dart';

/// A branch's attendance month (FR-M-137, `GET /attendance/summary`, attendance.view), opened from the attendance
/// board: one row per staff member with the server's figures (present, absent, late, leave, half days, the days the
/// late rule deducts, overtime), most absences first. Months back by the arrows, never a future one (the app clock's
/// Dhaka date). A tap opens the person's page on the same month's calendar. Online only like the rest of the Admin
/// tab (ADR-M55, an ADR-M08 exception); nothing is counted on the phone.
class AdminAttSummaryScreen extends ConsumerStatefulWidget {
  const AdminAttSummaryScreen({super.key, this.month, this.sort});
  final String? month;
  final String? sort;

  @override
  ConsumerState<AdminAttSummaryScreen> createState() => _AdminAttSummaryScreenState();
}

String attSummarySortLabel(AppLocalizations l, AttSummarySort s) => switch (s) {
      AttSummarySort.absent => l.adminAttSumSortAbsent,
      AttSummarySort.late => l.adminAttSumSortLate,
      AttSummarySort.name => l.adminAttSumSortName,
    };

class _AdminAttSummaryScreenState extends ConsumerState<AdminAttSummaryScreen> {
  String _current() => ref.read(clockProvider).businessDate().substring(0, 7);
  late String _month = attSummaryMonth(widget.month, _current());
  late AttSummarySort _sort = attSummarySortOf(widget.sort) ?? AttSummarySort.absent;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final current = _current();
    return AdminGate(
      title: l.adminAttSumTitle,
      anyOf: const [Perm.attendanceView],
      builder: (context) => Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.s8),
          child: Row(children: [
            IconButton(
              key: const Key('admin-attsum-prev'),
              tooltip: l.adminPrevMonth,
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () => setState(() => _month = shiftMonth(_month, -1)),
            ),
            Expanded(child: Text(f.month(_month), key: const Key('admin-attsum-month'), textAlign: TextAlign.center, style: t.titleSmall)),
            IconButton(
              key: const Key('admin-attsum-next'),
              tooltip: l.adminNextMonth,
              icon: const Icon(Icons.chevron_right_rounded),
              // Never a future month: it has no attendance yet.
              onPressed: _month.compareTo(current) >= 0 ? null : () => setState(() => _month = shiftMonth(_month, 1)),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(spacing: Space.s8, children: [
              for (final s in AttSummarySort.values)
                ChoiceChip(
                  key: Key('admin-attsum-sort-${s.name}'),
                  label: Text(attSummarySortLabel(l, s)),
                  selected: _sort == s,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _sort = s),
                ),
            ]),
          ),
        ),
        Expanded(
          child: PullToRefresh(
            onRefresh: () => adminRefresh(ref, adminAttSummaryProvider(_month)),
            child: AdminBody<List<AttSummaryRow>>(
              value: ref.watch(adminAttSummaryProvider(_month)),
              onRetry: () => ref.invalidate(adminAttSummaryProvider(_month)),
              builder: (rows) {
                final sum = attSummaryTotals(rows);
                return [
                  AppCard(
                    key: const Key('admin-attsum-totals'),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.adminAttSumTotals(f.num(sum.people), f.num(sum.absent), f.num(sum.late), f.num(sum.leave)), style: t.titleSmall),
                      if (_month == current) ...[
                        const SizedBox(height: Space.s4),
                        Text(l.adminAttSumSoFar(f.date(ref.read(clockProvider).businessDate())), style: t.bodyMedium),
                      ],
                      const SizedBox(height: Space.s4),
                      Text(l.adminAttSumNote, style: t.bodySmall!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ]),
                  ),
                  const SizedBox(height: Space.s12),
                  if (rows.isEmpty)
                    emptyLine(l.adminNothingHere, key: const Key('admin-attsum-empty'))
                  else
                    RowsCard(children: [for (final r in sortAttSummary(rows, _sort)) _SummaryTile(row: r, month: _month)]),
                ];
              },
            ),
          ),
        ),
      ]),
    );
  }
}

class _SummaryTile extends ConsumerWidget {
  const _SummaryTile({required this.row, required this.month});
  final AttSummaryRow row;
  final String month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final r = row;
    // The person's page needs user.view; without it the row is shown, not opened.
    final canOpen = ref.watch(accessProvider).can(Perm.userView);
    final more = [
      if (r.halfDays > 0) l.adminAttSumHalfDays(f.num(r.halfDays)),
      if (r.lateDeductionDays > 0) l.adminAttSumLateCut(f.dec(r.lateDeductionDays)),
      if (r.lateMin > 0) l.adminAttSumLateTime(f.minutes(r.lateMin)),
      if (r.overtimeMin > 0) l.adminAttSumOvertime(f.minutes(r.overtimeMin)),
      if (r.offDaysWorked > 0) l.adminAttSumOffWorked(f.num(r.offDaysWorked)),
    ];
    return ListTile(
      key: Key('admin-attsum-${r.userId}'),
      minVerticalPadding: Space.s12,
      title: Text(ref.watch(adminStaffLabelProvider)(r.userId, r.userName)),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.adminAttSumLine(f.num(r.present), f.num(r.late), f.num(r.leave)), key: Key('admin-attsum-line-${r.userId}')),
        if (more.isNotEmpty) Text(more.join(' · '), key: Key('admin-attsum-more-${r.userId}')),
        const SizedBox(height: Space.s4),
        _AbsentMark(userId: r.userId, absent: r.absent),
      ]),
      trailing: canOpen ? const Icon(Icons.chevron_right_rounded) : null,
      onTap: canOpen ? () => context.push(Uri(path: '/admin/staff/${r.userId}', queryParameters: {'month': month}).toString()) : null,
    );
  }
}

/// The month's absences as colour + icon + words (never colour alone).
class _AbsentMark extends ConsumerWidget {
  const _AbsentMark({required this.userId, required this.absent});
  final String userId;
  final int absent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final s = context.semanticColors;
    final (tone, icon, label) = absent > 0 ? (s.danger, Icons.event_busy_rounded, l.adminAttSumAbsent(f.num(absent))) : (s.success, Icons.check_circle_rounded, l.adminAttSumNoAbsent);
    return Container(
      key: Key('admin-attsum-absent-$userId'),
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
      decoration: BoxDecoration(color: tone.bg, borderRadius: const BorderRadius.all(Radius.circular(Radii.full))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: tone.fg),
        const SizedBox(width: Space.s4),
        Flexible(child: Text(label, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: tone.fg, height: 1.2))),
      ]),
    );
  }
}
