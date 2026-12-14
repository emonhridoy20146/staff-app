import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/feature/feature_manifest.dart';
import 'package:staff_app/core/location/location_engine.dart';
import 'package:staff_app/core/notifications/push_router.dart';
import 'package:staff_app/core/format/digits.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/core/time/clock.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/location/location.dart';
import 'package:staff_app/features/location/src/location_tracker.dart' show setAsideStatesKey;
import 'package:staff_app/features/promises/promises.dart';
import 'package:staff_app/features/prospects/prospects.dart';
import 'package:staff_app/l10n/app_localizations_bn.dart';
import 'package:staff_app/l10n/app_localizations_en.dart';

import 'helpers.dart';

/// FR-M-090 (contract 1.58.0 §3.9s, field-api FR-LOC-014..018): tracking that does not stop silently — state events
/// from the native service reach the server, the watchdog's wake / alert pushes, and the location on promises and
/// prospects.
void main() {
  test('FR-M-141: tracking is wanted on duty, on a break only when the office tracks breaks', () {
    expect(trackingWanted(DayStatus.onDuty, trackDuringBreak: false), isTrue);
    expect(trackingWanted(DayStatus.onBreak, trackDuringBreak: false), isFalse);
    expect(trackingWanted(DayStatus.onBreak, trackDuringBreak: true), isTrue);
    expect(trackingWanted(DayStatus.offDuty, trackDuringBreak: true), isFalse);
    expect(trackingWanted(null, trackDuringBreak: true), isFalse);
    expect(pausedForBreak(DayStatus.onBreak, trackDuringBreak: false), isTrue);
    expect(pausedForBreak(DayStatus.onBreak, trackDuringBreak: true), isFalse);
  });

  const channel = MethodChannel('com.howlader.staff/permissions');

  group('TrackingPushHandler', () {
    late FixedClock clock;
    late List<String?> wakes;
    late List<String?> alerts;
    late TrackingPushHandler handler;

    setUp(() {
      clock = FixedClock(DateTime.utc(2026, 11, 30, 5));
      wakes = [];
      alerts = [];
      handler = TrackingPushHandler(clock: clock, wake: (k) async => wakes.add(k), alert: (k) async => alerts.add(k));
    });

    test('tracking.wake restarts tracking (shows nothing); a repeat within a minute is folded', () async {
      expect(handler.handle({'type': 'tracking.wake', 'incidentId': 'i1', 'kind': 'tracking_lost'}), isTrue);
      expect(handler.handle({'type': 'tracking.wake', 'incidentId': 'i1', 'kind': 'tracking_lost'}), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(wakes, ['tracking_lost']);
      clock.advance(const Duration(minutes: 10));
      handler.handle({'type': 'tracking.wake', 'incidentId': 'i1', 'kind': 'gps_off'});
      await Future<void>.delayed(Duration.zero);
      expect(wakes, ['tracking_lost', 'gps_off']);
      expect(alerts, isEmpty);
    });

    test('tracking.alert is shown; other types are not its own', () async {
      expect(handler.handle({'type': 'tracking.alert', 'incidentId': 'i2', 'kind': 'gps_off'}), isTrue);
      expect(handler.handle({'type': 'sync', 'reason': 'erp'}), isFalse);
      expect(handler.handle({'type': 'something.new'}), isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(alerts, ['gps_off']);
    });

    test('alert words: GPS off asks to turn it on, a lost signal to open the app', () {
      final bn = AppLocalizationsBn();
      expect(trackingAlertText(bn, 'gps_off').title, 'GPS বন্ধ — এখনই চালু করুন');
      expect(trackingAlertText(bn, 'tracking_lost').title, contains('অ্যাপ খুলুন'));
      expect(trackingAlertText(AppLocalizationsEn(), null).title, contains('open the app'));
    });
  });

  group('PushRouter', () {
    test('sync goes to the sync trigger, tracking types to the location feature, unknown types nowhere', () {
      final seen = <String>[];
      final c = ProviderContainer(overrides: [
        clockProvider.overrideWithValue(FixedClock(DateTime.utc(2026, 11, 30, 5))),
        featureManifestsProvider.overrideWithValue([
          FeatureManifest(name: 'a', pushMessages: [PushMessageDef(id: 'x', handle: (_, d) => d['type'] == 'x' && (seen..add('x')).isNotEmpty)]),
          FeatureManifest(name: 'b', pushMessages: [PushMessageDef(id: 'y', handle: (_, d) => d['type'] == 'y' && (seen..add('y')).isNotEmpty)]),
        ]),
      ]);
      addTearDown(c.dispose);
      final r = c.read(pushRouterProvider);
      expect(r.route({'type': 'y'}), isTrue);
      expect(r.route({'type': 'x'}), isTrue);
      expect(r.route({'type': 'z'}), isFalse);
      expect(seen, ['y', 'x']);
    });

    test('the location manifest declares the tracking pushes', () {
      expect(locationManifest.pushMessages.map((p) => p.id), ['tracking']);
    });
  });

  group('on the phone', () {
    late Harness h;
    late List<MethodCall> calls;
    late String nativeStates;
    var gpsOn = true;

    setUp(() {
      h = Harness();
      calls = [];
      gpsOn = true;
      nativeStates = '[]';
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
        calls.add(c);
        switch (c.method) {
          case 'readBufferedStates':
            final s = nativeStates;
            nativeStates = '[]';
            return s;
          case 'readBufferedPoints':
            return '[]';
          case 'locationState':
            return {'permission': 'always', 'gpsOn': gpsOn, 'batteryOptimized': false};
          case 'isTrackingAuthFailed':
            return false;
          default:
            return true;
        }
      });
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await h.dispose();
    });

    LocationTracker tracker() => h.read(locationTrackerProvider);
    Future<void> idle() => Future<void>.delayed(const Duration(milliseconds: 50));

    Future<void> workIn() async {
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, fix: await h.read(locationEngineProvider).currentFix(), selfie: testJpeg());
      await h.read(syncEngineProvider).kick(reason: 'test');
      await tracker().reconcile(onDuty: true);
      await idle();
    }

    test('state events the native service queued are sent with the access token, once', () async {
      await h.signIn();
      await workIn();
      nativeStates = jsonEncode([
        {'at': '2026-11-15T04:10:00.000Z', 'kind': 'gps_off', 'gpsOn': false},
        {'at': '2026-11-15T04:14:30.000Z', 'kind': 'gps_on', 'gpsOn': true},
      ]);
      await tracker().sendBufferedStates();
      expect(h.api.locationStates.map((e) => e['kind']), containsAllInOrder(['gps_off', 'gps_on']));
      final n = h.api.locationStates.length;
      await tracker().sendBufferedStates();
      expect(h.api.locationStates, hasLength(n), reason: 'nothing is sent twice');
    });

    test('offline: the events wait and go with the next try', () async {
      await h.signIn();
      await workIn();
      h.api.locationStates.clear();
      nativeStates = jsonEncode([
        {'at': '2026-11-15T04:20:00.000Z', 'kind': 'battery_saver_on', 'batteryOptimized': true},
      ]);
      h.api.offline = true;
      await tracker().sendBufferedStates();
      expect(h.api.locationStates, isEmpty);
      h.api.offline = false;
      await tracker().sendBufferedStates();
      expect(h.api.locationStates.map((e) => e['kind']), ['battery_saver_on']);
    });

    test('a batch the server refuses with 400 is set aside and counted (never deleted), so later events still arrive; precise (1.96.0) is accepted', () async {
      await h.signIn();
      await workIn();
      h.api.locationStates.clear();
      nativeStates = jsonEncode([
        {'at': '2026-11-15T04:30:00.000Z', 'kind': 'gps_off', 'gpsOn': false, 'unknownField': 1},
      ]);
      final pointsBefore = await h.read(databaseProvider).select(h.read(databaseProvider).locationQueue).get();
      await tracker().sendBufferedStates();
      expect(h.api.locationStates, isEmpty, reason: 'refused with 400');
      // Set aside on the phone with the reason and counted, never deleted; no point is touched.
      final kept = jsonDecode((await h.read(databaseProvider).kvGet(setAsideStatesKey))!) as Map<String, dynamic>;
      final event = (kept['events'] as List).single as Map<String, dynamic>;
      expect([kept['today'], event['kind'], event['_why']], [1, 'gps_off', 'VALIDATION_FAILED']);
      expect(await h.read(databaseProvider).select(h.read(databaseProvider).locationQueue).get(), hasLength(pointsBefore.length));
      nativeStates = jsonEncode([
        {'at': '2026-11-15T04:31:00.000Z', 'kind': 'permission_changed', 'permission': 'while_in_use', 'precise': false},
      ]);
      await tracker().sendBufferedStates();
      expect(h.api.locationStates.map((e) => e['kind']), ['permission_changed'], reason: 'only the refused batch is affected; the next one goes');
      expect(h.api.locationStates.single['precise'], false);
      final after = jsonDecode((await h.read(databaseProvider).kvGet(setAsideStatesKey))!) as Map<String, dynamic>;
      expect(after['today'], 1, reason: 'a batch the server took is not counted');
    });

    test('tracking.wake on duty: the service is (re)started with reason wake and the state is reported', () async {
      await h.signIn();
      await workIn();
      h.api.locationStates.clear();
      gpsOn = false;
      final hb = h.api.heartbeats.length;
      await tracker().onWake('gps_off');
      final start = calls.lastWhere((c) => c.method == 'startNativeTracking');
      expect((start.arguments as Map)['reason'], 'wake');
      final e = h.api.locationStates.single;
      expect(e['kind'], 'gps_off');
      expect(e['gpsOn'], false);
      expect(e['permission'], 'always');
      expect(e['reason'], 'wake:gps_off');
      expect(e.keys.toSet().difference({'at', 'kind', 'permission', 'gpsOn', 'batteryOptimized', 'reason'}), isEmpty, reason: 'only LocationStateEvent fields');
      expect(h.api.heartbeats.length, greaterThan(hb));
    });

    test('FR-M-132: the native start carries the duty start and the notification words', () async {
      await h.signIn();
      // In the app the background wiring listens to today's attendance; here the test does.
      final sub = h.container.listen(todayAttendanceProvider, (_, _) {});
      await workIn();
      final start = calls.lastWhere((c) => c.method == 'startNativeTracking').arguments as Map;
      final firstIn = h.read(todayAttendanceProvider).value!.firstIn!;
      expect(start['sinceMs'], firstIn.millisecondsSinceEpoch);
      final labels = (start['labels'] as Map).cast<String, String>();
      expect(labels['since'], contains('{time}'));
      expect(labels['waiting'], contains('{n}'));
      expect(labels['gpsOn'], contains('{m}'));
      expect(labels['digits'], h.read(fmtProvider).digits == DigitStyle.bangla ? 'bn' : 'latin', reason: 'the app\'s digit setting');
      sub.close();
    });

    test('FR-M-141: a break stops tracking (location.trackDuringBreak off); the break end starts it again', () async {
      await h.signIn();
      final att = h.container.listen(todayAttendanceProvider, (_, _) {});
      await workIn();
      expect(tracker().isRunning, isTrue);
      // What the background wiring does on each attendance change (locationBackgroundProvider).
      Future<void> follow() async {
        await idle();
        await tracker().reconcile(onDuty: trackingWanted(h.read(todayAttendanceProvider).value?.status, trackDuringBreak: false));
        await idle();
      }

      calls.clear();
      await h.read(attendanceServiceProvider).record(AttendanceEventType.breakStart, fix: await h.read(locationEngineProvider).currentFix());
      await follow();
      expect(h.read(todayAttendanceProvider).value?.status, DayStatus.onBreak);
      expect(calls.map((c) => c.method), contains('stopNativeTracking'), reason: 'no GPS at lunch');
      expect(tracker().isRunning, isFalse);
      calls.clear();
      await h.read(attendanceServiceProvider).record(AttendanceEventType.breakEnd, fix: await h.read(locationEngineProvider).currentFix());
      await follow();
      expect(calls.map((c) => c.method), contains('startNativeTracking'));
      att.close();
    });

    test('tracking.wake off duty does nothing at all (CLAUDE.md §2.6)', () async {
      await h.signIn();
      await tracker().reconcile(onDuty: false);
      calls.clear();
      await tracker().onWake('tracking_lost');
      expect(calls.where((c) => c.method == 'startNativeTracking'), isEmpty);
      expect(h.api.locationStates, isEmpty);
    });

    test('tracking.alert shows a visible notification in the staff member\'s language', () async {
      await h.signIn();
      expect(h.read(pushRouterProvider).route({'type': 'tracking.alert', 'incidentId': 'i9', 'kind': 'gps_off'}), isTrue);
      await idle();
      expect(h.reminders.shown[trackingAlertNotificationId], 'GPS বন্ধ — এখনই চালু করুন');
    });

    test('promise: made with the location (geo), or without it with the reason (contract 1.58.0)', () async {
      await h.signIn();
      final db = h.read(databaseProvider);
      final customer = (await db.select(db.customers).get()).first;
      final fix = GeoFix(lat: 22.71, lng: 90.35, accuracyM: 7, fixAt: h.clock.nowUtc());
      Future<Map<String, dynamic>> lastPayload() async {
        final rows = await (db.select(db.outbox)..where((t) => t.entity.equals('promise'))).get();
        return jsonDecode(rows.last.payloadJson) as Map<String, dynamic>;
      }

      await h.read(promiseServiceProvider).record(customerId: customer.serverId, date: '2026-11-20', amountPoisha: 50000, reminderTitle: 't', reminderBody: 'b', fix: fix);
      final p1 = await lastPayload();
      expect((p1['geo'] as Map)['lat'], 22.71);
      expect(p1.containsKey('geoUnavailableReason'), isFalse);

      await h.read(promiseServiceProvider).record(customerId: customer.serverId, date: '2026-11-21', amountPoisha: 60000, reminderTitle: 't', reminderBody: 'b', noFixReason: 'location_off');
      final p2 = await lastPayload();
      expect(p2['geo'], isNull);
      expect(p2['geoUnavailableReason'], 'location_off');
    });

    test('prospect on duty without a location says why; off duty nothing about location is sent', () async {
      await h.signIn();
      const draft = (name: 'রহিম', phones: ['01711223344'], address: '', note: '');
      final db = h.read(databaseProvider);
      Future<Map<String, dynamic>> payloadOf(String id) async {
        final ob = await (db.select(db.outbox)..where((t) => t.mutationId.equals(id))).getSingle();
        return jsonDecode(ob.payloadJson) as Map<String, dynamic>;
      }

      final off = await h.read(prospectServiceProvider).create(draft, noFixReason: 'timeout');
      expect((await payloadOf(off)).containsKey('geoUnavailableReason'), isFalse, reason: 'off duty');

      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, fix: await h.read(locationEngineProvider).currentFix(), selfie: testJpeg());
      final sub = h.container.listen(todayAttendanceProvider, (_, _) {});
      addTearDown(sub.close);
      await idle();
      final on = await h.read(prospectServiceProvider).create((name: 'করিম', phones: ['01811223344'], address: '', note: ''), noFixReason: 'timeout');
      final p = await payloadOf(on);
      expect(p['geoUnavailableReason'], 'timeout');
      expect(p.containsKey('location'), isFalse);
    });
  });
}
