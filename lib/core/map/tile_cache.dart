import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The on-device tile cache of every map (FR-M-142, ADR-M65): flutter_map 8's own
/// [BuiltInMapCachingProvider], configured once here instead of a second cache.
///
/// * at most [mapTileCacheMaxBytes] (the size reducer trims the oldest tiles at the next start);
/// * a tile counts as fresh for [mapTileFreshAge] whatever the server's headers say (fewer requests on mobile
///   data; OSM's policy asks for at least 7 days);
/// * the key of a tile is its URL without the provider key, so a new key does not throw the cache away and no key
///   ends up in a file name.
const mapTileCacheMaxBytes = 200 * 1024 * 1024;
const mapTileFreshAge = Duration(days: 30);

/// Query parameters that carry a provider key or token.
const _secretParams = {'key', 'api_key', 'apikey', 'apiKey', 'access_token', 'accessToken', 'token'};

/// The URL a tile is cached under: [url] without its key parameters.
String mapTileCacheKeySource(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasQuery) return url;
  final kept = {for (final e in uri.queryParametersAll.entries) if (!_secretParams.contains(e.key)) e.key: e.value};
  final base = url.substring(0, url.indexOf('?'));
  return kept.isEmpty ? base : '$base?${Uri(queryParameters: kept).query}';
}

BuiltInMapCachingProvider _instance() => BuiltInMapCachingProvider.getOrCreateInstance(
      maxCacheSize: mapTileCacheMaxBytes,
      overrideFreshAge: mapTileFreshAge,
      tileKeyGenerator: (url) => BuiltInMapCachingProvider.uuidTileKeyGenerator(mapTileCacheKeySource(url)),
    );

/// Hands every call to the app's configured [BuiltInMapCachingProvider]. After "clear map cache" destroyed it,
/// the next tile creates it again with the same settings (flutter_map's own default would come back at 1 GB).
class AppTileCache implements MapCachingProvider {
  const AppTileCache();

  @override
  bool get isSupported => _instance().isSupported;

  @override
  Future<CachedMapTile?> getTile(String url) => _instance().getTile(url);

  @override
  Future<void> putTile({required String url, required CachedMapTileMetadata metadata, Uint8List? bytes}) =>
      _instance().putTile(url: url, metadata: metadata, bytes: bytes);
}

/// The folder flutter_map keeps the tiles in (its default: the app's cache folder).
Future<Directory> mapTileCacheDirectory() async => Directory(p.join((await getApplicationCacheDirectory()).absolute.path, 'fm_cache'));

/// Bytes the saved tiles take now (0 when there are none or the folder cannot be read).
Future<int> mapTileCacheBytes() async {
  try {
    final dir = await mapTileCacheDirectory();
    if (!dir.existsSync()) return 0;
    var total = 0;
    await for (final e in dir.list(recursive: true, followLinks: false)) {
      if (e is File) total += await e.length();
    }
    return total;
  } catch (_) {
    return 0;
  }
}

/// Deletes every saved tile (Settings, "Clear map cache"). Only map pictures: no unsynced data lives there.
Future<void> clearMapTileCache() async {
  try {
    await _instance().destroy(deleteCache: true);
  } catch (_) {}
  try {
    final dir = await mapTileCacheDirectory();
    if (dir.existsSync()) await dir.delete(recursive: true);
  } catch (_) {}
}
