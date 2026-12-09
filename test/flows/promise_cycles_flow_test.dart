import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/permissions/permission_service.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/features/promises/promises.dart';
import 'package:staff_app/features/today/today.dart';

import 'helpers.dart';

/// FR-M-086 (owner request 2026-11-30, contract 1.54.0, master FR-PRM-007): the broken list from the customers'
/// promise cycles, on Home (filter, summary count, card, the Promise button and its badge), the Promise screen
/// with its tabs, the customer page's Promise history and the full history screen. Fake server, no network.
///
/// The demo data: c-1013 broke two promises (the latest nine days ago), c-1017 kept part of the latest one;
/// c-1001…c-1005 have an open promise for today.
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

  Future<Harness> start(WidgetTester t, {Size size = const Size(1000, 6400), Future<void> Function(Harness h)? setup}) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    // Before the app starts: a write while the start-up sync holds the database would wait forever.
    if (setup != null) await t.runAsync(() => setup(h));
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t, rounds: 12);
    return h;
  }

  String location(Harness h) => h.read(routerProvider).routerDelegate.currentConfiguration.last.matchedLocation;

  testWidgets('Home: one broken list behind the filter, the count and the Promise button badge; no list on Home', (t) async {
    final h = await start(t);
    final broken = h.read(brokenPromiseCustomersProvider).value!;
    // Newest break first: the partial one broke four days ago, the other nine.
    expect([for (final c in broken) c.id], ['c-1017', 'c-1013']);
    final w = h.read(homeWorkProvider).value!;
    expect(w.count(HomeFilter.brokenPromise), 2);
    expect({for (final c in w.brokenPromise) c.id}, {'c-1013', 'c-1017'});

    // Quick actions: Promise leads the grid with the red badge; Leave moved to the bench (still nine, full rows).
    final grid = find.byKey(const Key('quick-grid'));
    List<String> ids() => [for (final e in find.descendant(of: grid, matching: find.byType(InkWell)).evaluate()) (e.widget.key! as ValueKey<String>).value];
    expect(ids(), ['quick-promises', 'quick-attendance', 'quick-today-work', 'quick-deposit', 'quick-tasks', 'quick-notices', 'quick-requests', 'quick-prospects', 'quick-performance']);
    final cell = find.byKey(const ValueKey('quick-promises'));
    expect(find.descendant(of: cell, matching: find.byType(Badge)), findsOneWidget);
    expect(t.widget<Badge>(find.descendant(of: cell, matching: find.byType(Badge))).isLabelVisible, isTrue);
    expect(find.descendant(of: cell, matching: find.text('2')), findsOneWidget);
    expect(t.getSize(cell).height, greaterThanOrEqualTo(48));
    expect(find.bySemanticsLabel(RegExp('Promise.*2')), findsWidgets);

    // The broken-promise count of the work counts picks the filter.
    final kpi = find.byKey(const Key('home-kpi-broken'));
    expect(find.descendant(of: kpi, matching: find.text('2')), findsOneWidget);
    expect(t.getSize(kpi).height, greaterThanOrEqualTo(48));
    await t.tap(kpi);
    await settle(t);
    expect(h.read(homeFilterProvider), HomeFilter.brokenPromise);

    // Owner request 2026-12-09: no broken list (and no follow-up buttons) on Home; the Promise button opens them.
    expect(find.byType(PromiseFollowUpButton), findsNothing);
    expect(find.text('ভাঙা প্রতিশ্রুতি: ফলো-আপ করুন'), findsNothing);
    // The count brought the list up; back to the top for the shortcuts.
    t.state<ScrollableState>(find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first).position.jumpTo(0);
    await settle(t);
    await t.tap(find.byKey(const Key('quick-promises')));
    await settle(t);
    expect(location(h), '/promises');
    // The broken tab carries the follow-up action on each row, and the screen has "New promise".
    expect(find.byType(PromiseFollowUpButton), findsNWidgets(2));
    expect(find.byKey(const ValueKey('promise-follow-up-c-1013')), findsOneWidget);
    expect(t.getSize(find.byKey(const ValueKey('promise-follow-up-c-1013'))).height, greaterThanOrEqualTo(48));
    expect(find.byKey(const Key('promise-new')), findsOneWidget);
    expect(t.takeException(), isNull);
    await finish(t, h);
  });

  testWidgets('Promise screen: tabs with counts; broken rows say days, ×N, who and paid of promised; a row opens the customer', (t) async {
    final h = await start(t, size: const Size(412, 1600));
    h.read(routerProvider).go('/promises');
    await settle(t);
    final lists = h.read(promiseListsProvider).value!;
    expect([lists.broken.length, lists.today.length], [2, 5]);
    expect(find.text('ভাঙা 2'), findsOneWidget);
    expect(find.text('আজ 5'), findsOneWidget);
    expect(lists.all.length, 7);
    expect(find.text('সব 7'), findsOneWidget);

    final c13 = find.byKey(const ValueKey('promise-row-c-1013'));
    final c17 = find.byKey(const ValueKey('promise-row-c-1017'));
    expect(t.getTopLeft(c17).dy, lessThan(t.getTopLeft(c13).dy), reason: 'newest break first');
    expect(find.descendant(of: c13, matching: find.text('ভেঙেছে ×2 · 9 দিন')), findsOneWidget);
    expect(find.descendant(of: c17, matching: find.textContaining('আংশিক')), findsOneWidget);
    expect(find.descendant(of: c17, matching: find.textContaining('4 দিন')), findsOneWidget);
    // Owner request 2026-12-03: the signed-in user's own promise says "আমি".
    expect(find.descendant(of: c13, matching: find.textContaining('আমি')), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('promise-tab-today')));
    await settle(t);
    expect(find.byKey(const ValueKey('promise-row-c-1001')), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('promise-tab-broken')));
    await settle(t);
    await t.tap(c13);
    await settle(t);
    expect(location(h), '/customers/c-1013');
    expect(t.takeException(), isNull);
    await finish(t, h);
  });

  testWidgets('a new promise takes the customer out of the broken list at once, offline; the row shows it open', (t) async {
    final h = await start(t, setup: (h) async {
      h.api.offline = true;
      await h.read(promiseServiceProvider).record(customerId: 'c-1013', date: '2026-11-18', amountPoisha: 100000, reminderTitle: 'r', reminderBody: 'r');
    });
    expect([for (final c in h.read(brokenPromiseCustomersProvider).value!) c.id], ['c-1017']);
    final cell = find.byKey(const ValueKey('quick-promises'));
    expect(find.descendant(of: cell, matching: find.text('1')), findsOneWidget);
    final c = h.read(brokenPromiseCustomersProvider).value!;
    expect(c, hasLength(1));
    expect(t.takeException(), isNull);
    await finish(t, h);
  });

  testWidgets('customer page: Promise history with the month line and the latest; See all opens the full history from the server', (t) async {
    final h = await start(t, size: const Size(412, 2400));
    h.api.addServerPromise({
      'id': 'srv-p1', 'customerId': 'c-1013', 'status': 'broken', 'createdDate': '2026-11-03', 'promisedDate': '2026-11-06', 'promisedAmountPoisha': 150000,
      'paidTowardsPoisha': 0, 'createdByName': 'রাকিব হাসান', 'attempt': 2, 'followUpOf': 'srv-p0', 'createdAt': '2026-11-03T05:00:00.000Z', 'note': 'ধান কাটার পরে',
    });
    h.api.addServerPromise({
      'id': 'srv-p0', 'customerId': 'c-1013', 'status': 'broken', 'createdDate': '2026-10-20', 'promisedDate': '2026-10-25', 'promisedAmountPoisha': 200000,
      'paidTowardsPoisha': 0, 'createdByName': 'সজীব আহমেদ', 'attempt': 1, 'createdAt': '2026-10-20T05:00:00.000Z',
    });
    h.read(routerProvider).go('/customers/c-1013');
    await settle(t);
    final section = find.byKey(const Key('promise-history-section'), skipOffstage: false);
    await t.scrollUntilVisible(section, 300, scrollable: find.byType(Scrollable).first);
    await settle(t);
    expect(find.descendant(of: section, matching: find.text('এই মাসে 1 promise · 1 ভাঙা')), findsOneWidget);
    expect(find.descendant(of: section, matching: find.text('ভেঙেছে ×2 · 9 দিন')), findsOneWidget);
    final all = find.byKey(const Key('promise-history-all'));
    expect(t.getSize(all).height, greaterThanOrEqualTo(48));
    await t.ensureVisible(all);
    await t.tap(all);
    await settle(t);
    expect(location(h), '/promises/history/c-1013');
    expect(h.api.requestLog, contains('GET /customers/c-1013/promise-history'), reason: 'the 1.64.0 history with who paid');
    expect(find.byKey(const ValueKey('promise-history-srv-p1')), findsOneWidget);
    expect(find.byKey(const ValueKey('promise-history-srv-p0')), findsOneWidget);
    expect(find.textContaining('চেষ্টা 2'), findsOneWidget);
    expect(find.text('ধান কাটার পরে'), findsOneWidget);
    expect(find.textContaining('সজীব আহমেদ'), findsOneWidget);

    // Offline: the banner says so and what the phone knows stays on screen.
    h.api.offline = true;
    final indicator = find.byType(RefreshIndicator);
    await t.runAsync(() => t.widget<RefreshIndicator>(indicator.first).onRefresh());
    await settle(t);
    expect(find.textContaining('ইন্টারনেট নেই'), findsOneWidget);
    expect(t.takeException(), isNull);
    await finish(t, h);
  });

  testWidgets('row marker: broken red with ×N, partial amber, paid after the open promise; turned off with promises', (t) async {
    final h = await start(t, setup: (h) async {
      // Paid after the open promise was made (e.g. today's part payment): green tick and clock, "Paid · promise open".
      h.api.setPromiseCycle('c-1002', {
        'state': 'open', 'breakCount': 0, 'paidAfterLatestPromise': true,
        'latest': {'id': 'pr-1', 'status': 'open', 'createdDate': '2026-11-12', 'promisedDate': '2026-11-15', 'promisedAmountPoisha': 50000, 'paidTowardsPoisha': 0},
        'month': {'month': '2026-11', 'made': 1, 'kept': 0, 'partial': 0, 'broken': 0},
      });
      await h.read(syncEngineProvider).syncNow();
    });
    await t.tap(find.text('গ্রাহক').last);
    await settle(t);
    expect(find.byKey(const ValueKey('promise-mark-broken')), findsWidgets);
    expect(find.byKey(const ValueKey('promise-mark-partial')), findsWidgets);
    expect(find.byKey(const ValueKey('promise-mark-paidPromiseOpen')), findsOneWidget);
    expect(t.takeException(), isNull);
    // Promises off for this user: no button, no filter, no count.
    final a = h.read(accessProvider);
    h.read(accessProvider.notifier).set(flags: {...a.flags, 'module.promises': false});
    await settle(t);
    expect(h.read(homeFiltersProvider).contains(HomeFilter.brokenPromise), isFalse);
    await finish(t, h);
  });
}
