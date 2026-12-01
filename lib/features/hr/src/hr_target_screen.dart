import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/money_text.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'hr_data.dart';
import 'hr_domain.dart';
import 'hr_widgets.dart';

/// "আমার target" (FR-M-092 screen 5, contract 1.59.0 GET /hr/me/performance): the ERP's monthly sales and
/// collection target, what the ERP attributes to me, its own achievement percentages, what is left and what
/// that is per working day still to come, and the breakdown per branch.
///
/// These are the ERP's monthly targets — not the app's daily targets on Home and Performance (FR-COL-015),
/// which stay as they are.
class HrTargetScreen extends ConsumerStatefulWidget {
  const HrTargetScreen({super.key, this.month});
  final String? month;

  @override
  ConsumerState<HrTargetScreen> createState() => _HrTargetScreenState();
}

class _HrTargetScreenState extends ConsumerState<HrTargetScreen> {
  late String _month = widget.month ?? ref.read(clockProvider).businessDate().substring(0, 7);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final lang = Localizations.localeOf(context).languageCode;
    final ask = (what: HrWhat.performance, month: _month);
    final view = ref.watch(hrPerformanceViewProvider(_month));
    final data = view.data;
    // The working days left come from the ERP schedule when the phone has it (weekly offs and holidays).
    final schedule = ref.watch(hrScheduleViewProvider(_month)).data;
    final today = ref.watch(clockProvider).businessDate();
    final daysLeft = workingDaysLeft(
      _month,
      today,
      weeklyOffs: schedule?.weeklyOffs ?? const [],
      holidays: {for (final h in schedule?.holidays ?? const <HrHoliday>[]) h.date},
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.hrTargetTitle)),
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
              if (view.error == HrError.offline)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.cardGap),
                  child: InfoBanner(icon: Icons.cloud_off_rounded, tone: BannerTone.warning, text: l.hrOfflineShowingSaved),
                ),
              if (!data.linked)
                InfoBanner(icon: Icons.link_off_rounded, tone: BannerTone.warning, text: l.hrNotLinked)
              else if (!data.hasTarget)
                EmptyState(key: const Key('hr-no-target'), icon: Icons.track_changes_rounded, title: l.hrTargetNone, body: l.hrTargetNoneBody)
              else ...[
                if (data.collectionTargetPoisha != null)
                  _TargetCard(
                    key: const Key('hr-target-collection'),
                    title: l.hrTargetCollection,
                    targetPoisha: data.collectionTargetPoisha!,
                    donePoisha: data.collectionsPoisha,
                    leftPoisha: data.collectionLeftPoisha,
                    pct: data.collectionAchievementPct,
                    daysLeft: daysLeft,
                  ),
                if (data.salesTargetPoisha != null) ...[
                  if (data.collectionTargetPoisha != null) const SizedBox(height: Space.cardGap),
                  _TargetCard(
                    key: const Key('hr-target-sales'),
                    title: l.hrTargetSales,
                    targetPoisha: data.salesTargetPoisha!,
                    donePoisha: data.salesPoisha,
                    leftPoisha: data.salesLeftPoisha,
                    pct: data.salesAchievementPct,
                    daysLeft: daysLeft,
                  ),
                ],
                if (data.notes?.isNotEmpty ?? false) ...[
                  const SizedBox(height: Space.cardGap),
                  InfoBanner(icon: Icons.sticky_note_2_rounded, tone: BannerTone.info, text: data.notes!),
                ],
                if (data.branches.isNotEmpty) ...[
                  const SizedBox(height: Space.s16),
                  SectionHeader(l.hrTargetBranches, count: f.num(data.branches.length)),
                  const SizedBox(height: Space.s8),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Column(children: [
                      for (var i = 0; i < data.branches.length; i++) ...[
                        if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
                        _BranchTile(branch: data.branches[i], lang: lang),
                      ],
                    ]),
                  ),
                ],
                const SizedBox(height: Space.cardGap),
                Padding(
                  padding: const EdgeInsets.only(top: Space.s4),
                  child: HrSourceLine(
                    source: HrSource.erp,
                    erpFetchedAt: data.erpFetchedAt,
                    stale: data.stale,
                    savedAt: view.savedAt,
                    offline: view.error != null,
                  ),
                ),
                const SizedBox(height: Space.s8),
                Text(l.hrTargetErpNote, style: t.bodySmall!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// One target: what was done, the ERP's percentage, what is left and what that means per working day left.
class _TargetCard extends ConsumerWidget {
  const _TargetCard({
    super.key,
    required this.title,
    required this.targetPoisha,
    required this.donePoisha,
    required this.leftPoisha,
    required this.daysLeft,
    this.pct,
  });

  final String title;
  final int targetPoisha;
  final int donePoisha;
  final int leftPoisha;
  final int daysLeft;

  /// The ERP's own percentage (0..100); the bar falls back to done / target when it is not sent.
  final double? pct;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final ratio = pct != null ? pct! / 100 : (targetPoisha <= 0 ? 0.0 : donePoisha / targetPoisha);
    final met = ratio >= 1;
    final perDay = perWorkingDayPoisha(leftPoisha, daysLeft);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 2),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          MoneyText(donePoisha, style: t.headlineMedium!.copyWith(fontWeight: FontWeight.w700)),
          const Spacer(),
          Text(
            // The ERP's percentage as it sent it (one decimal where it has one).
            '${f.dec(pct ?? ratio * 100)}%',
            style: AppTheme.tabular(t.titleLarge!).copyWith(color: met ? context.semanticColors.success.fg : cs.primary),
          ),
        ]),
        const SizedBox(height: Space.s8),
        ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(Radii.full)),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 10,
            color: met ? context.semanticColors.success.fg : cs.primary,
          ),
        ),
        const SizedBox(height: Space.s8),
        HrKV(label: l.hrTargetOf, value: f.money(targetPoisha)),
        if (met)
          Text(l.hrTargetMet, style: t.bodyMedium!.copyWith(color: context.semanticColors.success.fg))
        else ...[
          HrKV(label: l.hrTargetLeft, value: f.money(leftPoisha), color: context.statusColors.of(AppStatus.dueToday).fg),
          if (perDay != null)
            Text(
              l.hrTargetPerDay(f.money(perDay), f.num(daysLeft)),
              style: t.bodyMedium!.copyWith(color: cs.onSurface),
            )
          else if (daysLeft == 0)
            Text(l.hrTargetMonthOver, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
        ],
      ]),
    );
  }
}

class _BranchTile extends ConsumerWidget {
  const _BranchTile({required this.branch, required this.lang});
  final PerfBranch branch;
  final String lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Sizes.minTarget),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(branch.label(lang), style: t.bodyLarge),
          const SizedBox(height: 2),
          Text(
            l.hrTargetBranchLine(f.money(branch.collectionsPoisha), f.money(branch.salesPoisha), f.num(branch.salesCount)),
            style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
          ),
        ]),
      ),
    );
  }
}
