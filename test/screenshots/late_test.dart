@Tags(['screenshots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/attendance/src/attendance_data.dart' show AttendanceMonthService;

import '../flows/attendance_late_tiers_test.dart' show novemberAnswer;
import '../flows/helpers.dart';
import 'shot_helpers.dart';

/// Small and big late (FR-M-086, contract 1.55.0): today's big late with its badge on the attendance hub, and my
/// month with the day marks and the summary card (the owner's example: small 2/3, big 1/2, 1.5 days deducted).
/// Regenerate: `flutter test --tags screenshots --update-goldens`.
Future<void> seedLate(Harness h) async {
  h.api.myMonths['2026-11'] = novemberAnswer();
  h.clock.now = DateTime.utc(2026, 11, 15, 5, 10); // 11:10 Dhaka: 2 h 10 min after the 09:00 shift start
  await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, selfie: testJpeg());
  await h.read(attendanceServiceProvider).refreshMonth('2026-11');
}

void main() {
  setUpAll(loadShotFonts);

  const phone = Size(412, 1100);

  Future<void> hub(WidgetTester t, String name, {bool dark = false, String lang = 'bn', double textScale = 1.0}) async {
    final h = await readyShot(t, size: phone, dark: dark, lang: lang, textScale: textScale, workIn: false, collect: false, setup: seedLate);
    await takeShot(t, h, name, go: '/attendance');
  }

  Future<void> month(WidgetTester t, String name, {bool dark = false, String lang = 'bn', double textScale = 1.0}) async {
    final h = await readyShot(t, size: const Size(412, 1400), dark: dark, lang: lang, textScale: textScale, workIn: false, collect: false, setup: seedLate);
    await takeShot(t, h, name, go: '/attendance/month');
  }

  testWidgets('late hub bn light', (t) => hub(t, 'late/hub-bn-light'));
  testWidgets('late hub bn dark', (t) => hub(t, 'late/hub-bn-dark', dark: true));
  testWidgets('late hub en light', (t) => hub(t, 'late/hub-en-light', lang: 'en'));
  testWidgets('late hub en dark', (t) => hub(t, 'late/hub-en-dark', lang: 'en', dark: true));
  testWidgets('late hub bn light, text 1.3', (t) => hub(t, 'late/hub-bn-light-scale130', textScale: 1.3));
  testWidgets('my month bn light', (t) => month(t, 'late/month-bn-light'));
  testWidgets('my month bn dark', (t) => month(t, 'late/month-bn-dark', dark: true));
  testWidgets('my month en light', (t) => month(t, 'late/month-en-light', lang: 'en'));
  testWidgets('my month en dark', (t) => month(t, 'late/month-en-dark', lang: 'en', dark: true));
  testWidgets('my month bn light, text 1.3', (t) => month(t, 'late/month-bn-light-scale130', textScale: 1.3));
}
