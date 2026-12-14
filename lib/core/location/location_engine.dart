import 'dart:async';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import '../time/clock.dart';
import 'fix_quality.dart';

/// One GPS fix (`GeoFix` in the contract).
class GeoFix {
  const GeoFix({required this.lat, required this.lng, required this.accuracyM, this.mock = false, required this.fixAt});
  final double lat;
  final double lng;
  final double accuracyM;
  final bool mock;
  final DateTime fixAt;

  /// FR-M-143: good ≤ 50 m, weak ≤ 150 m, poor, or unknown (no accuracy; never shown as ±1 000 m).
  FixGrade get grade => fixGradeOf(accuracyM);

  bool get isGood => grade == FixGrade.good;

  /// The accuracy in metres when the phone gave a real one; null when it is unknown.
  double? get knownAccuracy => knownAccuracyM(accuracyM);

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
        'accuracyM': accuracyM,
        'mock': mock,
        'fixAt': fixAt.toUtc().toIso8601String(),
      };
}

/// Location abstraction (ADR-009). Phase 1 only needs [currentFix] for
/// collections, visits and attendance. Phase 2 adds duty-aware tracking
/// behind this same interface — implementation choice (licensed
/// background-geolocation plugin vs. geolocator + foreground service) is
/// pending the client's licence decision.
abstract class LocationEngine {
  /// Best fix within [timeout]; null if permission denied or no fix.
  Future<GeoFix?> currentFix({Duration timeout = const Duration(seconds: 20)});

  /// Last known fix without waiting (for distance sorting).
  Future<GeoFix?> lastKnown();

  /// Why the last [currentFix] returned null (`GeoUnavailableReason` in the
  /// contract 1.2.0): permission_denied | location_off | timeout | no_fix.
  String? get lastFailureReason;
}

/// How old the phone's last known position may be to stand in for a fix that did not come in time (FR-M-119).
const maxLastKnownAge = Duration(minutes: 2);

/// True when a last known position taken at [fixAt] may stand in at [now] (device times both; a fix from the
/// future, a skewed GPS clock, counts as recent).
bool isRecentFix(DateTime fixAt, DateTime now) => now.difference(fixAt) <= maxLastKnownAge;

/// FR-M-141 (L1): [isRecentFix] against the server-corrected [Clock] (CLAUDE.md §2.12). The fix time comes from the
/// GPS; the raw device clock may be hours off, which let an old position pass as recent (or a fresh one fail).
bool isRecentFixNow(DateTime fixAt, Clock clock) => isRecentFix(fixAt, clock.nowUtc());

/// `geo` + `geoUnavailableReason` fields for a mutation payload (1.2.0):
/// geo is null when there is no fix, with the reason alongside.
Map<String, dynamic> geoFields(GeoFix? fix, String? reason) =>
    fix != null ? {'geo': fix.toJson()} : {'geo': null, 'geoUnavailableReason': reason ?? 'no_fix'};

class GeolocatorLocationEngine implements LocationEngine {
  GeolocatorLocationEngine({Clock? clock}) : _clock = clock ?? SystemClock();
  final Clock _clock;

  @override
  String? lastFailureReason;

  @override
  Future<GeoFix?> currentFix({Duration timeout = const Duration(seconds: 20)}) async {
    lastFailureReason = null;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        lastFailureReason = 'location_off';
        return null;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        lastFailureReason = 'permission_denied';
        return null;
      }
      // FR-M-143: the first fix is taken at once when it is good; a weak, poor or unknown one is kept while the
      // phone keeps listening, up to the same [timeout] as before, and the best one heard is returned.
      GeoFix? best;
      try {
        best = await bestFixWithin(_fixes(timeout), timeout);
      } on TimeoutException {
        best = null;
      }
      if (best != null) return best;
      // No fix in time (indoors, a cheap GPS): the phone's last known position only when it is recent. An old one
      // put a visit, a collection or a work-in where the phone was hours ago, shown as "GPS accurate" (study
      // 2026-12-12, FR-M-119).
      final last = await lastKnown();
      if (last == null || !isRecentFixNow(last.fixAt, _clock)) {
        lastFailureReason = 'timeout';
        return null;
      }
      return last;
    } catch (_) {
      lastFailureReason = 'no_fix';
      return null;
    }
  }

  @override
  Future<GeoFix?> lastKnown() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      return p == null ? null : _fromPosition(p);
    } catch (_) {
      return null;
    }
  }

  /// One fresh fix after another (a single request each, as before; not the position stream, which the plugin
  /// shares with tracking and its slower settings), a second apart; [bestFixWithin] stops listening.
  Stream<GeoFix> _fixes(Duration timeout) async* {
    while (true) {
      final p = await Geolocator.getCurrentPosition(locationSettings: LocationSettings(accuracy: LocationAccuracy.high, timeLimit: timeout));
      yield _fromPosition(p);
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }

  /// FR-M-143: Android reports 0.0 when a fix has no accuracy; it becomes [unknownAccuracyM] (rough, never "perfect"),
  /// so the grade says "accuracy unknown" and the server never reads it as an exact point.
  GeoFix _fromPosition(Position p) => GeoFix(
        lat: p.latitude,
        lng: p.longitude,
        accuracyM: isUnknownAccuracy(p.accuracy) ? unknownAccuracyM : p.accuracy,
        mock: p.isMocked,
        fixAt: p.timestamp.toUtc(),
      );
}

/// FR-M-143: the better of two fixes for a record: the one with the better accuracy ([betterAccuracy]); [a] on a tie.
GeoFix betterFix(GeoFix? a, GeoFix b) => a == null || betterAccuracy(b.accuracyM, a.accuracyM) ? b : a;

/// FR-M-143: listens to [fixes] for at most [timeout]. A good fix ends the wait at once; otherwise the best fix heard
/// by then is returned (never a later answer than [timeout]); null when none came. An error before any fix is
/// passed on; after one, the best so far is returned.
Future<GeoFix?> bestFixWithin(Stream<GeoFix> fixes, Duration timeout) {
  final done = Completer<GeoFix?>();
  GeoFix? best;
  StreamSubscription<GeoFix>? sub;
  Timer? timer;
  void finish([Object? error]) {
    if (done.isCompleted) return;
    timer?.cancel();
    unawaited(sub?.cancel());
    if (error != null && best == null) {
      done.completeError(error);
    } else {
      done.complete(best);
    }
  }

  timer = Timer(timeout, finish);
  sub = fixes.listen(
    (f) {
      best = betterFix(best, f);
      if (best!.grade == FixGrade.good) finish();
    },
    onError: (Object e) => finish(e),
    onDone: finish,
  );
  return done.future;
}

/// Fixed position engine for demo and tests (Nathullabad, Barishal).
class FakeLocationEngine implements LocationEngine {
  FakeLocationEngine({this.fix, this.noFix = false});
  GeoFix? fix;

  /// Tests: simulate "no GPS" (returns null with reason `no_fix`).
  bool noFix;

  @override
  String? get lastFailureReason => noFix ? 'no_fix' : null;

  static GeoFix demoFix() => GeoFix(lat: 22.7105, lng: 90.3495, accuracyM: 12, fixAt: DateTime.now().toUtc());

  @override
  Future<GeoFix?> currentFix({Duration timeout = const Duration(seconds: 20)}) async => noFix ? null : (fix ?? demoFix());

  @override
  Future<GeoFix?> lastKnown() async => fix ?? demoFix();
}

/// Haversine distance in metres.
int distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.sin(dLng / 2) * math.sin(dLng / 2);
  return (2 * r * math.asin(math.sqrt(a))).round();
}
