import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/notifications/push_router.dart';
import 'package:staff_app/core/notifications/push_service.dart';
import 'package:staff_app/core/notifications/reminders.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/attendance/src/attendance_data.dart';
import 'package:staff_app/features/attendance/src/attendance_domain.dart';
import 'package:staff_app/features/attendance/src/attendance_hub_screen.dart';

import 'attendance_late_tiers_test.dart' show lateDay, novemberAnswer;
import 'fcm_push_flow_test.dart' show FakePushTransport;
import 'helpers.dart';

/// The admin's override of 13 Nov (contract 1.60.0): a day the phone saw as on time is set absent.
Map<String, Object?> overriddenDay(String date, {String status = 'absent', bool halfDay = false, bool counted = false, int lateMin = 0}) => {
      ...lateDay(date, lateMin),
      'halfDay': halfDay,
      'countedPresent': counted,
      'flags': ['overridden'],
      'override': {'status': status, 'reason': 'ভুল GPS, অফিসে ছিলেন না', 'byName': 'রফিক (অ্যাডমিন)', 'at': '2026-11-14T05:00:00Z'},
      'overrideHistory': const [],
    };

void main() {
  group('rules', () {
    test('override: read from the day, stored and read back; half day = present + halfDay', () {
      expect(DayOverride.fromJson(null), isNull);
      expect(DayOverride.fromJson({'reason': 'x'}), isNull, reason: 'no status, no override');
      final o = DayOverride.fromJson({'status': 'present', 'reason': 'মিটিং', 'byName': 'রফিক', 'at': '2026-11-14T05:00:00Z'}, halfDay: true)!;
      expect((o.status, o.reason, o.byName, o.at, o.isHalfDay), ('present', 'মিটিং', 'রফিক', DateTime.utc(2026, 11, 14, 5), true));
      final back = DayOverride.decode('{"status":"present","reason":"মিটিং","byName":"রফিক","at":"2026-11-14T05:00:00.000Z","halfDay":true}')!;
      expect((back.status, back.isHalfDay, back.at), ('present', true, DateTime.utc(2026, 11, 14, 5)));
      expect(DayOverride.decode('not json'), isNull);
      expect(DayOverride.decode(null), isNull);
      expect(const DayOverride(status: 'absent', reason: '', halfDay: true).isHalfDay, isFalse, reason: 'half day only with present');
    });

    test("counted present: the server's number wins; else a work-in is 1, half a day 0.5, none 0", () {
      final t = DateTime.utc(2026, 11, 2, 3);
      // FR-M-130: the wire value is a boolean (a number is still read).
      expect([
        countedPresentFromWire(true, halfDay: false),
        countedPresentFromWire(true, halfDay: true),
        countedPresentFromWire(false, halfDay: false),
        countedPresentFromWire(0.5, halfDay: false),
        countedPresentFromWire(null, halfDay: false),
        countedPresentFromWire('x', halfDay: false),
      ], [1, 0.5, 0, 0.5, null, null]);
      expect(countedPresentOf(counted: 0, firstIn: t, halfDay: false), 0);
      expect(countedPresentOf(counted: 0.5, firstIn: null, halfDay: false), 0.5);
      expect(countedPresentOf(counted: null, firstIn: t, halfDay: false), 1);
      expect(countedPresentOf(counted: null, firstIn: t, halfDay: true), 0.5);
      expect(countedPresentOf(counted: null, firstIn: null, halfDay: false), 0);
    });

    test('the push opens that day; another type is not ours', () {
      expect(overridePushRoute({'type': 'attendance.overridden', 'businessDate': '2026-11-13', 'status': 'absent'}), '/attendance/month?month=2026-11&day=2026-11-13');
      expect(overridePushRoute({'type': 'attendance.overridden', 'businessDate': 'bad'}), '/attendance/month');
      expect(overridePushRoute({'type': 'sync'}), isNull);
    });
  });

  group('data', () {
    late Harness h;
    setUp(() => h = Harness());
    tearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await h.dispose();
    });

    test('the pull stores the override and counted present; a later day without one clears it', () async {
      await h.signIn();
      final db = h.read(databaseProvider);
      final handler = AttendanceDayPullHandler();
      await handler.upsert(db, 'a', overriddenDay('2026-11-13'));
      var row = (await db.select(db.attendanceDays).get()).single;
      expect(row.countedPresent, 0);
      expect(DayOverride.decode(row.overrideJson)!.status, 'absent');
      await handler.upsert(db, 'a', lateDay('2026-11-13', 0));
      row = (await db.select(db.attendanceDays).get()).single;
      expect([row.countedPresent, row.overrideJson], [1, null], reason: 'the server counts it present again; the override is gone');
    });

    test("today: the phone's big late estimate yields to the server's overridden day", () async {
      h.api.selfieRequired = false;
      await h.signIn();
      h.clock.now = DateTime.utc(2026, 11, 15, 5, 10); // 11:10 Dhaka: the phone says big late
      final sub = h.container.listen(todayAttendanceProvider, (_, _) {});
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(h.read(todayAttendanceProvider).value!.lateKind, LateKind.big);

      // The admin set today present (a field meeting): the server's day has no late and no kind yet.
      final day = {...overriddenDay('2026-11-15', status: 'present', counted: true), 'lateKind': null};
      await AttendanceDayPullHandler().upsert(h.read(databaseProvider), 'x', day);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final today = h.read(todayAttendanceProvider).value!;
      expect((today.lateMin, today.lateKind, today.override?.status), (0, LateKind.none, 'present'));
      sub.close();
    });

    test('my month counts present days from countedPresent, overrides included', () async {
      await h.signIn();
      final answer = novemberAnswer();
      final days = [...(answer['days']! as List).cast<Map<String, Object?>>()];
      days[5] = overriddenDay('2026-11-13'); // was on time: now absent (0)
      days[6] = overriddenDay('2026-11-15', status: 'present', halfDay: true, counted: true, lateMin: 130);
      h.api.myMonths['2026-11'] = {...answer, 'days': days};
      final sub = h.container.listen(attendanceMonthProvider('2026-11'), (_, _) {});
      await h.read(attendanceServiceProvider).refreshMonth('2026-11');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final v = h.read(attendanceMonthProvider('2026-11'))!;
      // 5 ordinary days (countedPresent true: 1 each) + 0 + 0.5 (true on a half day).
      expect(v.presentDays, 5.5);
      expect(v.days.firstWhere((d) => d.date == '2026-11-15').override!.isHalfDay, isTrue);
      sub.close();
    });
  });

  group('push', () {
    late Harness h;
    late FakePushTransport transport;
    setUp(() {
      transport = FakePushTransport();
      h = Harness(extra: [pushTransportProvider.overrideWithValue(transport)]);
    });
    tearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await h.dispose();
    });

    Future<void> idle() => Future<void>.delayed(const Duration(milliseconds: 30));

    test('attendance.overridden: pulls, shows on the general channel; a tap (in front or from FCM) opens that day', () async {
      await h.signIn();
      final push = h.read(pushServiceProvider);
      await push.start();
      final opened = <String>[];
      final sub = h.read(pushOpenRequestsProvider).stream.listen(opened.add);
      final pulls = h.api.pullQueries.length;
      const data = {'type': 'attendance.overridden', 'businessDate': '2026-11-13', 'status': 'absent'};
      transport.incoming.add(const PushMessage(data: data, title: 'হাজিরা পরিবর্তন', body: 'আপনার 13 নভেম্বর এর হাজিরা অ্যাডমিন অনুপস্থিত করেছেন: ভুল GPS'));
      await idle();
      await h.read(syncEngineProvider).syncNow();
      expect(h.api.pullQueries.length, greaterThan(pulls));
      final id = h.reminders.shown.keys.single;
      expect(h.reminders.shownChannels[id], NotificationChannels.general);
      expect(h.reminders.shownPayloads[id], '/attendance/month?month=2026-11&day=2026-11-13');

      h.reminders.tapController.add(h.reminders.shownPayloads[id]!);
      await idle();
      transport.incoming.add(const PushMessage(data: data, opened: true));
      await idle();
      expect(opened, ['/attendance/month?month=2026-11&day=2026-11-13', '/attendance/month?month=2026-11&day=2026-11-13']);
      expect(h.reminders.shown, hasLength(1), reason: 'a tapped message is not shown again');

      // In the background Android showed it already: the app only pulls.
      transport.incoming.add(const PushMessage(data: data, forwarded: true));
      await idle();
      expect(h.reminders.shown, hasLength(1));
      await sub.cancel();
    });
  });

  group('screens', () {
    Future<void> settle(WidgetTester t, {int rounds = 10}) async {
      for (var i = 0; i < rounds; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('the tapped day opens on my month with who changed it, why and when; the hub shows it too', (t) async {
      final h = Harness();
      await t.runAsync(() async {
        await h.signIn();
        final answer = novemberAnswer();
        h.api.myMonths['2026-11'] = {
          ...answer,
          'days': [...(answer['days']! as List).take(5), overriddenDay('2026-11-13'), (answer['days']! as List)[6]],
        };
        h.clock.now = DateTime.utc(2026, 11, 15, 5, 10);
      });
      t.view.physicalSize = const Size(412, 1400) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
      await settle(t);
      h.read(pushOpenRequestsProvider).add('/attendance/month?month=2026-11&day=2026-11-13');
      await settle(t);
      expect(find.byType(AttendanceHubScreen), findsOneWidget);
      // Owner request 2026-12-03: the opened day in one sentence at the top.
      expect(find.byKey(const Key('att-override-sentence')), findsOneWidget);
      expect(find.text('13 নভেম্বর তারিখে আপনার হাজিরা রফিক (অ্যাডমিন) "অনুপস্থিত" করেছেন: ভুল GPS, অফিসে ছিলেন না'), findsOneWidget);
      final note = find.descendant(of: find.byKey(const Key('month-day-2026-11-13')), matching: find.byKey(const Key('att-override')));
      expect(note, findsOneWidget);
      expect(find.text('অ্যাডমিন পরিবর্তন করেছেন: অনুপস্থিত'), findsOneWidget);
      expect(find.text('কারণ: ভুল GPS, অফিসে ছিলেন না'), findsOneWidget);
      expect(find.textContaining('রফিক (অ্যাডমিন) · '), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^অ্যাডমিন পরিবর্তন করেছেন: অনুপস্থিত. কারণ: ভুল GPS')), findsOneWidget);
      // 5 small-late days + 0 (absent) + the big late day (a half day: 0.5; no countedPresent from this server).
      expect(find.text('উপস্থিত: 5.5 দিন'), findsOneWidget);

      h.read(routerProvider).go('/attendance');
      await settle(t);
      expect(find.byKey(const Key('att-override')), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      h.container.dispose();
      await t.pump(const Duration(milliseconds: 50));
    });
  });
}
