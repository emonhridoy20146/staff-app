import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';

import 'helpers.dart';

/// Admin phase 3 (FR-M-100): HR per staff member, HR data problems, notices, audit, settings (read only),
/// the ERP link with "sync now", and staff account actions. Every action is confirmed first and follows the server.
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

  testWidgets('staff HR: the ERP month, payslip and target, each from its own key', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021/hr?name=সজীব আহমেদ');
    expect(find.byKey(const Key('admin-hr-attendance')), findsOneWidget);
    expect(find.text('28'), findsOneWidget, reason: 'days paid, as the ERP says');
    expect(find.descendant(of: find.byKey(const Key('admin-hr-net')), matching: find.text('৳13,500')), findsOneWidget, reason: 'net');
    expect(find.text('খসড়া — বদলাতে পারে'), findsOneWidget);
    expect(find.byKey(const Key('admin-hr-target')), findsOneWidget);
    expect(find.textContaining('৳1,80,000 · 60%'), findsOneWidget, reason: 'the collection target as a bar with its figures');
    expect(t.widget<IconButton>(find.byKey(const Key('admin-month-next'))).onPressed, isNull, reason: 'no future month');
    await close(t, h);
  });

  testWidgets('staff HR without payroll.view: no payslip, and it is never asked for', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021/hr', before: (h) => h.api.admin.denied.add('payroll.view'));
    expect(find.byKey(const Key('admin-hr-payslip')), findsNothing);
    expect(find.byKey(const Key('admin-hr-attendance')), findsOneWidget);
    expect(h.api.requestLog.where((r) => r.contains('/payslips')), isEmpty);
    await close(t, h);
  });

  testWidgets('notices: who read it, and a new notice is sent after a confirmation', (t) async {
    final h = await open(t, '/admin/notices');
    expect(find.textContaining('4 জনের 3 জন পড়েছেন'), findsOneWidget);
    expect(find.textContaining('শুক্রবার অফিস বন্ধ থাকবে।'), findsOneWidget, reason: 'FR-M-131: the list shows what the notice says');
    await t.tap(find.byKey(const Key('admin-notice-bc-1')));
    await settle(t);
    expect(find.text('এখনো পড়েননি'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('admin-notice-body')), matching: find.text('শুক্রবার অফিস বন্ধ থাকবে।')), findsOneWidget);
    h.read(routerProvider).go('/admin/notices/new');
    await settle(t);
    await t.tap(find.byKey(const Key('admin-notice-send')));
    await settle(t, rounds: 3);
    expect(find.text('লিখতে হবে'), findsNWidgets(2));
    await t.enterText(find.byKey(const Key('admin-notice-title-bn')), 'কাল মিটিং');
    await t.enterText(find.byKey(const Key('admin-notice-body-bn')), 'সকাল ৯টায় অফিসে আসবেন।');
    await t.tap(find.byKey(const Key('admin-notice-send')));
    await confirm(t);
    expect(h.api.admin.decisions, ['broadcast কাল মিটিং']);
    expect(find.text('নোটিশ পাঠানো হয়েছে।'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('FR-M-131: a sender reaches every notice from the Notices screen; a field staff member does not', (t) async {
    var h = await open(t, '/notices');
    expect(find.byKey(const Key('notices-all-office')), findsOneWidget);
    await t.tap(find.byKey(const Key('notices-all-office')));
    await settle(t);
    expect(find.byKey(const Key('admin-notice-bc-1')), findsOneWidget);
    await close(t, h);

    h = await open(t, '/notices', before: (h) => h.api.admin.enabled = false);
    expect(find.byKey(const Key('notices-all-office')), findsNothing);
    await close(t, h);
  });

  testWidgets('settings are read only; audit and HR data problems list', (t) async {
    final h = await open(t, '/admin/settings');
    expect(find.byKey(const Key('admin-setting-attendance.lateGraceMin')), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget, reason: 'only the search; nothing is edited here');
    h.read(routerProvider).go('/admin/audit');
    await settle(t);
    expect(find.byKey(const Key('admin-audit-au-1')), findsOneWidget);
    h.read(routerProvider).go('/admin/hr-quality');
    await settle(t);
    expect(find.text('নাঈম ইসলাম · BRL01'), findsOneWidget);
    expect(find.textContaining('LOCKED'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('ERP and sync: the link, phones stuck first, and "sync now" after a confirmation', (t) async {
    final h = await open(t, '/admin/system');
    expect(find.text('ERP সংযোগে সমস্যা'), findsOneWidget, reason: 'one item failed to post');
    expect(find.textContaining('VALIDATION_FAILED'), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-erp-sync')));
    await confirm(t);
    expect(h.api.admin.decisions, ['erp-sync']);
    expect(find.text('ERP সিঙ্ক শুরু হয়েছে।'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('staff account: reset password shows the temporary one; deactivate needs a reason; unbind a phone', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021');
    await t.scrollUntilVisible(find.byKey(const Key('admin-reset-password')), 300);
    await t.tap(find.byKey(const Key('admin-reset-password')));
    await confirm(t);
    expect(find.byKey(const Key('admin-temp-password')), findsOneWidget);
    expect(find.text('Temp-4821'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    await settle(t, rounds: 3);
    await t.scrollUntilVisible(find.byKey(const Key('admin-deactivate')), 200);
    await t.tap(find.byKey(const Key('admin-deactivate')));
    await confirm(t, reason: 'চাকরি ছেড়েছেন');
    await t.scrollUntilVisible(find.byKey(const Key('admin-activate')), 200);
    expect(find.byKey(const Key('admin-activate')), findsOneWidget, reason: 'the page follows the server');
    await t.scrollUntilVisible(find.byKey(const Key('admin-unbind-dv-2')), 300);
    await t.tap(find.byKey(const Key('admin-unbind-dv-2')));
    await confirm(t, reason: 'ফোন হারিয়েছে');
    expect(h.api.admin.decisions, ['reset u-fs-021', 'deactivate u-fs-021', 'unbind dv-2']);
    await close(t, h);
  });

  testWidgets('the hub lists the office entries', (t) async {
    final h = await open(t, '/admin');
    for (final id in ['notices', 'hr-quality', 'audit', 'settings', 'system']) {
      await t.scrollUntilVisible(find.byKey(Key('admin-entry-$id')), 200, scrollable: find.byType(Scrollable).last);
      expect(find.byKey(Key('admin-entry-$id')), findsOneWidget, reason: id);
    }
    await close(t, h);
  });
}
