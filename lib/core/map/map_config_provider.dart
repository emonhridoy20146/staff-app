import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../api/field_api.dart';
import '../providers.dart';
import 'map_config.dart';

/// Where the last good `GET /maps/config` answer is kept (FR-M-142).
const mapConfigKvKey = 'map_config';

/// A later sync asks again at most this often; signing in always asks.
const mapConfigRefreshEvery = Duration(hours: 1);

/// How a [ServerMapConfigController.refresh] ended.
enum MapConfigFetch { applied, kept, skipped }

/// The last good `GET /maps/config` answer (null until one was read or loaded). Never replaced by a 404, an error
/// or an answer the phone cannot use: the previous one stays (ADR-M65).
class ServerMapConfigController extends Notifier<MapConfig?> {
  DateTime? _askedAt;
  Future<void>? _restoring;

  @override
  MapConfig? build() {
    // The saved answer is read once at start; a fresher one from the server wins if it lands first.
    unawaited(restore());
    return null;
  }

  /// Loads the saved answer (app start, works offline). Read once; later calls wait for that read.
  Future<void> restore() => _restoring ??= _restore();

  Future<void> _restore() async {
    try {
      final raw = await ref.read(databaseProvider).kvGet(mapConfigKvKey);
      if (!ref.mounted || raw == null || state != null) return;
      final saved = MapConfig.tryParse(jsonDecode(raw));
      if (saved != null) state = saved;
    } catch (_) {}
  }

  /// Asks the server (sign-in: [force]; after a sync: at most every [mapConfigRefreshEvery]).
  Future<MapConfigFetch> refresh({bool force = false}) async {
    final now = ref.read(clockProvider).nowUtc();
    final last = _askedAt;
    if (!force && last != null && now.difference(last) < mapConfigRefreshEvery) return MapConfigFetch.skipped;
    _askedAt = now;
    try {
      final json = await ref.read(fieldApiProvider).mapsConfig();
      if (!ref.mounted) return MapConfigFetch.kept;
      final cfg = MapConfig.tryParse(json);
      if (cfg == null) return MapConfigFetch.kept;
      state = cfg;
      // A new service starts with its own tiles again.
      ref.read(mapFallbackActiveProvider.notifier).state = false;
      await ref.read(databaseProvider).kvSet(mapConfigKvKey, jsonEncode(cfg.toJson()));
      return MapConfigFetch.applied;
    } on ApiException {
      // 404 (a server older than 1.95.0), offline, 5xx: keep what we have.
      return MapConfigFetch.kept;
    } catch (_) {
      return MapConfigFetch.kept;
    }
  }
}

final serverMapConfigProvider = NotifierProvider<ServerMapConfigController, MapConfig?>(ServerMapConfigController.new);

/// What every map draws: the server's map config, else `/meta/app-config.tileProvider`, else OpenStreetMap.
final mapConfigProvider = Provider<MapConfig>((ref) => ref.watch(serverMapConfigProvider) ?? MapConfig.legacy(ref.watch(tileConfigProvider)));

/// True once the configured service's tiles kept failing in this run: every map draws the fallback (OSM) until a
/// new config arrives or the app restarts.
final mapFallbackActiveProvider = StateProvider<bool>((ref) => false);

/// The source a map draws now.
final activeMapSourceProvider = Provider<MapSource>((ref) {
  final cfg = ref.watch(mapConfigProvider);
  return ref.watch(mapFallbackActiveProvider) ? cfg.fallback : cfg.primary;
});
