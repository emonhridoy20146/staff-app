import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';

import 'helpers.dart';

/// FR-M-135: tasks from the office in the Admin tab (contract 1.20.0). What waits for the office's check comes
/// first with the counts of every list; verify, reject (with a reason) and cancel are confirmed first and follow the
/// server; a new task names the person before it is sent and keeps its clientId on a retry.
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

  Future<void> confirm(WidgetTester t, {String? reason}) async {
    await settle(t, rounds: 3);
    if (reason != null) await t.enterText(find.byKey(const Key('admin-decision-reason')), reason);
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
  }

  testWidgets('the list shows what waits for the check first, with the counts of every list', (t) async {
    final h = await open(t, '/admin/tasks');
    final waiting = t.widget<ChoiceChip>(find.byKey(const Key('admin-task-tab-waiting')));
    expect(waiting.selected, isTrue, reason: 'waiting for your check is the first list');
    expect(find.text('যাচাই বাকি 1'), findsOneWidget);
    expect(find.text('চলছে 2'), findsOneWidget);
    expect(find.text('শেষ 1'), findsOneWidget);
    expect(find.text('বাতিল 1'), findsOneWidget);
    expect(find.byKey(const Key('admin-task-t-1')), findsOneWidget);
    expect(find.text('তালিকা অফিসে জমা দিয়েছি'), findsOneWidget, reason: "the staff member's note is in the row");
    expect(find.byKey(const Key('admin-task-t-2')), findsNothing);

    await t.tap(find.byKey(const Key('admin-task-tab-open')));
    await settle(t);
    expect(find.byKey(const Key('admin-task-overdue')), findsOneWidget);
    expect(find.text('1টি কাজের শেষ তারিখ পেরিয়ে গেছে'), findsOneWidget);
    // Overdue first, marked with an icon and a word.
    final y2 = t.getTopLeft(find.byKey(const Key('admin-task-t-2'))).dy;
    final y3 = t.getTopLeft(find.byKey(const Key('admin-task-t-3'))).dy;
    expect(y2, lessThan(y3));
    expect(find.descendant(of: find.byKey(const Key('admin-task-status-t-2')), matching: find.text('সময় পেরিয়েছে')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('admin-task-status-t-2')), matching: find.byIcon(Icons.error_rounded)), findsOneWidget);
    expect(h.api.requestLog.where((r) => r.contains('/tasks')), isNotEmpty);
    await close(t, h);
  });

  testWidgets('verify: confirmed first, then the task is done and its buttons are gone', (t) async {
    final h = await open(t, '/admin/tasks/t-1');
    expect(find.text('বাজারের দোকানগুলোর তালিকা দিন'), findsOneWidget);
    expect(find.text('সজীব আহমেদ · FS021'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('admin-task-resolve')), matching: find.text('তালিকা অফিসে জমা দিয়েছি')), findsOneWidget);
    expect(find.byKey(const Key('admin-task-event-1')), findsOneWidget, reason: 'the history: given, then marked done');
    await t.tap(find.byKey(const Key('admin-task-verify')));
    await settle(t, rounds: 3);
    expect(find.text('কাজটি শেষ হয়েছে বলে মানবেন?'), findsOneWidget);
    await confirm(t);
    expect(h.api.admin.decisions, ['task-verify t-1']);
    expect(find.text('কাজটি শেষ হিসেবে মানা হয়েছে'), findsOneWidget);
    expect(find.byKey(const Key('admin-task-verify')), findsNothing);
    expect(find.byKey(const Key('admin-task-cancel')), findsNothing, reason: 'a done task cannot be cancelled');
    expect(find.descendant(of: find.byKey(const Key('admin-task-status-t-1')), matching: find.text('শেষ')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('reject needs a reason of at least five characters; the task opens again', (t) async {
    final h = await open(t, '/admin/tasks/t-1');
    await t.tap(find.byKey(const Key('admin-task-reject')));
    await confirm(t, reason: 'কম');
    expect(find.text('কমপক্ষে ৫ অক্ষরের কারণ লিখুন।'), findsOneWidget);
    expect(h.api.admin.decisions, isEmpty, reason: 'nothing is sent without a reason');
    await t.enterText(find.byKey(const Key('admin-decision-reason')), 'দোকানের ফোন নম্বর নেই');
    await t.tap(find.byKey(const Key('admin-decision-confirm')));
    await settle(t);
    expect(h.api.admin.decisions, ['task-reject t-1 দোকানের ফোন নম্বর নেই']);
    expect(find.text('কাজটি ফেরত পাঠানো হয়েছে'), findsOneWidget);
    expect(find.byKey(const Key('admin-task-verify')), findsNothing);
    expect(find.byKey(const Key('admin-task-cancel')), findsOneWidget, reason: 'open again, so it can still be cancelled');
    expect(find.textContaining('দোকানের ফোন নম্বর নেই'), findsOneWidget, reason: 'the reason is in the history');
    await close(t, h);
  });

  testWidgets('cancel is confirmed; a refusal is said in words', (t) async {
    final h = await open(t, '/admin/tasks/t-2', before: (h) => h.api.admin.taskRefusal = 'TASK_CHANGED');
    expect(find.byKey(const Key('admin-task-verify')), findsNothing, reason: 'not marked done yet');
    await t.tap(find.byKey(const Key('admin-task-cancel')));
    await confirm(t);
    expect(find.byKey(const Key('admin-decision-failed')), findsOneWidget);
    expect(find.text('এর মধ্যে কাজটি বদলে গেছে। আবার দেখে নিন।'), findsOneWidget);
    await t.tap(find.text('ঠিক আছে'));
    await settle(t, rounds: 3);
    await t.tap(find.byKey(const Key('admin-task-cancel')));
    await confirm(t);
    expect(h.api.admin.decisions, ['task-cancel t-2']);
    expect(find.text('কাজটি বাতিল করা হয়েছে'), findsOneWidget);
    expect(find.byKey(const Key('admin-task-cancel')), findsNothing);
    await close(t, h);
  });

  testWidgets('a new task names the person first and keeps its clientId on a retry', (t) async {
    final h = await open(t, '/admin/tasks/new');
    await t.tap(find.byKey(const Key('admin-task-send')));
    await settle(t, rounds: 3);
    expect(find.byKey(const Key('admin-task-error-assignee')), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-task-assignee-pick')));
    await settle(t);
    expect(find.byKey(const Key('admin-task-pick-u-fs-022')), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-task-pick-u-fs-022')));
    await settle(t, rounds: 4);
    expect(find.text('মিতু আক্তার'), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-task-send')));
    await settle(t, rounds: 3);
    expect(find.text('কাজটি লিখতে হবে'), findsOneWidget);
    await t.enterText(find.byKey(const Key('admin-task-title')), 'নতুন দোকানে যান');
    await t.enterText(find.byKey(const Key('admin-task-note')), 'বিকেলে');

    h.api.admin.failNextDecision = true;
    await t.tap(find.byKey(const Key('admin-task-send')));
    await settle(t, rounds: 3);
    expect(find.text('মিতু আক্তার-কে এই কাজ দেবেন?'), findsOneWidget, reason: 'the confirmation names the person');
    await confirm(t);
    expect(find.byKey(const Key('admin-decision-failed')), findsOneWidget);
    await t.tap(find.text('ঠিক আছে'));
    await settle(t, rounds: 3);
    expect(h.api.admin.decisions, isEmpty);

    await t.tap(find.byKey(const Key('admin-task-send')));
    await confirm(t);
    expect(h.api.admin.decisions, ['task-create u-fs-022 নতুন দোকানে যান']);
    expect(h.api.admin.taskCreateIds, hasLength(2));
    expect(h.api.admin.taskCreateIds.first, h.api.admin.taskCreateIds.last, reason: 'the retry carries the same clientId');
    expect(find.text('কাজ দেওয়া হয়েছে'), findsWidgets);
    expect(find.byKey(const Key('admin-task-card')), findsOneWidget, reason: 'the new task opens');
    expect(find.text('নতুন দোকানে যান'), findsOneWidget);
    expect(find.byKey(const Key('admin-task-note')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('without task.manage: the tasks are shown, with no actions and no new task', (t) async {
    final h = await open(t, '/admin/tasks', before: (h) => h.api.admin.denied.add('task.manage'));
    expect(find.byKey(const Key('admin-task-t-1')), findsOneWidget);
    expect(find.byKey(const Key('admin-task-new')), findsNothing);
    expect(find.byKey(const Key('admin-task-compose')), findsNothing);
    await t.tap(find.byKey(const Key('admin-task-t-1')));
    await settle(t);
    expect(find.byKey(const Key('admin-task-card')), findsOneWidget);
    expect(find.byKey(const Key('admin-task-verify')), findsNothing);
    expect(find.byKey(const Key('admin-task-reject')), findsNothing);
    expect(find.byKey(const Key('admin-task-cancel')), findsNothing);
    await close(t, h);
  });

  testWidgets('the hub lists Tasks with task.view only; without it there is no entry', (t) async {
    var h = await open(t, '/admin');
    await t.scrollUntilVisible(find.byKey(const Key('admin-entry-tasks')), 200, scrollable: find.byType(Scrollable).last);
    expect(find.byKey(const Key('admin-entry-tasks')), findsOneWidget);
    await close(t, h);

    h = await open(t, '/admin', before: (h) => h.api.admin.denied.add('task.view'));
    expect(find.byKey(const Key('admin-entry-tasks')), findsNothing);
    await close(t, h);
  });
}
