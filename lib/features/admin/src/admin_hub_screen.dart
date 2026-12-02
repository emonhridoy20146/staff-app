import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/tag_colors.dart' show ActionTone;
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_data.dart';
import 'admin_widgets.dart';

/// One entry of the admin hub. Shown when the user holds any of [anyOf] (from the server snapshot).
class AdminEntry {
  const AdminEntry({required this.id, required this.section, required this.icon, required this.tone, required this.title, required this.hint, required this.route, required this.anyOf});
  final String id;
  final AdminSection section;
  final IconData icon;
  final ActionTone tone;
  final String Function(AppLocalizations l) title;
  final String Function(AppLocalizations l) hint;
  final String route;
  final List<String> anyOf;
}

/// The sections of the hub, in display order (admin-web's sidebar groups, phone-sized).
enum AdminSection { monitoring }

String adminSectionTitle(AppLocalizations l, AdminSection s) => switch (s) {
      AdminSection.monitoring => l.adminSectionMonitoring,
    };

/// Every admin screen of the app, in order. A new admin screen adds one line here.
final adminEntries = <AdminEntry>[
  AdminEntry(
    id: 'dashboard',
    section: AdminSection.monitoring,
    icon: Icons.insights_rounded,
    tone: ActionTone.brand,
    title: (l) => l.adminDashboardTitle,
    hint: (l) => l.adminDashboardHint,
    route: '/admin/dashboard',
    anyOf: const [Perm.reportView],
  ),
  AdminEntry(
    id: 'live',
    section: AdminSection.monitoring,
    icon: Icons.share_location_rounded,
    tone: ActionTone.teal,
    title: (l) => l.adminLiveTitle,
    hint: (l) => l.adminLiveHint,
    route: '/admin/live',
    anyOf: const [Perm.locationView, Perm.attendanceView],
  ),
  AdminEntry(
    id: 'attendance',
    section: AdminSection.monitoring,
    icon: Icons.how_to_reg_rounded,
    tone: ActionTone.green,
    title: (l) => l.adminBoardTitle,
    hint: (l) => l.adminBoardHint,
    route: '/admin/attendance',
    anyOf: const [Perm.attendanceView],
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
    final visible = [for (final e in adminEntries) if (e.anyOf.any(access.can)) e];

    return Scaffold(
      appBar: AppBar(title: Text(l.adminTitle)),
      body: PullToRefresh(
        onRefresh: () async => ref.invalidate(adminDashboardProvider),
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
                  child: InfoBanner(key: const Key('admin-offline'), icon: Icons.cloud_off_rounded, tone: BannerTone.warning, text: l.adminOnlineOnly),
                ),
              if (access.can(Perm.reportView)) const _Headline(),
              for (final s in AdminSection.values)
                if (visible.any((e) => e.section == s)) ...[
                  SectionHeader(adminSectionTitle(l, s)),
                  for (final e in visible.where((e) => e.section == s))
                    AdminTile(key: Key('admin-entry-${e.id}'), icon: e.icon, tone: e.tone, title: e.title(l), hint: e.hint(l), route: e.route),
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
        KpiCell(label: l.adminCollectedToday, value: f.money(k.collectedToday.poisha), sub: l.adminPendingInErpAmount(f.money(k.pendingInField.poisha)), icon: Icons.payments_rounded),
        KpiCell(label: l.adminOnDutyNow, value: f.num(k.onDutyNow), sub: l.adminAbsentLate(f.num(k.absent), f.num(k.late)), icon: Icons.badge_rounded),
      ]),
    ]);
  }
}
