import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import '../../../core/api/api_models.dart';
import '../../../core/db/app_database.dart';
import '../../../core/location/location_engine.dart';
import '../../../core/location/tracking/filters.dart';
import '../../../core/location/tracking/free_tracking_provider.dart';
import '../../../core/location/tracking/native_tracking_service.dart';
import '../../../core/location/tracking/paid_tracking_provider.dart';
import '../../../core/location/tracking/sampling.dart';
import '../../../core/location/tracking/tracking_provider.dart';
import '../../../core/location/tracking/tracking_token.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/api/field_api.dart' show ApiException;
import '../../../core/providers.dart';
import '../../../core/format/digits.dart' show DigitStyle;
import '../../../core/settings/duty_settings.dart';
import '../../../core/settings/ui_prefs.dart' show fmtProvider;
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../../attendance/attendance.dart';
import '../../customers/customers.dart';

/// Max points kept on the phone (04-architecture §5.5).
const locationQueueCap = 20000;

/// Upload when this many points are waiting, or every [uploadEvery].
const uploadBatchTrigger = 100;
const uploadEvery = Duration(minutes: 2);
const heartbeatEvery = Duration(minutes: 5);

/// A standing phone may report nothing (distance filter) or only rough
/// fixes; with no point for this long a one-off fix is taken, so the live
/// map gets a position every few minutes on duty (ADR-M20).
const pointAtLeastEvery = Duration(minutes: 2);

/// Tracking keeps running at most this long after the shift end (then it
/// stops even if the staff forgot to end work).
const afterShiftGrace = Duration(hours: 3);

/// When tracking that started on business date [day] must stop: the shift end of that day plus [afterShiftGrace]
/// (FR-M-118, CLAUDE.md §2.6). Taken from the day tracking started on, never from "now": with a shift ending at
/// 21:00 the limit is 00:00, and read again after midnight it moved to the next day, so it never came
/// (study 2026-12-12). [shiftEnd] is `HH:mm`.
DateTime trackingStopAt(String day, String shiftEnd) {
  final p = shiftEnd.split(':').map(int.parse).toList();
  return businessDayStartUtc(day).add(Duration(hours: p[0], minutes: p[1])).add(afterShiftGrace);
}

/// Visit suggestion: stay ≥ 5 min within 60 m of a customer pin.
const dwellForSuggestion = Duration(minutes: 5);
const dwellRadiusM = 60;

/// All providers compiled into this build. Tests override this.
final trackingProvidersProvider = Provider<List<TrackingProvider>>((ref) => [FreeTrackingProvider(), PaidTrackingProvider()]);

class TrackingStatus {
  const TrackingStatus({this.running = false, this.providerId, this.fellBack = false, this.lastPointAt, this.dropped = 0});
  final bool running;

  /// `free` | `paid` — the one actually running.
  final String? providerId;

  /// Admin chose `paid` but this build does not include it.
  final bool fellBack;
  final DateTime? lastPointAt;
  final int dropped;

  TrackingStatus copyWith({bool? running, String? providerId, bool? fellBack, DateTime? lastPointAt, int? dropped}) => TrackingStatus(
        running: running ?? this.running,
        providerId: providerId ?? this.providerId,
        fellBack: fellBack ?? this.fellBack,
        lastPointAt: lastPointAt ?? this.lastPointAt,
        dropped: dropped ?? this.dropped,
      );
}

final trackingStatusProvider = StateProvider<TrackingStatus>((ref) => const TrackingStatus());

class VisitSuggestion {
  const VisitSuggestion({required this.customerId, required this.customerName, required this.dwell});
  final String customerId;
  final String customerName;
  final Duration dwell;
}

final visitSuggestionProvider = StateProvider<VisitSuggestion?>((ref) => null);

/// Duty-aware tracking (FR-M-011, FR-LOC-*): runs only while the staff is
/// on duty (work-in → work-out, breaks included) and within the shift end
/// + 3 h; never off duty, for any feature (CLAUDE.md §2.6).
class LocationTracker {
  LocationTracker(this._ref);
  final Ref _ref;

  TrackingProvider? _provider;
  StreamSubscription<RawLocation>? _sub;
  Timer? _uploadTimer;
  Timer? _heartbeatTimer;
  RawLocation? _prev;
  SamplingProfile? _profile;
  bool _uploading = false;
  bool _wantRunning = false;

  // Dwell detection for visit suggestions.
  RawLocation? _anchor;
  final _dismissed = <String>{};

  AppDatabase get _db => _ref.read(databaseProvider);
  Clock get _clock => _ref.read(clockProvider);
  Map<String, dynamic> get _settings => _ref.read(serverSettingsProvider);

  SamplingConfig get _config => SamplingConfig.fromJson(_settings['location.sampling'] as Map<String, dynamic>?);

  bool get isRunning => _provider?.isRunning ?? false;

  /// Whether the native tracking service runs (null: unknown, no native side). Read at start and every few minutes.
  bool? _nativeRunning;

  /// FR-M-141 (M3): whether points from the provider's stream are stored by the app (see [appRecordsPoints]).
  bool get recordsPoints => appRecordsPoints(providerId: _provider?.id, nativeRunning: _nativeRunning);

  /// The business date the native service was told the work-in is on the server for (FR-M-141, M1).
  String? _workInConfirmedFor;

  /// Evaluates duty, flag and setting; starts / stops / switches provider.
  Future<void> reconcile({required bool onDuty}) async {
    final allowed = onDuty && _ref.read(accessProvider).flag('module.location') && _withinShift();
    _wantRunning = allowed;
    if (!allowed) return stop();
    final choice = selectTrackingProvider(_settings['location.trackingProvider'] as String?, _ref.read(trackingProvidersProvider));
    if (_provider != null && _provider!.id != choice.provider.id) await stop();
    if (_provider == null || !_provider!.isRunning) await _start(choice.provider, fellBack: choice.fellBack);
  }

  /// The business date the running tracking started on; null while it is stopped.
  String? _trackingDay;

  bool _withinShift() => !_clock.nowUtc().isAfter(trackingStopAt(_trackingDay ?? _clock.businessDate(), DutySettings.of(_settings).end));

  Future<void> _start(TrackingProvider provider, {required bool fellBack}) async {
    final l = lookupAppLocalizations(Locale(_ref.read(languageCodeProvider)));
    // Request "Always" (background) location if only "while in use" is granted,
    // so the foreground service survives when the app is backgrounded.
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.whileInUse) {
        await Geolocator.requestPermission();
      }
    } catch (_) {}
    _provider = provider;
    _trackingDay ??= _clock.businessDate();
    _profile = profileFor(Activity.unknown, _config);
    _sub = provider.points.listen((p) => unawaited(handle(p)));
    // FR-M-056: the native service first, so it owns the one "on duty" notification and the
    // position stream below does not open a second one.
    await NativeTrackingService.start(
      title: l.trackingNotificationTitle,
      text: l.trackingNotificationText,
      reason: 'app',
      stopAt: _stopAt(),
      // FR-M-132: on duty since, what waits to sync, and the words of the notification.
      since: _ref.read(todayAttendanceProvider).value?.firstIn,
      labels: dutyNoticeLabels(l, _ref.read(fmtProvider).digits),
    );
    // M3: not awaited, so starting keeps its timing (the timers below are made before anything else can interleave).
    unawaited(NativeTrackingService.probeRunning().then((v) => _nativeRunning = v));
    try {
      await provider.start(_profile!, notificationTitle: l.trackingNotificationTitle, notificationText: l.trackingNotificationText);
    } catch (_) {
      await _sub?.cancel();
      _sub = null;
      _provider = null;
      return;
    }
    _uploadTimer = Timer.periodic(uploadEvery, (_) => unawaited(_everyFewMinutes()));
    _heartbeatTimer = Timer.periodic(heartbeatEvery, (_) => unawaited(_tick()));
    _ref.read(trackingStatusProvider.notifier).state = TrackingStatus(running: true, providerId: provider.id, fellBack: fellBack);
    // FR-M-077: the native service uploads with a long-lived, points-only tracking token (contract 1.49.0),
    // so live location keeps going while the app is closed. Obtained at duty start, renewed on app open.
    unawaited(ensureTrackingToken());
    // Import any points buffered by the native service while Flutter was dead.
    unawaited(_importBufferedPoints());
    unawaited(sendBufferedStates());
    unawaited(sendHeartbeat());
    // First position right away, so the office sees the staff member within seconds of the work-in.
    unawaited(_everyFewMinutes());
  }

  bool _renewing = false;

  /// Makes sure the native service holds a tracking token with at least [trackingTokenRenewWithin] left
  /// (FR-M-077): fetched when there is none (duty start), renewed when it expires soon or the native service
  /// reports that the server refused it ([force]). Only on duty; offline keeps the old token and tries later.
  Future<void> ensureTrackingToken({bool force = false}) async {
    if (!_wantRunning || _renewing) return;
    _renewing = true;
    try {
      final store = _ref.read(trackingTokenStoreProvider);
      var t = await store.read();
      if (force || trackingTokenNeedsRenewal(t, _clock.nowUtc())) {
        try {
          final r = await _ref.read(fieldApiProvider).trackingToken();
          // Duty may have ended while the request was out: never leave a fresh token behind off duty.
          if (!_wantRunning) return;
          t = TrackingToken(token: r.token, expiresAt: r.expiresAt);
          await store.write(t);
        } catch (_) {
          // Offline or refused: the current token (if any) stays; the next app open or resume tries again.
        }
      }
      if (t == null || !_wantRunning) return;
      final l = lookupAppLocalizations(Locale(_ref.read(languageCodeProvider)));
      await NativeTrackingService.storeCredentials(
        apiBaseUrl: _ref.read(envProvider).apiBaseUrl,
        trackingToken: t.token,
        expiresAt: t.expiresAt,
        deviceId: _ref.read(deviceIdentityProvider).deviceId,
        reauthText: l.trackNotifReauth,
      );
    } finally {
      _renewing = false;
    }
  }

  /// App opened or came back (FR-M-077): renew a token that runs out within 12 h, or at once when the native
  /// service says the server refused it.
  Future<void> onAppResumed() async {
    if (!_wantRunning) return;
    final refused = await NativeTrackingService.probeAuthFailed() ?? false;
    await ensureTrackingToken(force: refused);
  }

  /// Takes a one-off fix when the stream has been quiet, then uploads.
  Future<void> ensureRecentPoint() async {
    if (!_wantRunning || !isRunning) return;
    final last = _ref.read(trackingStatusProvider).lastPointAt;
    if (last != null && _clock.nowUtc().difference(last) < pointAtLeastEvery) return;
    final fix = await _ref.read(locationEngineProvider).currentFix();
    if (fix == null) return;
    await handle(RawLocation(t: fix.fixAt.toUtc(), lat: fix.lat, lng: fix.lng, acc: fix.accuracyM, mock: fix.mock));
  }

  Future<void> _everyFewMinutes() async {
    // M3: the native service may have been stopped by Android; the app then records again (and stops when it is back).
    if (_wantRunning) _nativeRunning = await NativeTrackingService.probeRunning();
    try {
      await ensureRecentPoint();
    } catch (_) {}
    await uploadPending();
    await sendBufferedStates();
  }

  /// State events taken from the native queue but not yet accepted by the server (kept for the next try).
  final _pendingStates = <Json>[];
  bool _sendingStates = false;

  /// FR-M-090 (contract 1.58.0 `POST /location/state`): sends the location state events the native service queued
  /// (GPS on/off, permission, service start/stop, killed, boot, battery saver, mock) with the access token, so they
  /// reach the office even while the tracking token is refused. Like points, they wait while the work-in is unsent
  /// (the server would refuse them as OFF_DUTY). Events the server refuses per index are not sent again.
  Future<void> sendBufferedStates() async {
    if (_sendingStates) return;
    _sendingStates = true;
    try {
      _pendingStates.addAll(await NativeTrackingService.readBufferedStates());
      if (_pendingStates.isEmpty) return;
      if (await _ref.read(outboxReaderProvider).hasUnsentOf('attendance_event')) return;
      final api = _ref.read(fieldApiProvider);
      final deviceId = _ref.read(deviceIdentityProvider).deviceId;
      while (_pendingStates.isNotEmpty) {
        final batch = _pendingStates.take(100).toList();
        try {
          await api.reportLocationState(deviceId: deviceId, events: batch);
        } on ApiException catch (e) {
          // A 400 means the server cannot take this batch as it is: sending it again would fail for ever and hold
          // back every later event. Only this batch is set aside on the phone with the reason and counted (never
          // deleted, as the native service does); later batches go on. Location points never take this path.
          if (e.statusCode != 400) rethrow;
          await setAsideStateEvents(_db, batch, why: e.problem?.code ?? 'HTTP_400', businessDate: _clock.businessDate());
        }
        _pendingStates.removeRange(0, batch.length);
      }
    } catch (_) {
      // Offline or server error: the events stay for the next try.
    } finally {
      _sendingStates = false;
    }
  }

  /// FR-M-090: one event with the phone's location state now (`gps_on` / `gps_off` with permission and battery
  /// optimisation), queued with the native events and sent at once. Only on duty.
  Future<void> reportCurrentState({String? reason}) async {
    if (!_wantRunning) return;
    final s = await NativeTrackingService.locationState();
    if (s == null) return; // no native side (tests, other platforms): nothing known to report
    final gpsOn = s['gpsOn'] as bool? ?? true;
    _pendingStates.add({
      'at': _clock.nowUtc().toIso8601String(),
      'kind': gpsOn ? 'gps_on' : 'gps_off',
      'permission': ?s['permission'] as String?,
      'gpsOn': gpsOn,
      'batteryOptimized': ?s['batteryOptimized'] as bool?,
      'reason': ?reason,
    });
    await sendBufferedStates();
  }

  /// FR-M-090: the watchdog's data-only `tracking.wake` push (an incident is open: no point for a while, or GPS
  /// off). On duty only: (re)start the native service, report the state, and send a fresh point and a heartbeat.
  /// Off duty it does nothing at all (CLAUDE.md §2.6).
  Future<void> onWake(String? kind) async {
    if (!_wantRunning) return;
    final l = lookupAppLocalizations(Locale(_ref.read(languageCodeProvider)));
    await NativeTrackingService.start(title: l.trackingNotificationTitle, text: l.trackingNotificationText, reason: 'wake', stopAt: _stopAt());
    final p = _provider;
    if (p == null || !p.isRunning) {
      final choice = selectTrackingProvider(_settings['location.trackingProvider'] as String?, _ref.read(trackingProvidersProvider));
      await _start(choice.provider, fellBack: choice.fellBack);
    }
    await ensureTrackingToken();
    await _importBufferedPoints();
    await reportCurrentState(reason: 'wake${kind == null ? '' : ':$kind'}');
    await sendHeartbeat();
    await _everyFewMinutes();
  }

  /// The native service stops itself at this time, also with the app closed and after a reboot (FR-M-118).
  DateTime _stopAt() => trackingStopAt(_trackingDay ?? _clock.businessDate(), DutySettings.of(_settings).end);

  Future<void> stop() async {
    _trackingDay = null;
    _workInConfirmedFor = null;
    _uploadTimer?.cancel();
    _heartbeatTimer?.cancel();
    _uploadTimer = null;
    _heartbeatTimer = null;
    await _sub?.cancel();
    _sub = null;
    final p = _provider;
    _provider = null;
    _prev = null;
    _anchor = null;
    if (p != null && p.isRunning) await p.stop();
    // Stop the native service too, and forget the tracking token (FR-M-077: never kept off duty).
    unawaited(NativeTrackingService.stop());
    unawaited(NativeTrackingService.clearCredentials());
    unawaited(_ref.read(trackingTokenStoreProvider).clear());
    final s = _ref.read(trackingStatusProvider);
    if (s.running) {
      _ref.read(trackingStatusProvider.notifier).state = TrackingStatus(providerId: s.providerId, fellBack: s.fellBack, lastPointAt: s.lastPointAt);
      // Import any native-buffered points before flushing.
      unawaited(_importBufferedPoints().then((_) => uploadPending()));
    }
  }

  /// Reads location points that the native Android service buffered and inserts them into the drift location queue.
  ///
  /// FR-M-141 (M2): all of them in one transaction, and only then the native side is told to remove exactly those
  /// ([NativeTrackingService.clearBufferedPoints]). Before, the native file was emptied when it was read, so a
  /// failure or the app dying halfway lost the points. Now a failure leaves them on the native side (read again
  /// next time); at worst a point is saved twice, and the server answers DUPLICATE.
  Future<void> importBufferedPoints() async {
    try {
      final points = await NativeTrackingService.readBufferedPoints();
      if (points.isEmpty) return;
      await _db.transaction(() async {
        for (final p in points) {
          await _db.into(_db.locationQueue).insert(nativePointRow(p));
        }
      });
      await NativeTrackingService.clearBufferedPoints(points.length);
    } catch (_) {}
  }

  Future<void> _importBufferedPoints() => importBufferedPoints();

  /// FR-M-141 (M1): once no attendance event is unsent, the day's work-in is on the server: the native service may
  /// send its points (it keeps them until then, else the server refuses them as OFF_DUTY). Said once per day.
  Future<void> _confirmWorkIn() async {
    if (!_wantRunning) return;
    final day = _clock.businessDate();
    if (_workInConfirmedFor == day) return;
    if (await NativeTrackingService.confirmWorkIn(day) == true) _workInConfirmedFor = day;
  }

  Future<void> _tick() async {
    if (_wantRunning && !_withinShift()) {
      _wantRunning = false;
      await stop();
      return;
    }
    await sendHeartbeat();
  }

  /// One point from the provider → guard, filter, queue, adapt sampling.
  Future<void> handle(RawLocation p) async {
    if (!_wantRunning || !isRunning) return; // never store off-duty points
    final drop = checkPoint(p, _prev, now: _clock.nowUtc());
    if (drop != null) {
      final s = _ref.read(trackingStatusProvider);
      _ref.read(trackingStatusProvider.notifier).state = s.copyWith(dropped: s.dropped + 1);
      return;
    }
    final rough = p.acc > _config.maxAccuracyM;
    final speed = p.spd ?? (_prev == null || rough ? null : _speedBetween(_prev!, p));
    final act = activityFromSpeed(speed);
    // A rough fix is sent (live map) but never becomes the reference for speed or dwell.
    final firstPoint = _ref.read(trackingStatusProvider).lastPointAt == null;
    if (!rough) _prev = p;
    // FR-M-141 (M3): while the native service runs it is the one collector; this point only feeds the screen.
    final record = recordsPoints;
    if (record) {
      await _db.into(_db.locationQueue).insert(LocationQueueCompanion.insert(
            t: p.t,
            lat: p.lat,
            lng: p.lng,
            acc: p.acc,
            spd: Value(speed),
            hdg: Value(p.hdg),
            alt: Value(p.alt),
            act: Value(act.wire),
            mock: Value(p.mock),
          ));
      await _enforceCap();
    }
    _ref.read(trackingStatusProvider.notifier).state = _ref.read(trackingStatusProvider).copyWith(lastPointAt: p.t);

    final next = profileFor(act, _config);
    if (next != _profile) {
      _profile = next;
      await _provider?.updateProfile(next);
    }
    if (!rough) await _checkDwell(p);
    if (firstPoint || (record && await pendingCount() >= uploadBatchTrigger)) unawaited(uploadPending());
  }

  double _speedBetween(RawLocation a, RawLocation b) {
    final dt = b.t.difference(a.t).inMilliseconds / 1000;
    return dt <= 0 ? 0 : distanceMeters(a.lat, a.lng, b.lat, b.lng) / dt;
  }

  /// Keeps at most [locationQueueCap] points: drops the oldest *stationary*
  /// points first, then the oldest of any kind.
  Future<void> _enforceCap() async {
    final over = await pendingCount() - locationQueueCap;
    if (over <= 0) return;
    await _db.customStatement(
      "DELETE FROM location_queue WHERE id IN (SELECT id FROM location_queue WHERE act = 'still' ORDER BY id LIMIT ?)",
      [over],
    );
    final still = await pendingCount() - locationQueueCap;
    if (still > 0) {
      await _db.customStatement('DELETE FROM location_queue WHERE id IN (SELECT id FROM location_queue ORDER BY id LIMIT ?)', [still]);
    }
  }

  Future<int> pendingCount() async {
    final c = _db.locationQueue.id.count();
    return (await (_db.selectOnly(_db.locationQueue)..addColumns([c])).map((r) => r.read(c) ?? 0).getSingle());
  }

  /// Sends queued points in batches of 500 (oldest first). Rows are deleted
  /// only after the server confirmed them.
  ///
  /// The server keeps only points taken on duty, and it learns that duty
  /// started from the work-in (FR-LOC-001). Points sent before the work-in
  /// reaches it are refused as `OFF_DUTY` and would be lost, so they wait on
  /// the phone while an attendance event is still unsent (e.g. its photo is
  /// still uploading). [locationBackgroundProvider] sends them once it is in.
  Future<void> uploadPending() async {
    if (_uploading) return;
    if (await _ref.read(outboxReaderProvider).hasUnsentOf('attendance_event')) return;
    unawaited(_confirmWorkIn());
    _uploading = true;
    try {
      final api = _ref.read(fieldApiProvider);
      final deviceId = _ref.read(deviceIdentityProvider).deviceId;
      while (true) {
        final rows = await (_db.select(_db.locationQueue)..orderBy([(t) => OrderingTerm.asc(t.id)])..limit(500)).get();
        if (rows.isEmpty) break;
        final r = await api.ingestPoints(deviceId: deviceId, points: [for (final x in rows) pointJson(x)]);
        await (_db.delete(_db.locationQueue)..where((t) => t.id.isSmallerOrEqualValue(rows.last.id))).go();
        if (r.nextSampling != null) {
          _ref.read(serverSettingsProvider.notifier).state = {..._settings, 'location.sampling': r.nextSampling};
        }
        if (rows.length < 500) break;
      }
    } catch (_) {
      // Offline or server error: points stay queued for the next try.
    } finally {
      _uploading = false;
    }
  }

  Future<void> sendHeartbeat() async {
    try {
      final h = await (_provider ?? _ref.read(trackingProvidersProvider).first).health();
      final s = _ref.read(trackingStatusProvider);
      await _ref.read(fieldApiProvider).heartbeat({
        'gpsEnabled': h.gpsEnabled,
        'permission': h.permission,
        'appVersion': _ref.read(deviceIdentityProvider).appVersion,
        'pendingPoints': await pendingCount(),
        'pendingMutations': await _ref.read(outboxReaderProvider).unsyncedCount(),
        // Declared in contract 1.5.0.
        'trackingProvider': s.providerId,
        'trackingProviderFallback': s.fellBack,
      });
    } catch (_) {}
  }

  Future<void> _checkDwell(RawLocation p) async {
    final a = _anchor;
    if (a == null || distanceMeters(a.lat, a.lng, p.lat, p.lng) > dwellRadiusM) {
      _anchor = p;
      return;
    }
    final dwell = p.t.difference(a.t);
    if (dwell < dwellForSuggestion || _ref.read(visitSuggestionProvider) != null) return;
    final customers = await _ref.read(customerRepositoryProvider).watchAll().first;
    Customer? best;
    var bestD = dwellRadiusM + 1;
    for (final c in customers) {
      if (!c.hasPin || _dismissed.contains(c.id)) continue;
      final d = distanceMeters(c.row.lat!, c.row.lng!, p.lat, p.lng);
      if (d < bestD) {
        best = c;
        bestD = d;
      }
    }
    if (best == null) return;
    final since = parseBusinessDate(_clock.businessDate()).subtract(dhakaOffset);
    final visited = await (_db.select(_db.visits)..where((t) => t.customerId.equals(best!.id) & t.checkInAt.isBiggerOrEqualValue(since))).get();
    if (visited.isNotEmpty) return;
    _ref.read(visitSuggestionProvider.notifier).state = VisitSuggestion(customerId: best.id, customerName: best.row.nameBn, dwell: dwell);
  }

  void dismissSuggestion() {
    final s = _ref.read(visitSuggestionProvider);
    if (s != null) _dismissed.add(s.customerId);
    _ref.read(visitSuggestionProvider.notifier).state = null;
  }

  /// Container teardown: release the provider and timers without touching
  /// [Ref] (it is already disposed). Queued points stay on the phone.
  Future<void> dispose() async {
    _wantRunning = false;
    _uploadTimer?.cancel();
    _heartbeatTimer?.cancel();
    await _sub?.cancel();
    _sub = null;
    final p = _provider;
    _provider = null;
    if (p != null && p.isRunning) await p.stop();
  }
}

/// FR-M-141: one point of the native buffer as a queue row. A point without `acc` (the fix had none) gets
/// [unknownAccuracyM]: rough, never "perfect" 0.0.
LocationQueueCompanion nativePointRow(Map<String, dynamic> p) => LocationQueueCompanion.insert(
      t: DateTime.parse(p['t'] as String),
      lat: (p['lat'] as num).toDouble(),
      lng: (p['lng'] as num).toDouble(),
      acc: (p['acc'] as num?)?.toDouble() ?? unknownAccuracyM,
      spd: Value((p['spd'] as num?)?.toDouble()),
      hdg: Value((p['hdg'] as num?)?.toDouble()),
      alt: Value((p['alt'] as num?)?.toDouble()),
      mock: Value(p['mock'] as bool? ?? false),
    );

/// `LocationPoint` wire shape.
Json pointJson(LocationPointRow r) => {
      't': r.t.toUtc().toIso8601String(),
      'lat': r.lat,
      'lng': r.lng,
      'acc': r.acc,
      'spd': ?r.spd,
      'hdg': ?r.hdg,
      'alt': ?r.alt,
      'act': ?r.act,
      'mock': r.mock,
    };

final locationTrackerProvider = Provider<LocationTracker>((ref) {
  final t = LocationTracker(ref);
  ref.onDispose(() => unawaited(t.dispose()));
  return t;
});

/// FR-M-132: the ongoing duty notification's words in the app's language. The native side fills `{time}`, `{m}`
/// and `{n}` (Dhaka time, the app's digits).
Map<String, String> dutyNoticeLabels(AppLocalizations l, DigitStyle digits) => {
      'title': l.trackingNotificationTitle,
      'since': l.dutyNoticeSince('{time}'),
      'gpsOn': l.dutyNoticeGpsOn('{m}'),
      'gpsWeak': l.dutyNoticeGpsWeak,
      'gpsOff': l.dutyNoticeGpsOff,
      'lastSent': l.dutyNoticeLastSent('{time}'),
      'notSent': l.dutyNoticeNotSent,
      'waiting': l.dutyNoticeWaiting('{n}'),
      'footer': l.trackingNotificationText,
      'digits': digits == DigitStyle.bangla ? 'bn' : 'latin',
    };

/// FR-M-141 (GPS audit 2026-12-13, CLAUDE.md §2.6): whether location may be collected now. On duty yes; on a break
/// only when the office set `location.trackDuringBreak` (default off); otherwise never. Before, a break counted as
/// duty and the phone kept collecting GPS at lunch.
/// FR-M-143: the same rule as the distances on Today and the customer list ([locationAllowedFor], attendance).
bool trackingWanted(DayStatus? status, {required bool trackDuringBreak}) => locationAllowedFor(status, trackDuringBreak: trackDuringBreak);

/// Whether the current break pauses tracking (the Me card says so instead of "off").
bool pausedForBreak(DayStatus? status, {required bool trackDuringBreak}) => status == DayStatus.onBreak && !trackDuringBreak;

/// Background wiring: re-evaluate whenever duty status, flags or settings
/// change. Watched by the app root.
final locationBackgroundProvider = Provider<void>((ref) {
  final tracker = ref.watch(locationTrackerProvider);
  bool onDuty() => trackingWanted(
        ref.read(todayAttendanceProvider).value?.status,
        trackDuringBreak: ref.read(serverSettingsProvider)['location.trackDuringBreak'] == true,
      );

  // While today's attendance is still loading (app start) nothing is decided: before, the first evaluation saw
  // "not on duty", stopped the native service and dropped its token, only to start both again a moment later.
  void go() {
    if (!ref.read(todayAttendanceProvider).hasValue) return;
    unawaited(tracker.reconcile(onDuty: onDuty()));
  }

  ref.listen(todayAttendanceProvider, (_, _) => go());
  // Points held back while attendance was unsent go out as soon as it is in.
  ref.listen(_unsentAttendanceProvider, (prev, next) {
    if ((prev?.value ?? 0) > 0 && next.value == 0) unawaited(tracker.uploadPending());
  });
  ref.listen(serverSettingsProvider, (_, _) => go());
  ref.listen(accessProvider, (_, _) => go());
  // FR-M-132: the notification shows how much waits to sync, when duty began, and follows the app's language.
  ref.listen(_waitingToSyncProvider, (_, next) {
    if (tracker.isRunning && next.value != null) unawaited(NativeTrackingService.updateStatus(waiting: next.value));
  });
  ref.listen(todayAttendanceProvider.select((v) => v.value?.firstIn), (_, firstIn) {
    if (tracker.isRunning && firstIn != null) unawaited(NativeTrackingService.updateStatus(since: firstIn));
  });
  ref.listen(fmtProvider, (_, f) {
    if (tracker.isRunning) {
      unawaited(NativeTrackingService.updateStatus(labels: dutyNoticeLabels(lookupAppLocalizations(Locale(ref.read(languageCodeProvider))), f.digits)));
    }
  });
  go();
});

final _waitingToSyncProvider = StreamProvider<int>((ref) => ref.watch(outboxReaderProvider).watchPendingCount());

final _unsentAttendanceProvider = StreamProvider<int>((ref) => ref.watch(outboxReaderProvider).watchUnsentOf('attendance_event'));

/// Live count of points waiting for upload (Me tab card).
final pendingPointsProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  final c = db.locationQueue.id.count();
  return (db.selectOnly(db.locationQueue)..addColumns([c])).map((r) => r.read(c) ?? 0).watchSingle();
});

/// Where the app keeps state events the server refused with 400 (FR-M-090): `{date, today, events[]}`; each event
/// carries `_why`. Never sent again, never deleted without a trace; the newest [maxSetAsideStates] are kept.
const setAsideStatesKey = 'location_states_set_aside';
const maxSetAsideStates = 2000;

/// Sets [batch] aside under [setAsideStatesKey] with the reason, adding to today's count.
Future<void> setAsideStateEvents(AppDatabase db, List<Json> batch, {required String why, required String businessDate}) async {
  final raw = await db.kvGet(setAsideStatesKey);
  final old = raw == null ? const <String, dynamic>{} : jsonDecode(raw) as Map<String, dynamic>;
  final events = [...((old['events'] as List?) ?? const []), for (final e in batch) {...e, '_why': why}];
  final today = old['date'] == businessDate ? (old['today'] as num? ?? 0).toInt() : 0;
  await db.kvSet(
    setAsideStatesKey,
    jsonEncode({
      'date': businessDate,
      'today': today + batch.length,
      'events': events.length > maxSetAsideStates ? events.sublist(events.length - maxSetAsideStates) : events,
    }),
  );
}

/// How many state events were set aside today: by the app ([setAsideStatesKey]) and by the native service.
final setAsideStatesTodayProvider = StreamProvider<int>((ref) {
  final today = ref.watch(businessDateProvider);
  return ref.watch(databaseProvider).kvWatch(setAsideStatesKey).map((raw) {
    if (raw == null) return 0;
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return m['date'] == today ? (m['today'] as num? ?? 0).toInt() : 0;
  });
});

/// FR-M-141 (H2): the native buffer's counts for the Me card (waiting, set aside today, dropped today). Read again
/// with every new point while the card is shown; none when unknown (no native side).
final trackingBufferStatsProvider = FutureProvider.autoDispose<TrackingBufferStats>((ref) async {
  ref.watch(trackingStatusProvider);
  return await NativeTrackingService.bufferStats() ?? TrackingBufferStats.none;
});
