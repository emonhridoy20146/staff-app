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
}
