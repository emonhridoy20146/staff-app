import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/settings/ui_prefs.dart' show fmtProvider;
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';

import 'package:staff_app/l10n/app_localizations_bn.dart';

import 'helpers.dart';

/// Admin phase 2, operations (FR-M-099): inbox, collections review with void and conflict decisions (amount and
/// customer named before anything is sent, never optimistic), cash, promises, lookup, approvals, staff, targets.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> open(WidgetTester t, String route, {void Function(Harness h)? before, bool admin = true}) async {
    final h = Harness();
    h.api.admin.enabled = admin;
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

  testWidgets('the hub lists the operations and approvals entries', (t) async {
    final h = await open(t, '/admin');
    for (final id in ['inbox', 'collections', 'cash', 'promises', 'lookup', 'approvals', 'staff', 'targets']) {
      await t.scrollUntilVisible(find.byKey(Key('admin-entry-$id')), 200, scrollable: find.byType(Scrollable).last);
      expect(find.byKey(Key('admin-entry-$id')), findsOneWidget, reason: id);
    }
    await close(t, h);
  });

  testWidgets('without the office keys an operations screen asks nothing and says no permission', (t) async {
    final h = await open(t, '/admin/approvals', before: (h) => h.api.admin.denied.addAll(['attendance.manage', 'customer.location.approve', 'tag.approve', 'device.manage', 'customer.address.approve']));
    expect(find.byKey(const Key('admin-error-forbidden')), findsOneWidget);
    expect(h.api.requestLog.where((r) => r.contains('/leave-requests') || r.contains('/devices')), isEmpty);
    await close(t, h);
  });

  testWidgets('field staff hold collection.view, but the operations screens stay closed to them', (t) async {
    final h = await open(t, '/admin/collections', admin: false);
    expect(find.byKey(const Key('admin-error-forbidden')), findsOneWidget);
    expect(h.api.requestLog.where((r) => r.startsWith('GET /collections')), isEmpty);
    await close(t, h);
  });

  testWidgets('collections beyond one page: the server\'s total of the whole day and a note that only the first page is shown (FR-M-123)', (t) async {
    final h = await open(t, '/admin', before: (h) {
      final first = h.api.admin.collections.first;
      for (var i = 0; i < 60; i++) {
        h.api.admin.collections.add({...first, 'id': 'col-x$i', 'status': 'received', 'amountPoisha': 10000, 'method': 'cash'});
      }
    });
    h.read(routerProvider).go('/admin/collections');
    await settle(t);
    String day(Object? at) => DateTime.parse(at! as String).toUtc().add(const Duration(hours: 6)).toIso8601String().substring(0, 10);
    final today = h.clock.businessDate();
    final all = [for (final c in h.api.admin.collections) if (!'${c['status']}'.contains('void') && day(c['recordedAt']) == today) c['amountPoisha'] as int];
    expect(all.length, greaterThan(50));
    expect(find.byKey(const Key('admin-col-more')), findsOneWidget);
    final total = t.widget<Text>(find.byKey(const Key('admin-col-total'))).data!;
    expect(total, contains(h.read(fmtProvider).money(all.fold(0, (a, b) => a + b))), reason: 'not the sum of the 50 rows on the phone');
    await close(t, h);
  });

  testWidgets('FR-M-154 (UX audit item 21): stage figures apart, rows by collector with their own posted and waiting, the wait\'s age', (t) async {
    final h = await open(t, '/admin/collections');
    final f = h.read(fmtProvider);
    // Today's rows: col-a1 (সজীব, ৳2,500 received) and col-a2 (মিতু, ৳1,800 posted).
    final posted = t.widget<Text>(find.byKey(const Key('admin-col-stage-posted'))).data!;
    final waiting = t.widget<Text>(find.byKey(const Key('admin-col-stage-waiting'))).data!;
    expect(posted, contains(f.money(180000)));
    expect(waiting, contains(f.money(250000)));
    expect([posted, waiting].any((x) => x.contains(f.money(430000))), isFalse, reason: 'never one sum (CLAUDE.md §2.4)');
    final sajib = find.byKey(const Key('admin-col-group-u-fs-021'));
    final mitu = find.byKey(const Key('admin-col-group-u-fs-022'));
    expect(sajib, findsOneWidget);
    expect(mitu, findsOneWidget);
    expect(t.getTopLeft(sajib).dy, lessThan(t.getTopLeft(mitu).dy), reason: 'the collector with more money first');
    expect(find.descendant(of: sajib, matching: find.textContaining(f.money(250000))), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('admin-col-col-a1')), matching: find.textContaining('ধরে অপেক্ষায়')), findsOneWidget, reason: 'how long it waits for the ERP');
    expect(find.descendant(of: find.byKey(const Key('admin-col-col-a2')), matching: find.textContaining('ধরে অপেক্ষায়')), findsNothing, reason: 'posted money waits for nothing');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('collections: void names the amount and customer, needs a reason, and the list follows the server', (t) async {
    final h = await open(t, '/admin/collections');
    expect(find.byKey(const Key('admin-col-col-a1')), findsOneWidget);
    expect(find.text('৳2,500'), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-col-col-a1')));
    await settle(t, rounds: 4);
    expect(find.text('ERP তে বাকি'), findsWidgets);
    await t.tap(find.byKey(const Key('admin-void')));
    await settle(t, rounds: 3);
    expect(find.text('আব্দুল করিম এর ৳2,500'), findsOneWidget, reason: 'the amount and the customer are named');
    await t.enterText(find.byKey(const Key('admin-decision-reason')), 'ভুল');
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t, rounds: 3);
    expect(find.text('কমপক্ষে ৫ অক্ষরের কারণ লিখুন।'), findsOneWidget);
    expect(h.api.admin.decisions, isEmpty);
    await t.enterText(find.byKey(const Key('admin-decision-reason')), 'ডাবল এন্ট্রি হয়েছে');
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    expect(h.api.admin.decisions, ['void col-a1 ডাবল এন্ট্রি হয়েছে']);
    expect(find.text('কালেকশন বাতিল হয়েছে।'), findsOneWidget);
    expect(find.textContaining('\nবাতিল'), findsOneWidget, reason: 'the list shows the server state after the answer');
    await close(t, h);
  });

  testWidgets('a posted collection cannot be voided; a conflict offers the decisions with one key per decision', (t) async {
    final h = await open(t, '/admin/collections?filter=conflicts');
    expect(find.byKey(const Key('admin-col-col-a2')), findsNothing);
    await t.tap(find.byKey(const Key('admin-col-col-c1')));
    await settle(t, rounds: 4);
    expect(find.text('ইনভয়েস অফিসে আগেই শোধ হয়েছে'), findsWidgets);
    expect(find.byKey(const Key('admin-void')), findsNothing, reason: 'a conflict is decided, not voided');
    await t.tap(find.byKey(const Key('admin-resolve-retry_post')));
    await settle(t, rounds: 3);
    expect(find.text('জসিম উদ্দিন এর ৳1,200'), findsOneWidget);
    await t.enterText(find.byKey(const Key('admin-decision-reason')), 'ইনভয়েস খোলা হয়েছে');
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    expect(h.api.admin.decisions, ['resolve col-c1 retry_post']);
    expect(h.api.requestLog.where((r) => r == 'POST /collections/col-c1/resolve').length, 1);
    await close(t, h);
  });

  testWidgets('the resolve idempotency key is made once and sent again on a retry', (t) async {
    final keys = <String>[];
    final h = await open(t, '/admin/collections?filter=conflicts');
    h.api.onRequest = (o) {
      if (o.path.endsWith('/resolve')) keys.add(o.headers['Idempotency-Key'] as String);
    };
    Future<void> attempt() async {
      await t.tap(find.byKey(const Key('admin-resolve-refund')));
      await settle(t, rounds: 3);
      await t.enterText(find.byKey(const Key('admin-decision-reason')), 'গ্রাহককে টাকা ফেরত');
      await t.tap(find.byKey(const Key('admin-decision-confirm')));
      await settle(t);
    }

    await t.tap(find.byKey(const Key('admin-col-col-c1')));
    await settle(t, rounds: 4);
    h.api.admin.failNextDecision = true;
    await attempt();
    expect(find.textContaining('কিছুই সেভ হয়নি'), findsOneWidget);
    // Said in a dialog over the sheet (a snack bar would sit under it), and the sheet stays for the retry.
    expect(find.descendant(of: find.byKey(const Key('admin-decision-failed')), matching: find.textContaining('কিছুই সেভ হয়নি')), findsOneWidget);
    await t.tap(find.text('ঠিক আছে'));
    await settle(t, rounds: 3);
    expect(find.byKey(const Key('admin-decision-failed')), findsNothing);
    expect(h.api.admin.decisions, isEmpty);
    await attempt();
    expect(h.api.admin.decisions, ['resolve col-c1 refund']);
    expect(keys.length, 2);
    expect(keys.first, keys.last, reason: 'the retry carries the same Idempotency-Key');
    await close(t, h);
  });

  testWidgets('inbox: most severe first, mark handled after a confirmation', (t) async {
    final h = await open(t, '/admin/inbox');
    final high = t.getTopLeft(find.byKey(const Key('admin-inbox-ib-1'))).dy;
    final medium = t.getTopLeft(find.byKey(const Key('admin-inbox-ib-2'))).dy;
    expect(high < medium, isTrue);
    await t.tap(find.byKey(const Key('admin-inbox-ib-2')));
    await settle(t, rounds: 3);
    await t.tap(find.byKey(const Key('admin-inbox-resolve-ib-2')));
    await settle(t, rounds: 3);
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    expect(h.api.admin.decisions, ['inbox ib-2']);
    expect(find.byKey(const Key('admin-inbox-ib-2')), findsNothing);
    await close(t, h);
  });

  testWidgets('cash and promises: who holds most, broken without follow-up first', (t) async {
    final h = await open(t, '/admin/cash');
    expect(find.text('৳52,000'), findsOneWidget);
    expect(find.text('সাম্প্রতিক জমা'), findsOneWidget);
    h.read(routerProvider).go('/admin/promises');
    await settle(t);
    expect(find.byKey(const Key('admin-promise-pr-b1')), findsOneWidget);
    expect(find.byKey(const Key('admin-promise-pr-d1')), findsOneWidget);
    expect(t.getTopLeft(find.byKey(const Key('admin-promise-pr-b1'))).dy < t.getTopLeft(find.byKey(const Key('admin-promise-pr-d1'))).dy, isTrue);
    await close(t, h);
  });

  testWidgets('FR-M-164: a promise says who made it (office or staff), not whose customer it is', (t) async {
    final h = await open(t, '/admin/promises');
    final tile = find.byKey(const Key('admin-promise-pr-d2'));
    await t.ensureVisible(tile);
    expect(find.descendant(of: tile, matching: find.textContaining('Promise করেছেন রিনা অফিস')), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.textContaining('সজীব')), findsNothing, reason: 'the assignee did not make it');
    expect(find.descendant(of: tile, matching: find.text('রহিম উদ্দিন')), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text('৳1,500')), findsOneWidget);
    // A staff-made one (no maker object, an older server): the name sent still says who.
    expect(find.descendant(of: find.byKey(const Key('admin-promise-pr-d1')), matching: find.textContaining('Promise করেছেন মিতু আক্তার')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('lookup: two letters, then customers and staff; a staff hit opens the staff page', (t) async {
    final h = await open(t, '/admin/lookup');
    await t.enterText(find.byKey(const Key('admin-lookup-field')), 'স');
    await t.tap(find.byKey(const Key('admin-lookup-go')));
    await settle(t, rounds: 3);
    expect(h.api.requestLog.where((r) => r.startsWith('GET /search')), isEmpty, reason: 'one letter is not searched');
    await t.enterText(find.byKey(const Key('admin-lookup-field')), 'সজীব');
    await t.tap(find.byKey(const Key('admin-lookup-go')));
    await settle(t);
    await t.tap(find.byKey(const Key('admin-hit-user-u-fs-021')));
    await settle(t);
    expect(find.byKey(const Key('admin-staff-card')), findsOneWidget);
    expect(find.text('FS021'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('admin-staff-health')), 300);
    expect(find.byKey(const Key('admin-staff-health')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('approvals on a slow line: every part waits with a spinner, never an error box, then shows its rows', (t) async {
    // Nothing cached and the answers still on their way: each part used to throw (a null failure was read).
    final h = await open(t, '/admin', before: (h) {});
    h.api.latency = const Duration(milliseconds: 400);
    h.read(routerProvider).go('/admin/approvals');
    var spinners = 0;
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
      expect(t.takeException(), isNull, reason: 'frame $i');
      expect(find.byType(ErrorWidget), findsNothing, reason: 'frame $i');
      spinners += find.byType(CircularProgressIndicator).evaluate().length;
    }
    expect(spinners, greaterThan(0), reason: 'the parts say they are loading');
    h.api.latency = Duration.zero;
    await settle(t, rounds: 20);
    expect(t.takeException(), isNull);
    expect(find.byKey(const Key('admin-reject-lv-1')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('FR-M-156 (UX audit item 20): a leave request says the days taken this year and who else is away then', (t) async {
    final h = await open(t, '/admin/approvals');
    expect(t.widget<Text>(find.byKey(const Key('admin-leave-taken-lv-1'))).data, contains('6'));
    final overlap = find.byWidgetPredicate((w) => w is Text && (w.key as ValueKey<String>?)?.value.startsWith('admin-leave-overlap-lv-1-') == true);
    expect(overlap, findsOneWidget);
    expect(t.widget<Text>(overlap).data, contains('মঞ্জুর'));
    await close(t, h);
  });

  testWidgets('FR-M-156: a part with nothing waiting is not shown; the others stay', (t) async {
    final h = await open(t, '/admin/approvals', before: (h) => h.api.admin.leave.clear());
    expect(find.text(AppLocalizationsBn().adminLeaveTitle), findsNothing, reason: 'no leave is waiting');
    expect(find.byKey(const Key('admin-approve-lp-1')), findsOneWidget, reason: 'pin corrections still wait');
    expect(find.byKey(const Key('admin-approvals-all-done')), findsNothing);
    await close(t, h);
  });

  testWidgets('approvals: leave reject needs a reason; pin and tag approve; a phone is approved', (t) async {
    final h = await open(t, '/admin/approvals');
    await t.tap(find.byKey(const Key('admin-reject-lv-1')));
    await settle(t, rounds: 3);
    expect(find.byKey(const Key('admin-decision-reason')), findsOneWidget);
    await t.enterText(find.byKey(const Key('admin-decision-reason')), 'ওই সপ্তাহে লোক কম');
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    await t.scrollUntilVisible(find.byKey(const Key('admin-approve-lp-1')), 200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.byKey(const Key('admin-approve-lp-1')));
    await settle(t, rounds: 3);
    expect(find.byKey(const Key('admin-decision-reason')), findsNothing, reason: 'approving needs no reason');
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    await t.scrollUntilVisible(find.byKey(const Key('admin-approve-tg-1')), 200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.byKey(const Key('admin-approve-tg-1')));
    await settle(t, rounds: 3);
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    // FR-M-122: a decided row never offers its buttons again (it says it was approved, or the new list has dropped it).
    expect(find.byKey(const Key('admin-approve-tg-1')), findsNothing);
    expect(h.api.admin.decisions.where((d) => d.contains('tg-1')), hasLength(1));
    await t.scrollUntilVisible(find.byKey(const Key('admin-approve-dv-1')), 200, scrollable: find.byType(Scrollable).last);
    expect(find.textContaining('সম্ভবত আবার ইনস্টল'), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-approve-dv-1')));
    await settle(t, rounds: 3);
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    expect(h.api.admin.decisions, ['leave-requests lv-1 reject', 'location-proposals lp-1 approve', 'tags tg-1 approve', 'devices dv-1 approve']);
    // FR-M-156 (UX audit item 20): parts with nothing left are not shown; the second pin correction (lp-2) still waits,
    // so its part stays and there is no "nothing waiting" line yet. No address request was waiting (1.65.0).
    expect(find.text('কিছু অপেক্ষায় নেই।'), findsNothing);
    expect(find.byKey(const Key('admin-approvals-all-done')), findsNothing);
    await t.scrollUntilVisible(find.byKey(const Key('admin-approve-lp-2')), -200, scrollable: find.byType(Scrollable).last);
    expect(find.byKey(const Key('admin-approve-lp-2')), findsOneWidget);
    expect(find.byKey(const Key('admin-approve-lv-1')), findsNothing);
    expect(find.byKey(const Key('admin-approve-tg-1')), findsNothing);
    await close(t, h);
  });

  testWidgets('staff list filters on the phone; targets show the day off', (t) async {
    final h = await open(t, '/admin/staff');
    expect(find.byKey(const Key('admin-staff-u-fs-024')), findsOneWidget);
    await t.enterText(find.byKey(const Key('admin-staff-filter')), 'মিতু');
    await t.pump();
    expect(find.byKey(const Key('admin-staff-u-fs-024')), findsNothing);
    expect(find.byKey(const Key('admin-staff-u-fs-022')), findsOneWidget);
    h.read(routerProvider).go('/admin/targets');
    await settle(t);
    await t.tap(find.text('দৈনিক (মাঠ)'));
    await settle(t);
    expect(find.text('৳50,000'), findsOneWidget);
    expect(find.text('ছুটির দিন'), findsOneWidget);
    await close(t, h);
  });
}
