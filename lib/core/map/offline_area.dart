import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'app_map.dart' show mapUserAgentPackage;
import 'map_config.dart';
import 'tile_cache.dart';

/// Saving an area for use without a network (FR-M-142, ADR-M65). Only where the server's map config allows it
/// ([MapConfig.offlineAllowed]: the owner turned it on, the provider's terms permit it, never the public OSM
/// servers), within its `maxAreaKm2` and `maxZoom`, and within the tile cache's size cap. The tiles go into the
/// same on-device cache the maps read, so nothing else has to know about "offline maps".

/// Lowest zoom saved: the whole upazila; below it the tiles are few and already cached by normal viewing.
const offlineMinZoom = 10;

/// Never deeper than this, whatever the server allows (house level; each level is four times the tiles).
const offlineHardMaxZoom = 17;

/// Margin around the customers' pins.
const offlineMarginKm = 0.5;

/// Rough size of one raster tile, for the estimate shown before the download.
const offlineBytesPerTile = 20 * 1024;

/// A download may fill at most this share of the tile cache, so normal viewing keeps room.
const offlineCacheShare = 0.5;

/// Hard client cap on one download, whatever the server allows (coordinator 2026-12-13: a download must never hammer
/// a provider while the contract gives no rate or tile-count limit). About 60 MB at the size estimate above.
const offlineMaxTiles = 3000;

/// Pause each download worker takes between two tiles (with 4 workers: at most ~16 tiles a second).
const offlineTilePause = Duration(milliseconds: 250);

/// Whether a download of [tiles] tiles stays within the hard cap and half of the tile cache.
bool offlineTilesAllowed(int tiles) => tiles <= offlineMaxTiles && tiles * offlineBytesPerTile <= mapTileCacheMaxBytes * offlineCacheShare;

enum OfflineRefusal { notAllowed, noPins, tooBig, tooMany }

/// What "Download my area" would do, worked out before anything is fetched.
class OfflineAreaPlan {
  const OfflineAreaPlan({this.bounds, this.areaKm2 = 0, this.minZoom = offlineMinZoom, this.maxZoom = offlineMinZoom, this.tiles = 0, this.refusal, this.maxAreaKm2 = 0});
  final LatLngBounds? bounds;
  final double areaKm2;
  final int minZoom;
  final int maxZoom;
  final int tiles;
  final int maxAreaKm2;
  final OfflineRefusal? refusal;

  int get estimatedBytes => tiles * offlineBytesPerTile;
  bool get ok => refusal == null;
}

/// Area of [b] in km² (small areas: a flat rectangle is close enough).
double boundsAreaKm2(LatLngBounds b) {
  const d = Distance();
  final midLat = (b.north + b.south) / 2;
  final h = d.as(LengthUnit.Kilometer, LatLng(b.south, b.west), LatLng(b.north, b.west));
  final w = d.as(LengthUnit.Kilometer, LatLng(midLat, b.west), LatLng(midLat, b.east));
  return h * w;
}

int _tileX(double lng, int z) => ((lng + 180) / 360 * (1 << z)).floor().clamp(0, (1 << z) - 1);
int _tileY(double lat, int z) {
  final r = lat * math.pi / 180;
  return ((1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2 * (1 << z)).floor().clamp(0, (1 << z) - 1);
}

/// Every tile (z, x, y) that covers [b] from [minZoom] to [maxZoom].
Iterable<(int, int, int)> tilesCovering(LatLngBounds b, int minZoom, int maxZoom) sync* {
  for (var z = minZoom; z <= maxZoom; z++) {
    final x0 = _tileX(b.west, z), x1 = _tileX(b.east, z);
    final y0 = _tileY(b.north, z), y1 = _tileY(b.south, z);
    for (var x = x0; x <= x1; x++) {
      for (var y = y0; y <= y1; y++) {
        yield (z, x, y);
      }
    }
  }
}

int tileCountCovering(LatLngBounds b, int minZoom, int maxZoom) {
  var n = 0;
  for (var z = minZoom; z <= maxZoom; z++) {
    n += (_tileX(b.east, z) - _tileX(b.west, z) + 1) * (_tileY(b.south, z) - _tileY(b.north, z) + 1);
  }
  return n;
}

/// The plan for the box around [points] (the staff's customers' pins) under [cfg].
OfflineAreaPlan planOfflineArea(List<LatLng> points, MapConfig cfg) {
  if (!cfg.offlineAllowed) return const OfflineAreaPlan(refusal: OfflineRefusal.notAllowed);
  if (points.isEmpty) return const OfflineAreaPlan(refusal: OfflineRefusal.noPins);
  final raw = LatLngBounds.fromPoints(points);
  final dLat = offlineMarginKm / 111.32;
  final dLng = offlineMarginKm / (111.32 * math.cos(raw.center.latitude * math.pi / 180));
  final b = LatLngBounds(LatLng(raw.south - dLat, raw.west - dLng), LatLng(raw.north + dLat, raw.east + dLng));
  final area = boundsAreaKm2(b);
  final src = cfg.primary;
  final minZ = math.max(offlineMinZoom, src.minZoom);
  final maxZ = [cfg.offline.maxZoom, src.maxZoom, offlineHardMaxZoom].reduce(math.min);
  if (area > cfg.offline.maxAreaKm2) return OfflineAreaPlan(bounds: b, areaKm2: area, maxAreaKm2: cfg.offline.maxAreaKm2, refusal: OfflineRefusal.tooBig);
  if (maxZ < minZ) return OfflineAreaPlan(bounds: b, areaKm2: area, maxAreaKm2: cfg.offline.maxAreaKm2, refusal: OfflineRefusal.notAllowed);
  final tiles = tileCountCovering(b, minZ, maxZ);
  final plan = OfflineAreaPlan(bounds: b, areaKm2: area, minZoom: minZ, maxZoom: maxZ, tiles: tiles, maxAreaKm2: cfg.offline.maxAreaKm2);
  if (!offlineTilesAllowed(tiles)) {
    return OfflineAreaPlan(bounds: b, areaKm2: area, minZoom: minZ, maxZoom: maxZ, tiles: tiles, maxAreaKm2: cfg.offline.maxAreaKm2, refusal: OfflineRefusal.tooMany);
  }
  return plan;
}

/// The URL flutter_map asks for tile (z, x, y) of [src] (same subdomain choice), so a saved tile is found again.
String tileUrlFor(MapSource src, int z, int x, int y) {
  final s = src.subdomains.isEmpty ? '' : src.subdomains[(x + y) % src.subdomains.length];
  return src.tileUrl.replaceAll('{z}', '$z').replaceAll('{x}', '$x').replaceAll('{y}', '$y').replaceAll('{s}', s).replaceAll('{r}', '').replaceAll('{d}', '256');
}

/// Lets the person stop a download.
class OfflineCancel {
  bool _cancelled = false;
  final _token = CancelToken();
  bool get cancelled => _cancelled;
  void cancel() {
    _cancelled = true;
    _token.cancel();
  }
}

enum OfflineDownloadResult { done, cancelled, failed }

/// Fetches every tile of [plan] into the app's tile cache, a few at a time, with the app's User-Agent. Stops on
/// [cancel], or after a run of failures (no network, the service refusing): what was saved stays.
Future<OfflineDownloadResult> downloadOfflineArea(
  OfflineAreaPlan plan,
  MapSource src, {
  required DateTime Function() nowUtc,
  required void Function(int done, int total) onProgress,
  required OfflineCancel cancel,
  Dio? dio,
  MapCachingProvider cache = const AppTileCache(),
  int parallel = 4,
}) async {
  if (!plan.ok || plan.bounds == null || src.isPublicOsm) return OfflineDownloadResult.failed;
  final http = dio ?? Dio(BaseOptions(responseType: ResponseType.bytes, connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 20), headers: {'User-Agent': 'flutter_map ($mapUserAgentPackage)'}));
  final queue = tilesCovering(plan.bounds!, plan.minZoom, plan.maxZoom).iterator;
  var done = 0, failedInARow = 0;
  var failed = false;
  onProgress(0, plan.tiles);

  Future<void> worker() async {
    while (!cancel.cancelled && !failed) {
      (int, int, int) t;
      // Never more than the hard cap, even if the plan was made with other numbers.
      if (done >= offlineMaxTiles || !queue.moveNext()) return;
      t = queue.current;
      final url = tileUrlFor(src, t.$1, t.$2, t.$3);
      try {
        final r = await http.get<List<int>>(url, cancelToken: cancel._token, options: Options(responseType: ResponseType.bytes));
        final bytes = r.data;
        if (r.statusCode != 200 || bytes == null || bytes.isEmpty) throw StateError('tile ${r.statusCode}');
        await cache.putTile(
          url: url,
          metadata: CachedMapTileMetadata(staleAt: nowUtc().add(mapTileFreshAge), lastModified: null, etag: r.headers.value('etag')),
          bytes: Uint8List.fromList(bytes),
        );
        failedInARow = 0;
      } catch (_) {
        if (cancel.cancelled) return;
        if (++failedInARow >= 10) failed = true;
      }
      onProgress(++done, plan.tiles);
      await Future<void>.delayed(offlineTilePause);
    }
  }

  await Future.wait([for (var i = 0; i < parallel; i++) worker()]);
  if (dio == null) http.close(force: true);
  if (cancel.cancelled) return OfflineDownloadResult.cancelled;
  return failed ? OfflineDownloadResult.failed : OfflineDownloadResult.done;
}
