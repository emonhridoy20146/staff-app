import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../core/feature/feature_manifest.dart';
import '../../core/permissions/permission_service.dart';
import '../../core/theme/tag_colors.dart' show ActionTone;
import 'src/cash.dart';
import 'src/cash_in_hand.dart';

/// Cash: on hand vs limit (offline-aware), deposits (FR-CASH-001…003, 006;
/// FR-M-008, FR-M-059). A bank deposit carries a camera photo of its slip (FR-M-065).
final cashManifest = FeatureManifest(
  name: 'cash',
  flag: 'module.cash',
  permissions: const [Perm.cashView, Perm.cashDepositRecord],
  routes: [
    // Owner request 2026-12-09 (FR-M-106): one Deposit screen; the old cash-in-hand link lands on it.
    GoRoute(path: '/cash/deposit', builder: (_, _) => const DepositScreen()),
    GoRoute(path: '/cash/in-hand', redirect: (_, _) => '/cash/deposit'),
  ],
  pullHandlers: [DepositPullHandler()],
  pushHandlers: [DepositPushHandler()],
  meEntries: [MeEntryDef(id: 'cash', section: MeSection.money, order: 10, permission: Perm.cashView, builder: (_) => const CashCard())],
  quickActions: [
    // Owner request 2026-12-09: "জমা" replaces "হাতে নগদ"; the Deposit screen shows the cash in hand too.
    QuickActionDef(id: 'deposit', order: 30, icon: Icons.savings_rounded, tone: ActionTone.green, label: (l) => l.quickDeposit, route: '/cash/deposit', permission: Perm.cashView),
  ],
);
