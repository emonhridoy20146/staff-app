import 'package:drift/drift.dart';
import 'package:geolocator/geolocator.dart';

import '../db/app_database.dart';
import '../location/tracking/native_tracking_service.dart';

/// What the phone reports about itself with every sync (contract 1.57.0 `DeviceState`, FR-M-089, FR-ATT-016).
/// The office reads it next to an attendance event without location or photo (GET /users/{id}/device-health).
/// Every field is optional: a value that cannot be read is left out, never guessed.
class DeviceState {
  const DeviceState({this.outboxPending, this.mediaPending, this.mediaFailed, this.locationPermission, this.gpsOn, this.batteryOptimized});

  /// Unsent mutations (held, pending or sending).
  final int? outboxPending;

  /// Photos waiting for their first upload try.
  final int? mediaPending;

  /// Photos whose last upload try failed (retried on their own).
  final int? mediaFailed;

  /// `always` | `while_in_use` | `denied`.
  final String? locationPermission;
  final bool? gpsOn;
  final bool? batteryOptimized;

  /// The `deviceState` body of POST /sync/push; fields not known are left out.
  Map<String, Object> toJson() => {
        'outboxPending': ?outboxPending,
        'mediaPending': ?mediaPending,
        'mediaFailed': ?mediaFailed,
        'locationPermission': ?locationPermission,
        'gpsOn': ?gpsOn,
        'batteryOptimized': ?batteryOptimized,
      };

  /// The same fields as GET /sync/pull query parameters (strings, as a URL carries them).
  Map<String, String> toQuery() => {for (final e in toJson().entries) e.key: '${e.value}'};
}

/// `Geolocator` permission in the contract's words (the same mapping as the location heartbeat).
String locationPermissionWire(LocationPermission p) => switch (p) {
      LocationPermission.always => 'always',
      LocationPermission.whileInUse => 'while_in_use',
      _ => 'denied',
    };

/// The platform half: permission, GPS switch, battery optimisation. Overridable in tests.
typedef PlatformDeviceProbe = Future<({String? locationPermission, bool? gpsOn, bool? batteryOptimized})> Function();

Future<({String? locationPermission, bool? gpsOn, bool? batteryOptimized})> readPlatformDeviceState() async {
  String? perm;
  bool? gps;
  try {
    perm = locationPermissionWire(await Geolocator.checkPermission());
  } catch (_) {}
  try {
    gps = await Geolocator.isLocationServiceEnabled();
  } catch (_) {}
  // The same check the tracking-setup screen shows (FR-M-078); null where there is no native channel.
  final battery = await NativeTrackingService.probeBatteryOptimised();
  return (locationPermission: perm, gpsOn: gps, batteryOptimized: battery);
}

/// Reads the counts from the local outbox and photo queue and the rest from the platform.
/// Never throws: a sync must never fail because the phone could not describe itself.
class DeviceStateReader {
  DeviceStateReader(this._db, {PlatformDeviceProbe? platform}) : _platform = platform ?? readPlatformDeviceState;
  final AppDatabase _db;
  final PlatformDeviceProbe _platform;

  Future<DeviceState> read() async {
    int? outbox;
    int? pending;
    int? failed;
    try {
      outbox = await _count(_db.outbox, _db.outbox.mutationId.count(), _db.outbox.state.isIn(['held', 'pending', 'sending']));
      pending = await _count(_db.mediaQueue, _db.mediaQueue.clientId.count(), _db.mediaQueue.state.equals('pending'));
      failed = await _count(_db.mediaQueue, _db.mediaQueue.clientId.count(), _db.mediaQueue.state.equals('failed'));
    } catch (_) {}
    ({String? locationPermission, bool? gpsOn, bool? batteryOptimized}) p = (locationPermission: null, gpsOn: null, batteryOptimized: null);
    try {
      p = await _platform();
    } catch (_) {}
    return DeviceState(
      outboxPending: outbox,
      mediaPending: pending,
      mediaFailed: failed,
      locationPermission: p.locationPermission,
      gpsOn: p.gpsOn,
      batteryOptimized: p.batteryOptimized,
    );
  }

  Future<int> _count(TableInfo<Table, dynamic> table, Expression<int> c, Expression<bool> where) async {
    final q = _db.selectOnly(table)
      ..addColumns([c])
      ..where(where);
    return (await q.map((r) => r.read(c) ?? 0).getSingle());
  }
}
