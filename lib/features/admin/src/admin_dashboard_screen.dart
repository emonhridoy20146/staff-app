import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_widgets.dart';

/// Dashboard (FR-M-098, `GET /dashboard/overview`, report.view): today's figures of the picked branch, each
/// with its count, "as of" the fetch time. Field money not yet in the ERP is labelled "pending in ERP"; nothing
/// here is an official balance.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final allowed = ref.watch(accessProvider).can(Perm.reportView);
    return Scaffold(
      appBar: AppBar(title: Text(l.adminDashboardTitle)),
      body: !allowed
          ? AdminErrorView(failure: const AdminFailure(AdminError.forbidden), onRetry: () {})
          : PullToRefresh(
              onRefresh: () => adminRefresh(ref, adminDashboardProvider),
              child: AdminBody<DashboardKpis>(
                value: ref.watch(adminDashboardProvider),
                onRetry: () => ref.invalidate(adminDashboardProvider),
                builder: (k) => [_Figures(k: k)],
              ),
            ),
    );
  }
}

class _Figures extends ConsumerWidget {
  const _Figures({required this.k});
  final DashboardKpis k;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    final danger = context.statusColors.of(AppStatus.overdue).fg;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // Money: collected today, split into what the ERP has and what is still pending there.
      AppCard(
        key: const Key('admin-money-card'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.adminCollectedToday, style: t.titleSmall),
          const SizedBox(height: Space.s4),
          Text(f.money(k.collectedToday.poisha), style: t.headlineSmall!.copyWith(fontWeight: FontWeight.w700)),
          Text(l.adminReceipts(f.num(k.collectedToday.count)), style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          if (k.targetPoisha != null && k.targetPoisha! > 0) Text(l.adminTargetOf(f.money(k.targetPoisha!)), style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          const Divider(height: Space.s24),
          KeyValueRow(label: l.adminErpPosted, value: Text(f.money(k.erpPosted.poisha))),
          Row(children: [
            const PendingInErpChip(),
            const Spacer(),
            Text(f.money(k.pendingInField.poisha), style: t.titleSmall),
          ]),
          const SizedBox(height: Space.s4),
          Text(l.adminPendingInErpNote, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: Space.s8),
          KeyValueRow(label: l.adminThisMonth, value: Text(f.money(k.thisMonth.poisha))),
        ]),
      ),
      SectionHeader(l.adminBoardTitle),
      KpiGrid(cells: [
        KpiCell(route: '/admin/live', label: l.adminOnDutyNow, value: f.num(k.onDutyNow), icon: Icons.badge_rounded, color: sem.success.fg),
        KpiCell(route: '/admin/attendance', label: l.adminPresent, value: f.num(k.present), icon: Icons.how_to_reg_rounded),
        KpiCell(route: '/admin/attendance', label: l.adminLate, value: f.num(k.late), sub: k.halfDay > 0 ? l.adminHalfDayCount(f.num(k.halfDay)) : null, icon: Icons.schedule_rounded, color: k.late > 0 ? sem.warning.fg : null),
        KpiCell(route: '/admin/attendance', label: l.adminAbsent, value: f.num(k.absent), icon: Icons.person_off_rounded, color: k.absent > 0 ? danger : null),
        KpiCell(route: '/admin/attendance', label: l.adminOnLeave, value: f.num(k.onLeave), icon: Icons.beach_access_rounded),
      ]),
      SectionHeader(l.adminWorkToday),
      KpiGrid(cells: [
        KpiCell(
          route: '/admin/visits',
          label: l.adminVisitsToday,
          value: f.num(k.visitsToday),
          sub: k.visitTarget != null && k.visitTarget! > 0 ? l.adminTargetOf(f.dec(k.visitTarget!)) : null,
          icon: Icons.storefront_rounded,
        ),
        KpiCell(
          route: '/admin/promises',
          label: l.adminPromisesDue,
          value: f.num(k.promisesDueToday.count),
          sub: k.promisesDueToday.poisha > 0 ? f.money(k.promisesDueToday.poisha) : null,
          icon: Icons.handshake_rounded,
        ),
        KpiCell(label: l.adminOverdue, value: f.num(k.overdue.count), sub: f.money(k.overdue.poisha), icon: Icons.warning_amber_rounded, color: k.overdue.count > 0 ? danger : null),
        KpiCell(route: '/admin/approvals', label: l.adminPinApprovals, value: f.num(k.pinApprovals), icon: Icons.wrong_location_rounded),
      ]),
      SectionHeader(l.adminCashTitle),
      KpiGrid(cells: [
        KpiCell(route: '/admin/cash', label: l.adminCashInHand, value: f.money(k.cashInHand.poisha), sub: k.cashInHand.count > 0 ? l.adminStaffCount(f.num(k.cashInHand.count)) : null, icon: Icons.account_balance_wallet_rounded),
        KpiCell(route: '/admin/cash', label: l.adminPendingDeposits, value: f.num(k.pendingDeposits), icon: Icons.fact_check_rounded),
        KpiCell(route: '/admin/cash', label: l.adminOverLimit, value: f.num(k.overLimitStaff), icon: Icons.report_rounded, color: k.overLimitStaff > 0 ? danger : null),
      ]),
      const SizedBox(height: Space.cardGap),
      _ErpLine(k: k),
    ]);
  }
}

class _ErpLine extends ConsumerWidget {
  const _ErpLine({required this.k});
  final DashboardKpis k;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final last = k.erpLastSuccessAt;
    final text = [
      last == null ? l.adminErpNever : l.adminErpLine(f.dateTime(last)),
      if (k.erpOutboxFailed > 0) l.adminErpFailed(f.num(k.erpOutboxFailed)),
    ].join(' · ');
    return InfoBanner(
      key: const Key('admin-erp-line'),
      icon: Icons.sync_rounded,
      tone: k.erpOutboxFailed > 0 || last == null ? BannerTone.warning : BannerTone.info,
      text: text,
    );
  }
}
