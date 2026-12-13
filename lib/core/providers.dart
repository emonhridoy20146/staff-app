import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'api/api_models.dart';
import 'api/fake/fake_field_api.dart';
import 'api/field_api.dart';
import 'auth/secure_store.dart';
import 'config/env.dart';
import 'db/app_database.dart';
import 'device/device_identity.dart';
import 'location/location_engine.dart';
import 'network/dio_client.dart';
import 'permissions/permission_service.dart';
import 'sync/device_state.dart';
import 'sync/outbox.dart';
import 'sync/sync_engine.dart';
import 'sync/sync_handlers.dart';
import 'time/clock.dart';

/// Core service providers. Overridden in `app/bootstrap.dart` (real
/// services) and in tests (fakes). Features read these; they never build
/// services themselves.

final envProvider = Provider<Env>((ref) => throw UnimplementedError('override envProvider'));
final clockProvider = Provider<Clock>((ref) => SystemClock());

/// Today's business date in Dhaka (`YYYY-MM-DD`), server-corrected, as a value that changes at Dhaka midnight.
///
/// Owner-facing bug (FR-M-113): everything "today" read `clock.businessDate()` once when its provider was built,
/// so an app left open overnight kept showing yesterday (the date on Home, collected today, today's promises,
/// the target, attendance) until it was closed. Providers and widgets watch this instead; the app checks it every
/// 30 s, when it comes back to the front and after every sync (the server may correct the clock). It only tells
/// its listeners when the date really changed.
final businessDateProvider = NotifierProvider<BusinessDateNotifier, String>(BusinessDateNotifier.new);

class BusinessDateNotifier extends Notifier<String> {
  @override
  String build() => ref.watch(clockProvider).businessDate();

  /// Reads the clock again; true when a new day began.
  bool check() {
    final d = ref.read(clockProvider).businessDate();
    if (d == state) return false;
    state = d;
    return true;
  }
}
final secureStoreProvider = Provider<SecureStore>((ref) => const KeystoreSecureStore());
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('override databaseProvider'));
final deviceIdentityProvider = Provider<DeviceIdentity>((ref) => throw UnimplementedError('override deviceIdentityProvider'));
final locationEngineProvider = Provider<LocationEngine>((ref) => GeolocatorLocationEngine(clock: ref.watch(clockProvider)));

/// Only non-null in demo mode / tests.
final fakeApiProvider = Provider<FakeFieldApi?>((ref) => null);

/// Feature-contributed sync handlers (from manifests).
final syncHandlerRegistryProvider = Provider<SyncHandlerRegistry>((ref) => SyncHandlerRegistry());

/// Current UI language code ('bn' | 'en') for Accept-Language.
final languageCodeProvider = StateProvider<String>((ref) => 'en');

/// Tokens held in memory and mirrored to secure storage.
class TokenStore implements TokenProvider {
  TokenStore(this._store);
  final SecureStore _store;
  String? _access;
  String? _refresh;
  Future<String?> Function(String refreshToken)? refresher;
  void Function()? onSessionExpired;

  /// FR-M-110: 401 ACCOUNT_DISABLED / DEVICE_REVOKED from any call (refresh included). Set by the session.
  void Function(String code)? onAccessRevoked;

  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';

  Future<void> load() async {
    _access = await _store.read(_kAccess);
    _refresh = await _store.read(_kRefresh);
  }

  bool get hasSession => _refresh != null && _refresh!.isNotEmpty;

  /// The stored refresh token (after [load], the one another process may have saved).
  String? get refreshToken => _refresh;

  Future<void> save(String access, String refresh) async {
    _access = access;
    _refresh = refresh;
    await _store.write(_kAccess, access);
    await _store.write(_kRefresh, refresh);
  }

  Future<void> clear() async {
    _access = null;
    _refresh = null;
    await _store.delete(_kAccess);
    await _store.delete(_kRefresh);
  }

  @override
  String? get accessToken => _access;

  @override
  Future<String?> refreshAccessToken() async {
    final r = _refresh;
    final f = refresher;
    if (r == null || f == null) return null;
    final String? t;
    try {
      t = await f(r);
    } on RefreshUnavailable {
      // The server could not be asked (no network, a timeout, a 5xx, too many requests): this request fails,
      // the session stays. It used to end here, so weak mobile data threw the staff member out to the password
      // screen in the middle of work (study 2026-12-12, FR-M-114).
      return null;
    }
    if (t == null) onSessionExpired?.call();
    return t;
  }
}

/// The refresh could not be asked or answered; says nothing about the session (see [TokenStore.refreshAccessToken]).
class RefreshUnavailable implements Exception {
  const RefreshUnavailable();
}

final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore(ref.watch(secureStoreProvider)));

/// Set when the server answers 426; the router shows the update screen.
final upgradeRequiredProvider = StateProvider<bool>((ref) => false);

final dioProvider = Provider<Dio>((ref) {
  final env = ref.watch(envProvider);
  final device = ref.watch(deviceIdentityProvider);
  return buildDio(
    baseUrl: env.isDemo ? 'https://demo.invalid/api/v1' : env.apiBaseUrl,
    client: ClientInfo(
      appVersion: device.appVersion,
      deviceId: device.deviceId,
      deviceLabel: device.label,
      language: () => ref.read(languageCodeProvider),
    ),
    tokens: ref.watch(tokenStoreProvider),
    onUpgradeRequired: (_) => ref.read(upgradeRequiredProvider.notifier).state = true,
    onAccessRevoked: (code) => ref.read(tokenStoreProvider).onAccessRevoked?.call(code),
    adapter: ref.watch(fakeApiProvider),
  );
});

final fieldApiProvider = Provider<FieldApi>((ref) {
  final api = FieldApi(ref.watch(dioProvider));
  final tokens = ref.watch(tokenStoreProvider);
  tokens.refresher = (rt) async {
    try {
      final r = await _refreshOnce(api, tokens, rt);
      await tokens.save(r.accessToken, r.refreshToken.isEmpty ? rt : r.refreshToken);
      // 1.45.0: the refresh answer says too whether this user gives attendance (FR-M-070).
      if (r.attendanceRequired != null) {
        ref.read(attendanceRequiredProvider.notifier).state = r.attendanceRequired!;
        unawaited(ref.read(databaseProvider).kvSet('attendance_required', jsonEncode(r.attendanceRequired)));
      }
      return r.accessToken;
    } on ApiException catch (e) {
      // FR-M-110: deactivated account or removed phone: the session ends for good (unsynced data stays).
      if (accessRevokedCodes.contains(e.code)) tokens.onAccessRevoked?.call(e.code);
      // Not answered, or answered "not now": keep the session, just fail this request.
      if (e.isRetryable) throw const RefreshUnavailable();
      // Refused (the refresh token is no longer good): the session is over.
      return null;
    } on RefreshUnavailable {
      rethrow;
    } catch (_) {
      // An answer the phone cannot read is not a refusal either.
      throw const RefreshUnavailable();
    }
  };
  return api;
});

/// field-api 1.86.0 (PR 146): `409 REFRESH_RACE` = another refresh of the same token won the rotation (e.g. the
/// background isolate). The winner's tokens are read back from secure storage and the refresh is tried once more,
/// with the newest refresh token; a second race keeps the session ([RefreshUnavailable]). Never a sign-out.
Future<LoginResponse> _refreshOnce(FieldApi api, TokenStore tokens, String rt) async {
  try {
    return await api.refresh(rt);
  } on ApiException catch (e) {
    if (e.statusCode != 409) rethrow;
    await tokens.load();
    try {
      return await api.refresh(tokens.refreshToken ?? rt);
    } on ApiException catch (e2) {
      if (e2.statusCode == 409) throw const RefreshUnavailable();
      rethrow;
    }
  }
}

final outboxWriterProvider = Provider<OutboxWriter>((ref) => OutboxWriter(ref.watch(databaseProvider), ref.watch(clockProvider)));
final outboxReaderProvider = Provider<OutboxReader>((ref) => OutboxReader(ref.watch(databaseProvider)));

/// Does this user give attendance? Contract 1.45.0 `attendanceRequired` from login, `/auth/me` and the sync
/// snapshot; false for a super admin. A server that does not send it (older than 1.45.0) means true (FR-M-070).
final attendanceRequiredProvider = StateProvider<bool>((ref) => true);

/// Server-provided org settings (duty hours, thresholds, targets…).
final serverSettingsProvider = StateProvider<Json>((ref) => const {});

/// Latest cash position from the server (pull snapshot).
final serverCashProvider = StateProvider<CashPositionDto?>((ref) => null);

/// My daily target from the last pull (1.10.0), kept for offline use.
/// Only valid for its own business date (see `todayTargetProvider`).
final myTargetProvider = StateProvider<MyTarget?>((ref) => null);

/// What the phone says about itself with every sync (contract 1.57.0, FR-M-089).
final deviceStateReaderProvider = Provider<DeviceStateReader>((ref) => DeviceStateReader(ref.watch(databaseProvider)));

/// Waits before each retry of a failed snapshot page (overridden to zero in tests).
final snapshotRetryDelaysProvider = Provider<List<Duration>>((ref) => const [Duration(seconds: 2), Duration(seconds: 5), Duration(seconds: 10)]);

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final db = ref.watch(databaseProvider);
  final engine = SyncEngine(
    db: db,
    api: ref.watch(fieldApiProvider),
    clock: ref.watch(clockProvider),
    handlers: ref.watch(syncHandlerRegistryProvider),
    deviceId: ref.watch(deviceIdentityProvider).deviceId,
    deviceState: ref.watch(deviceStateReaderProvider).read,
    snapshotRetryDelays: ref.watch(snapshotRetryDelaysProvider),
    onSnapshot: (s) {
      // The first download runs on in the background (ADR-M56): a page can land after the container was disposed
      // (sign-out, a test's teardown). Nothing is left to update then.
      if (!ref.mounted) return;
      if (s.permissions != null || s.flags != null) {
        ref.read(accessProvider.notifier).set(permissions: s.permissions, flags: s.flags);
        unawaited(db.kvSet('access', jsonEncode({
          'permissions': ref.read(accessProvider).permissions.toList(),
          'flags': ref.read(accessProvider).flags,
        })));
      }
      if (s.attendanceRequired != null) {
        ref.read(attendanceRequiredProvider.notifier).state = s.attendanceRequired!;
        unawaited(db.kvSet('attendance_required', jsonEncode(s.attendanceRequired)));
      }
      if (s.settings != null) {
        ref.read(serverSettingsProvider.notifier).state = s.settings!;
        unawaited(db.kvSet('server_settings', jsonEncode(s.settings)));
      }
      if (s.cash != null) {
        ref.read(serverCashProvider.notifier).state = s.cash;
        unawaited(db.kvSet('server_cash', jsonEncode({
          'onHandPoisha': s.cash!.onHandPoisha,
          'limitPoisha': s.cash!.limitPoisha,
          'pendingDepositsPoisha': s.cash!.pendingDepositsPoisha,
          'state': s.cash!.state,
        })));
      }
      if (s.target != null) {
        ref.read(myTargetProvider.notifier).state = s.target;
        unawaited(db.kvSet('my_target', jsonEncode(s.target!.toJson())));
      }
    },
  );
  ref.onDispose(engine.dispose);
  return engine;
});

/// The engine's status, starting with the current one: a screen opened after a run still sees how it ended.
final syncStatusProvider = StreamProvider<SyncStatus>((ref) async* {
  final e = ref.watch(syncEngineProvider);
  yield e.current;
  yield* e.status;
});

/// True while a first download (or a full resync) is still filling in the background after its first page.
final snapshotUnderWayProvider = StreamProvider<bool>((ref) => ref.watch(syncEngineProvider).watchSnapshotUnderWay());

/// What that background download has stored so far.
final snapshotProgressProvider = StreamProvider<BootstrapProgress>((ref) => ref.watch(syncEngineProvider).watchSnapshotProgress());

final pendingCountProvider = StreamProvider<int>((ref) => ref.watch(outboxReaderProvider).watchPendingCount());
final failedCountProvider = StreamProvider<int>((ref) => ref.watch(outboxReaderProvider).watchFailedCount());

/// Cash on hand, offline-aware (FR-M-008): server position at last sync +
/// local unsynced cash collections − local unsynced deposits. Lives in core
/// because it spans the collections and cash features' tables.
class CashOnHand {
  const CashOnHand({required this.onHand, required this.limit, required this.serverOnHand});
  final int onHand;
  final int limit;
  final int serverOnHand;
  double get ratio => limit <= 0 ? 0 : onHand / limit;
}

Selectable<QueryRow> _unsentCash(AppDatabase db) => db.customSelect(
      'SELECT '
      "(SELECT COALESCE(SUM(amount_poisha),0) FROM collections WHERE method = 'cash' AND sync_state IN ('queued','sending')) AS c, "
      "(SELECT COALESCE(SUM(amount_poisha),0) FROM deposits WHERE sync_state IN ('queued','sending')) AS d",
      readsFrom: {db.collections, db.deposits},
    );

final cashOnHandProvider = StreamProvider<CashOnHand>((ref) {
  final db = ref.watch(databaseProvider);
  final server = ref.watch(serverCashProvider);
  final serverOnHand = server?.onHandPoisha ?? 0;
  final limit = server?.limitPoisha ?? 0;
  return _unsentCash(db)
      .watchSingle()
      .map((r) => CashOnHand(onHand: serverOnHand + r.read<int>('c') - r.read<int>('d'), limit: limit, serverOnHand: serverOnHand));
});

/// The same figure as [cashOnHandProvider], read once from the database (a deposit takes exactly
/// this, FR-M-059). A failed deposit no longer counts, so its cash is back in hand.
Future<int> readCashOnHand(AppDatabase db, int serverOnHand) async {
  final r = await _unsentCash(db).getSingle();
  return serverOnHand + r.read<int>('c') - r.read<int>('d');
}

/// Collections the server marked as conflict and the office has not yet
/// resolved (counted as "problems" with failed outbox items).
final openConflictCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  final c = db.collections.clientId.count();
  final q = db.selectOnly(db.collections)
    ..addColumns([c])
    ..where(db.collections.status.equals('conflict'));
  return q.map((r) => r.read(c) ?? 0).watchSingle();
});

/// Media waiting to upload (sync centre).
final pendingMediaCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  final c = db.mediaQueue.clientId.count();
  final q = db.selectOnly(db.mediaQueue)
    ..addColumns([c])
    ..where(db.mediaQueue.state.isIn(['pending', 'failed']));
  return q.map((r) => r.read(c) ?? 0).watchSingle();
});

/// Map tile provider from `/meta/app-config` (ADR-014); dev default is OSM.
final tileConfigProvider = StateProvider<TileProviderConfig>((ref) => TileProviderConfig.osmDev);

/// Tiles are disabled in widget tests / screenshots (no network there).
final mapTilesEnabledProvider = Provider<bool>((ref) => true);
