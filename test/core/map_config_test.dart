import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart' show NetworkImageLoadException, Offset;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:staff_app/app/bootstrap.dart';
import 'package:staff_app/core/api/api_models.dart';
import 'package:staff_app/core/api/fake/fake_field_api.dart';
import 'package:staff_app/core/map/app_map.dart';
import 'package:staff_app/core/map/clustering.dart';
import 'package:staff_app/core/map/map_config.dart';
import 'package:staff_app/core/map/map_config_provider.dart';
import 'package:staff_app/core/map/offline_area.dart';
import 'package:staff_app/core/map/tile_cache.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/time/clock.dart';

/// FR-M-142: one map config for every map, the OSM fallback, key substitution, persistence, clustering and the
/// offline-area rules.
Json barikoi({String? tileUrl, String? styleUrl, Object provider = 'barikoi', bool offline = true, String? problem}) => {
      'client': 'app',
      'configuredProvider': 'barikoi',
      'provider': provider,
      'tileUrl': tileUrl ?? 'https://map.barikoi.com/tiles/{z}/{x}/{y}.png?key=bk-123',
      'styleUrl': styleUrl,
      'attribution': '© Barikoi © OpenStreetMap contributors',
      'minZoom': 5,
      'maxZoom': 18,
      'problem': problem,
      'offline': {'allowed': offline, 'maxAreaKm2': 400, 'maxZoom': 16},
      'fallback': demoMapConfig('app')['fallback'],
    };

void main() {
  group('resolveTileUrl', () {
    test('fills {key} and keeps flutter_map placeholders', () {
      expect(resolveTileUrl('https://t.example.com/{z}/{x}/{y}.png?key={key}', key: 'abc'), 'https://t.example.com/{z}/{x}/{y}.png?key=abc');
      expect(resolveTileUrl('https://{s}.t.example.com/{z}/{x}/{y}{r}.png?api_key={apiKey}', key: 'k 1'), 'https://{s}.t.example.com/{z}/{x}/{y}{r}.png?api_key=k+1');
    });
    test('a key placeholder without a key, an unknown placeholder or no {z}/{x}/{y} cannot be drawn', () {
      expect(resolveTileUrl('https://t.example.com/{z}/{x}/{y}.png?key={key}'), isNull);
      expect(resolveTileUrl('https://t.example.com/{z}/{x}/{y}.png?key={key}', key: '  '), isNull);
      expect(resolveTileUrl('https://t.example.com/{z}/{x}/{y}.png?v={version}', key: 'abc'), isNull);
      expect(resolveTileUrl('https://t.example.com/style.json'), isNull);
      expect(resolveTileUrl('ftp://t.example.com/{z}/{x}/{y}.png'), isNull);
      expect(resolveTileUrl(null), isNull);
    });
    test('public OSM servers are recognised', () {
      expect(isPublicOsmTiles('https://tile.openstreetmap.org/{z}/{x}/{y}.png'), isTrue);
      expect(isPublicOsmTiles('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png'), isTrue);
      expect(isPublicOsmTiles('https://map.barikoi.com/tiles/{z}/{x}/{y}.png'), isFalse);
    });
  });

  group('MapConfig.tryParse', () {
    test('the demo answer is OSM with OSM as fallback and nothing offline', () {
      final c = MapConfig.tryParse(demoMapConfig('app'))!;
      expect(c.primary.provider, MapProviderId.osm);
      expect(c.primary.tileUrl, 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
      expect(c.primary.maxZoom, 19);
      expect(c.fallback.provider, MapProviderId.osm);
      expect(c.offlineAllowed, isFalse);
      expect(c.fromServer, isTrue);
    });
    test('another provider with its key already in the URL, its zooms and attribution', () {
      final c = MapConfig.tryParse(barikoi())!;
      expect(c.primary.provider, MapProviderId.barikoi);
      expect(c.primary.tileUrl, contains('key=bk-123'));
      expect((c.primary.minZoom, c.primary.maxZoom), (5, 18));
      expect(c.primary.attribution, contains('Barikoi'));
      expect(c.offlineAllowed, isTrue);
    });
    test('a style-only provider (vector) or a template that cannot be drawn gives the fallback', () {
      final style = MapConfig.tryParse({...barikoi(), 'tileUrl': null, 'styleUrl': 'https://x/style.json'})!;
      expect(style.primary.provider, MapProviderId.osm);
      expect(style.primary.tileUrl, style.fallback.tileUrl);
      expect(style.offlineAllowed, isFalse, reason: 'never for the public OSM servers');
      final broken = MapConfig.tryParse(barikoi(tileUrl: 'https://t/{z}/{x}/{y}.png?key={key}'))!;
      expect(broken.primary.isPublicOsm, isTrue);
    });
    test('a problem from the server is kept (the server already chose OSM)', () {
      final c = MapConfig.tryParse({...demoMapConfig('app'), 'configuredProvider': 'google', 'problem': 'KEY_MISSING'})!;
      expect(c.problem, 'KEY_MISSING');
      expect(c.configuredProvider, MapProviderId.google);
      expect(c.primary.provider, MapProviderId.osm);
    });
    test('an unknown provider, no fallback or not an object cannot be used', () {
      expect(MapConfig.tryParse(barikoi(provider: 'here')), isNull);
      expect(MapConfig.tryParse({...barikoi(), 'fallback': null}), isNull);
      expect(MapConfig.tryParse('nonsense'), isNull);
      expect(MapConfig.tryParse(null), isNull);
    });
    test('what is saved reads back the same', () {
      final c = MapConfig.tryParse(barikoi())!;
      final back = MapConfig.tryParse(jsonDecode(jsonEncode(c.toJson())))!;
      expect(back.primary, c.primary);
      expect(back.fallback, c.fallback);
      expect(back.offline.maxAreaKm2, 400);
      expect(back.offlineAllowed, isTrue);
    });
  });

  group('legacy /meta/app-config.tileProvider', () {
    test('apiKeyRef goes into {key}', () {
      final c = MapConfig.legacy(const TileProviderConfig(urlTemplate: 'https://t.example.com/{z}/{x}/{y}.png?key={key}', attribution: '© T', maxZoom: 18, apiKeyRef: 'pub-1'));
      expect(c.primary.tileUrl, 'https://t.example.com/{z}/{x}/{y}.png?key=pub-1');
      expect(c.primary.maxZoom, 18);
      expect(c.fallback, MapSource.osm);
    });
    test('a {key} template without a key used to blank the map; now it is OSM', () {
      final c = MapConfig.legacy(const TileProviderConfig(urlTemplate: 'https://t.example.com/{z}/{x}/{y}.png?key={key}', attribution: '© T'));
      expect(c.primary, MapSource.osm);
    });
    test('the old default stays OSM', () {
      expect(MapConfig.legacy(TileProviderConfig.osmDev).primary.tileUrl, MapSource.osm.tileUrl);
    });
  });

  group('provider: fetch, persist, keep the last good one', () {
    late FakeFieldApi api;
    ProviderContainerFor make() {
      final clock = FixedClock(DateTime.utc(2026, 12, 13, 4));
      api = FakeFieldApi(clock: clock, latency: Duration.zero);
      return ProviderContainerFor(buildTestContainer(clock: clock, api: api), clock);
    }

    Future<void> signIn(ProviderContainerFor h) async {
      final r = await h.c.read(fieldApiProvider).login(phone: '01712345678', password: 'demo1234');
      await h.c.read(tokenStoreProvider).save(r.accessToken, r.refreshToken);
    }

    test('nothing from the server: the legacy tile provider, else OSM', () async {
      final h = make();
      addTearDown(h.c.dispose);
      expect(h.c.read(mapConfigProvider).primary, MapSource.osm);
      h.c.read(tileConfigProvider.notifier).state = const TileProviderConfig(urlTemplate: 'https://t.example.com/{z}/{x}/{y}.png', attribution: '© T');
      expect(h.c.read(mapConfigProvider).primary.tileUrl, 'https://t.example.com/{z}/{x}/{y}.png');
    });

    test('a good answer is applied and saved; a 404, an error or an unusable answer keeps it', () async {
      final h = make();
      addTearDown(h.c.dispose);
      await signIn(h);
      api.mapConfigAnswer = barikoi();
      expect(await h.c.read(serverMapConfigProvider.notifier).refresh(force: true), MapConfigFetch.applied);
      expect(h.c.read(mapConfigProvider).primary.provider, MapProviderId.barikoi);
      expect(api.requestLog, contains('GET /maps/config'));
      final saved = MapConfig.tryParse(jsonDecode((await h.c.read(databaseProvider).kvGet(mapConfigKvKey))!))!;
      expect(saved.primary.provider, MapProviderId.barikoi);

      api.mapConfigStatus = 404;
      expect(await h.c.read(serverMapConfigProvider.notifier).refresh(force: true), MapConfigFetch.kept);
      expect(h.c.read(mapConfigProvider).primary.provider, MapProviderId.barikoi);
      api.mapConfigStatus = 500;
      expect(await h.c.read(serverMapConfigProvider.notifier).refresh(force: true), MapConfigFetch.kept);
      api.mapConfigStatus = 200;
      api.mapConfigAnswer = barikoi(provider: 'nonsense');
      expect(await h.c.read(serverMapConfigProvider.notifier).refresh(force: true), MapConfigFetch.kept);
      api.offline = true;
      expect(await h.c.read(serverMapConfigProvider.notifier).refresh(force: true), MapConfigFetch.kept);
      expect(h.c.read(mapConfigProvider).primary.provider, MapProviderId.barikoi);
    });

    test('a 404 with nothing saved: today\'s behaviour (OSM)', () async {
      final h = make();
      addTearDown(h.c.dispose);
      await signIn(h);
      api.mapConfigStatus = 404;
      expect(await h.c.read(serverMapConfigProvider.notifier).refresh(force: true), MapConfigFetch.kept);
      expect(h.c.read(mapConfigProvider).primary, MapSource.osm);
    });

    test('after a sync it asks at most hourly; a new config resets the fallback switch', () async {
      final h = make();
      addTearDown(h.c.dispose);
      await signIn(h);
      final n = h.c.read(serverMapConfigProvider.notifier);
      h.c.read(mapFallbackActiveProvider.notifier).state = true;
      expect(await n.refresh(), MapConfigFetch.applied);
      expect(h.c.read(mapFallbackActiveProvider), isFalse);
      expect(await n.refresh(), MapConfigFetch.skipped);
      h.clock.advance(const Duration(minutes: 61));
      expect(await n.refresh(), MapConfigFetch.applied);
      expect(api.mapConfigCalls, 2);
    });

    test('the saved config is loaded at start (offline)', () async {
      final h = make();
      addTearDown(h.c.dispose);
      await h.c.read(databaseProvider).kvSet(mapConfigKvKey, jsonEncode(MapConfig.tryParse(barikoi())!.toJson()));
      await h.c.read(serverMapConfigProvider.notifier).restore();
      expect(h.c.read(mapConfigProvider).primary.provider, MapProviderId.barikoi);
    });

    test('when the tiles failed, every map draws the fallback', () async {
      final h = make();
      addTearDown(h.c.dispose);
      await signIn(h);
      api.mapConfigAnswer = barikoi();
      await h.c.read(serverMapConfigProvider.notifier).refresh(force: true);
      expect(h.c.read(activeMapSourceProvider).provider, MapProviderId.barikoi);
      h.c.read(mapFallbackActiveProvider.notifier).state = true;
      expect(h.c.read(activeMapSourceProvider).provider, MapProviderId.osm);
    });
  });

  group('tile failures', () {
    test('refused tiles in a row switch; a loaded tile resets; no network never switches', () {
      final f = TileFailureCounter(limit: 3);
      final refused = NetworkImageLoadException(statusCode: 403, uri: Uri.parse('https://t/1/1/1.png'));
      expect(f.failed(refused), isFalse);
      expect(f.failed(refused), isFalse);
      f.loaded();
      expect(f.failed(refused), isFalse);
      expect(f.failed(const SocketException('no network')), isFalse);
      expect(f.failed(refused), isFalse);
      expect(f.failed(refused), isTrue);
    });
  });

  group('tile cache', () {
    test('the key of a tile leaves out the provider key', () {
      expect(mapTileCacheKeySource('https://t.example.com/1/2/3.png?key=abc'), 'https://t.example.com/1/2/3.png');
      expect(mapTileCacheKeySource('https://t.example.com/1/2/3.png?lang=bn&api_key=abc'), 'https://t.example.com/1/2/3.png?lang=bn');
      expect(mapTileCacheKeySource('https://tile.openstreetmap.org/1/2/3.png'), 'https://tile.openstreetmap.org/1/2/3.png');
      expect(mapTileCacheMaxBytes, 200 * 1024 * 1024);
      expect(mapTileFreshAge, const Duration(days: 30));
    });
  });

  group('clustering', () {
    // Projection at "zoom" where 1 degree = 100 px.
    Offset project(LatLng p) => Offset(p.longitude * 100, -p.latitude * 100);
    test('items in one cell are one cluster at their middle; lone items stay single', () {
      final pts = [const LatLng(22.001, 90.001), const LatLng(22.002, 90.002), const LatLng(22.5, 90.5), const LatLng(22.003, 90.004)];
      final cs = gridCluster<LatLng>(pts, pointOf: (p) => p, project: project, cellPx: 10);
      expect(cs, hasLength(2));
      final big = cs.firstWhere((c) => !c.single);
      expect(big.items, [pts[0], pts[1], pts[3]], reason: 'order kept');
      expect(big.center.latitude, closeTo(22.002, 1e-9));
      expect(cs.firstWhere((c) => c.single).center, pts[2]);
    });
    test('zoomed in far enough everything is single; empty is empty', () {
      final pts = [const LatLng(22.001, 90.001), const LatLng(22.002, 90.002)];
      expect(gridCluster<LatLng>(pts, pointOf: (p) => p, project: (p) => project(p) * 1000, cellPx: 10).every((c) => c.single), isTrue);
      expect(gridCluster<LatLng>(const [], pointOf: (p) => p, project: project), isEmpty);
    });
  });

  group('offline areas', () {
    final osm = MapConfig.tryParse(demoMapConfig('app'))!;
    final bk = MapConfig.tryParse(barikoi())!;
    const pins = [LatLng(22.16, 90.42), LatLng(22.18, 90.44)];
    test('never for public OSM, nor when the owner did not allow it', () {
      expect(planOfflineArea(pins, osm).refusal, OfflineRefusal.notAllowed);
      expect(planOfflineArea(pins, MapConfig.tryParse(barikoi(offline: false))!).refusal, OfflineRefusal.notAllowed);
      expect(planOfflineArea(pins, MapConfig.legacy(const TileProviderConfig(urlTemplate: 'https://t/{z}/{x}/{y}.png', attribution: ''))).refusal, OfflineRefusal.notAllowed, reason: 'only a server answer allows it');
    });
    test('the customers\' box with a margin, bounded zooms, a tile count and an estimate', () {
      final p = planOfflineArea(pins, bk);
      expect(p.ok, isTrue);
      expect(p.areaKm2, greaterThan(4));
      expect(p.areaKm2, lessThan(40));
      expect((p.minZoom, p.maxZoom), (offlineMinZoom, 16));
      expect(p.tiles, tilesCovering(p.bounds!, p.minZoom, p.maxZoom).length);
      expect(p.estimatedBytes, p.tiles * offlineBytesPerTile);
    });
    test('no pins, or an area over the allowed size, is refused', () {
      expect(planOfflineArea(const [], bk).refusal, OfflineRefusal.noPins);
      final far = planOfflineArea(const [LatLng(22.0, 90.0), LatLng(23.0, 91.0)], bk);
      expect(far.refusal, OfflineRefusal.tooBig);
      expect(far.maxAreaKm2, 400);
    });
    test('a hard cap on the tile count, whatever the server allows (never hammer a provider)', () {
      expect(offlineTilesAllowed(offlineMaxTiles), isTrue);
      expect(offlineTilesAllowed(offlineMaxTiles + 1), isFalse);
      expect(offlineMaxTiles * offlineBytesPerTile, lessThanOrEqualTo(mapTileCacheMaxBytes * offlineCacheShare));
      expect(offlineTilePause, greaterThan(Duration.zero));
    });
    test('the URL of a tile matches what the map asks for (same subdomain)', () {
      const src = MapSource(provider: MapProviderId.custom, tileUrl: 'https://{s}.t.example.com/{z}/{x}/{y}{r}.png?key=k', attribution: '', subdomains: ['a', 'b', 'c']);
      expect(tileUrlFor(src, 14, 10, 4), 'https://c.t.example.com/14/10/4.png?key=k');
    });
  });
}

/// A container with its clock.
class ProviderContainerFor {
  ProviderContainerFor(this.c, this.clock);
  final ProviderContainer c;
  final FixedClock clock;
}
