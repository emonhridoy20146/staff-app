import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart' show clockProvider;
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_ops_data.dart';
import 'admin_stats_domain.dart';

/// FR-M-160 (UX audit item 16): "দল আজ" on Home for a holder of report.view (a branch manager): each staff member's
/// visits today and their field money, ERP-posted and pending apart (never one sum, CLAUDE.md §2.4), from
/// `GET /reports/staff-activity?period=day`. Online, like the rest of the office views (ADR-M55): offline it shows the
/// last answer or nothing; a 403 or any failure shows nothing (Home stays as it was, and the branch overdue list
/// stays where it is). A tap opens the person's figures; "সবাই" opens the team page.
class TeamTodayCard extends ConsumerWidget {
  const TeamTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(clockProvider).businessDate();
    final report = ref.watch(adminStaffActivityProvider((period: StatsPeriod.day, date: today))).value?.data;
    if (report == null || report.items.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final pending = context.statusColors.of(AppStatus.pending).fg;
    final rows = [...report.items]..sort((a, b) => a.visits.compareTo(b.visits));
    return Card(
      key: const Key('team-today-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.s16, Space.s12, Space.s8, Space.s8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Semantics(header: true, child: Text(l.teamTodayTitle, style: t.titleMedium))),
            TextButton(
              key: const Key('team-today-all'),
              style: TextButton.styleFrom(minimumSize: const Size(Sizes.minTarget, Sizes.minTarget)),
              onPressed: () => context.push('/admin/staff'),
              child: Text(l.teamTodayAll),
            ),
          ]),
          for (final s in rows)
            InkWell(
              key: Key('team-today-${s.userId}'),
              borderRadius: Radii.brMd,
              onTap: () => context.push(Uri(path: '/admin/staff/${s.userId}/stats', queryParameters: {'name': s.name}).toString()),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Sizes.minTarget),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.s4),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.name, style: t.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(l.teamTodayVisits(f.num(s.visits)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                      ]),
                    ),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(l.teamTodayPosted(f.money(s.postedPoisha)), style: AppTheme.tabular(t.bodySmall!)),
                      if (s.pendingInErpPoisha > 0) Text(l.teamTodayPending(f.money(s.pendingInErpPoisha)), style: AppTheme.tabular(t.bodySmall!).copyWith(color: pending)),
                    ]),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
