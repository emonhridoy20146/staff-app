@Tags(['screenshots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/attendance/src/attendance_data.dart' show AttendanceMonthService;

import '../flows/attendance_late_tiers_test.dart' show novemberAnswer;
import '../flows/attendance_override_test.dart' show overriddenDay;
import '../flows/helpers.dart';
import 'shot_helpers.dart';

/// An admin's override of a day (FR-M-093, contract 1.60.0): my month opened on the overridden day (as a tapped
/// notification opens it), with the "changed by admin" note, the reason, who and when, and the present days.
/// Regenerate: `flutter test --tags screenshots --update-goldens`.
Future<void> seedOverride(Harness h) async {
  final answer = novemberAnswer();
  final days = [...(answer['days']! as List).cast<Map<String, Object?>>()];
  days[5] = overriddenDay('2026-11-13');
  days[6] = overriddenDay('2026-11-15', status: 'present', halfDay: true, counted: true, lateMin: 130);
  h.api.myMonths['2026-11'] = {...answer, 'days': days};
  h.clock.now = DateTime.utc(2026, 11, 15, 5, 10);
  await h.read(attendanceServiceProvider).refreshMonth('2026-11');
}

void main() {
  setUpAll(loadShotFonts);

  Future<void> month(WidgetTester t, String name, {bool dark = false, String lang = 'bn', double textScale = 1.0}) async {
    final h = await readyShot(t, size: const Size(412, 1600), dark: dark, lang: lang, textScale: textScale, workIn: false, collect: false, setup: seedOverride);
    await takeShot(t, h, name, go: '/attendance/month?month=2026-11&day=2026-11-13');
  }

  testWidgets('override month bn light', (t) => month(t, 'override/month-bn-light'));
  testWidgets('override month bn dark', (t) => month(t, 'override/month-bn-dark', dark: true));
  testWidgets('override month en light', (t) => month(t, 'override/month-en-light', lang: 'en'));
  testWidgets('override month en dark', (t) => month(t, 'override/month-en-dark', lang: 'en', dark: true));
  testWidgets('override month bn light, text 1.3', (t) => month(t, 'override/month-bn-light-scale130', textScale: 1.3));
}
