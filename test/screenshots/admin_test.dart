@Tags(['screenshots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/providers.dart';

import '../flows/helpers.dart';
import 'shot_helpers.dart';

/// Admin in the app (FR-M-098, phase 1): the Admin tab, the dashboard, live staff, the attendance board and the
/// day with its override form, for a super admin. Regenerate: `flutter test --tags screenshots --update-goldens`.
Future<void> asAdmin(Harness h) async {
  h.api.admin.enabled = true;
  await h.read(syncEngineProvider).syncNow();
}

void main() {
  setUpAll(loadShotFonts);

  Future<void> shot(WidgetTester t, String name, String route, {bool dark = false, String lang = 'bn', double textScale = 1.0, double height = 1400}) async {
    final h = await readyShot(t, size: Size(412, height), dark: dark, lang: lang, textScale: textScale, workIn: false, collect: false, setup: asAdmin);
    await takeShot(t, h, name, go: route);
  }

  testWidgets('admin hub bn light', (t) => shot(t, 'admin/hub-bn-light', '/admin', height: 892));
  testWidgets('admin hub bn dark', (t) => shot(t, 'admin/hub-bn-dark', '/admin', dark: true, height: 892));
  testWidgets('admin hub en light', (t) => shot(t, 'admin/hub-en-light', '/admin', lang: 'en', height: 892));
  testWidgets('admin dashboard bn light', (t) => shot(t, 'admin/dashboard-bn-light', '/admin/dashboard'));
  testWidgets('admin dashboard en dark', (t) => shot(t, 'admin/dashboard-en-dark', '/admin/dashboard', lang: 'en', dark: true));
  testWidgets('admin dashboard bn light, text 1.3', (t) => shot(t, 'admin/dashboard-bn-light-scale130', '/admin/dashboard', textScale: 1.3, height: 1900));
  testWidgets('admin live bn light', (t) => shot(t, 'admin/live-bn-light', '/admin/live'));
  testWidgets('admin attendance bn light', (t) => shot(t, 'admin/attendance-bn-light', '/admin/attendance'));
  testWidgets('admin attendance en dark', (t) => shot(t, 'admin/attendance-en-dark', '/admin/attendance', lang: 'en', dark: true));
  testWidgets('admin day bn light', (t) => shot(t, 'admin/day-bn-light', '/admin/attendance/u-fs-022/2026-11-15?name=মিতু আক্তার'));
  testWidgets('admin day bn light, text 1.3', (t) => shot(t, 'admin/day-bn-light-scale130', '/admin/attendance/u-fs-022/2026-11-15?name=মিতু আক্তার', textScale: 1.3, height: 1700));

  // Phase 2, operations (FR-M-099).
  testWidgets('admin hub full bn light', (t) => shot(t, 'admin/hub-full-bn-light', '/admin', height: 1600));
  testWidgets('admin collections bn light', (t) => shot(t, 'admin/collections-bn-light', '/admin/collections?filter=pendingInErp', height: 892));
  testWidgets('admin inbox bn light', (t) => shot(t, 'admin/inbox-bn-light', '/admin/inbox', height: 892));
  testWidgets('admin approvals bn light', (t) => shot(t, 'admin/approvals-bn-light', '/admin/approvals', height: 1600));
  testWidgets('admin approvals en dark', (t) => shot(t, 'admin/approvals-en-dark', '/admin/approvals', lang: 'en', dark: true, height: 1600));
  testWidgets('admin approvals bn light, text 1.3', (t) => shot(t, 'admin/approvals-bn-light-scale130', '/admin/approvals', textScale: 1.3, height: 2200));
  testWidgets('admin staff detail bn light', (t) => shot(t, 'admin/staff-bn-light', '/admin/staff/u-fs-021', height: 2000));
  testWidgets('admin cash bn dark', (t) => shot(t, 'admin/cash-bn-dark', '/admin/cash', dark: true, height: 892));

  // Phase 3, HR and office (FR-M-100).
  testWidgets('admin staff hr bn light', (t) => shot(t, 'admin/staff-hr-bn-light', '/admin/staff/u-fs-021/hr?name=সজীব আহমেদ'));
  testWidgets('admin staff hr en dark', (t) => shot(t, 'admin/staff-hr-en-dark', '/admin/staff/u-fs-021/hr?name=Sajib Ahmed', lang: 'en', dark: true));
  testWidgets('admin notices bn light', (t) => shot(t, 'admin/notices-bn-light', '/admin/notices', height: 892));
  testWidgets('admin notice compose bn light, text 1.3', (t) => shot(t, 'admin/notice-new-bn-light-scale130', '/admin/notices/new', textScale: 1.3, height: 1200));
  testWidgets('admin system bn light', (t) => shot(t, 'admin/system-bn-light', '/admin/system', height: 1200));
  testWidgets('admin audit en light', (t) => shot(t, 'admin/audit-en-light', '/admin/audit', lang: 'en', height: 892));

  // Owner report 2026-12-03: a failing server is not "no internet"; the hub in its new groups.
  testWidgets('admin server problem bn light', (t) async {
    final h = await readyShot(t, size: const Size(412, 892), workIn: false, collect: false, setup: (h) async {
      await asAdmin(h);
      h.api.serverDown = true;
    });
    await takeShot(t, h, 'admin/server-problem-bn-light', go: '/admin/attendance');
  });

  // Owner request 2026-12-03: pin approvals with a map.
  testWidgets('admin pin review bn light', (t) => shot(t, 'admin/pin-review-bn-light', '/admin/pins/lp-1', height: 1400));
  testWidgets('admin pin review en dark', (t) => shot(t, 'admin/pin-review-en-dark', '/admin/pins/lp-2', lang: 'en', dark: true, height: 1400));

  // Live staff map (FR-M-098 amendment): the sheet from a row, and the route of a day.
  testWidgets('admin live sheet bn light', (t) async {
    final h = await readyShot(t, size: const Size(412, 1400), workIn: false, collect: false, setup: asAdmin);
    await takeShot(t, h, 'admin/live-sheet-bn-light', go: '/admin/live', then: () async {
      await t.ensureVisible(find.byKey(const Key('admin-loc-u-fs-021')));
      await t.tap(find.byKey(const Key('admin-loc-u-fs-021')));
      await settleShot(t);
    });
  });
  // Visits with where they were recorded (FR-M-108, contract 1.81.0).
  testWidgets('admin visits bn light', (t) => shot(t, 'admin/visits-bn-light', '/admin/visits', height: 900));
  testWidgets('admin visits en dark', (t) => shot(t, 'admin/visits-en-dark', '/admin/visits', lang: 'en', dark: true, height: 900));
  testWidgets('admin visits bn light, text 1.3', (t) => shot(t, 'admin/visits-bn-light-scale130', '/admin/visits', textScale: 1.3, height: 1100));
  testWidgets('admin route bn light', (t) => shot(t, 'admin/route-bn-light', '/admin/live/u-fs-021/route?name=সজীব আহমেদ', height: 1200));
  testWidgets('admin route en dark', (t) => shot(t, 'admin/route-en-dark', '/admin/live/u-fs-021/route?name=Sajib Ahmed', lang: 'en', dark: true, height: 1200));
  testWidgets('admin route bn light, text 1.3', (t) => shot(t, 'admin/route-bn-light-scale130', '/admin/live/u-fs-021/route?name=সজীব আহমেদ', textScale: 1.3, height: 1500));

  // Attendance by month on the staff page and the day arrows (FR-M-098 amendment).
  testWidgets('admin staff month en dark', (t) => shot(t, 'admin/staff-month-en-dark', '/admin/staff/u-fs-021', lang: 'en', dark: true, height: 2000));
  testWidgets('admin staff month bn light, text 1.3', (t) => shot(t, 'admin/staff-month-bn-light-scale130', '/admin/staff/u-fs-021', textScale: 1.3, height: 2600));
  testWidgets('admin past day bn light', (t) => shot(t, 'admin/day-past-bn-light', '/admin/attendance/u-fs-021/2026-11-12?name=সজীব আহমেদ', height: 1700));
  // Readable settings and audit from the catalogs (contract 1.61.0).
  testWidgets('admin settings bn light', (t) => shot(t, 'admin/settings-bn-light', '/admin/settings', height: 1400));
  testWidgets('admin settings en dark', (t) => shot(t, 'admin/settings-en-dark', '/admin/settings', lang: 'en', dark: true, height: 1400));
  testWidgets('admin settings bn light, text 1.3', (t) => shot(t, 'admin/settings-bn-light-scale130', '/admin/settings', textScale: 1.3, height: 1900));
  testWidgets('admin audit bn light', (t) => shot(t, 'admin/audit-bn-light', '/admin/audit', height: 892));
  testWidgets('admin audit sheet bn light', (t) async {
    final h = await readyShot(t, size: const Size(412, 892), workIn: false, collect: false, setup: asAdmin);
    await takeShot(t, h, 'admin/audit-sheet-bn-light', go: '/admin/audit', then: () async {
      await t.tap(find.byKey(const Key('admin-audit-au-2')));
      await settleShot(t);
    });
  });
  testWidgets('admin setting sheet en dark', (t) async {
    final h = await readyShot(t, size: const Size(412, 892), dark: true, lang: 'en', workIn: false, collect: false, setup: asAdmin);
    await takeShot(t, h, 'admin/setting-sheet-en-dark', go: '/admin/settings', then: () async {
      await t.tap(find.byKey(const Key('admin-setting-attendance.lateGraceMin')));
      await settleShot(t);
    });
  });
  // Needs attention with context and promises by customer (contract 1.62.0).
  testWidgets('admin inbox en dark', (t) => shot(t, 'admin/inbox-en-dark', '/admin/inbox', lang: 'en', dark: true, height: 892));
  testWidgets('admin inbox bn light, text 1.3', (t) => shot(t, 'admin/inbox-bn-light-scale130', '/admin/inbox', textScale: 1.3, height: 1400));
  testWidgets('admin inbox sheet bn light', (t) async {
    final h = await readyShot(t, size: const Size(412, 1100), workIn: false, collect: false, setup: asAdmin);
    await takeShot(t, h, 'admin/inbox-sheet-bn-light', go: '/admin/inbox', then: () async {
      await t.tap(find.byKey(const Key('admin-inbox-ib-3')));
      await settleShot(t);
    });
  });
  testWidgets('admin promises by customer bn light', (t) async {
    final h = await readyShot(t, size: const Size(412, 1100), workIn: false, collect: false, setup: asAdmin);
    await takeShot(t, h, 'admin/promises-by-customer-bn-light', go: '/admin/promises', then: () async {
      await t.tap(find.text('গ্রাহক অনুযায়ী'));
      await settleShot(t);
    });
  });
  // Targets: monthly ERP with progress and pace, the set sheet, the daily field tab (contract 1.62.0).
  testWidgets('admin targets bn light', (t) => shot(t, 'admin/targets-bn-light', '/admin/targets', height: 1500));
  testWidgets('admin targets en dark', (t) => shot(t, 'admin/targets-en-dark', '/admin/targets', lang: 'en', dark: true, height: 1500));
  testWidgets('admin targets bn light, text 1.3', (t) => shot(t, 'admin/targets-bn-light-scale130', '/admin/targets', textScale: 1.3, height: 2000));
  testWidgets('admin target sheet bn light', (t) async {
    final h = await readyShot(t, size: const Size(412, 1000), workIn: false, collect: false, setup: asAdmin);
    await takeShot(t, h, 'admin/target-sheet-bn-light', go: '/admin/targets', then: () async {
      await t.tap(find.byKey(const Key('admin-teamperf-u-fs-022')));
      await settleShot(t);
    });
  });
  testWidgets('admin targets daily bn light', (t) async {
    final h = await readyShot(t, size: const Size(412, 1200), workIn: false, collect: false, setup: asAdmin);
    await takeShot(t, h, 'admin/targets-daily-bn-light', go: '/admin/targets', then: () async {
      await t.tap(find.text('দৈনিক (মাঠ)'));
      await settleShot(t);
    });
  });
  // Contract 1.63.0: a day an ERP user corrected ("ERP: name" and the correction).
  testWidgets('admin day erp bn light', (t) => shot(t, 'admin/day-erp-bn-light', '/admin/attendance/u-fs-021/2026-11-05?name=সজীব আহমেদ', height: 1800));
  // A staff member's work and ranking (contract 1.62.0).
  testWidgets('admin stats bn light', (t) => shot(t, 'admin/stats-bn-light', '/admin/staff/u-fs-021/stats?name=সজীব আহমেদ', height: 2600));
  testWidgets('admin stats en dark', (t) => shot(t, 'admin/stats-en-dark', '/admin/staff/u-fs-021/stats?name=Sajib Ahmed', lang: 'en', dark: true, height: 2600));
  testWidgets('admin stats bn light, text 1.3', (t) => shot(t, 'admin/stats-bn-light-scale130', '/admin/staff/u-fs-021/stats?name=সজীব আহমেদ', textScale: 1.3, height: 3400));
  testWidgets('admin stats pins bn light', (t) => shot(t, 'admin/stats-pins-bn-light', '/admin/staff/u-fs-021/stats/pins?period=month&date=2026-11&name=সজীব আহমেদ', height: 892));
  testWidgets('admin day without override bn light', (t) async {
    final h = await readyShot(t, size: const Size(412, 1100), workIn: false, collect: false, setup: (h) async {
      h.api.admin.denied.add('attendance.override');
      await asAdmin(h);
    });
    await takeShot(t, h, 'admin/day-no-override-bn-light', go: '/admin/attendance/u-fs-022/2026-11-15?name=মিতু আক্তার');
  });
}
