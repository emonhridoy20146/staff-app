import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/attendance/src/attendance_month_screen.dart';

import 'attendance_late_tiers_test.dart' show novemberAnswer;
import 'helpers.dart';

/// FR-M-087: My performance shows the month's late with the same 1.55.0 rules and card as attendance (small n/3,
/// big n/2, deduction in 0.5 steps); the old "every 2 late days = 1 absent day" banner is gone.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> open(WidgetTester t, {Future<void> Function(Harness h)? setup}) async {
    final h = Harness();
    await t.runAsync(() async {
      await h.signIn();
      if (setup != null) await setup(h);
    });
    t.view.physicalSize = const Size(412, 2400) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    h.read(routerProvider).go('/performance');
    await settle(t);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('the late card uses the month summary and rules, and opens My month on that month', (t) async {
    final h = await open(t, setup: (h) async => h.api.myMonths['2026-11'] = novemberAnswer());
    expect(find.text('ছোট late 2/3 · বড় late 1/2 · কাটা যাবে 1.5 দিন'), findsOneWidget);
    expect(find.textContaining('অনুপস্থিতি ধরা হবে'), findsNothing, reason: 'no old "late days · absent" banner');
    await t.tap(find.byKey(const Key('late-summary')));
    await settle(t);
    expect(find.byType(AttendanceMonthScreen), findsOneWidget);
    expect(t.widget<AttendanceMonthScreen>(find.byType(AttendanceMonthScreen)).month, '2026-11');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('rules from the server: 4 small per absent day, no big late → "1/4", no big part', (t) async {
    final h = await open(t, setup: (h) async {
      final a = novemberAnswer(rules: {'bigLateAfterMin': 120, 'smallLatesPerAbsent': 4, 'bigLateIsHalfDay': false});
      a['summary'] = {'smallLateCount': 5, 'bigLateCount': 0, 'bigLateHalfDays': 0, 'smallLateAbsences': 1, 'bigLateAbsentDays': 0, 'lateDeductionDays': 1};
      h.api.myMonths['2026-11'] = a;
    });
    expect(find.text('ছোট late 1/4 · কাটা যাবে 1 দিন'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('no late this month, or a user exempt from attendance: no late card', (t) async {
    var h = await open(t);
    expect(find.byKey(const Key('late-summary')), findsNothing);
    await close(t, h);
    h = await open(t, setup: (h) async {
      h.api.myMonths['2026-11'] = novemberAnswer();
      h.read(attendanceRequiredProvider.notifier).state = false;
    });
    expect(find.byKey(const Key('late-summary')), findsNothing);
    await close(t, h);
  });
}
