import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../core/feature/feature_manifest.dart';
import '../../core/theme/tag_colors.dart' show ActionTone;
import 'src/hr_attendance_screen.dart';
import 'src/hr_data.dart';
import 'src/hr_offday_screen.dart';
import 'src/hr_payslip_screen.dart';
import 'src/hr_target_screen.dart';
import 'src/hr_widgets.dart';

/// ERP HR for the staff member (FR-M-092, master FR-HR-002..006, contract 1.59.0, ADR-M53): my ERP attendance
/// month, my weekly off days with the work / off choice, my payslip, my advance and my ERP target.
///
/// Self-service (no permission key: every signed-in user may read their own) and no feature flag: field-api's
/// `hr` is a core module with no `module.hr` flag, and whether it works is the server setting `erp.hrSync`,
/// which is not sent to the app. So the whole feature hides itself as soon as an answer says the link is off
/// (403 FEATURE_DISABLED, or `reason: hr_sync_off` on the two routes that fall back) — see [hrShownProvider].
final hrManifest = FeatureManifest(
  name: 'hr',
  routes: [
    GoRoute(path: '/hr/attendance', builder: (_, st) => HrAttendanceScreen(month: st.uri.queryParameters['month'])),
    GoRoute(path: '/hr/off-days', builder: (_, st) => HrOffDayScreen(month: st.uri.queryParameters['month'])),
    GoRoute(path: '/hr/payslip', builder: (_, st) => HrPayslipScreen(month: st.uri.queryParameters['month'])),
    GoRoute(path: '/hr/advances', builder: (_, st) => HrAdvancesScreen(month: st.uri.queryParameters['month'])),
    GoRoute(path: '/hr/target', builder: (_, st) => HrTargetScreen(month: st.uri.queryParameters['month'])),
  ],
  // The ERP change feed (FR-HR-006): the office changed something, so the stored answer is replaced at once.
  pullHandlers: [...hrPullHandlers()],
  meEntries: [
    // Under attendance and leave, above performance.
    MeEntryDef(id: 'hr', order: 11, visible: (ref) => ref.watch(hrShownProvider), builder: (_) => const HrMeEntry()),
  ],
  // No quick action: the grid is full with the first nine (FR-M-083) and two more on the bench would add a row
  // to every Home whose modules leave room. These are reference screens, reached from Me and Settings; the one
  // thing on Home that needs doing is the off-day choice below.
  todayCards: [
    // Only when an off day can still be chosen and has no choice yet; it hides itself otherwise.
    TodayCardDef(id: 'hr-off-day', order: 55, builder: (_) => const HrOffDayTodayCard()),
  ],
  settingsRows: [
    SettingsRowDef(
      id: 'hr',
      section: SettingsSection.work,
      order: 25,
      icon: Icons.badge_rounded,
      tone: ActionTone.violet,
      title: (l) => l.hrSettingsTitle,
      hint: (l) => l.hrMeSubtitle,
      route: '/hr/attendance',
      visible: (ref) => ref.watch(hrShownProvider),
    ),
  ],
);
