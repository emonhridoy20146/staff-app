import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';
import 'package:staff_app/features/admin/src/admin_domain.dart';
import 'package:staff_app/features/admin/src/admin_month_domain.dart';
import 'package:staff_app/core/api/api_models.dart';

import 'helpers.dart';

/// Attendance by month on the admin's staff page and the override of any earlier day (FR-M-098 amendment, owner
/// request 2026-12-03): the calendar from `GET /attendance/days?userId&from&to`, override marks and the month's
/// log, day arrows on the day screen, and why there is no form without `attendance.override`.
void main() {
  group('rules', () {
    AdminDay day(String date, String status, {Json? override, bool half = false, int late = 0, List<Json> history = const []}) => AdminDay.fromJson({
          'userId': 'u', 'businessDate': date, 'status': status, 'halfDay': half, 'lateMin': late,
          'lateKind': late > 0 ? 'small' : 'none', 'override': override, 'overrideHistory': history,
        });

    test('the override wins; a half day is its own kind; no row is "no record" before today, open today', () {
      const today = '2026-11-15';
      expect(calKindOf(day('2026-11-03', 'absent'), '2026-11-03', today), CalKind.absent);
      expect(calKindOf(day('2026-11-03', 'absent', override: {'status': 'present', 'reason': 'x'}), '2026-11-03', today), CalKind.present);
      expect(calKindOf(day('2026-11-03', 'present', override: {'status': 'half_day', 'reason': 'x'}), '2026-11-03', today), CalKind.halfDay);
      expect(calKindOf(day('2026-11-05', 'late', half: true, late: 135), '2026-11-05', today), CalKind.halfDay);
      expect(calKindOf(day('2026-11-02', 'late', late: 18), '2026-11-02', today), CalKind.late);
      expect(calKindOf(day('2026-11-06', 'weekly_off'), '2026-11-06', today), CalKind.off);
      expect(calKindOf(day('2026-11-15', 'on_duty'), '2026-11-15', today), CalKind.open);
      expect(calKindOf(null, '2026-11-08', today), CalKind.noRecord);
      expect(calKindOf(null, today, today), CalKind.open);
      expect(calKindOf(null, '2026-11-16', today), CalKind.future);
    });

    test('cells start on Saturday and fill whole weeks', () {
      // 1 Nov 2026 is a Sunday: one blank (Saturday) first; 30 days → 35 cells.
      final c = monthCells('2026-11');
      expect(c.length, 35);
      expect(c[0], isNull);
      expect(c[1], '2026-11-01');
      expect(c.whereType<String>().length, 30);
      // 1 Aug 2026 is a Saturday: no blank.
      expect(monthCells('2026-08').first, '2026-08-01');
      expect(monthRange('2028-02'), ('2028-02-01', '2028-02-29'));
      expect(daysInMonth('2026-02'), 28);
    });

    test('the month tally and the log, newest change first', () {
      final days = {
        '2026-11-01': day('2026-11-01', 'present'),
        '2026-11-02': day('2026-11-02', 'late', late: 10),
        '2026-11-03': day('2026-11-03', 'absent', override: {'status': 'present', 'reason': 'meeting'}, history: [
          {'at': '2026-11-03T10:00:00Z', 'byName': 'A', 'from': null, 'to': 'leave', 'reason': 'first'},
          {'at': '2026-11-04T10:00:00Z', 'byName': 'A', 'from': 'leave', 'to': 'present', 'reason': 'meeting'},
        ]),
        '2026-11-04': day('2026-11-04', 'leave'),
      };
      final t = tallyMonth('2026-11', days, '2026-11-04');
      expect((t.present, t.late, t.absent, t.leave, t.overridden), (2, 1, 0, 1, 1));
      final log = monthOverrideLog(days);
      expect(log.map((e) => e.change.reason), ['meeting', 'first']);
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

  testWidgets('staff page: the month calendar with colours, the admin mark, the tally and the log', (t) async {
    final ranges = <String>[];
    final h = await open(t, '/admin/staff/u-fs-021', before: (h) => h.api.onRequest = (RequestOptions o) {
      if (o.path == '/attendance/days' && o.queryParameters['userId'] == 'u-fs-021') ranges.add('${o.queryParameters['from']}..${o.queryParameters['to']}');
    });
    expect(find.byKey(const Key('admin-month')), findsOneWidget);
    expect(ranges, contains('2026-11-01..2026-11-15'), reason: 'the month up to today');
    expect(find.byKey(const Key('admin-cal-2026-11-01')), findsOneWidget);
    expect(find.byKey(const Key('admin-cal-mark-2026-11-12')), findsOneWidget);
    expect(find.byKey(const Key('admin-cal-mark-2026-11-11')), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^12 নভেম্বর: উপস্থিত\. অ্যাডমিন বদলেছেন$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^3 নভেম্বর: অনুপস্থিত$')), findsOneWidget);
    expect(find.byKey(const Key('admin-month-tally')), findsOneWidget);
    expect(find.text('অ্যাডমিন বদলেছেন 2'), findsOneWidget, reason: 'an admin and an ERP user');
    expect(find.byKey(const Key('admin-month-log')), findsOneWidget);
    expect(find.textContaining('ব্রাঞ্চ মিটিংয়ে ছিলেন'), findsOneWidget);
    // No later month than this one; an earlier month asks its whole range.
    expect(t.widget<IconButton>(find.byKey(const Key('admin-month-next'))).onPressed, isNull);
    await t.ensureVisible(find.byKey(const Key('admin-month-prev')));
    await t.tap(find.byKey(const Key('admin-month-prev')));
    await settle(t);
    expect(ranges, contains('2026-10-01..2026-10-31'));
    expect(find.byKey(const Key('admin-month-log-empty')), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('a calendar day opens that day; arrows move it; a past day is overridden with a reason', (t) async {
    final h = await open(t, '/admin/staff/u-fs-021');
    await t.ensureVisible(find.byKey(const Key('admin-cal-2026-11-03')));
    await t.tap(find.byKey(const Key('admin-cal-2026-11-03')));
    await settle(t);
    expect(find.text('3 নভেম্বর 2026'), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-day-prev')));
    await settle(t);
    expect(find.text('2 নভেম্বর 2026'), findsOneWidget);
    await t.tap(find.byKey(const Key('admin-override-present')));
    await t.enterText(find.byKey(const Key('admin-override-reason')), 'ট্রাফিক জ্যামে আটকে ছিলেন');
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('admin-override-save')));
    await t.tap(find.byKey(const Key('admin-override-save')));
    await settle(t, rounds: 4);
    await t.tap(find.byKey(const Key('admin-override-confirm')));
    await settle(t);
    expect(h.api.admin.overridePuts.last, ('u-fs-021', '2026-11-02', 'present', 'ট্রাফিক জ্যামে আটকে ছিলেন'));
    expect(find.byKey(const Key('admin-override-card')), findsOneWidget);
    // Forward to today; never past it.
    for (var i = 0; i < 13; i++) {
      await t.tap(find.byKey(const Key('admin-day-next')));
      await t.pump();
    }
    await settle(t);
    expect(find.text('আজ, 15 নভেম্বর'), findsOneWidget);
    expect(t.widget<IconButton>(find.byKey(const Key('admin-day-next'))).onPressed, isNull);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('without attendance.override the day says why there is no form', (t) async {
    final h = await open(t, '/admin/attendance/u-fs-022/2026-11-15?name=Mitu', before: (h) => h.api.admin.denied.add('attendance.override'));
    expect(find.byKey(const Key('admin-day-card')), findsOneWidget);
    expect(find.byKey(const Key('admin-override-missing')), findsOneWidget);
    expect(find.textContaining('attendance.override'), findsOneWidget);
    expect(find.byKey(const Key('admin-override-save')), findsNothing);
    await close(t, h);
  });
}
