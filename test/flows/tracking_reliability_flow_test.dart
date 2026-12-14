import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/location/location_engine.dart';
import 'package:staff_app/core/location/tracking/filters.dart';
import 'package:staff_app/core/location/tracking/native_tracking_service.dart';
import 'package:staff_app/core/location/tracking/tracking_provider.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/theme/app_theme.dart';
import 'package:staff_app/core/time/clock.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/location/location.dart';
import 'package:staff_app/features/location/src/location_tracker.dart' show trackingBufferStatsProvider, setAsideStateEvents;
import 'package:staff_app/features/location/src/location_widgets.dart';
import 'package:staff_app/features/location/src/oem_battery_guide_screen.dart' show oemBrands;
import 'package:staff_app/l10n/app_localizations.dart';
import 'package:staff_app/l10n/app_localizations_bn.dart';
import 'package:staff_app/l10n/app_localizations_en.dart';

import 'helpers.dart';

/// FR-M-141 (GPS audit 2026-12-13): no silent point loss between the native buffer and the app, one collector at a
/// time, the server-corrected clock for fix age, the Transsion brands' guide and the native buffer counts on Me.
void main() {
  const channel = MethodChannel('com.howlader.staff/permissions');

  test('M3: the app records points only while the native service is not running (fallback), the paid SDK always', () {
    expect(appRecordsPoints(providerId: 'free', nativeRunning: true), isFalse);
    expect(appRecordsPoints(providerId: 'free', nativeRunning: false), isTrue);
    expect(appRecordsPoints(providerId: 'free', nativeRunning: null), isTrue, reason: 'unknown (no native side): record');
    expect(appRecordsPoints(providerId: 'paid', nativeRunning: true), isTrue);
  });

  test('L1: a last known fix is judged by the server-corrected clock, not the raw device clock', () {
    final gpsTime = DateTime.utc(2026, 12, 13, 6);
    // The phone's own clock is 3 h behind; the server offset corrects it.
    final clock = FixedClock(gpsTime.subtract(const Duration(hours: 3)), offset: const Duration(hours: 3));
    expect(isRecentFixNow(gpsTime.subtract(const Duration(seconds: 30)), clock), isTrue);
    expect(isRecentFixNow(gpsTime.subtract(const Duration(minutes: 3)), clock), isFalse);
    // Against the raw device clock the 3-hour-old fix looked like it came from the future, i.e. "recent".
    expect(isRecentFix(gpsTime.subtract(const Duration(hours: 1)), clock.deviceNowUtc()), isTrue);
    expect(isRecentFixNow(gpsTime.subtract(const Duration(hours: 1)), clock), isFalse);
  });

  test('L5: Tecno, Infinix and itel get their own guide (Phone Master), in both languages', () {
    for (final m in ['TECNO', 'Tecno Mobile Limited', 'INFINIX MOBILITY LIMITED', 'Infinix', 'itel', 'ITEL']) {
      expect(oemBrandFor(m), OemBrandId.transsion, reason: m);
    }
    expect(oemBrandFor('Xiaomi'), OemBrandId.xiaomi);
    expect(oemBrandFor('Google'), OemBrandId.other);
    for (final l in [AppLocalizationsBn(), AppLocalizationsEn()]) {
      final b = oemBrands(l).singleWhere((b) => b.id == OemBrandId.transsion);
      expect(b.name, contains('Tecno'));
      expect(b.steps, hasLength(3));
      expect(b.steps.first, contains('Phone Master'));
    }
  });

  test('H2: the native counts are read from the channel; unknown = none', () {
    final s = TrackingBufferStats.fromMap({'buffered': 12, 'setAside': 3, 'dropped': 0});
    expect((s.buffered, s.setAside, s.dropped), (12, 3, 0));
    expect(TrackingBufferStats.fromMap({}).isEmpty, isTrue);
    // FR-M-090: state events the native service set aside after a 400.
    final st = TrackingBufferStats.fromMap({'statesSetAside': 2});
    expect((st.statesSetAside, st.isEmpty), (2, false));
  });

  group('on the phone', () {
    late Harness h;
    late List<MethodCall> calls;
    late String nativePoints;
    late bool nativeRunning;

    setUp(() {
      h = Harness();
      calls = [];
      nativePoints = '[]';
      nativeRunning = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
        calls.add(c);
        switch (c.method) {
          case 'readBufferedPoints':
            return nativePoints; // read without clearing (claimed on the native side)
          case 'clearBufferedPoints':
            nativePoints = '[]';
            return true;
          case 'readBufferedStates':
            return '[]';
          case 'isNativeTrackingRunning':
            return nativeRunning;
          case 'isTrackingAuthFailed':
            return false;
          case 'locationState':
            return {'permission': 'always', 'gpsOn': true, 'batteryOptimized': false};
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
    Future<int> queued() async => (await h.read(databaseProvider).select(h.read(databaseProvider).locationQueue).get()).length;

    Future<void> workIn() async {
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, fix: await h.read(locationEngineProvider).currentFix(), selfie: testJpeg());
      await h.read(syncEngineProvider).kick(reason: 'test');
      await tracker().reconcile(onDuty: true);
      await idle();
    }

    RawLocation pt(int sec, {double lat = 22.70}) => RawLocation(t: h.clock.nowUtc().add(Duration(seconds: sec)), lat: lat, lng: 90.35, acc: 8);

    test('M2: native points are saved in one transaction, and only then cleared — exactly that many', () async {
      await h.signIn();
      nativePoints = jsonEncode([
        {'t': '2026-11-15T03:50:00.000Z', 'lat': 22.70, 'lng': 90.35, 'acc': 9.0, 'mock': false},
        {'t': '2026-11-15T03:50:30.000Z', 'lat': 22.701, 'lng': 90.35, 'mock': false}, // no accuracy
      ]);
      await tracker().importBufferedPoints();
      final rows = await h.read(databaseProvider).select(h.read(databaseProvider).locationQueue).get();
      expect(rows, hasLength(2));
      expect(rows.last.acc, unknownAccuracyM, reason: 'no accuracy is rough, never "perfect" 0.0');
      final i = calls.indexWhere((c) => c.method == 'readBufferedPoints');
      final j = calls.indexWhere((c) => c.method == 'clearBufferedPoints');
      expect(j, greaterThan(i));
      expect((calls[j].arguments as Map)['count'], 2);
    });

    test('M2: a failure while saving clears nothing (the points stay on the native side)', () async {
      await h.signIn();
      nativePoints = jsonEncode([
        {'t': '2026-11-15T03:50:00.000Z', 'lat': 22.70, 'lng': 90.35, 'acc': 9.0},
        {'t': 'not a time', 'lat': 22.70, 'lng': 90.35, 'acc': 9.0},
      ]);
      await tracker().importBufferedPoints();
      expect(await queued(), 0, reason: 'one transaction: all or nothing');
      expect(calls.where((c) => c.method == 'clearBufferedPoints'), isEmpty);
      expect(nativePoints, isNot('[]'));
    });

    test('M3: with the native service running the app does not store its own stream points', () async {
      await h.signIn();
      nativeRunning = true;
      await workIn();
      expect(tracker().recordsPoints, isFalse);
      await tracker().handle(pt(0));
      await tracker().handle(pt(30, lat: 22.7013));
      expect(await queued(), 0, reason: 'the native service is the one collector');
      expect(h.read(trackingStatusProvider).lastPointAt, isNotNull, reason: 'the screen still follows the stream');
    });

    test('M3: the native service not running → the app records (fallback)', () async {
      await h.signIn();
      nativeRunning = false;
      await workIn();
      expect(tracker().recordsPoints, isTrue);
      await tracker().handle(pt(0));
      await idle();
      expect(h.api.locationPoints.length + await queued(), greaterThan(0));
    });

    test('M1: once the work-in is on the server the native service is told (once per day)', () async {
      await h.signIn();
      await workIn();
      await tracker().uploadPending();
      await idle();
      await tracker().uploadPending();
      await idle();
      final confirms = calls.where((c) => c.method == 'setWorkInConfirmed').toList();
      expect(confirms, hasLength(1));
      expect((confirms.single.arguments as Map)['date'], h.clock.businessDate());
    });

    test('M1: while the work-in is unsent the native service is not told', () async {
      await h.signIn();
      h.api.offline = true;
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, fix: await h.read(locationEngineProvider).currentFix(), selfie: testJpeg());
      await tracker().reconcile(onDuty: true);
      await idle();
      await tracker().uploadPending();
      await idle();
      expect(calls.where((c) => c.method == 'setWorkInConfirmed'), isEmpty);
    });
  });

  group('Me card', () {
    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 6; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    Future<Harness> show(WidgetTester t, TrackingBufferStats stats, {String lang = 'bn'}) async {
      final h = Harness(extra: [trackingBufferStatsProvider.overrideWith((ref) async => stats)]);
      await t.runAsync(h.signIn);
      t.view.physicalSize = const Size(412, 1400) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          locale: Locale(lang),
          theme: AppTheme.light(),
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SingleChildScrollView(child: TrackingStatusCard())),
        ),
      ));
      await settle(t);
      return h;
    }

    Future<void> done(WidgetTester t, Harness h) async {
      await t.pumpWidget(const SizedBox.shrink());
      h.container.dispose();
      await t.pump(const Duration(milliseconds: 50));
    }

    testWidgets('H2: set-aside and dropped points are said in plain words, only when there are some', (t) async {
      final h = await show(t, const TrackingBufferStats(buffered: 0, setAside: 3, dropped: 2), lang: 'en');
      expect(find.byKey(const Key('tracking-buffer-waiting')), findsNothing);
      expect(find.text('Today the server refused 3 locations — they are kept aside on the phone'), findsOneWidget);
      expect(find.text('Today 2 of the oldest locations were removed: too many were waiting unsent'), findsOneWidget);
      await done(t, h);
    });

    testWidgets('FR-M-090: state events set aside (native and app) are said in one line', (t) async {
      final h = await show(t, const TrackingBufferStats(statesSetAside: 2), lang: 'en');
      await t.runAsync(() => setAsideStateEvents(h.read(databaseProvider), [{'kind': 'gps_on'}], why: 'HTTP_400', businessDate: h.read(businessDateProvider)));
      await settle(t);
      expect(find.text('Today the server refused 3 status reports (GPS, permission) — they are kept aside on the phone'), findsOneWidget);
      await done(t, h);
    });

    testWidgets('H2: nothing to say → no lines; waiting points in Bangla', (t) async {
      final h = await show(t, TrackingBufferStats.none);
      expect(find.byKey(const Key('tracking-buffer-waiting')), findsNothing);
      expect(find.byKey(const Key('tracking-buffer-set-aside')), findsNothing);
      expect(find.byKey(const Key('tracking-states-set-aside')), findsNothing);
      expect(find.byKey(const Key('tracking-buffer-dropped')), findsNothing);
      await done(t, h);
      final h2 = await show(t, const TrackingBufferStats(buffered: 40));
      expect(find.byKey(const Key('tracking-buffer-waiting')), findsOneWidget);
      expect(find.textContaining('ফোনে পাঠানোর অপেক্ষায়'), findsOneWidget);
      await done(t, h2);
    });
  });
}
