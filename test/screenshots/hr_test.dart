@Tags(['screenshots'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../flows/hr_flow_test.dart' show novemberErpMonth, novemberSchedule, novemberTarget, octoberPayslip;
import '../flows/helpers.dart';
import 'shot_helpers.dart';

/// ERP HR (FR-M-092, contract 1.59.0): my ERP attendance month, my weekly off with the work / off choice, my
/// payslip with the deductions explained in days, my advance and my ERP target.
/// Regenerate: `flutter test --tags screenshots --update-goldens`.
Future<void> seedHr(Harness h) async {
  h.api.hrSync = true;
  h.api.hrMonths['2026-11'] = novemberErpMonth();
  h.api.hrSchedules['2026-11'] = novemberSchedule();
  h.api.hrPayslips['2026-10'] = octoberPayslip();
  h.api.hrPayslips['2026-11'] = octoberPayslip();
  h.api.hrPerformance['2026-11'] = novemberTarget();
  h.api.hrOffDayPlans['2026-11'] = [];
  // 19 Nov: the window of Friday the 20th is open, so the choice is on the picture.
  h.clock.now = DateTime.utc(2026, 11, 19, 4);
}

void main() {
  setUpAll(loadShotFonts);

  Future<void> shot(WidgetTester t, String name, String route, {bool dark = false, String lang = 'bn', double textScale = 1.0, Size size = const Size(412, 1500)}) async {
    final h = await readyShot(t, size: size, dark: dark, lang: lang, textScale: textScale, workIn: false, collect: false, setup: seedHr);
    await takeShot(t, h, name, go: route);
  }

  for (final (name, route) in [
    ('attendance', '/hr/attendance'),
    ('off-days', '/hr/off-days'),
    ('payslip', '/hr/payslip?month=2026-10'),
    ('advances', '/hr/advances'),
    ('target', '/hr/target'),
  ]) {
    testWidgets('hr $name bn light', (t) => shot(t, 'hr/$name-bn-light', route));
    testWidgets('hr $name bn dark', (t) => shot(t, 'hr/$name-bn-dark', route, dark: true));
    testWidgets('hr $name en light', (t) => shot(t, 'hr/$name-en-light', route, lang: 'en'));
    testWidgets('hr $name en dark', (t) => shot(t, 'hr/$name-en-dark', route, lang: 'en', dark: true));
    // Big text: the cards must grow, never clip (design guide §2, font scale 1.3).
    testWidgets('hr $name bn light, text 1.3', (t) => shot(t, 'hr/$name-bn-light-scale130', route, textScale: 1.3, size: const Size(412, 1900)));
  }
}
