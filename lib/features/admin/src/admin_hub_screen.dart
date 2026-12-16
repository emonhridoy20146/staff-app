import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/tag_colors.dart' show ActionTone;
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_data.dart';
import 'admin_widgets.dart';

/// One entry of the admin hub. Shown when the user holds any of [anyOf] and [flag] is on (from the server snapshot).
class AdminEntry {
  const AdminEntry({required this.id, required this.section, required this.icon, required this.tone, required this.title, required this.hint, required this.route, required this.anyOf, this.flag});
  final String id;
  final AdminSection section;
  final IconData icon;
  final ActionTone tone;
  final String Function(AppLocalizations l) title;
  final String Function(AppLocalizations l) hint;
  final String route;
  final List<String> anyOf;

  /// The module flag the entry needs on (from the server snapshot); null = none.
  final String? flag;
}

/// The sections of the hub, in display order (owner request 2026-12-03): what needs watching today, decisions
/// waiting, people, money, then the office's own pages with the technical ones last. Feature flags are not in the
/// app; admin-web keeps them.
enum AdminSection { today, approvals, staff, money, office, technical }

String adminSectionTitle(AppLocalizations l, AdminSection s) => switch (s) {
      AdminSection.today => l.adminSectionToday,
      AdminSection.approvals => l.adminApprovalsTitle,
      AdminSection.staff => l.adminStaffTitle,
      AdminSection.money => l.adminSectionMoney,
      AdminSection.office => l.adminSectionOffice,
      AdminSection.technical => l.adminSectionTechnical,
    };

/// Every admin screen of the app, in order. A new admin screen adds one line here.
final adminEntries = <AdminEntry>[
  AdminEntry(
    id: 'dashboard',
    section: AdminSection.today,
    icon: Icons.insights_rounded,
    tone: ActionTone.brand,
    title: (l) => l.adminDashboardTitle,
    hint: (l) => l.adminDashboardHint,
    route: '/admin/dashboard',
    anyOf: const [Perm.reportView],
  ),
  AdminEntry(
    id: 'live',
    section: AdminSection.today,
    icon: Icons.share_location_rounded,
    tone: ActionTone.teal,
    title: (l) => l.adminLiveTitle,
    hint: (l) => l.adminLiveHint,
    route: '/admin/live',
    anyOf: const [Perm.locationView, Perm.attendanceView],
  ),
  AdminEntry(
    id: 'visits',
    section: AdminSection.today,
    icon: Icons.where_to_vote_rounded,
    tone: ActionTone.teal,
    title: (l) => l.adminVisitsTitle,
    hint: (l) => l.adminVisitsHint,
    route: '/admin/visits',
    anyOf: const [Perm.visitView],
  ),
  AdminEntry(
    id: 'attendance',
    section: AdminSection.today,
    icon: Icons.how_to_reg_rounded,
    tone: ActionTone.green,
    title: (l) => l.adminBoardTitle,
    hint: (l) => l.adminBoardHint,
    route: '/admin/attendance',
    anyOf: const [Perm.attendanceView],
  ),
  AdminEntry(
    id: 'inbox',
    section: AdminSection.today,
    icon: Icons.notification_important_rounded,
    tone: ActionTone.amber,
    title: (l) => l.adminInboxTitle,
    hint: (l) => l.adminInboxHint,
    route: '/admin/inbox',
    anyOf: const [Perm.inboxView],
  ),
  AdminEntry(
    id: 'lookup',
    section: AdminSection.today,
    icon: Icons.manage_search_rounded,
    tone: ActionTone.brand,
    title: (l) => l.adminLookupTitle,
    hint: (l) => l.adminLookupHint,
    route: '/admin/lookup',
    anyOf: const [Perm.customerView, Perm.userView],
  ),
  AdminEntry(
    id: 'approvals',
    section: AdminSection.approvals,
    icon: Icons.fact_check_rounded,
    tone: ActionTone.amber,
    title: (l) => l.adminApprovalsTitle,
    hint: (l) => l.adminApprovalsHint,
    route: '/admin/approvals',
    anyOf: const [Perm.attendanceManage, Perm.customerLocationApprove, Perm.tagApprove, Perm.deviceManage, Perm.customerAddressApprove],
  ),
  AdminEntry(
    id: 'staff',
    section: AdminSection.staff,
    icon: Icons.groups_rounded,
    tone: ActionTone.brand,
    title: (l) => l.adminStaffTitle,
    hint: (l) => l.adminStaffHint,
    route: '/admin/staff',
    anyOf: const [Perm.userView],
  ),
  AdminEntry(
    id: 'targets',
    section: AdminSection.staff,
    icon: Icons.flag_rounded,
    tone: ActionTone.green,
    title: (l) => l.adminTargetsTitle,
    hint: (l) => l.adminTargetsHint,
    route: '/admin/targets',
    anyOf: const [Perm.targetView],
  ),
  AdminEntry(
    id: 'tasks',
    section: AdminSection.staff,
    icon: Icons.assignment_rounded,
    tone: ActionTone.violet,
    title: (l) => l.adminTasksTitle,
    hint: (l) => l.adminTasksHint,
    route: '/admin/tasks',
    anyOf: const [Perm.taskView],
  ),
  AdminEntry(
    id: 'requests',
    section: AdminSection.staff,
    icon: Icons.forum_rounded,
    tone: ActionTone.amber,
    title: (l) => l.adminRequestsTitle,
    hint: (l) => l.adminRequestsHint,
    route: '/admin/requests',
    anyOf: const [Perm.requestView],
    flag: 'module.requests',
  ),
  AdminEntry(
    id: 'collections',
    section: AdminSection.money,
    icon: Icons.payments_rounded,
    tone: ActionTone.green,
    title: (l) => l.adminCollectionsTitle,
    hint: (l) => l.adminCollectionsHint,
    route: '/admin/collections',
    anyOf: const [Perm.collectionView],
  ),
  AdminEntry(
    id: 'cash',
    section: AdminSection.money,
    icon: Icons.account_balance_wallet_rounded,
    tone: ActionTone.teal,
    title: (l) => l.adminCashTitle,
    hint: (l) => l.adminCashHint,
    route: '/admin/cash',
    anyOf: const [Perm.cashView],
  ),
  AdminEntry(
    id: 'promises',
    section: AdminSection.money,
    icon: Icons.handshake_rounded,
    tone: ActionTone.violet,
    title: (l) => l.adminPromisesTitle,
    hint: (l) => l.adminPromisesHint,
    route: '/admin/promises',
    anyOf: const [Perm.promiseView],
  ),
  AdminEntry(
    id: 'notices',
    section: AdminSection.office,
    icon: Icons.campaign_rounded,
    tone: ActionTone.violet,
    title: (l) => l.adminNoticesTitle,
    hint: (l) => l.adminNoticesHint,
    route: '/admin/notices',
    anyOf: const [Perm.notificationBroadcast],
  ),
  AdminEntry(
    id: 'audit',
    section: AdminSection.office,
    icon: Icons.history_rounded,
    tone: ActionTone.brand,
    title: (l) => l.adminAuditTitle,
    hint: (l) => l.adminAuditHint,
    route: '/admin/audit',
    anyOf: const [Perm.auditView],
  ),
  AdminEntry(
    id: 'settings',
    section: AdminSection.office,
    icon: Icons.tune_rounded,
    tone: ActionTone.brand,
    title: (l) => l.adminSettingsTitle,
    hint: (l) => l.adminSettingsHint,
    route: '/admin/settings',
    anyOf: const [Perm.settingsManage],
  ),
  AdminEntry(
    id: 'system',
    section: AdminSection.technical,
    icon: Icons.dns_rounded,
    tone: ActionTone.teal,
    title: (l) => l.adminSystemTitle,
    hint: (l) => l.adminSystemHint,
    route: '/admin/system',
    anyOf: const [Perm.erpSync, Perm.reportView],
  ),
  AdminEntry(
    id: 'hr-quality',
    section: AdminSection.technical,
    icon: Icons.rule_rounded,
    tone: ActionTone.amber,
    title: (l) => l.adminHrQualityTitle,
    hint: (l) => l.adminHrQualityHint,
    route: '/admin/hr-quality',
    anyOf: const [Perm.reportView],
  ),
];

/// The Admin tab (FR-M-098): what the signed-in office user may open, by section, with today's headline
/// figures on top. Hidden for staff without an office key; a direct visit shows "no access".
class AdminHubScreen extends ConsumerWidget {
  const AdminHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final access = ref.watch(accessProvider);
    final online = ref.watch(adminOnlineProvider);
    // 1.63.0: what waits behind each entry, from one cheap call (a 304 while nothing changed).
    final summary = access.can(Perm.reportView) ? ref.watch(adminSummaryProvider).value?.data : null;
    // Keys field staff also hold (collection.view, cash.view, …) list entries only once an office key opened the tab.
    final visible = ref.watch(adminVisibleProvider) ? [for (final e in adminEntries) if (e.anyOf.any(access.can) && access.flag(e.flag)) e] : const <AdminEntry>[];

    return Scaffold(
      appBar: AppBar(title: Text(l.adminTitle)),
      body: PullToRefresh(
        onRefresh: () async {
          if (access.can(Perm.reportView)) ref.invalidate(adminSummaryProvider);
          await adminRefresh(ref, adminDashboardProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s32),
          children: [
            if (visible.isEmpty)
              EmptyState(key: const Key('admin-no-access'), icon: Icons.lock_rounded, title: l.adminTitle, body: l.adminForbidden)
            else ...[
              if (!online)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.cardGap),
                  child: InfoBanner(key: const Key('admin-offline'), icon: Icons.cloud_off_rounded, tone: BannerTone.warning, text: l.adminNoInternetBanner),
                ),
              // FR-M-159 (UX audit item 18): what waits now, with its count, one tap from the top.
              if (summary != null) _NowStrip(entries: [for (final e in visible) if ((summary.countFor(e.id) ?? 0) > 0) e], count: summary.countFor),
              if (access.can(Perm.reportView)) const _Headline(),
              for (final s in AdminSection.values)
                if (visible.any((e) => e.section == s)) ...[
                  SectionHeader(adminSectionTitle(l, s)),
                  AdminTileGroup(tiles: [
                    for (final e in visible.where((e) => e.section == s))
                      AdminTile(
                        key: Key('admin-entry-${e.id}'),
                        icon: e.icon,
                        tone: e.tone,
                        title: e.title(l),
                        hint: e.hint(l),
                        route: e.route,
                        grouped: true,
                        count: summary?.countFor(e.id),
                        countTone: e.id == 'promises' ? context.semanticColors.info : null,
                      ),
                  ]),
                ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Today's three headline figures from the dashboard, with "as of".
class _Headline extends ConsumerWidget {
  const _Headline();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final r = ref.watch(adminDashboardProvider).value;
    final k = r?.data;
    if (k == null) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AdminStateLine(result: r!),
      KpiGrid(cells: [
        KpiCell(route: '/admin/collections', label: l.adminCollectedToday, value: f.money(k.collectedToday.poisha), sub: l.adminPendingInErpAmount(f.money(k.pendingInField.poisha)), icon: Icons.payments_rounded),
        KpiCell(route: '/admin/live', label: l.adminOnDutyNow, value: f.num(k.onDutyNow), sub: l.adminAbsentLate(f.num(k.absent), f.num(k.late)), icon: Icons.badge_rounded),
      ]),
    ]);
  }
}

/// "এখনই দেখুন": the hub entries that have something waiting, each a 48 dp chip with its count; nothing when nothing
/// waits. The same entries and counts as the tiles below (which stay as they were).
class _NowStrip extends ConsumerWidget {
  const _NowStrip({required this.entries, required this.count});
  final List<AdminEntry> entries;
  final int? Function(String id) count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    return Padding(
      key: const Key('admin-now-strip'),
      padding: const EdgeInsets.only(bottom: Space.cardGap),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(header: true, child: Text(l.adminNowTitle, style: t.titleSmall)),
        const SizedBox(height: Space.s8),
        Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
          for (final e in entries)
            ActionChip(
              key: Key('admin-now-${e.id}'),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              avatar: Icon(e.icon, size: 18),
              label: Text(l.adminNowChip(e.title(l), f.num(count(e.id) ?? 0))),
              onPressed: () => context.push(e.route),
            ),
        ]),
      ]),
    );
  }
}
