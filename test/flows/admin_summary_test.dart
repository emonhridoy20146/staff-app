import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';
import 'package:staff_app/features/admin/src/admin_domain.dart';
import 'package:staff_app/features/admin/src/admin_month_domain.dart';
import 'package:staff_app/features/attendance/src/attendance_domain.dart' as att;

import 'helpers.dart';

/// Contract 1.63.0 in Admin (owner request 2026-12-03): the hub's counts from `GET /admin/summary`, If-None-Match
/// on the routes with an ETag (a 304 keeps the cached answer), the ERP as the source of an override ("ERP: name")
/// with the ERP's correction, and the month's log from `GET /attendance/overrides`. An older server still works.
void main() {
  group('rules', () {
    test('summary counts per hub entry; deposits are not counted; an off module shows none', () {
      final s = AdminSummary.fromJson({
        'attendance': {'absent': 2, 'late': 1},
        'approvals': {'pins': 2, 'leave': 1, 'devices': null, 'deposits': 5, 'requests': 1},
        'attention': {'open': 3},
        'cash': null,
        'promises': {'dueToday': 14},
        'erp': {'circuit': 'open'},
      });
      expect([for (final id in ['approvals', 'inbox', 'cash', 'promises', 'attendance', 'staff']) s.countFor(id)], [4, 3, null, 14, 2, null]);
      expect(s.erpTrouble, isTrue);
    });

    test('override source and the ERP correction', () {
      final d = AdminDay.fromJson({
        'userId': 'u', 'businessDate': '2026-11-05', 'status': 'absent',
        'override': {'status': 'present', 'reason': 'r', 'byName': 'Rahim', 'source': 'erp'},
        'overrideHistory': [{'at': '2026-11-05T13:00:00Z', 'byName': 'Rahim', 'to': 'present', 'reason': 'r', 'source': 'erp'}],
        'erpCorrection': {'status': null, 'firstIn': '2026-11-05T03:00:00Z', 'lastOut': null, 'reason': 'times', 'byName': 'Rahim', 'at': '2026-11-05T13:00:00Z'},
      });
      expect((d.override!.fromErp, d.history.single.fromErp, d.erpCorrection!.status, d.erpCorrection!.firstIn != null), (true, true, null, true));
      final log = overrideLogOf({'items': [{'businessDate': '2026-11-05', 'at': '2026-11-05T13:00:00Z', 'byName': 'Rahim', 'to': 'present', 'reason': 'r', 'source': 'erp'}]});
      expect((log.single.date, log.single.change.fromErp), ('2026-11-05', true));
    });

    test('staff side: an ERP correction keeps its source through the stored column', () {
      final o = att.DayOverride.fromJson({'status': 'present', 'reason': 'r', 'byName': 'Rahim', 'source': 'erp'})!;
      expect(o.fromErp, isTrue);
      expect(att.DayOverride.decode(jsonEncode(o.toJson()))!.fromErp, isTrue);
      expect(att.DayOverride.fromJson({'status': 'absent', 'reason': 'r'})!.fromErp, isFalse);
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
    t.view.physicalSize = const Size(412, 2400) * 2;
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

  Text pill(WidgetTester t, String entry) => t.widget<Text>(find.descendant(of: find.byKey(Key('admin-entry-$entry')), matching: find.byType(Text)).last);

  testWidgets('hub: counts on approvals, attention, cash, promises and attendance from one summary call', (t) async {
    final h = await open(t, '/admin');
    expect(h.api.requestLog, contains('GET /admin/summary'));
    expect(pill(t, 'approvals').data, '4');
    expect(pill(t, 'inbox').data, '3');
    expect(pill(t, 'cash').data, '1');
    expect(pill(t, 'promises').data, '14');
    expect(pill(t, 'attendance').data, '2');
    expect(find.descendant(of: find.byKey(const Key('admin-entry-staff')), matching: find.text('0')), findsNothing);
    await close(t, h);
  });

  testWidgets('If-None-Match on the dashboard: a 304 keeps the cached figures', (t) async {
    final h = await open(t, '/admin/dashboard');
    final sent = <String?>[];
    h.api.onRequest = (o) {
      if (o.path.endsWith('/dashboard/overview')) sent.add(o.headers['If-None-Match'] as String?);
    };
    h.container.invalidate(adminDashboardProvider);
    await settle(t);
    expect(sent, isNotEmpty);
    expect(sent.last, startsWith('W/"'), reason: 'the ETag of the cached answer');
    expect(h.api.notModified, contains('/dashboard/overview'));
    expect(find.text('৳1,85,000'), findsOneWidget, reason: 'the cached answer, still current');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('a day an ERP user corrected: "ERP: name" and the ERP correction card', (t) async {
    final h = await open(t, '/admin/attendance/u-fs-021/2026-11-05?name=Sajib');
    expect(find.byKey(const Key('admin-erp-source')), findsWidgets);
    expect(find.text('ERP: Rahim (ERP)'), findsWidgets);
    expect(find.byKey(const Key('admin-erp-correction')), findsOneWidget);
    expect(find.text('ERP তে সংশোধন'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('the month log comes from /attendance/overrides with the ERP change; the calendar marks it', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021');
    expect(h.api.requestLog, contains('GET /attendance/overrides'));
    await t.scrollUntilVisible(find.byKey(const Key('admin-month-log')), 300);
    expect(find.descendant(of: find.byKey(const Key('admin-month-log')), matching: find.textContaining('ERP: Rahim (ERP)')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^5 নভেম্বর: .*ERP: Rahim \(ERP\)$')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('FR-M-159 (UX audit item 18): "এখনই দেখুন" lists what waits with its count and opens it', (t) async {
    final h = await open(t, '/admin');
    final strip = find.byKey(const Key('admin-now-strip'));
    expect(strip, findsOneWidget);
    expect(find.descendant(of: strip, matching: find.byKey(const Key('admin-now-approvals'))), findsOneWidget);
    expect(find.descendant(of: strip, matching: find.textContaining('4')), findsWidgets);
    expect(find.byKey(const Key('admin-now-staff')), findsNothing, reason: 'no count, no chip');
    expect(find.byKey(const Key('admin-entry-approvals')), findsOneWidget, reason: 'the tiles below stay');
    await t.tap(find.byKey(const Key('admin-now-approvals')));
    await settle(t);
    expect(h.read(routerProvider).routerDelegate.currentConfiguration.last.matchedLocation, '/admin/approvals');
    await close(t, h);
  });

  testWidgets('FR-M-159: an older server (no summary): no strip', (t) async {
    final h = await open(t, '/admin', before: (h) => h.api.admin.before163 = true);
    expect(find.byKey(const Key('admin-now-strip')), findsNothing);
    await close(t, h);
  });

  testWidgets('an older server (no summary, no override log, no ETags): no counts, the log from the days', (t) async {
    final h = await open(t, '/admin', before: (h) {
      h.api.admin.before163 = true;
      h.api.sendEtags = false;
    });
    expect(find.descendant(of: find.byKey(const Key('admin-entry-approvals')), matching: find.text('4')), findsNothing);
    h.read(routerProvider).go('/admin/staff/u-fs-021');
    await settle(t);
    await t.scrollUntilVisible(find.byKey(const Key('admin-month-log')), 300);
    expect(find.descendant(of: find.byKey(const Key('admin-month-log')), matching: find.textContaining('ব্রাঞ্চ মিটিংয়ে ছিলেন')), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });
}
