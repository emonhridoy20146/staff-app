import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';
import 'package:staff_app/features/admin/src/admin_targets_domain.dart';

import 'helpers.dart';

/// Targets (owner request 2026-12-03, contract 1.62.0): monthly ERP targets with progress and pace, set / remove
/// with target.manage, the daily field tab with the month to date, and the HR & salary target card.
void main() {
  group('rules', () {
    test('pace against the share of the month gone: ±10 points is on pace', () {
      expect(paceOf(null, 50), Pace.noTarget);
      expect(paceOf(61, 50), Pace.ahead);
      expect(paceOf(41, 50), Pace.onPace);
      expect(paceOf(39, 50), Pace.behind);
      expect(barOf(130), 1.0);
      expect(barOf(null), 0.0);
    });

    test('share of the month gone: past 100, future 0, this month by days', () {
      expect(monthSharePct('2026-10', '2026-11-15'), 100);
      expect(monthSharePct('2026-12', '2026-11-15'), 0);
      expect(monthSharePct('2026-11', '2026-11-15'), 50);
    });

    test('team performance: linked with targets first, furthest behind on collection on top; unlinked last', () {
      Map<String, Object?> row(String id, {bool linked = true, double? coll, int? target}) => {
            'user': {'id': id, 'name': {'bn': id}}, 'linked': linked, 'collectionTargetPoisha': target, 'collectionAchievementPct': coll, 'fos': null,
          };
      final p = TeamPerf.fromJson({
        'month': '2026-11', 'expectedToDatePct': 50, 'stale': false,
        'items': [row('a', coll: 80, target: 1), row('b', linked: false), row('c', coll: 20, target: 1), row('d')],
      }, 'bn');
      expect(p.items.map((i) => i.userId), ['c', 'a', 'b', 'd']);
      expect((p.linkedCount, p.behindCount), (3, 1));
      expect(targetItem('u', salesPoisha: null, collectionPoisha: 5, notes: ' '), {'userId': 'u', 'salesTargetPoisha': null, 'collectionTargetPoisha': 5});
      expect(targetResultOf({'results': [{'userId': 'u', 'status': 'not_linked'}]}, 'u'), 'not_linked');
    });
  });

  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> open(WidgetTester t, String route, {void Function(Harness h)? before}) async {
    final h = Harness(extra: [adminKeepAliveProvider.overrideWithValue(const Duration(milliseconds: 300))]);
    h.api.admin.enabled = true;
    before?.call(h);
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 2200) * 2;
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
    await t.pump(const Duration(milliseconds: 400));
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('monthly: the share of the month gone, bars with pace in words, unlinked said so', (t) async {
    final h = await open(t, '/admin/targets');
    expect(find.byKey(const Key('admin-targets-summary')), findsOneWidget);
    expect(find.textContaining('মাসের প্রায় 50% পার'), findsOneWidget);
    expect(find.byKey(const Key('admin-teamperf-u-fs-022')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^কালেকশন টার্গেট: .*পিছিয়ে$')), findsWidgets, reason: 'Mitu is behind on collection');
    expect(find.bySemanticsLabel(RegExp(r'^কালেকশন টার্গেট: .*এগিয়ে$')), findsWidgets, reason: 'Sajib is ahead');
    expect(find.byKey(const Key('admin-teamperf-unlinked-u-fs-023')), findsOneWidget);
    final mitu = t.getTopLeft(find.byKey(const Key('admin-teamperf-u-fs-022'))).dy;
    final sajib = t.getTopLeft(find.byKey(const Key('admin-teamperf-u-fs-021'))).dy;
    expect(mitu < sajib, isTrue, reason: 'furthest behind on top');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('set a target: amounts in taka, a confirmation naming who and how much, then the ERP answer', (t) async {
    final h = await open(t, '/admin/targets');
    await t.tap(find.byKey(const Key('admin-teamperf-u-fs-022')));
    await settle(t, rounds: 4);
    expect(find.byKey(const Key('admin-target-sheet-u-fs-022')), findsOneWidget);
    await t.enterText(find.byKey(const Key('admin-target-collection')), '৩০০০০');
    await t.enterText(find.byKey(const Key('admin-target-sales')), '');
    await t.tap(find.byKey(const Key('admin-target-save')));
    await settle(t, rounds: 3);
    expect(find.textContaining('মিতু আক্তার · BRL01'), findsWidgets);
    expect(find.textContaining('৳30,000'), findsWidgets);
    await t.tap(find.byKey(const Key('admin-target-confirm')));
    await settle(t);
    final put = h.api.admin.targetPuts.single;
    expect(put['month'], '2026-11');
    expect(put['items'], [{'userId': 'u-fs-022', 'salesTargetPoisha': null, 'collectionTargetPoisha': 3000000}]);
    expect(find.text('টার্গেট ERP তে সেভ হয়েছে।'), findsOneWidget);
    expect(find.byKey(const Key('admin-target-sheet-u-fs-022')), findsNothing);
    await close(t, h);
  });

  testWidgets('remove a target sends both null; an empty form says what is missing', (t) async {
    final h = await open(t, '/admin/targets');
    await t.tap(find.byKey(const Key('admin-teamperf-u-fs-021')));
    await settle(t, rounds: 4);
    await t.enterText(find.byKey(const Key('admin-target-collection')), '');
    await t.enterText(find.byKey(const Key('admin-target-sales')), '');
    await t.tap(find.byKey(const Key('admin-target-save')));
    await t.pump();
    expect(find.byKey(const Key('admin-target-error')), findsOneWidget);
    expect(h.api.admin.targetPuts, isEmpty);
    await t.tap(find.byKey(const Key('admin-target-remove')));
    await settle(t, rounds: 3);
    await t.tap(find.byKey(const Key('admin-target-confirm')));
    await settle(t);
    expect(h.api.admin.targetPuts.single['items'], [{'userId': 'u-fs-021', 'salesTargetPoisha': null, 'collectionTargetPoisha': null}]);
    expect(h.api.admin.erpTargets.containsKey('u-fs-021'), isFalse);
    await close(t, h);
  });

  testWidgets('without target.manage: no edit, the card does not open a sheet', (t) async {
    final h = await open(t, '/admin/targets', before: (h) => h.api.admin.denied.add('target.manage'));
    await t.tap(find.byKey(const Key('admin-teamperf-u-fs-022')));
    await settle(t, rounds: 3);
    expect(find.byKey(const Key('admin-target-sheet-u-fs-022')), findsNothing);
    await close(t, h);
  });

  testWidgets('ERP HR off: monthly says so; daily still lists the field targets', (t) async {
    final h = await open(t, '/admin/targets', before: (h) => h.api.admin.hrOff = true);
    expect(find.byKey(const Key('admin-targets-hr-off')), findsOneWidget);
    await t.tap(find.text('দৈনিক (মাঠ)'));
    await settle(t);
    expect(find.byKey(const Key('admin-target-u-fs-021')), findsOneWidget);
    expect(find.byKey(const Key('admin-target-fos-u-fs-021')), findsNothing);
    await close(t, h);
  });

  testWidgets('daily: the field month to date under each person', (t) async {
    final h = await open(t, '/admin/targets');
    await t.tap(find.text('দৈনিক (মাঠ)'));
    await settle(t);
    expect(find.byKey(const Key('admin-target-fos-u-fs-021')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^মাঠ, মাসের এ পর্যন্ত: .*')), findsWidgets);
    await close(t, h);
  });

  testWidgets('HR & salary: the target as bars with the ERP time', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021/hr?name=Sajib');
    await t.ensureVisible(find.byKey(const Key('admin-hr-target')));
    expect(find.descendant(of: find.byKey(const Key('admin-hr-target')), matching: find.byType(LinearProgressIndicator)), findsNWidgets(2));
    expect(find.byKey(const Key('admin-hr-target-erp-time')), findsOneWidget);
    await close(t, h);
  });
}
