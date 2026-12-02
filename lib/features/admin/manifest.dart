import 'package:go_router/go_router.dart';

import '../../core/feature/feature_manifest.dart';
import 'src/admin_attendance_screen.dart';
import 'src/admin_dashboard_screen.dart';
import 'src/admin_data.dart';
import 'src/admin_day_screen.dart';
import 'src/admin_live_screen.dart';

/// Admin in the app (FR-M-098, ADR-M55): the admin-web screens an office user (super admin first) needs on the
/// phone, under the "Admin" tab of the shell. Phase 1: monitoring — dashboard KPIs, live staff with GPS health,
/// today's attendance board and the attendance override.
///
/// Online only (an ADR-M08 exception): every screen reads the contract's admin routes through `FieldApi`, nothing
/// is queued or stored in the database, and offline shows the last answer with its time or "needs internet".
/// No feature flag (these are core server modules); every entry and action is gated by its permission key from the
/// server snapshot, never by a role name, and a 403 is shown as "no permission". Staff without an office key never
/// see the tab.
final adminManifest = FeatureManifest(
  name: 'admin',
  permissions: adminKeys,
  routes: [
    GoRoute(path: '/admin/dashboard', builder: (_, _) => const AdminDashboardScreen()),
    GoRoute(path: '/admin/live', builder: (_, _) => const AdminLiveScreen()),
    GoRoute(path: '/admin/attendance', builder: (_, st) => AdminAttendanceScreen(date: st.uri.queryParameters['date'])),
    GoRoute(
      path: '/admin/attendance/:userId/:date',
      builder: (_, st) => AdminDayScreen(userId: st.pathParameters['userId']!, date: st.pathParameters['date']!, name: st.uri.queryParameters['name']),
    ),
  ],
);
