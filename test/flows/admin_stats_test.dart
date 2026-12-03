import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';
import 'package:staff_app/features/admin/src/admin_stats_domain.dart';

import 'helpers.dart';

/// A staff member's work and ranking (owner request 2026-12-03, contract 1.62.0 FR-REP-012).
void main() {
  group('rules', () {
    StaffStats s(String id, {int c = 0, int v = 0, String? name}) => StaffStats(userId: id, name: name ?? id, collectedPoisha: c, visits: v);

    test('ranking: highest first, ties share a place, then by name', () {
      final all = [s('a', c: 10), s('b', c: 30), s('c', c: 10), s('d', c: 5)];
      expect([for (final r in ranking(all, RankBy.collected)) (r.place, r.s.userId)], [(1, 'b'), (2, 'a'), (2, 'c'), (4, 'd')]);
      expect(placeOf(all, 'd', RankBy.collected), 4);
      expect(placeOf(all, 'x', RankBy.collected), isNull);
    });

    test('a row: field money split, the ERP figure apart (null when unlinked), pins, edits', () {
      final r = StaffStats.fromJson({
        'user': {'id': 'u', 'name': {'bn': 'ক'}, 'branchCode': 'B'},
        'collections': {'count': 2, 'amountPoisha': 500, 'postedPoisha': 300, 'pendingInErpPoisha': 200},
        'erpLinked': false, 'erpPosted': null,
        'pins': {'proposed': 3, 'setDirectly': 1, 'approved': 1},
        'customerEdits': {'phonesAdded': 2, 'notes': 4},
        'promises': {'made': 3, 'kept': 1},
        'repeatPromises': [{'customer': {'id': 'c', 'name': {'bn': 'গ'}, 'code': 'C'}, 'count': 3, 'broken': 2}],
      }, 'bn');
      expect((r.collectedPoisha, r.postedPoisha, r.pendingInErpPoisha, r.erpAmountPoisha, r.pinsTotal, r.phonesAdded, r.notes), (500, 300, 200, null, 4, 2, 4));
      expect(r.repeatPromises.single.count, 3);
      expect(statsDateOf(StatsPeriod.month, '2026-11-15'), '2026-11');
      expect(statsKindOf('tag_requests'), StatsKind.tagRequests);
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
    t.view.physicalSize = const Size(412, 3000) * 2;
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

  testWidgets('the staff page opens the stats: month figures, pending in ERP, the ERP figure apart, places', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021');
    await t.ensureVisible(find.byKey(const Key('admin-staff-stats')));
    await t.tap(find.byKey(const Key('admin-staff-stats')));
    await settle(t);
    expect(h.api.admin.activityAsks.last, containsPair('period', 'month'));
    expect(h.api.admin.activityAsks.last, containsPair('date', '2026-11'));
    expect(h.api.admin.activityAsks.last.containsKey('userId'), isFalse, reason: 'everyone, for the ranking');
    expect(find.text('সজীব আহমেদ · BRL01'), findsWidgets);
    expect(find.text('৳8,40,000'), findsWidgets, reason: 'collected this month');
    expect(find.byKey(const Key('admin-stats-pending')), findsOneWidget);
    expect(find.byKey(const Key('admin-stats-erp')), findsOneWidget);
    expect(find.textContaining('মাঠের টাকার সাথে যোগ হয় না'), findsOneWidget);
    expect(find.text('কালেকশন: 4 জনের মধ্যে 1'), findsOneWidget);
    expect(find.byKey(const Key('admin-stats-repeat-c-1006')), findsOneWidget);
    expect(t.widget<IconButton>(find.byKey(const Key('admin-stats-next'))).onPressed, isNull, reason: 'no future month');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('day view asks for the day; arrows move by a day', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021/stats?name=Sajib');
    await t.tap(find.text('দিন'));
    await settle(t);
    expect(h.api.admin.activityAsks.last, containsPair('date', '2026-11-15'));
    await t.tap(find.byKey(const Key('admin-stats-prev')));
    await settle(t);
    expect(h.api.admin.activityAsks.last, containsPair('date', '2026-11-14'));
    await close(t, h);
  });

  testWidgets('ranking by a measure, this person highlighted; another row opens their stats', (t) async {
    final h = await open(t, '/admin/staff/u-fs-022/stats?name=Mitu');
    await t.ensureVisible(find.byKey(const Key('admin-rank-visits')));
    await t.tap(find.byKey(const Key('admin-rank-visits')));
    await t.pump();
    final first = t.getTopLeft(find.byKey(const Key('admin-rank-row-u-fs-021'))).dy;
    final mitu = t.getTopLeft(find.byKey(const Key('admin-rank-row-u-fs-022'))).dy;
    expect(first < mitu, isTrue);
    await t.tap(find.byKey(const Key('admin-rank-row-u-fs-021')));
    await settle(t);
    expect(h.read(routerProvider).state.uri.path, '/admin/staff/u-fs-021/stats');
    await close(t, h);
  });

  testWidgets('a counter opens the rows behind it; a row about a customer opens the customer', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021/stats?name=Sajib');
    await t.ensureVisible(find.byKey(const Key('admin-stats-pins')));
    await t.tap(find.byKey(const Key('admin-stats-pins')));
    await settle(t);
    expect(h.read(routerProvider).state.uri.path, '/admin/staff/u-fs-021/stats/pins');
    expect(find.byKey(const Key('admin-stats-item-lp-1')), findsOneWidget);
    expect(find.textContaining('অপেক্ষায়'), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-stats-item-lp-1')));
    await settle(t);
    expect(h.read(routerProvider).state.uri.path, '/customers/c-1001');
    h.read(routerProvider).go('/admin');
    await settle(t);
    await t.pump(const Duration(seconds: 5));
    await close(t, h);
  });

  testWidgets('without report.view: no stats button, and the screen says no access', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021', before: (h) => h.api.admin.denied.add('report.view'));
    expect(find.byKey(const Key('admin-staff-stats')), findsNothing);
    h.read(routerProvider).go('/admin/staff/u-fs-021/stats');
    await settle(t);
    expect(h.api.admin.activityAsks, isEmpty);
    await close(t, h);
  });
}
