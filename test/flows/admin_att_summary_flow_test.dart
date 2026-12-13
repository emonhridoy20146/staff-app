import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';

import 'helpers.dart';

/// FR-M-137: a branch's attendance month in the Admin tab (`GET /attendance/summary`, attendance.view). Opened from
/// the attendance board on the board's month; one row per staff member with the server's figures, most absences
/// first; months back by the arrows but never a future one; a row opens the person on the same month's calendar.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> open(WidgetTester t, String route, {void Function(Harness h)? before}) async {
    final h = Harness();
    h.api.admin.enabled = true;
    before?.call(h);
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 1800) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    h.read(routerProvider).go(route);
    await settle(t);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  String textOf(WidgetTester t, String key) => t.widget<Text>(find.byKey(Key(key))).data!;

  List<String> order(WidgetTester t, List<String> ids) {
    final y = {for (final id in ids) id: t.getTopLeft(find.byKey(Key('admin-attsum-$id'))).dy};
    return [...ids]..sort((a, b) => y[a]!.compareTo(y[b]!));
  }

  const people = ['u-fs-021', 'u-fs-022', 'u-fs-023', 'u-fs-024'];

  testWidgets('from the board: the month of the board, one row per person, most absences first', (t) async {
    final h = await open(t, '/admin/attendance');
    await t.tap(find.byKey(const Key('admin-attsum-open')));
    await settle(t);
    expect(h.api.admin.summaryAsks.single['month'], '2026-11', reason: "the board's month, from the app clock");
    expect(find.text('মাসের হাজিরার হিসাব'), findsOneWidget);
    expect(order(t, people), ['u-fs-022', 'u-fs-024', 'u-fs-021', 'u-fs-023']);
    expect(textOf(t, 'admin-attsum-line-u-fs-021'), 'উপস্থিত 10 দিন · দেরি 3 দিন · ছুটি 1 দিন');
    expect(textOf(t, 'admin-attsum-more-u-fs-021'), contains('অর্ধেক দিন 1'));
    expect(textOf(t, 'admin-attsum-more-u-fs-021'), contains('দেরির জন্য কাটা 0.5 দিন'));
    expect(textOf(t, 'admin-attsum-more-u-fs-022'), contains('দেরির জন্য কাটা 1 দিন'));
    expect(textOf(t, 'admin-attsum-more-u-fs-024'), contains('ছুটির দিনে কাজ 1 দিন'));
    expect(find.byKey(const Key('admin-attsum-more-u-fs-023')), findsNothing, reason: 'nothing more to say');
    // Absences in words with an icon, never colour alone.
    expect(find.descendant(of: find.byKey(const Key('admin-attsum-absent-u-fs-022')), matching: find.text('অনুপস্থিত 3 দিন')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('admin-attsum-absent-u-fs-022')), matching: find.byIcon(Icons.event_busy_rounded)), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('admin-attsum-absent-u-fs-023')), matching: find.text('কোনো দিন অনুপস্থিত নয়')), findsOneWidget);
    expect(find.text('4 জন · মোট অনুপস্থিত 6 দিন · দেরি 8 দিন · ছুটি 2 দিন'), findsOneWidget);
    expect(find.text('15 নভেম্বর পর্যন্ত হিসাব'), findsOneWidget, reason: 'the current month is counted to today');
    await close(t, h);
  });

  testWidgets('months back by the arrows, never a future one; a future month in the link opens this month', (t) async {
    final h = await open(t, '/admin/attendance/summary?month=2027-02');
    expect(h.api.admin.summaryAsks.single['month'], '2026-11');
    expect(t.widget<IconButton>(find.byKey(const Key('admin-attsum-next'))).onPressed, isNull, reason: 'no future month');
    final now = textOf(t, 'admin-attsum-month');
    await t.tap(find.byKey(const Key('admin-attsum-prev')));
    await settle(t);
    expect(h.api.admin.summaryAsks.last['month'], '2026-10');
    expect(textOf(t, 'admin-attsum-month'), isNot(now));
    expect(order(t, people).first, 'u-fs-023', reason: 'October: Naim had 5 absences');
    expect(find.text('15 নভেম্বর পর্যন্ত হিসাব'), findsNothing, reason: 'a past month is whole');
    expect(t.widget<IconButton>(find.byKey(const Key('admin-attsum-next'))).onPressed, isNotNull);
    await t.tap(find.byKey(const Key('admin-attsum-next')));
    await settle(t);
    expect(textOf(t, 'admin-attsum-month'), now);
    await close(t, h);
  });

  testWidgets('sorted by most late, or by name', (t) async {
    final h = await open(t, '/admin/attendance/summary');
    await t.tap(find.byKey(const Key('admin-attsum-sort-late')));
    await settle(t, rounds: 3);
    expect(order(t, people), ['u-fs-022', 'u-fs-021', 'u-fs-024', 'u-fs-023']);
    await t.tap(find.byKey(const Key('admin-attsum-sort-name')));
    await settle(t, rounds: 3);
    // নাঈম, মিতু, রুমা, সজীব in Bangla order.
    expect(order(t, people), ['u-fs-023', 'u-fs-022', 'u-fs-024', 'u-fs-021']);
    expect(h.api.admin.summaryAsks, hasLength(1), reason: 'sorting asks nothing again');
    await close(t, h);
  });

  testWidgets('a row opens the person on the same month', (t) async {
    final h = await open(t, '/admin/attendance/summary?month=2026-10');
    final month = textOf(t, 'admin-attsum-month');
    await t.tap(find.byKey(const Key('admin-attsum-u-fs-021')));
    await settle(t);
    expect(find.byKey(const Key('admin-staff-card')), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('admin-month-label')), 200, scrollable: find.byType(Scrollable).last);
    expect(textOf(t, 'admin-month-label'), month, reason: "the calendar opens on the summary's month");
    await close(t, h);
  });

  testWidgets('without user.view the rows are shown but do not open', (t) async {
    final h = await open(t, '/admin/attendance/summary', before: (h) => h.api.admin.denied.add('user.view'));
    expect(find.byKey(const Key('admin-attsum-u-fs-021')), findsOneWidget);
    expect(t.widget<ListTile>(find.byKey(const Key('admin-attsum-u-fs-021'))).onTap, isNull);
    await close(t, h);
  });

  testWidgets('without attendance.view: no summary and nothing asked; a 403 later is no permission in words', (t) async {
    var h = await open(t, '/admin/attendance/summary', before: (h) => h.api.admin.denied.add('attendance.view'));
    expect(find.byKey(const Key('admin-attsum-totals')), findsNothing);
    expect(find.text('এটি দেখার বা করার অনুমতি আপনার নেই।'), findsOneWidget);
    expect(h.api.admin.summaryAsks, isEmpty);
    await close(t, h);

    // The key taken away after the snapshot: the server's 403 is said in words.
    h = await open(t, '/admin', before: (h) => h.api.admin.enabled = true);
    h.api.admin.denied.add('attendance.view');
    h.read(routerProvider).go('/admin/attendance/summary');
    await settle(t);
    expect(find.byKey(const Key('admin-attsum-totals')), findsNothing);
    expect(find.text('এটি দেখার বা করার অনুমতি আপনার নেই।'), findsWidgets);
    await close(t, h);
  });
}
