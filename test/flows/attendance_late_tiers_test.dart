import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/attendance/src/attendance_data.dart';
import 'package:staff_app/features/attendance/src/attendance_domain.dart';

import 'helpers.dart';

/// A server day of November 2026 (contract 1.55.0); work-in [lateMin] after 09:00 Dhaka.
Map<String, Object?> lateDay(String date, int lateMin, {String? kind, bool sendKind = true}) {
  final d = DateTime.parse('${date}T03:00:00Z').add(Duration(minutes: lateMin));
  final k = kind ?? (lateMin == 0 ? 'none' : (lateMin >= 120 ? 'big' : 'small'));
  return {
    'id': 'ad-$date',
    'businessDate': date,
    'status': 'present',
    'firstIn': d.toIso8601String(),
    'lastOut': d.add(const Duration(hours: 8)).toIso8601String(),
    'breakMin': 30,
    'lateMin': lateMin,
    if (sendKind) 'lateKind': k,
    if (sendKind) 'halfDay': k == 'big',
    'flags': [if (k == 'big' && sendKind) 'half_day'],
    // As field-api sends it (boolean since 1.60.0, FR-M-130): the phone used to throw on it and store no day.
    'countedPresent': true,
  };
}

/// The owner's example (2026-11-30): five small lates (2 towards the next absent day), one big late (half a day)
/// → 1.5 days deducted. The 15th (today in the tests) is the big one.
Map<String, Object?> novemberAnswer({Map<String, Object?>? rules}) => {
      'month': '2026-11',
      'days': [
        lateDay('2026-11-02', 20),
        lateDay('2026-11-04', 40),
        lateDay('2026-11-09', 30),
        lateDay('2026-11-11', 25),
        lateDay('2026-11-12', 50),
        lateDay('2026-11-13', 0),
        lateDay('2026-11-15', 130),
      ],
      'summary': {
        'userId': 'u-1', 'smallLateCount': 5, 'bigLateCount': 1, 'bigLateHalfDays': 1, 'smallLateAbsences': 1, //
        'bigLateAbsentDays': 0.5, 'lateDeductionDays': 1.5, 'lateAbsences': 1, 'late': 6,
      },
      'rules': rules ?? {'bigLateAfterMin': 120, 'smallLatesPerAbsent': 3, 'bigLateIsHalfDay': true},
    };

void main() {
  group('data', () {
    late Harness h;
    setUp(() => h = Harness());
    tearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await h.dispose();
    });

    test('the pull keeps lateKind and halfDay; a day from an older server has no kind and is worked out', () async {
      await h.signIn();
      final db = h.read(databaseProvider);
      final handler = AttendanceDayPullHandler();
      await handler.upsert(db, 'a', lateDay('2026-11-05', 130));
      await handler.upsert(db, 'b', lateDay('2026-11-06', 130, sendKind: false));
      await handler.upsert(db, 'c', {...lateDay('2026-11-07', 125, sendKind: false), 'flags': ['half_day']});
      final rows = {for (final r in await db.select(db.attendanceDays).get()) r.businessDate: r};
      expect([rows['2026-11-05']!.lateKind, rows['2026-11-05']!.halfDay], ['big', true]);
      expect([rows['2026-11-06']!.lateKind, rows['2026-11-06']!.halfDay], [null, false]);
      expect(rows['2026-11-07']!.halfDay, isTrue);
      expect(lateKindOf(wire: rows['2026-11-06']!.lateKind, lateMin: 130, rules: const LateRules()), LateKind.big);
    });

    test("today: the phone's estimate right after work-in (2 h 10 min = big), then the server's day wins", () async {
      h.api.selfieRequired = false;
      await h.signIn();
      h.clock.now = DateTime.utc(2026, 11, 15, 5, 10); // 11:10 Dhaka, shift 09:00
      final sub = h.container.listen(todayAttendanceProvider, (_, _) {});
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      var day = h.read(todayAttendanceProvider).value!;
      expect((day.lateMin, day.lateKind, day.halfDay), (130, LateKind.big, true));

      // The server knows better (e.g. the user's own shift started at 10:00): 70 min, small.
      await AttendanceDayPullHandler().upsert(h.read(databaseProvider), 'x', lateDay('2026-11-15', 70));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      day = h.read(todayAttendanceProvider).value!;
      expect((day.lateMin, day.lateKind), (70, LateKind.small));
      sub.close();
    });

    test('the rules come from the settings: a 90 min big limit makes 100 min big', () async {
      h.api.selfieRequired = false;
      h.api.lateRules = {'bigLateAfterMin': 90, 'smallLatesPerAbsent': 4, 'bigLateIsHalfDay': true};
      await h.signIn();
      expect(h.read(lateRulesProvider), const LateRules(bigLateAfterMin: 90, smallLatesPerAbsent: 4));
      h.clock.now = DateTime.utc(2026, 11, 15, 4, 40); // 10:40 Dhaka
      final sub = h.container.listen(todayAttendanceProvider, (_, _) {});
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(h.read(todayAttendanceProvider).value!.lateKind, LateKind.big);
      sub.close();
    });

    test('my month: online it stores the days and caches the summary; offline it shows the cache; no cache → estimate', () async {
      await h.signIn();
      final svc = h.read(attendanceServiceProvider);
      final sub = h.container.listen(attendanceMonthProvider('2026-11'), (_, _) {});
      final subOct = h.container.listen(attendanceMonthProvider('2026-10'), (_, _) {});

      h.api.myMonths['2026-11'] = novemberAnswer();
      expect(await svc.refreshMonth('2026-11'), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      var v = h.read(attendanceMonthProvider('2026-11'))!;
      expect(v.fromServer, isTrue);
      expect((v.summary.smallLateCount, v.summary.bigLateCount, v.summary.lateDeductionDays), (5, 1, 1.5));
      expect(v.days.map((d) => d.date).first, '2026-11-15', reason: 'newest first, up to today');
      expect(v.days.length, 7);
      expect(v.summary.absenceDates, {'2026-11-09'}, reason: 'the 3rd small late completes the group');
      final db = h.read(databaseProvider);
      final cached = jsonDecode((await db.kvGet('attendance.month.2026-11'))!) as Map<String, dynamic>;
      expect((cached['summary'] as Map<String, dynamic>)['lateDeductionDays'], 1.5);

      // Offline: the fetch fails, the cached summary stays.
      h.api.offline = true;
      expect(await svc.refreshMonth('2026-11'), isFalse);
      v = h.read(attendanceMonthProvider('2026-11'))!;
      expect((v.fromServer, v.summary.lateDeductionDays), (true, 1.5));

      // A month never fetched: the synced days on the phone give an estimate.
      final handler = AttendanceDayPullHandler();
      await handler.upsert(db, 'o1', lateDay('2026-10-20', 150));
      await handler.upsert(db, 'o2', lateDay('2026-10-21', 30));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final oct = h.read(attendanceMonthProvider('2026-10'))!;
      expect(oct.fromServer, isFalse);
      expect((oct.summary.smallLateCount, oct.summary.bigLateCount, oct.summary.lateDeductionDays), (1, 1, 0.5));
      sub.close();
      subOct.close();
    });

    test('a user exempt from attendance: no fetch, and a server summary of null means nothing to show', () async {
      await h.signIn();
      h.api.myMonths['2026-11'] = {'month': '2026-11', 'days': <Object>[], 'summary': null, 'rules': {'bigLateAfterMin': 120, 'smallLatesPerAbsent': 3, 'bigLateIsHalfDay': true}};
      final sub = h.container.listen(attendanceMonthProvider('2026-11'), (_, _) {});
      expect(await h.read(attendanceServiceProvider).refreshMonth('2026-11'), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(h.read(attendanceMonthProvider('2026-11'))!.exempt, isTrue);
      h.read(attendanceRequiredProvider.notifier).state = false;
      final calls = h.api.meMonthCalls;
      expect(await h.read(attendanceServiceProvider).refreshMonth('2026-11'), isFalse);
      expect(h.api.meMonthCalls, calls);
      sub.close();
    });
  });

  group('screens', () {
    Future<void> settle(WidgetTester t, {int rounds = 10}) async {
      for (var i = 0; i < rounds; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    Future<Harness> open(WidgetTester t, String route, {Future<void> Function(Harness h)? setup}) async {
      final h = Harness();
      await t.runAsync(() async {
        await h.signIn();
        if (setup != null) await setup(h);
      });
      t.view.physicalSize = const Size(412, 1400) * 2;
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

    Future<void> bigLateToday(Harness h) async {
      h.api.myMonths['2026-11'] = novemberAnswer();
      h.clock.now = DateTime.utc(2026, 11, 15, 5, 10); // 11:10 Dhaka
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, selfie: testJpeg());
    }

    testWidgets('hub: today\'s big late in words with its badge, and the month card without the rule text', (t) async {
      final h = await open(t, '/attendance', setup: bigLateToday);
      expect(find.text('আজ 2 ঘণ্টা 10 মিনিট late · অর্ধেক duty'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('late-today')), matching: find.byKey(const Key('late-badge-big'))), findsOneWidget);
      expect(find.bySemanticsLabel('বড় late. আজ 2 ঘণ্টা 10 মিনিট late · অর্ধেক duty'), findsOneWidget);
      expect(find.text('ছোট late 2/3 · বড় late 1/2 · কাটা যাবে 1.5 দিন'), findsOneWidget);
      // FR-M-107 (owner request 2026-12-09): no rule texts on the attendance screen.
      expect(find.byKey(const Key('late-rule')), findsNothing);
      expect(find.textContaining('পর্যন্ত late নয়'), findsNothing);
      expect(t.getSize(find.byKey(const Key('late-summary'))).height, greaterThanOrEqualTo(48));
      expect(t.takeException(), isNull, reason: 'the hub header grows with the late line');
      // The month is on the same screen: today's row says on duty and the big late.
      final today = find.byKey(const Key('month-day-2026-11-15'));
      expect(find.descendant(of: today, matching: find.byKey(const Key('month-mark-onDuty'))), findsOneWidget);
      expect(find.descendant(of: today, matching: find.text('2 ঘণ্টা 10 মিনিট late · অর্ধেক duty')), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('my month: days with small / big marks and the absent-making small late; rules from the server', (t) async {
      final h = await open(t, '/attendance/month', setup: (h) async {
        h.api.myMonths['2026-11'] = novemberAnswer(rules: {'bigLateAfterMin': 90, 'smallLatesPerAbsent': 4, 'bigLateIsHalfDay': true});
      });
      expect(find.byKey(const Key('month-day-2026-11-15')), findsOneWidget);
      expect(find.text('2 ঘণ্টা 10 মিনিট late · অর্ধেক duty'), findsOneWidget);
      expect(find.text('20 মিনিট late'), findsOneWidget);
      expect(find.byKey(const Key('late-badge-big')), findsOneWidget);
      expect(find.byKey(const Key('late-badge-small')), findsNWidgets(5));
      // 4 small lates per absent day this time: 5 → 1 towards the next, and the 4th (11 Nov) made the absent day.
      expect(find.text('ছোট late 1/4 · বড় late 1/2 · কাটা যাবে 1.5 দিন'), findsOneWidget);
      expect(find.byKey(const Key('late-rule')), findsNothing, reason: 'FR-M-107: no rule text on the attendance screen');
      expect(find.descendant(of: find.byKey(const Key('month-day-2026-11-11')), matching: find.byKey(const Key('late-makes-absent'))), findsOneWidget);
      expect(find.byKey(const Key('late-makes-absent')), findsOneWidget);
      // Back a month: nothing on the phone, offline estimate says so.
      h.api.offline = true;
      await t.tap(find.byKey(const Key('month-prev')));
      await settle(t);
      expect(find.text('অফলাইন — এই মাস এখনো আনা হয়নি'), findsOneWidget);
      expect(find.byKey(const Key('month-day-2026-10-31')), findsOneWidget, reason: 'every date of the month, also without data');
      expect(find.byKey(const Key('month-mark-noData')), findsNWidgets(31));
      expect(find.text('এ মাসে কোনো late নেই'), findsOneWidget);
      expect(find.text('অফলাইন: এই ফোনের দিনগুলো থেকে হিসাব। নেট এলে সার্ভারের হিসাব আসবে।'), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('a user exempt from attendance sees no late, no month', (t) async {
      final h = await open(t, '/attendance/month', setup: (h) async {
        h.read(attendanceRequiredProvider.notifier).state = false;
      });
      expect(find.text('আপনার অ্যাকাউন্টে হাজিরা দিতে হয় না। এখানে কিছু করার নেই।'), findsOneWidget);
      expect(find.byKey(const Key('late-summary')), findsNothing);
      expect(h.api.meMonthCalls, 0);
      h.read(routerProvider).go('/attendance');
      await settle(t);
      expect(find.byKey(const Key('late-summary')), findsNothing);
      await close(t, h);
    });
  });
}
