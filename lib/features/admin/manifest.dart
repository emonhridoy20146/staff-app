import 'package:go_router/go_router.dart';

import '../../core/feature/feature_manifest.dart';
import 'src/admin_att_summary_screen.dart';
import 'src/admin_attendance_screen.dart';
import 'src/admin_attention_screens.dart';
import 'src/admin_catalog_screens.dart';
import 'src/admin_dashboard_screen.dart';
import 'src/admin_data.dart';
import 'src/admin_day_screen.dart';
import 'src/admin_live_screen.dart';
import 'src/admin_more_screens.dart';
import 'src/admin_ops_screens.dart';
import 'src/admin_people_screens.dart';
import 'src/admin_pin_screens.dart';
import 'src/admin_reassign_screen.dart';
import 'src/admin_requests_screens.dart';
import 'src/admin_stats_domain.dart' show StatsKind, StatsPeriod, statsKindOf;
import 'src/admin_stats_screens.dart';
import 'src/admin_targets_screens.dart';
import 'src/admin_team_card.dart';
import 'src/admin_tasks_screens.dart';
import 'src/admin_user_target_screen.dart';
import 'src/admin_visits_screen.dart';

/// Admin in the app (FR-M-098, ADR-M55): the admin-web screens an office user (super admin first) needs on the
/// phone, under the "Admin" tab of the shell. Phase 1: monitoring — dashboard KPIs, live staff with GPS health,
/// today's attendance board and the attendance override. Phase 2 (FR-M-099): operations — inbox,
/// collections review with void and conflict decisions, cash, promises, customer and staff lookup, approvals (leave,
/// pins, tags, phones), staff details and targets. Phase 3 (FR-M-100): HR and payroll per staff member, HR data
/// quality, notices, audit log, settings (read only), the ERP link and staff account actions. FR-M-135: tasks from
/// the office (check what staff marked done, give a new task). FR-M-136: staff requests (assign, forward, resolve,
/// close, reopen, comment). FR-M-137: the branch's attendance month summary.
/// FR-M-138: moving a staff member's customers to another. FR-M-139: a staff member's daily field target.
///
/// Online only (an ADR-M08 exception): every screen reads the contract's admin routes through `FieldApi`, nothing
/// is queued or stored in the database, and offline shows the last answer with its time or "needs internet".
/// No feature flag (these are core server modules); every entry and action is gated by its permission key from the
/// server snapshot, never by a role name, and a 403 is shown as "no permission". Staff without an office key never
/// see the tab.
final adminManifest = FeatureManifest(
  // FR-M-160 (UX audit item 16): the team's day on Home for a holder of report.view.
  todayCards: [TodayCardDef(id: 'team-today', order: 15, permission: 'report.view', builder: (_) => const TeamTodayCard())],
  name: 'admin',
  permissions: adminKeys,
  routes: [
    GoRoute(path: '/admin/dashboard', builder: (_, _) => const AdminDashboardScreen()),
    GoRoute(path: '/admin/live', builder: (_, _) => const AdminLiveScreen()),
    GoRoute(path: '/admin/live/:userId/route', builder: (_, st) => AdminRouteScreen(userId: st.pathParameters['userId']!, name: st.uri.queryParameters['name'], date: st.uri.queryParameters['date'])),
    // FR-M-108 (contract 1.81.0): visits with where they were recorded.
    GoRoute(path: '/admin/visits', builder: (_, st) => AdminVisitsScreen(userId: st.uri.queryParameters['userId'], name: st.uri.queryParameters['name'], date: st.uri.queryParameters['date'])),
    GoRoute(path: '/admin/attendance', builder: (_, st) => AdminAttendanceScreen(date: st.uri.queryParameters['date'])),
    // FR-M-137: the branch's attendance month, one row per staff member.
    GoRoute(path: '/admin/attendance/summary', builder: (_, st) => AdminAttSummaryScreen(month: st.uri.queryParameters['month'], sort: st.uri.queryParameters['sort'])),
    GoRoute(
      path: '/admin/attendance/:userId/:date',
      builder: (_, st) => AdminDayScreen(userId: st.pathParameters['userId']!, date: st.pathParameters['date']!, name: st.uri.queryParameters['name']),
    ),
    // Phase 2, operations (FR-M-099).
    GoRoute(path: '/admin/inbox', builder: (_, _) => const AdminInboxScreen()),
    GoRoute(path: '/admin/collections', builder: (_, st) => AdminCollectionsScreen(filter: st.uri.queryParameters['filter'])),
    GoRoute(path: '/admin/cash', builder: (_, _) => const AdminCashScreen()),
    GoRoute(path: '/admin/promises', builder: (_, _) => const AdminPromisesScreen()),
    GoRoute(path: '/admin/lookup', builder: (_, _) => const AdminLookupScreen()),
    GoRoute(path: '/admin/approvals', builder: (_, _) => const AdminApprovalsScreen()),
    GoRoute(path: '/admin/pins/:id', builder: (_, st) => AdminPinReviewScreen(id: st.pathParameters['id']!)),
    GoRoute(path: '/admin/staff', builder: (_, _) => const AdminStaffScreen()),
    GoRoute(path: '/admin/staff/:id', builder: (_, st) => AdminStaffDetailScreen(userId: st.pathParameters['id']!, month: st.uri.queryParameters['month'])),
    // FR-M-138: move a staff member's customers to another (assignment.manage).
    GoRoute(path: '/admin/staff/:id/move-customers', builder: (_, st) => AdminMoveCustomersScreen(userId: st.pathParameters['id']!, name: st.uri.queryParameters['name'])),
    GoRoute(path: '/admin/targets', builder: (_, _) => const AdminTargetsScreen()),
    // FR-M-139: one staff member's daily field target, its history, set or back to the branch default.
    GoRoute(path: '/admin/targets/daily/:id', builder: (_, st) => AdminUserTargetScreen(userId: st.pathParameters['id']!, name: st.uri.queryParameters['name'])),
    // FR-M-135 (contract 1.20.0): tasks from the office — the check of what staff marked done, and new tasks.
    GoRoute(path: '/admin/tasks', builder: (_, st) => AdminTasksScreen(tab: st.uri.queryParameters['tab'])),
    GoRoute(path: '/admin/tasks/new', builder: (_, _) => const AdminTaskNewScreen()),
    GoRoute(path: '/admin/tasks/:id', builder: (_, st) => AdminTaskDetailScreen(id: st.pathParameters['id']!)),
    // FR-M-136 (contract 1.48.0): staff requests — what waits for the office, what is with me, resolved and closed.
    GoRoute(path: '/admin/requests', builder: (_, st) => AdminRequestsScreen(tab: st.uri.queryParameters['tab'])),
    GoRoute(path: '/admin/requests/:id', builder: (_, st) => AdminRequestDetailScreen(id: st.pathParameters['id']!)),
    // Phase 3, HR and office (FR-M-100).
    GoRoute(path: '/admin/staff/:id/stats', builder: (_, st) => AdminStaffStatsScreen(userId: st.pathParameters['id']!, name: st.uri.queryParameters['name'])),
    GoRoute(
      path: '/admin/staff/:id/stats/:kind',
      builder: (_, st) => AdminStatsItemsScreen(
        userId: st.pathParameters['id']!,
        kind: statsKindOf(st.pathParameters['kind']) ?? StatsKind.notes,
        period: st.uri.queryParameters['period'] == 'day' ? StatsPeriod.day : StatsPeriod.month,
        date: st.uri.queryParameters['date'] ?? '',
        name: st.uri.queryParameters['name'],
      ),
    ),
    GoRoute(path: '/admin/staff/:id/hr', builder: (_, st) => AdminStaffHrScreen(userId: st.pathParameters['id']!, name: st.uri.queryParameters['name'])),
    GoRoute(path: '/admin/hr-quality', builder: (_, _) => const AdminHrQualityScreen()),
    GoRoute(path: '/admin/notices', builder: (_, _) => const AdminNoticesScreen()),
    GoRoute(path: '/admin/notices/new', builder: (_, _) => const AdminNoticeComposeScreen()),
    GoRoute(path: '/admin/notices/:id', builder: (_, st) => AdminNoticeRecipientsScreen(id: st.pathParameters['id']!, title: st.uri.queryParameters['title'])),
    GoRoute(path: '/admin/audit', builder: (_, _) => const AdminAuditScreen()),
    GoRoute(path: '/admin/settings', builder: (_, _) => const AdminSettingsScreen()),
    GoRoute(path: '/admin/system', builder: (_, _) => const AdminSystemScreen()),
  ],
);
