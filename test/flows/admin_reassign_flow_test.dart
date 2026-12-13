import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';

import 'helpers.dart';

/// FR-M-138: moving a staff member's customers to another from the Admin tab (`POST /assignments/bulk`,
/// assignment.manage). The person's customers with checkboxes and select all, the receiver (active field staff, not
/// the same person), a reason, then a confirmation naming the count and both people; sent once; the server's
/// "moved N, left M" in words; refusals in words.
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
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  const screen = '/admin/staff/u-fs-021/move-customers?name=সজীব আহমেদ';

  Future<void> pickReceiver(WidgetTester t, String id) async {
    await t.tap(find.byKey(const Key('admin-move-to')));
    await settle(t);
    await t.tap(find.byKey(Key('admin-move-pick-$id')));
    await settle(t, rounds: 4);
  }

  Future<void> send(WidgetTester t) async {
    await t.tap(find.byKey(const Key('admin-move-send')));
    await settle(t, rounds: 3);
  }

  Future<void> confirm(WidgetTester t) async {
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
  }

  String errorText(WidgetTester t) => t.widget<Text>(find.byKey(const Key('admin-move-error'))).data!;

  testWidgets('from the staff page: pick customers, the receiver and a reason; the confirmation names the count and both people', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021');
    await t.scrollUntilVisible(find.byKey(const Key('admin-staff-move')), 200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.byKey(const Key('admin-staff-move')));
    await settle(t);
    expect(find.text('সজীব আহমেদ-এর গ্রাহক: 5 জন'), findsOneWidget);
    for (final id in ['c-2001', 'c-2002', 'c-2003', 'c-2004', 'c-2005']) {
      expect(find.byKey(Key('admin-move-c-$id')), findsOneWidget);
    }
    expect(find.text('C-2004 · বাজার এলাকা · বাকি ৳23,000'), findsOneWidget, reason: 'code, area and the balance in taka');

    // Each check says what is missing; nothing is sent.
    await send(t);
    expect(errorText(t), 'অন্তত একজন গ্রাহক বাছুন');
    await t.tap(find.byKey(const Key('admin-move-all')));
    await settle(t, rounds: 2);
    expect(find.text('5 জন গ্রাহক বাছা হয়েছে'), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-move-c-c-2003')));
    await settle(t, rounds: 2);
    expect(find.text('4 জন গ্রাহক বাছা হয়েছে'), findsOneWidget);
    expect(t.widget<CheckboxListTile>(find.byKey(const Key('admin-move-all'))).value, isFalse);
    await send(t);
    expect(errorText(t), 'কার কাছে যাবে, বাছুন');

    await t.tap(find.byKey(const Key('admin-move-to')));
    await settle(t);
    expect(find.byKey(const Key('admin-move-pick-u-fs-021')), findsNothing, reason: 'never the same person');
    expect(find.byKey(const Key('admin-move-pick-u-fs-023')), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-move-pick-u-fs-022')));
    await settle(t, rounds: 4);
    expect(find.text('মিতু আক্তার'), findsOneWidget);
    await t.enterText(find.byKey(const Key('admin-move-reason')), 'ক ');
    await send(t);
    expect(find.text('কমপক্ষে ৩ অক্ষরের কারণ লিখুন।'), findsWidgets);
    expect(h.api.admin.moveBodies, isEmpty, reason: 'nothing is sent before every check passes');

    await t.enterText(find.byKey(const Key('admin-move-reason')), 'এলাকা ভাগ বদল');
    await send(t);
    expect(find.text('গ্রাহক সরাবেন?'), findsOneWidget);
    expect(find.text('4 জন গ্রাহক সজীব আহমেদ থেকে মিতু আক্তার-এর কাছে যাবে'), findsOneWidget, reason: 'the count and both people');
    expect(find.text('কারণ: এলাকা ভাগ বদল'), findsOneWidget);
    await confirm(t);
    expect(h.api.admin.moveBodies, hasLength(1), reason: 'sent once');
    expect(h.api.admin.moveBodies.single, {'userId': 'u-fs-022', 'customerIds': ['c-2001', 'c-2002', 'c-2004', 'c-2005'], 'reason': 'এলাকা ভাগ বদল'});
    expect(find.text('4 জন গ্রাহক সরানো হয়েছে।'), findsOneWidget);
    expect(find.byKey(const Key('admin-move-result')), findsOneWidget);
    // The list is asked again: only the customer left behind is still his.
    expect(find.text('সজীব আহমেদ-এর গ্রাহক: 1 জন'), findsOneWidget);
    expect(find.byKey(const Key('admin-move-c-c-2003')), findsOneWidget);
    expect(find.byKey(const Key('admin-move-c-c-2001')), findsNothing);
    expect(find.text('0 জন গ্রাহক বাছা হয়েছে'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('the server moves some and leaves others: both said in words; filter and select all of the filtered', (t) async {
    final h = await open(t, screen, before: (h) => h.api.admin.moveOutOfScope.add('c-2005'));
    await t.enterText(find.byKey(const Key('admin-move-filter')), 'জামাল');
    await settle(t, rounds: 2);
    expect(find.byKey(const Key('admin-move-c-c-2001')), findsNothing);
    await t.tap(find.byKey(const Key('admin-move-all')));
    await settle(t, rounds: 2);
    expect(find.text('1 জন গ্রাহক বাছা হয়েছে'), findsOneWidget, reason: 'select all takes the rows shown');
    await t.enterText(find.byKey(const Key('admin-move-filter')), '');
    await settle(t, rounds: 2);
    await t.tap(find.byKey(const Key('admin-move-c-c-2004')));
    await pickReceiver(t, 'u-fs-023');
    await t.enterText(find.byKey(const Key('admin-move-reason')), 'ছুটিতে আছেন');
    await send(t);
    expect(find.text('2 জন গ্রাহক সজীব আহমেদ থেকে নাঈম ইসলাম-এর কাছে যাবে'), findsOneWidget);
    await confirm(t);
    expect(h.api.admin.moveBodies.single['customerIds'], ['c-2004', 'c-2005'], reason: 'in the order of the list');
    expect(find.text('1 জন গ্রাহক সরানো হয়েছে। 1 জন সরানো হয়নি: তাঁরা আগেই ওই কর্মীর ছিলেন, বা আপনার এলাকার বাইরে।'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('refusals in words (409, 422, a 403 after the snapshot); the pick stays for another try', (t) async {
    final h = await open(t, screen, before: (h) => h.api.admin.moveRefusal = (status: 409, rule: 'CONFLICT'));
    await t.tap(find.byKey(const Key('admin-move-c-c-2001')));
    await pickReceiver(t, 'u-fs-022');
    await t.enterText(find.byKey(const Key('admin-move-reason')), 'এলাকা বদল');
    await send(t);
    await confirm(t);
    expect(find.byKey(const Key('admin-decision-failed')), findsOneWidget);
    expect(find.text('এর মধ্যে এই গ্রাহকদের দায়িত্ব বদলে গেছে। তালিকা আবার দেখে নিন।'), findsOneWidget);
    await t.tap(find.text('ঠিক আছে'));
    await settle(t, rounds: 3);
    expect(find.text('1 জন গ্রাহক বাছা হয়েছে'), findsOneWidget, reason: 'the pick is kept');

    h.api.admin.moveRefusal = (status: 422, rule: 'CUSTOMER_LOCKED');
    await send(t);
    await confirm(t);
    expect(find.text('সার্ভার গ্রহণ করেনি: CUSTOMER_LOCKED'), findsOneWidget);
    await t.tap(find.text('ঠিক আছে'));
    await settle(t, rounds: 3);

    h.api.admin.denied.add('assignment.manage');
    await send(t);
    await confirm(t);
    expect(find.text('এটি দেখার বা করার অনুমতি আপনার নেই।'), findsOneWidget);
    await t.tap(find.text('ঠিক আছে'));
    await settle(t, rounds: 3);
    expect(h.api.admin.decisions, isEmpty, reason: 'nothing moved');
    expect(h.api.admin.customerOwners['c-2001'], 'u-fs-021');
    await close(t, h);
  });

  testWidgets('cancelling the confirmation sends nothing', (t) async {
    final h = await open(t, screen);
    await t.tap(find.byKey(const Key('admin-move-all')));
    await pickReceiver(t, 'u-fs-022');
    await t.enterText(find.byKey(const Key('admin-move-reason')), 'এলাকা বদল');
    await send(t);
    await t.tap(find.text('বাতিল'));
    await settle(t, rounds: 3);
    expect(h.api.admin.moveBodies, isEmpty);
    await close(t, h);
  });

  testWidgets('a person with no customers says so', (t) async {
    final h = await open(t, '/admin/staff/u-fs-023/move-customers?name=নাঈম ইসলাম');
    expect(find.byKey(const Key('admin-move-empty')), findsOneWidget);
    expect(find.text('নাঈম ইসলাম-এর গ্রাহক: 0 জন'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('without assignment.manage: no entry on the staff page, the screen says no permission and asks nothing', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021', before: (h) => h.api.admin.denied.add('assignment.manage'));
    expect(find.byKey(const Key('admin-staff-card')), findsOneWidget);
    expect(find.byKey(const Key('admin-staff-move')), findsNothing);
    h.read(routerProvider).go(screen);
    await settle(t);
    expect(find.text('এটি দেখার বা করার অনুমতি আপনার নেই।'), findsOneWidget);
    expect(h.api.requestLog.where((r) => r.startsWith('GET /customers')), isEmpty);
    await close(t, h);
  });
}
