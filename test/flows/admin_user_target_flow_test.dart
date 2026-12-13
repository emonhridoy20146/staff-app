import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';

import 'helpers.dart';

/// FR-M-139: one staff member's daily field target in the Admin tab (contract 1.10.0). From the daily tab of
/// Targets: today's target (personal or the branch default), the history newest first; with target.manage "Set
/// target" (money keypad, visits, a start day of today or later, a reason) and "Use the branch default", each
/// confirmed first naming the person, the amount and the visits. Refusals in words.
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
    t.view.physicalSize = const Size(412, 2000) * 2;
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

  Future<void> fill(WidgetTester t, {String? amount, String? visits, String? reason}) async {
    if (amount != null) await t.enterText(find.byKey(const Key('admin-utarget-amount')), amount);
    if (visits != null) await t.enterText(find.byKey(const Key('admin-utarget-visits')), visits);
    if (reason != null) await t.enterText(find.byKey(const Key('admin-utarget-reason')), reason);
    await t.pump();
  }

  Future<void> save(WidgetTester t) async {
    await t.tap(find.byKey(const Key('admin-utarget-save')));
    await settle(t, rounds: 3);
  }

  const mitu = '/admin/targets/daily/u-fs-022?name=মিতু আক্তার';

  testWidgets("from the daily tab: today's target, whose it is, the branch default and the history", (t) async {
    final h = await open(t, '/admin/targets');
    await t.tap(find.text('দৈনিক (মাঠ)'));
    await settle(t);
    await t.tap(find.byKey(const Key('admin-target-u-fs-021')));
    await settle(t);
    expect(textOf(t, 'admin-utarget-today'), '৳50,000 · 25টি ভিজিট');
    expect(find.descendant(of: find.byKey(const Key('admin-utarget-source')), matching: find.text('ব্যক্তিগত')), findsOneWidget);
    expect(textOf(t, 'admin-utarget-default'), 'শাখার লক্ষ্য: ৳40,000 · 20টি ভিজিট');
    expect(find.byKey(const Key('admin-utarget-h-0')), findsOneWidget);
    expect(find.textContaining('নতুন বাজার যোগ হয়েছে'), findsOneWidget, reason: 'the reason is in the history');
    expect(find.byKey(const Key('admin-utarget-clear')), findsOneWidget, reason: 'a personal target can go back to the branch default');
    expect(h.api.requestLog.where((r) => r == 'GET /targets/users/u-fs-021/history'), isNotEmpty);
    await close(t, h);
  });

  testWidgets('set a target: checks in words, a confirmation naming the person, amount and visits, then the new target', (t) async {
    final h = await open(t, mitu);
    expect(find.descendant(of: find.byKey(const Key('admin-utarget-source')), matching: find.text('ব্রাঞ্চের ডিফল্ট')), findsOneWidget);
    expect(find.byKey(const Key('admin-utarget-clear')), findsNothing, reason: 'already on the branch default');
    expect(find.byKey(const Key('admin-utarget-history-empty')), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-utarget-set')));
    await settle(t, rounds: 4);
    expect(t.widget<TextField>(find.byKey(const Key('admin-utarget-amount'))).controller!.text, '40000', reason: "prefilled with today's target");

    await fill(t, amount: '৫০০০.৫০০', visits: '25', reason: 'নতুন এলাকা');
    await save(t);
    expect(find.text('টাকার অঙ্ক ঠিকমতো লিখুন (০ বা বেশি)'), findsOneWidget);
    await fill(t, amount: '৫,৫০০.৫০', visits: '101');
    await save(t);
    expect(find.text('০ থেকে 100 এর মধ্যে ভিজিটের সংখ্যা লিখুন'), findsOneWidget);
    await fill(t, visits: '২২', reason: 'না');
    await save(t);
    expect(find.text('৩ থেকে ৩০০ অক্ষরের কারণ লিখুন।'), findsOneWidget);
    expect(h.api.admin.userTargetBodies, isEmpty, reason: 'nothing is sent before every check passes');

    await fill(t, reason: 'নতুন এলাকা পেয়েছেন');
    await save(t);
    expect(find.text('মিতু আক্তার-এর দৈনিক লক্ষ্য ঠিক করবেন?'), findsOneWidget, reason: 'the person');
    expect(find.text('প্রতিদিন ৳5,500.50 আদায় ও 22টি ভিজিট'), findsOneWidget, reason: 'the amount and the visits');
    expect(find.text('15 নভেম্বর থেকে'), findsOneWidget, reason: 'today, from the app clock');
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    expect(h.api.admin.userTargetBodies.single, {'amountPoisha': 550050, 'visits': 22, 'reason': 'নতুন এলাকা পেয়েছেন', 'id': 'u-fs-022', 'kind': 'set'});
    expect(find.byKey(const Key('admin-utarget-sheet')), findsNothing, reason: 'the sheet closes');
    expect(textOf(t, 'admin-utarget-today'), '৳5,500.50 · 22টি ভিজিট');
    expect(find.descendant(of: find.byKey(const Key('admin-utarget-source')), matching: find.text('ব্যক্তিগত')), findsOneWidget);
    expect(find.byKey(const Key('admin-utarget-h-0')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('a refusal is said in words and the sheet stays (TARGET_IN_PAST, then a server error)', (t) async {
    final h = await open(t, mitu, before: (h) => h.api.admin.userTargetRefusal = 'TARGET_IN_PAST');
    await t.tap(find.byKey(const Key('admin-utarget-set')));
    await settle(t, rounds: 4);
    await fill(t, reason: 'নতুন এলাকা');
    await save(t);
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    expect(find.byKey(const Key('admin-decision-failed')), findsOneWidget);
    expect(find.text('আজকের আগের দিনের লক্ষ্য বদলানো যায় না। আজ বা পরের কোনো দিন থেকে দিন।'), findsOneWidget);
    await t.tap(find.text('ঠিক আছে'));
    await settle(t, rounds: 3);
    expect(find.byKey(const Key('admin-utarget-sheet')), findsOneWidget, reason: 'nothing lost; try again');
    expect(h.api.admin.decisions, isEmpty);
    await close(t, h);
  });

  testWidgets('back to the branch default: confirmed with the default and a reason', (t) async {
    final h = await open(t, '/admin/targets/daily/u-fs-021?name=সজীব আহমেদ');
    await t.tap(find.byKey(const Key('admin-utarget-clear')));
    await settle(t, rounds: 3);
    expect(find.text('শাখার লক্ষ্যে ফেরাবেন?'), findsOneWidget);
    expect(find.text('সজীব আহমেদ'), findsWidgets);
    expect(find.text('শাখার লক্ষ্য: ৳40,000 · 20টি ভিজিট'), findsWidgets);
    await t.enterText(find.byKey(const Key('admin-decision-reason')), 'না');
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t, rounds: 3);
    expect(find.text('৩ থেকে ৩০০ অক্ষরের কারণ লিখুন।'), findsOneWidget);
    await t.enterText(find.byKey(const Key('admin-decision-reason')), 'বাজার আবার আগের মতো');
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    expect(h.api.admin.decisions, ['target-clear u-fs-021 2026-11-15']);
    expect(textOf(t, 'admin-utarget-today'), '৳40,000 · 20টি ভিজিট');
    expect(find.descendant(of: find.byKey(const Key('admin-utarget-source')), matching: find.text('ব্রাঞ্চের ডিফল্ট')), findsOneWidget);
    expect(t.widget<ListTile>(find.byKey(const Key('admin-utarget-h-0'))).title, isA<Text>().having((x) => x.data, 'data', 'শাখার লক্ষ্যে ফেরানো'), reason: 'newest first');
    expect(find.byKey(const Key('admin-utarget-clear')), findsNothing);
    await close(t, h);
  });

  testWidgets('a target set for a later day is shown ahead; today still has the old one', (t) async {
    final h = await open(t, mitu, before: (h) {
      h.api.admin.userTargetChanges.add({
        'id': 'tc-9', 'userId': 'u-fs-022', 'branchId': 'br-01', 'kind': 'set', 'amountPoisha': 6000000, 'visits': 30, //
        'effectiveFrom': '2026-11-20', 'reason': 'মাসের শেষ', 'setBy': {'id': 'u-sa-001', 'name': 'অফিস'}, 'setAt': '2026-11-15T03:00:00Z',
      });
    });
    expect(textOf(t, 'admin-utarget-today'), '৳40,000 · 20টি ভিজিট');
    expect(find.text('20 নভেম্বর থেকে নতুন লক্ষ্য: ৳60,000 · 30টি ভিজিট'), findsOneWidget);
    expect(find.textContaining('সামনে চালু হবে'), findsOneWidget);
    expect(find.byKey(const Key('admin-utarget-clear')), findsOneWidget, reason: 'the later personal target can be withdrawn');
    await close(t, h);
  });

  testWidgets('without target.manage: the target and history, no set or clear; without target.view no screen', (t) async {
    var h = await open(t, '/admin/targets/daily/u-fs-021?name=সজীব আহমেদ', before: (h) => h.api.admin.denied.add('target.manage'));
    expect(find.byKey(const Key('admin-utarget-current')), findsOneWidget);
    expect(find.byKey(const Key('admin-utarget-h-0')), findsOneWidget);
    expect(find.byKey(const Key('admin-utarget-set')), findsNothing);
    expect(find.byKey(const Key('admin-utarget-clear')), findsNothing);
    await close(t, h);

    h = await open(t, '/admin/targets/daily/u-fs-021', before: (h) => h.api.admin.denied.add('target.view'));
    expect(find.byKey(const Key('admin-utarget-current')), findsNothing);
    expect(find.text('এটি দেখার বা করার অনুমতি আপনার নেই।'), findsOneWidget);
    expect(h.api.requestLog.where((r) => r.contains('/targets/users/')), isEmpty);
    await close(t, h);
  });
}
