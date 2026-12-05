import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/media/media.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/sync/device_state.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/sync/sync.dart';

import 'helpers.dart';

/// Why an attendance event has no location or photo (FR-M-089, contract 1.57.0 §3.9r): the event says its photo
/// follows, every sync reports the phone's state, and photos that cannot upload are retried and shown.
void main() {
  late Harness h;

  Future<MediaQueueRow> mediaRow(String id) {
    final db = h.read(databaseProvider);
    return (db.select(db.mediaQueue)..where((t) => t.clientId.equals(id))).getSingle();
  }

  Future<String> queuePhoto({String owner = 'nothing'}) async {
    final p = await processPhoto(testJpeg(), watermark: 'test');
    return h.read(mediaServiceProvider).enqueue(photo: p, kind: 'selfie', ownerEntity: owner, ownerClientId: 'x-1');
  }

  group('attendance_event', () {
    setUp(() => h = Harness());
    tearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await h.dispose();
    });

    test('with a photo: selfiePending true, and still geo (null + reason) without a fix', () async {
      await h.signIn();
      final db = h.read(databaseProvider);
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, selfie: testJpeg());
      final ev = await (db.select(db.outbox)..where((t) => t.entity.equals('attendance_event'))).getSingle();
      final p = jsonDecode(ev.payloadJson) as Map<String, dynamic>;
      expect(p['selfiePending'], isTrue);
      expect(p.containsKey('geo'), isTrue, reason: 'never an app event without geo');
      expect(p['geo'], isNull);
      expect(p['geoUnavailableReason'], isNotNull);
      expect(p.containsKey('selfieMediaId'), isFalse);
      // The photo is queued with the event, in the same save.
      final photo = await (db.select(db.mediaQueue)..where((t) => t.ownerClientId.equals(ev.mutationId))).getSingle();
      expect(photo.kind, 'selfie');
      await h.read(syncEngineProvider).kick(reason: 'test');
      expect(h.api.appliedPayloads[ev.mutationId]?['selfiePending'], isTrue);
    });

    test('without a photo (a break): no selfiePending', () async {
      await h.signIn();
      final s = h.read(attendanceServiceProvider);
      await s.record(AttendanceEventType.workIn, selfie: testJpeg());
      h.clock.advance(const Duration(hours: 1));
      await s.record(AttendanceEventType.breakStart);
      final db = h.read(databaseProvider);
      final rows = await (db.select(db.outbox)..where((t) => t.entity.equals('attendance_event'))).get();
      final brk = rows.map((r) => jsonDecode(r.payloadJson) as Map<String, dynamic>).firstWhere((p) => p['type'] == 'break_start');
      expect(brk.containsKey('selfiePending'), isFalse);
      expect(brk.containsKey('geo'), isTrue);
    });
  });

  group('deviceState', () {
    tearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await h.dispose();
    });

    test('every push and pull reports outbox, photos, permission, GPS and battery; X-Client on every call', () async {
      h = Harness(extra: [
        deviceStateReaderProvider.overrideWith(
          (ref) => DeviceStateReader(
            ref.watch(databaseProvider),
            platform: () async => (locationPermission: 'denied', gpsOn: false, batteryOptimized: true),
          ),
        ),
      ]);
      await h.signIn();
      // One photo that cannot upload, one that has not been tried.
      h.api.uploadsFail = true;
      await queuePhoto();
      await h.read(mediaServiceProvider).uploadPending();
      h.api.uploadsFail = false;
      await queuePhoto();
      h.api.pushDeviceStates.clear();
      h.api.pullQueries.clear();
      h.api.syncClientHeaders.clear();

      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, selfie: testJpeg());
      await h.read(syncEngineProvider).kick(reason: 'test');

      final pushed = h.api.pushDeviceStates.firstWhere((s) => s != null)!;
      expect(pushed['outboxPending'], greaterThanOrEqualTo(1), reason: 'the event being sent');
      expect(pushed['mediaFailed'], 1);
      expect(pushed['mediaPending'], greaterThanOrEqualTo(1));
      expect(pushed['locationPermission'], 'denied');
      expect(pushed['gpsOn'], false);
      expect(pushed['batteryOptimized'], true);
      expect(h.api.pushDeviceStates, everyElement(isNotNull), reason: 'on every push');

      final q = h.api.pullQueries.last;
      expect(q['locationPermission'], 'denied');
      expect(q['gpsOn'], 'false');
      expect(q['batteryOptimized'], 'true');
      expect(q['mediaFailed'], '1');
      expect(q.containsKey('outboxPending'), isTrue);
      expect(q['cursor'], isNotNull);

      expect(h.api.syncClientHeaders, isNotEmpty);
      expect(h.api.syncClientHeaders, everyElement(startsWith('staff-app/')));
    });

    test('real platform probe: Geolocator permission and GPS; unknown battery is left out', () async {
      h = Harness();
      await h.signIn();
      final s = await h.read(deviceStateReaderProvider).read();
      // The test phone grants "Allow all the time" (helpers.dart), as duty needs it (FR-M-090).
      expect(s.locationPermission, 'always');
      expect(s.gpsOn, isTrue);
      expect(s.toJson().containsKey('batteryOptimized'), isFalse, reason: 'no native channel in tests');
      expect(s.outboxPending, isNotNull);
    });

    test('a probe that throws never fails the sync', () async {
      h = Harness(extra: [
        deviceStateReaderProvider.overrideWith(
          (ref) => DeviceStateReader(ref.watch(databaseProvider), platform: () => throw StateError('no plugin')),
        ),
      ]);
      await h.signIn();
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, selfie: testJpeg());
      await h.read(syncEngineProvider).kick(reason: 'test');
      expect(h.read(syncEngineProvider).current.lastErrorCode, isNull);
      final pushed = h.api.pushDeviceStates.lastWhere((s) => s != null)!;
      expect(pushed.containsKey('gpsOn'), isFalse);
      expect(pushed['outboxPending'], isNotNull);
    });
  });

  test('locationPermissionWire maps like the location heartbeat', () {
    expect(const DeviceState(gpsOn: true, mediaPending: 0).toJson(), {'mediaPending': 0, 'gpsOn': true});
    expect(const DeviceState(gpsOn: true, mediaPending: 0).toQuery(), {'mediaPending': '0', 'gpsOn': 'true'});
    expect(const DeviceState().toJson(), isEmpty);
  });

  group('photo queue recovery', () {
    setUp(() => h = Harness());
    tearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await h.dispose();
    });

    test('network back: a photo that failed for want of a network goes at once; other failures keep their backoff', () async {
      await h.signIn();
      final m = h.read(mediaServiceProvider);
      final offlineId = await queuePhoto();
      h.api.offline = true;
      await m.uploadPending();
      h.api.offline = false;
      final serverId = await queuePhoto();
      h.api.uploadsFail = true;
      await m.uploadPending();
      expect((await mediaRow(offlineId)).lastError, 'presign:NETWORK');
      expect((await mediaRow(serverId)).lastError, 'upload:UNAVAILABLE');
      h.api.uploadsFail = false;

      await m.onNetworkBack();
      expect((await mediaRow(offlineId)).state, 'confirmed');
      final held = await mediaRow(serverId);
      expect(held.state, 'failed', reason: 'still in its backoff');
      expect(held.nextAttemptAt, isNotNull);
      // Its backoff over, the next run sends it on its own.
      h.clock.advance(const Duration(minutes: 1));
      await m.uploadPending();
      expect((await mediaRow(serverId)).state, 'confirmed');
    });

    test('app open: a selfie on the server whose link never went is linked once', () async {
      await h.signIn();
      final db = h.read(databaseProvider);
      await h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, selfie: testJpeg());
      await h.read(mediaServiceProvider).uploadPending();
      Future<List<OutboxRow>> links() => (db.select(db.outbox)..where((t) => t.entity.equals('attendance_selfie'))).get();
      expect(await links(), hasLength(1));
      // The app was closed between the upload and the link.
      await (db.delete(db.outbox)..where((t) => t.entity.equals('attendance_selfie'))).go();

      await h.read(mediaServiceProvider).recover();
      expect(await links(), hasLength(1));
      await h.read(mediaServiceProvider).recover();
      expect(await links(), hasLength(1), reason: 'idempotent');
    });

    test('photos are never deleted, however often they fail; the 3rd failure makes it a problem', () async {
      await h.signIn();
      final id = await queuePhoto();
      h.api.uploadsFail = true;
      for (var i = 0; i < 3; i++) {
        await h.read(mediaServiceProvider).retryNow(id);
        expect(isStuckPhoto(await mediaRow(id)), i == 2);
      }
      h.clock.advance(const Duration(days: 30));
      await h.read(mediaServiceProvider).purgeOld();
      expect((await mediaRow(id)).state, 'failed');
    });
  });

  testWidgets('a photo that keeps failing is under Problems with Retry and counts in the Today banner', (t) async {
    h = Harness();
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 892) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final id = await t.runAsync(() async {
      final id = await queuePhoto();
      final db = h.read(databaseProvider);
      await (db.update(db.mediaQueue)..where((r) => r.clientId.equals(id))).write(
        MediaQueueCompanion(
          state: const Value('failed'),
          attempts: const Value(stuckPhotoAttempts),
          lastError: const Value('upload:UNAVAILABLE'),
          nextAttemptAt: Value(h.clock.nowUtc().add(const Duration(minutes: 10))),
        ),
      );
      return id;
    });
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle();
    // The Collected-today card above it now carries deposited and cash in hand, so the banner can sit below the fold.
    await t.scrollUntilVisible(find.byType(SyncProblemsBanner), 200, scrollable: find.byType(Scrollable).first);
    expect(find.byType(SyncProblemsBanner), findsOneWidget);
    h.read(routerProvider).go('/sync');
    await settle();
    final stuck = find.byKey(const ValueKey('stuck-photos'));
    await t.ensureVisible(stuck);
    await settle();
    expect(stuck, findsOneWidget);
    expect(find.text('এই ছবিগুলো বারবার পাঠানো যাচ্ছে না। ফোন নিজে থেকেই আবার চেষ্টা করছে; এখনই পাঠাতে ‘আবার চেষ্টা করুন’ চাপুন। সার্ভার ছবি না পাওয়া পর্যন্ত এই ফোন থেকে কিছু মোছা হয় না।'), findsOneWidget);
    final retry = find.descendant(of: stuck, matching: find.byType(TextButton));
    expect(t.getSize(retry).height, greaterThanOrEqualTo(48));
    await t.tap(retry);
    await settle();
    final r = await t.runAsync(() => mediaRow(id!));
    expect(r!.state, 'confirmed', reason: '${r.lastError}');
    expect(stuck, findsNothing);
  });
}
