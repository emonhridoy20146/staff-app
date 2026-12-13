import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/permissions/permission_service.dart';

import 'helpers.dart';

/// FR-M-136: staff requests in the Admin tab (contract 1.48.0). What waits for the office comes first with the
/// counts of every list; assign, forward, resolve (with a note), close and reopen are confirmed first and follow the
/// server; a comment keeps its clientId on a retry; without request.manage only comments are offered.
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

  Future<void> confirm(WidgetTester t, {String? note}) async {
    await settle(t, rounds: 3);
    if (note != null) await t.enterText(find.byKey(const Key('admin-decision-reason')), note);
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
  }

  Finder inKey(String key, Finder f) => find.descendant(of: find.byKey(Key(key)), matching: f, matchRoot: true);

  testWidgets('the list shows what needs action first, with the counts of every list', (t) async {
    final h = await open(t, '/admin/requests');
    expect(t.widget<ChoiceChip>(find.byKey(const Key('admin-requests-tab-action'))).selected, isTrue);
    expect(find.text('কাজ বাকি 4'), findsOneWidget);
    expect(find.text('আমার কাছে 1'), findsOneWidget);
    expect(find.text('সমাধান হয়েছে 1'), findsOneWidget);
    expect(find.text('বন্ধ 1'), findsOneWidget);
    for (final id in ['rq-o1', 'rq-o2', 'rq-o3', 'rq-o6']) {
      expect(find.byKey(Key('admin-request-$id')), findsOneWidget, reason: '$id still waits');
    }
    expect(find.byKey(const Key('admin-request-rq-o4')), findsNothing);
    // Row: title, creator, type, age; status as icon + word; important marked.
    expect(find.text('গ্রাহক খারাপ ব্যবহার করেছেন'), findsOneWidget);
    expect(find.textContaining('মিতু আক্তার · অভিযোগ ·'), findsOneWidget);
    expect(inKey('admin-request-status-rq-o2', find.text('পাঠানো হয়েছে')), findsOneWidget);
    expect(inKey('admin-request-status-rq-o2', find.byIcon(Icons.forward_rounded)), findsOneWidget);
    expect(inKey('admin-request-rq-o2', find.text('সুপার অ্যাডমিন · খুব জরুরি')), findsOneWidget);

    await t.tap(find.byKey(const Key('admin-requests-tab-mine')));
    await settle(t);
    expect(find.byKey(const Key('admin-request-rq-o3')), findsOneWidget);
    expect(find.byKey(const Key('admin-request-rq-o1')), findsNothing);
    expect(find.text('কাজ বাকি 4'), findsOneWidget, reason: 'the counts of the other lists stay');

    await t.tap(find.byKey(const Key('admin-requests-tab-closed')));
    await settle(t);
    expect(find.byKey(const Key('admin-request-rq-o5')), findsOneWidget);
    expect(h.api.requestLog.where((r) => r.startsWith('GET /requests')), isNotEmpty);
    await close(t, h);
  });

  testWidgets('assign: a person is picked and named before it is sent', (t) async {
    final h = await open(t, '/admin/requests/rq-o1');
    expect(find.text('দোকানের সামনের রাস্তা ভাঙা'), findsOneWidget);
    expect(find.byKey(const Key('admin-request-body')), findsOneWidget);
    expect(inKey('admin-request-creator', find.text('সজীব আহমেদ')), findsOneWidget);
    expect(inKey('admin-request-with', find.text('এরিয়া ম্যানেজার')), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-request-assign')));
    await settle(t);
    await t.tap(find.byKey(const Key('admin-request-pick-u-fs-022')));
    await settle(t, rounds: 3);
    expect(find.text('মিতু আক্তার-কে এই অনুরোধ দেবেন?'), findsOneWidget);
    await confirm(t);
    expect(h.api.admin.decisions, ['request-assign rq-o1 u-fs-022']);
    expect(find.text('অনুরোধটি দেওয়া হয়েছে'), findsOneWidget);
    expect(inKey('admin-request-with', find.text('মিতু আক্তার')), findsOneWidget);
    expect(inKey('admin-request-status-rq-o1', find.text('কাজ চলছে')), findsOneWidget);
    expect(find.byKey(const Key('admin-request-event-1')), findsOneWidget, reason: 'the timeline has the new step');
    await close(t, h);
  });

  testWidgets('forward to the super admin queue needs a note', (t) async {
    final h = await open(t, '/admin/requests/rq-o1');
    await t.tap(find.byKey(const Key('admin-request-forward')));
    await settle(t, rounds: 4);
    expect(find.byKey(const Key('admin-request-forward-area_manager')), findsNothing, reason: 'it already waits there');
    await t.tap(find.byKey(const Key('admin-request-forward-super_admin')));
    await settle(t, rounds: 3);
    expect(find.text('সুপার অ্যাডমিন-এর কাছে পাঠাবেন?'), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t, rounds: 3);
    expect(find.text('একটি নোট লিখুন (সর্বোচ্চ ১০০০ অক্ষর)'), findsOneWidget);
    expect(h.api.admin.decisions, isEmpty, reason: 'nothing is sent without a note');
    await confirm(t, note: 'জরুরি, দেখুন');
    expect(h.api.admin.decisions, ['request-forward rq-o1 super_admin জরুরি, দেখুন']);
    expect(find.text('অনুরোধটি পাঠানো হয়েছে'), findsOneWidget);
    expect(inKey('admin-request-with', find.text('সুপার অ্যাডমিন')), findsOneWidget);
    expect(find.text('জরুরি, দেখুন'), findsOneWidget, reason: 'the note is on the timeline');
    await close(t, h);
  });

  testWidgets('resolve needs a note; a refusal is said in words; resolved shows no live buttons', (t) async {
    final h = await open(t, '/admin/requests/rq-o3', before: (h) => h.api.requestRefusal = 'REQUEST_CLOSED');
    await t.tap(find.byKey(const Key('admin-request-resolve')));
    await confirm(t);
    expect(find.text('একটি নোট লিখুন (সর্বোচ্চ ১০০০ অক্ষর)'), findsOneWidget);
    await t.enterText(find.byKey(const Key('admin-decision-reason')), 'নতুন বই দেওয়া হয়েছে');
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    expect(find.byKey(const Key('admin-decision-failed')), findsOneWidget);
    expect(find.text('অনুরোধটি বন্ধ হয়ে গেছে।'), findsOneWidget);
    await t.tap(find.text('ঠিক আছে'));
    await settle(t, rounds: 3);
    expect(h.api.admin.decisions, isEmpty);

    await t.tap(find.byKey(const Key('admin-request-resolve')));
    await confirm(t, note: 'নতুন বই দেওয়া হয়েছে');
    expect(h.api.admin.decisions, ['request-resolve rq-o3 নতুন বই দেওয়া হয়েছে']);
    expect(find.text('অনুরোধটি সমাধান হয়েছে'), findsOneWidget);
    expect(find.byKey(const Key('admin-request-resolve')), findsNothing);
    expect(find.byKey(const Key('admin-request-assign')), findsNothing);
    expect(find.byKey(const Key('admin-request-reopen')), findsOneWidget);
    expect(find.text('সমাধানের নোট'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('close is confirmed with an optional note; a closed request takes no comment and can be reopened', (t) async {
    final h = await open(t, '/admin/requests/rq-o1');
    await t.tap(find.byKey(const Key('admin-request-close')));
    await settle(t, rounds: 3);
    expect(find.text('অনুরোধটি বন্ধ করবেন?'), findsOneWidget);
    await confirm(t);
    expect(h.api.admin.decisions, ['request-close rq-o1']);
    expect(find.text('অনুরোধটি বন্ধ হয়েছে'), findsOneWidget);
    expect(find.byKey(const Key('admin-request-comment-field')), findsNothing);
    expect(find.byKey(const Key('admin-request-close')), findsNothing);
    await t.tap(find.byKey(const Key('admin-request-reopen')));
    await confirm(t, note: 'আবার দেখা দরকার');
    expect(h.api.admin.decisions.last, 'request-reopen rq-o1 আবার দেখা দরকার');
    expect(inKey('admin-request-status-rq-o1', find.text('আবার খোলা')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('a comment that failed is sent again with the same clientId', (t) async {
    final h = await open(t, '/admin/requests/rq-o2');
    await t.tap(find.byKey(const Key('admin-request-comment-send')));
    await settle(t, rounds: 3);
    expect(find.text('মন্তব্য লিখুন'), findsWidgets, reason: 'an empty comment is not sent');
    expect(h.api.requestCommentIds, isEmpty);
    await t.enterText(find.byKey(const Key('admin-request-comment-field')), 'গ্রাহকের সাথে কথা বলেছি');
    h.api.admin.failNextDecision = true;
    await t.tap(find.byKey(const Key('admin-request-comment-send')));
    await settle(t);
    expect(find.byKey(const Key('admin-decision-failed')), findsOneWidget);
    await t.tap(find.text('ঠিক আছে'));
    await settle(t, rounds: 3);
    await t.tap(find.byKey(const Key('admin-request-comment-send')));
    await settle(t);
    expect(h.api.admin.decisions, ['request-comment rq-o2 গ্রাহকের সাথে কথা বলেছি']);
    expect(h.api.requestCommentIds, hasLength(2));
    expect(h.api.requestCommentIds.first, h.api.requestCommentIds.last, reason: 'the retry carries the same clientId');
    expect(find.text('মন্তব্য পাঠানো হয়েছে'), findsOneWidget);
    expect(inKey('admin-request-timeline', find.text('গ্রাহকের সাথে কথা বলেছি')), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const Key('admin-request-comment-field'))).controller!.text, isEmpty);
    await close(t, h);
  });

  testWidgets('without request.manage: the request is shown and only a comment is offered', (t) async {
    final h = await open(t, '/admin/requests/rq-o1', before: (h) => h.api.admin.denied.add('request.manage'));
    expect(find.byKey(const Key('admin-request-card')), findsOneWidget);
    for (final a in ['assign', 'forward', 'resolve', 'close', 'reopen']) {
      expect(find.byKey(Key('admin-request-$a')), findsNothing, reason: a);
    }
    expect(find.byKey(const Key('admin-request-view-only')), findsOneWidget);
    expect(find.byKey(const Key('admin-request-comment-field')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('the hub lists Requests with request.view and the flag on; not without the key or with the flag off', (t) async {
    final entry = find.byKey(const Key('admin-entry-requests'));
    var h = await open(t, '/admin');
    await t.scrollUntilVisible(entry, 200, scrollable: find.byType(Scrollable).last);
    expect(entry, findsOneWidget);

    h.read(accessProvider.notifier).set(flags: {...h.read(accessProvider).flags, 'module.requests': false});
    await settle(t, rounds: 3);
    expect(entry, findsNothing, reason: 'module.requests off hides the entry');
    await close(t, h);

    h = await open(t, '/admin', before: (h) => h.api.admin.denied.add('request.view'));
    expect(find.byKey(const Key('admin-no-access')), findsNothing, reason: 'the hub is there');
    expect(entry, findsNothing);
    await close(t, h);
  });
}
