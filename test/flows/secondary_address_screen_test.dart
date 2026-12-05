import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/notifications/push_router.dart';
import 'package:staff_app/core/providers.dart';

import 'helpers.dart';

/// FR-M-101 (contract 1.65.0, FR-CUS-025): both addresses on the customer page and in the list, the add and
/// request sheets, the history, the approvals section and the decided notification. Fake server, no network.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> finish(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await settle(t, rounds: 3);
  }

  Future<Harness> start(WidgetTester t, {Future<void> Function(Harness h)? setup, Size size = const Size(412, 2400)}) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    if (setup != null) await t.runAsync(() => setup(h));
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t, rounds: 12);
    return h;
  }

  String location(Harness h) => h.read(routerProvider).routerDelegate.currentConfiguration.last.matchedLocation;

  testWidgets('staff add the second address offline: the page shows ERP and the new one waiting; the list row shows it too', (t) async {
    final h = await start(t);
    h.read(routerProvider).go('/customers/c-1001');
    await settle(t);
    expect(find.text('ERP'), findsWidgets);
    expect(find.byKey(const Key('detail-address')), findsOneWidget);
    expect(find.byKey(const Key('address-request-edit')), findsNothing, reason: 'nothing to change yet');
    final add = find.byKey(const Key('address-add'));
    expect(t.getSize(add).height, greaterThanOrEqualTo(48));

    h.api.offline = true;
    await t.tap(add);
    await settle(t);
    expect(find.text('দ্বিতীয় ঠিকানা যোগ করুন'), findsOneWidget);
    await t.tap(find.byKey(const Key('address-save')));
    await settle(t);
    expect(find.text('ঠিকানা লিখুন'), findsOneWidget, reason: 'an empty address is not saved');
    await t.enterText(find.byKey(const Key('address-text')), 'পুরান বাজার, মসজিদের পাশে');
    await t.tap(find.byKey(const Key('address-save')));
    await settle(t);
    expect(find.byKey(const Key('detail-secondary-card')), findsOneWidget, reason: 'second address sits in its own bordered card');
    expect(find.byKey(const Key('detail-secondary-address')), findsOneWidget);
    expect(find.text('পুরান বাজার, মসজিদের পাশে'), findsOneWidget);
    expect(find.text('পাঠানোর অপেক্ষায়'), findsOneWidget);
    expect(find.textContaining('যোগ করেছেন: রাকিব হাসান'), findsOneWidget);
    expect(find.byKey(const Key('address-add')), findsNothing, reason: 'one address, not a list');
    expect(find.byKey(const Key('address-request-edit')), findsOneWidget);

    h.api.offline = false;
    unawaited(h.read(syncEngineProvider).syncNow());
    await settle(t, rounds: 20);
    expect(find.text('পাঠানোর অপেক্ষায়'), findsNothing);
    expect(find.textContaining('যোগ করেছেন: রাকিব হাসান · BR01'), findsOneWidget);

    // The customer list finds the customer by it, and the row carries it.
    h.read(routerProvider).go('/customers');
    await settle(t);
    await t.enterText(find.byType(TextField).first, 'মসজিদের');
    await settle(t);
    expect(find.byKey(const ValueKey('row-secondary-c-1001')), findsOneWidget);
    expect(t.takeException(), isNull);
    await finish(t, h);
  });

  testWidgets('asking to remove needs a reason; the request shows under the address with the waiting chip', (t) async {
    final h = await start(t, setup: (h) async {
      h.api.setSecondaryAddress('c-1002', 'স্কুলের পেছনে');
      await h.read(syncEngineProvider).syncNow();
    });
    h.read(routerProvider).go('/customers/c-1002');
    await settle(t);
    expect(find.text('স্কুলের পেছনে'), findsOneWidget);
    expect(find.textContaining('তানভীর ইসলাম · BR01'), findsOneWidget);
    await t.tap(find.byKey(const Key('address-request-remove')));
    await settle(t);
    expect(find.byKey(const Key('address-text')), findsNothing);
    expect(find.byKey(const Key('address-sheet-current')), findsOneWidget);
    await t.enterText(find.byKey(const Key('address-reason')), 'ভুল');
    await t.tap(find.byKey(const Key('address-save')));
    await settle(t);
    expect(find.textContaining('অন্তত 5 অক্ষরে'), findsOneWidget);
    await t.enterText(find.byKey(const Key('address-reason')), 'গ্রাহক এখানে থাকেন না');
    await t.tap(find.byKey(const Key('address-save')));
    await settle(t);
    unawaited(h.read(syncEngineProvider).syncNow());
    await settle(t, rounds: 20);
    expect(find.byKey(const Key('detail-address-pending')), findsOneWidget);
    expect(find.text('মুছে ফেলার অনুরোধ করা হয়েছে'), findsOneWidget);
    expect(find.text('কারণ: গ্রাহক এখানে থাকেন না'), findsOneWidget);
    expect(find.text('অনুমোদনের অপেক্ষায়'), findsWidgets);
    expect(find.byKey(const Key('address-request-edit')), findsNothing, reason: 'one request at a time');

    // History (online) lists the add and the request.
    await t.tap(find.byKey(const Key('address-history')));
    await settle(t);
    expect(location(h), '/customers/c-1002/address-history');
    expect(find.text('মুছে ফেলার অনুরোধ'), findsOneWidget);
    expect(find.text('যোগ করা হয়েছে'), findsOneWidget);
    expect(find.text('অপেক্ষায়'), findsOneWidget);
    expect(t.takeException(), isNull);
    await finish(t, h);
  });

  testWidgets('an approver sees the request in Approvals and approves it; the customer shows the new text', (t) async {
    final h = await start(t, setup: (h) async {
      h.api.admin.enabled = true;
      h.api.setSecondaryAddress('c-1003', 'পুরান ঠিকানা');
      h.api.requestSecondaryAddress('c-1003', text: 'নতুন ঠিকানা, রেল গেটের পাশে', reason: 'বাসা বদলেছে');
      await h.read(syncEngineProvider).syncNow();
    });
    h.read(routerProvider).go('/admin/approvals');
    await settle(t);
    final row = find.byKey(const Key('admin-address-ar-2'), skipOffstage: false);
    await t.scrollUntilVisible(row, 300, scrollable: find.byType(Scrollable).last);
    await settle(t);
    expect(find.descendant(of: row, matching: find.text('নতুন ঠিকানা, রেল গেটের পাশে')), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('এখন: পুরান ঠিকানা')), findsOneWidget);
    expect(find.descendant(of: row, matching: find.textContaining('কারণ: বাসা বদলেছে')), findsOneWidget);
    await t.tap(find.descendant(of: row, matching: find.byType(FilledButton)).first);
    await settle(t);
    await t.tap(find.byType(FilledButton).last);
    await settle(t);
    expect(h.api.addressDecisions, ['approve ar-2']);
    h.read(routerProvider).go('/customers/c-1003');
    await settle(t);
    expect(find.text('নতুন ঠিকানা, রেল গেটের পাশে'), findsOneWidget);
    // An office user changes it directly instead of asking.
    expect(find.byKey(const Key('address-direct-edit')), findsOneWidget);
    expect(find.byKey(const Key('address-request-edit')), findsNothing);
    expect(t.takeException(), isNull);
    await finish(t, h);
  });

  testWidgets('a super admin adds, edits and removes it directly with a reason; it shows as saved, never pending', (t) async {
    final h = await start(t, setup: (h) async {
      h.api.admin.enabled = true;
      h.api.setSecondaryAddress('c-1005', 'স্টাফের দেওয়া ঠিকানা');
      h.api.requestSecondaryAddress('c-1005', text: 'স্টাফের অনুরোধ');
      await h.read(syncEngineProvider).syncNow();
    });
    h.read(routerProvider).go('/customers/c-1005');
    await settle(t);
    // Office keys: edit and remove, labelled so; no request buttons.
    final edit = find.byKey(const Key('address-direct-edit'));
    expect(find.descendant(of: edit, matching: find.text('সম্পাদনা')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('address-direct-remove')), matching: find.text('মুছুন')), findsOneWidget);
    expect(find.byKey(const Key('address-request-edit')), findsNothing);
    expect(find.byKey(const Key('address-request-remove')), findsNothing);
    expect(t.getSize(edit).height, greaterThanOrEqualTo(48));

    await t.tap(edit);
    await settle(t);
    expect(find.text('অনুমোদন ছাড়াই সবার জন্য সঙ্গে সঙ্গে কার্যকর হবে। ইন্টারনেট ছাড়াও করা যায়; অনলাইনে এলে পাঠানো হবে।'), findsOneWidget);
    await t.enterText(find.byKey(const Key('address-text')), 'অফিসের যাচাই করা ঠিকানা');
    await t.tap(find.byKey(const Key('address-save')));
    await settle(t);
    expect(find.textContaining('অন্তত 5 অক্ষরে'), findsOneWidget, reason: 'changing an existing address needs a reason');
    await t.enterText(find.byKey(const Key('address-reason')), 'অফিস যাচাই করেছে');
    await t.tap(find.byKey(const Key('address-save')));
    await settle(t, rounds: 20);
    expect(find.text('অফিসের যাচাই করা ঠিকানা'), findsOneWidget);
    expect(find.byKey(const Key('detail-address-pending')), findsNothing, reason: 'no approval step; the staff request is closed');
    expect(find.text('অনুমোদনের অপেক্ষায়'), findsNothing);
    expect(h.api.addressChanges.where((r) => r['mode'] == 'direct' && r['status'] == 'applied'), hasLength(1));

    await t.tap(find.byKey(const Key('address-direct-remove')));
    await settle(t);
    await t.enterText(find.byKey(const Key('address-reason')), 'গ্রাহক চলে গেছেন');
    await t.tap(find.byKey(const Key('address-save')));
    await settle(t, rounds: 20);
    expect(find.byKey(const Key('detail-secondary-address')), findsNothing);
    // With none left, the office adds one again without a reason.
    expect(find.descendant(of: find.byKey(const Key('address-direct-edit')), matching: find.text('ঠিকানা যোগ করুন')), findsOneWidget);
    expect(t.takeException(), isNull);
    await finish(t, h);
  });

  testWidgets('the decided notification pulls and a tap opens the customer', (t) async {
    final h = await start(t);
    final r = h.read(pushRouterProvider);
    final data = {'type': 'customer.address_request.decided', 'customerId': 'c-1004', 'requestId': 'ar-1', 'decision': 'approve'};
    expect(r.route(data), isTrue);
    expect(r.openRouteFor(data), '/customers/c-1004');
    expect(r.openRouteFor({'type': 'customer.address_request.decided'}), isNull);
    await settle(t);
    await finish(t, h);
  });
}
