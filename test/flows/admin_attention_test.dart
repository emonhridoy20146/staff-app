import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';
import 'package:staff_app/features/admin/src/admin_ops_domain.dart';

import 'helpers.dart';

/// Needs attention with context and promises by customer (owner request 2026-12-03, contract 1.62.0).
void main() {
  group('rules', () {
    test('an inbox item reads its type label and context; a tap goes to the customer, else the staff, else the link', () {
      final r = InboxRow.fromJson({
        'id': '1', 'type': 'promise.broken', 'severity': 'high', 'summary': {'en': 'S'}, 'typeLabel': {'en': 'Promise broken'},
        'context': {'staff': {'id': 'u1', 'name': {'en': 'Karim'}, 'branchCode': 'B-03'}, 'customer': {'id': 'c1', 'name': {'en': 'Rahim'}, 'code': 'C-1'}, 'amountPoisha': 200000, 'date': '2026-11-20', 'breakCount': 3},
      }, 'en');
      expect((r.title, r.customer, r.staffBranchCode, r.amountPoisha, r.breakCount, r.hasContext), ('Promise broken', 'Rahim (C-1)', 'B-03', 200000, 3, true));
      expect(inboxRoute(r), '/customers/c1');
      expect(inboxRoute(InboxRow.fromJson({'id': '2', 'type': 't', 'severity': 'low', 'context': {'staff': {'id': 'u9'}}}, 'en')), '/admin/staff/u9');
      expect(inboxRoute(InboxRow.fromJson({'id': '3', 'type': 't', 'severity': 'low', 'link': '/collections/x'}, 'en')), '/admin/collections');
      expect(inboxRoute(InboxRow.fromJson({'id': '4', 'type': 't', 'severity': 'low', 'link': '/users/u5/devices'}, 'en')), '/admin/staff/u5');
      expect(inboxRoute(InboxRow.fromJson({'id': '5', 'type': 't', 'severity': 'low', 'link': '/weird'}, 'en')), isNull);
      final bare = InboxRow.fromJson({'id': '6', 'type': 'x.y', 'severity': 'low'}, 'en');
      expect((bare.title, bare.hasContext), ('x.y', false));
    });

    test('FR-M-164: the maker (1.106.0) and whether someone else follows up', () {
      Map<String, dynamic> item(Map<String, dynamic> ctx) => {'id': '1', 'type': 'promise.broken', 'severity': 'high', 'context': ctx};
      final other = InboxRow.fromJson(item({'staff': {'id': 'u1', 'name': {'en': 'Karim'}}, 'maker': {'id': 'o1', 'name': {'en': 'Rina'}, 'branchCode': 'B-01'}}), 'en');
      expect((other.makerId, other.makerName, other.makerBranchCode, other.hasMaker, other.followUpByOther), ('o1', 'Rina', 'B-01', true, true));
      final same = InboxRow.fromJson(item({'staff': {'id': 'u1', 'name': {'en': 'Karim'}}, 'maker': {'id': 'u1', 'name': {'en': 'Karim'}}}), 'en');
      expect((same.hasMaker, same.followUpByOther), (true, false), reason: 'one person: shown once, as the maker');
      final old = InboxRow.fromJson(item({'staff': {'id': 'u1', 'name': {'en': 'Karim'}}}), 'en');
      expect((old.hasMaker, old.followUpByOther), (false, false), reason: 'raised before 1.106.0: the staff member as before');
    });

    test('snooze: an hour on; tomorrow or in three days at 09:00 Dhaka (03:00 UTC), month ends included', () {
      final now = DateTime.utc(2026, 11, 30, 17, 30); // 23:30 Dhaka on 30 Nov
      expect(snoozeUntil(SnoozeFor.hour, now, '2026-11-30'), DateTime.utc(2026, 11, 30, 18, 30));
      expect(snoozeUntil(SnoozeFor.tomorrow, now, '2026-11-30'), DateTime.utc(2026, 12, 1, 3));
      expect(snoozeUntil(SnoozeFor.threeDays, now, '2026-12-30'), DateTime.utc(2027, 1, 2, 3));
    });

    test('broken promises by customer: staff list or one staff, totals', () {
      final r = brokenReportOf({
        'from': '2026-10-17', 'to': '2026-11-15', 'totals': {'customers': 1, 'broken': 2, 'partiallyKept': 1}, 'truncated': false,
        'items': [
          {'customer': {'id': 'c', 'name': {'bn': 'ক'}, 'code': 'C', 'breakCount': 5}, 'staff': {'id': 's', 'name': {'bn': 'স'}}, 'broken': 2, 'partiallyKept': 1, 'promisedPoisha': 9, 'paidTowardsPoisha': 1, 'lastPromisedDate': '2026-11-01'},
        ],
      }, 'bn');
      expect((r.customers, r.items.single.total, r.items.single.breakCountAllTime, r.items.single.staff.single.name), (1, 3, 5, 'স'));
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
    await t.pump(const Duration(milliseconds: 400));
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('inbox: the type in words and who / what / how much / how often on the row', (t) async {
    final h = await open(t, '/admin/inbox');
    expect(find.text('কথা রাখেননি'), findsOneWidget);
    expect(find.text('collection.conflict'), findsNothing);
    final line = t.widget<Text>(find.byKey(const Key('admin-inbox-context-ib-3'))).data!;
    // FR-M-164 (contract 1.106.0): who recorded the promise, then who follows it up (the assignee, someone else).
    expect(line, 'Promise করেছেন রিনা অফিস · BRL01 · দেখবেন সজীব আহমেদ · BRL01 · হাসান আলী (C-1006) · ৳3,000, 12 নভেম্বর এ দেওয়ার কথা · 3 বার কথা রাখেননি');
    // An item without a maker (raised before 1.106.0, or not a promise) shows the staff member as before.
    expect(t.widget<Text>(find.byKey(const Key('admin-inbox-context-ib-2'))).data, 'মিতু আক্তার · BRL01');
    await close(t, h);
  });

  testWidgets('inbox sheet: open the customer, or the staff member', (t) async {
    final h = await open(t, '/admin/inbox');
    await t.tap(find.byKey(const Key('admin-inbox-ib-3')));
    await settle(t, rounds: 4);
    expect(find.byKey(const Key('admin-inbox-sheet-ib-3')), findsOneWidget);
    expect(find.text('3 বার কথা রাখেননি'), findsWidgets);
    expect(find.descendant(of: find.byKey(const Key('admin-inbox-maker')), matching: find.text('রিনা অফিস · BRL01')), findsOneWidget);
    expect(find.text('যিনি দেখবেন'), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-inbox-open-staff')));
    await settle(t);
    expect(h.read(routerProvider).state.uri.path, '/admin/staff/u-fs-021');
    await close(t, h);
  });

  testWidgets('snooze until tomorrow 9 AM: the item leaves Open and is under Snoozed', (t) async {
    final h = await open(t, '/admin/inbox');
    await t.tap(find.byKey(const Key('admin-inbox-ib-2')));
    await settle(t, rounds: 4);
    await t.ensureVisible(find.byKey(const Key('admin-snooze-tomorrow')));
    await t.tap(find.byKey(const Key('admin-snooze-tomorrow')));
    await settle(t);
    expect(h.api.admin.snoozes, [('ib-2', '2026-11-16T03:00:00.000Z')]);
    expect(find.byKey(const Key('admin-inbox-ib-2')), findsNothing);
    await t.tap(find.text('পরে দেখব').first);
    await settle(t);
    expect(find.byKey(const Key('admin-inbox-ib-2')), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('promises by customer: who keeps breaking, how often, with which staff', (t) async {
    final h = await open(t, '/admin/promises');
    expect(find.textContaining('3 বার কথা রাখেননি'), findsOneWidget, reason: 'the break count on the broken promise');
    await t.tap(find.text('গ্রাহক অনুযায়ী'));
    await settle(t);
    expect(find.byKey(const Key('admin-broken-totals')), findsOneWidget);
    expect(find.text('হাসান আলী (C-1006)'), findsOneWidget);
    expect(find.textContaining('মোট 6টি'), findsOneWidget);
    expect(find.text('সজীব আহমেদ · BRL01 (3), মিতু আক্তার · BRL01 (1)'), findsOneWidget);
    final first = t.getTopLeft(find.byKey(const Key('admin-broken-c-1006'))).dy;
    final second = t.getTopLeft(find.byKey(const Key('admin-broken-c-1002'))).dy;
    expect(first < second, isTrue, reason: 'largest first, as sent');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('without report.view: no "by customer" switch and no report call', (t) async {
    final h = await open(t, '/admin/promises', before: (h) => h.api.admin.denied.add('report.view'));
    expect(find.byKey(const Key('admin-promises-view')), findsNothing);
    expect(h.api.requestLog.where((r) => r.contains('broken-promises')), isEmpty);
    expect(find.byKey(const Key('admin-promise-pr-b1')), findsOneWidget);
    await close(t, h);
  });
}
