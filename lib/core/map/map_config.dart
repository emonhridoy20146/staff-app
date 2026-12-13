import 'package:flutter/foundation.dart' show immutable;

import '../api/api_models.dart';

/// The map services the server can name (contract 1.95.0 `MapProviderId`).
enum MapProviderId { osm, barikoi, google, maptiler, custom }

MapProviderId? mapProviderOf(Object? v) => MapProviderId.values.where((p) => p.name == v).firstOrNull;

/// Placeholders flutter_map fills by itself in a raster template.
const _tilePlaceholders = {'z', 'x', 'y', 's', 'r', 'd'};

/// Names a template may use for the provider's key (the legacy `/meta/app-config` example uses `{key}`).
const _keyPlaceholders = {'key', 'apiKey', 'api_key', 'apikey', 'accessToken', 'access_token', 'token'};

/// Fills the key into [template] and checks the result can be drawn by flutter_map. Null when it cannot: no
/// `{z}/{x}/{y}`, a key placeholder with no key, or any other `{name}` (flutter_map throws on an unknown
/// placeholder, which left the map blank before FR-M-142).
String? resolveTileUrl(String? template, {String? key}) {
  if (template == null) return null;
  final t = template.trim();
  final uri = Uri.tryParse(t.replaceAll(RegExp(r'[{}]'), ''));
  if (t.isEmpty || uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) return null;
  final k = key?.trim();
  var ok = true;
  final out = t.replaceAllMapped(RegExp(r'\{([A-Za-z_]+)\}'), (m) {
    final name = m.group(1)!;
    if (_tilePlaceholders.contains(name)) return m.group(0)!;
    if (_keyPlaceholders.contains(name) && k != null && k.isNotEmpty) return Uri.encodeQueryComponent(k);
    ok = false;
    return m.group(0)!;
  });
  if (!ok) return null;
  if (!out.contains('{z}') || !out.contains('{x}') || !out.contains('{y}')) return null;
  return out;
}

/// The public OpenStreetMap tile servers. Viewing only, with attribution and a proper User-Agent; never bulk or
/// offline download (OSM tile usage policy, ADR-M65).
bool isPublicOsmTiles(String url) {
  final host = Uri.tryParse(url.replaceAll(RegExp(r'[{}]'), ''))?.host ?? '';
  return host == 'tile.openstreetmap.org' || host.endsWith('.tile.openstreetmap.org') || host == 'tile.osm.org' || host.endsWith('.tile.osm.org');
}

/// One map service ready to draw: a raster template with the key already in it.
@immutable
class MapSource {
  const MapSource({required this.provider, required this.tileUrl, required this.attribution, this.minZoom = 3, this.maxZoom = 19, this.subdomains = const []});

  final MapProviderId provider;
  final String tileUrl;
  final String attribution;
  final int minZoom;
  final int maxZoom;
  final List<String> subdomains;

  bool get isPublicOsm => isPublicOsmTiles(tileUrl);

  /// The app's own fallback when nothing better is known (the pre-FR-M-142 behaviour).
  static const osm = MapSource(provider: MapProviderId.osm, tileUrl: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', attribution: '© OpenStreetMap contributors');

  Json toJson() => {'provider': provider.name, 'tileUrl': tileUrl, 'attribution': attribution, 'minZoom': minZoom, 'maxZoom': maxZoom, if (subdomains.isNotEmpty) 'subdomains': subdomains};

  @override
  bool operator ==(Object other) => other is MapSource && other.tileUrl == tileUrl && other.attribution == attribution && other.minZoom == minZoom && other.maxZoom == maxZoom && other.provider == provider;
  @override
  int get hashCode => Object.hash(tileUrl, attribution, minZoom, maxZoom, provider);
}

/// `offline` of `GET /maps/config`: whether the staff may save an area for use without a network.
@immutable
class MapOfflineRule {
  const MapOfflineRule({this.allowed = false, this.maxAreaKm2 = 0, this.maxZoom = 0});
  final bool allowed;
  final int maxAreaKm2;
  final int maxZoom;

  static const none = MapOfflineRule();
  Json toJson() => {'allowed': allowed, 'maxAreaKm2': maxAreaKm2, 'maxZoom': maxZoom};
}

/// What every map of the app draws (FR-M-142): [primary], or [fallback] (OpenStreetMap) when the primary cannot
/// be used or its tiles fail. Built from `GET /maps/config`, else from `/meta/app-config.tileProvider`, else OSM.
@immutable
class MapConfig {
  const MapConfig({required this.primary, required this.fallback, this.configuredProvider, this.problem, this.offline = MapOfflineRule.none, this.fromServer = false});

  final MapSource primary;
  final MapSource fallback;
  final MapProviderId? configuredProvider;

  /// `KEY_MISSING` / `PROVIDER_UNAVAILABLE`: the server already chose OSM instead of the owner's service.
  final String? problem;
  final MapOfflineRule offline;

  /// True when it came from `GET /maps/config` (now or saved from an earlier answer).
  final bool fromServer;

  /// Today's default: OpenStreetMap, nothing offline.
  static const osmDefault = MapConfig(primary: MapSource.osm, fallback: MapSource.osm);

  /// The legacy `/meta/app-config.tileProvider`, with its `apiKeyRef` filled into `{key}`. A template that still
  /// cannot be drawn gives OSM.
  factory MapConfig.legacy(TileProviderConfig t) {
    final url = resolveTileUrl(t.urlTemplate, key: t.apiKeyRef);
    if (url == null) return osmDefault;
    final src = MapSource(
      provider: isPublicOsmTiles(url) ? MapProviderId.osm : MapProviderId.custom,
      tileUrl: url,
      attribution: t.attribution.trim().isEmpty ? MapSource.osm.attribution : t.attribution,
      maxZoom: t.maxZoom,
      subdomains: t.subdomains,
    );
    return MapConfig(primary: src, fallback: MapSource.osm);
  }

  /// Parses a `MapConfig` answer. Null when it cannot be used at all (missing fields, an unknown provider, no
  /// drawable fallback): the caller keeps what it had. A provider that sent only a vector style (this app draws
  /// raster tiles) or a template that cannot be drawn is replaced by the fallback, as the contract requires.
  static MapConfig? tryParse(Object? json) {
    if (json is! Map) return null;
    try {
      final provider = mapProviderOf(json['provider']);
      if (provider == null) return null;
      final fb = json['fallback'];
      if (fb is! Map) return null;
      final fallback = _source(fb, MapProviderId.osm);
      if (fallback == null) return null;
      final primary = _source(json, provider) ?? fallback;
      final off = json['offline'];
      return MapConfig(
        primary: primary,
        fallback: fallback,
        configuredProvider: mapProviderOf(json['configuredProvider']),
        problem: json['problem'] as String?,
        offline: off is Map
            ? MapOfflineRule(allowed: off['allowed'] == true, maxAreaKm2: (off['maxAreaKm2'] as num?)?.toInt() ?? 0, maxZoom: (off['maxZoom'] as num?)?.toInt() ?? 0)
            : MapOfflineRule.none,
        fromServer: true,
      );
    } catch (_) {
      return null;
    }
  }

  static MapSource? _source(Map<dynamic, dynamic> j, MapProviderId provider) {
    final url = resolveTileUrl(j['tileUrl'] as String?, key: j['key'] as String?);
    if (url == null) return null;
    final minZ = ((j['minZoom'] as num?)?.toInt() ?? 3).clamp(0, 22);
    final maxZ = ((j['maxZoom'] as num?)?.toInt() ?? 19).clamp(minZ, 22);
    final attribution = (j['attribution'] as String?)?.trim() ?? '';
    return MapSource(
      provider: provider,
      tileUrl: url,
      // Attribution must be shown (contract); OSM's is the least a tile server of OSM data needs.
      attribution: attribution.isEmpty ? MapSource.osm.attribution : attribution,
      minZoom: minZ,
      maxZoom: maxZ,
      subdomains: ((j['subdomains'] as List?) ?? const []).whereType<String>().toList(),
    );
  }

  /// Offline areas are allowed by the owner and the provider's terms, and never for the public OSM servers.
  bool get offlineAllowed => fromServer && offline.allowed && offline.maxAreaKm2 > 0 && offline.maxZoom > 0 && !primary.isPublicOsm;

  /// What is saved in `kv_settings` (the parsed form, so a later read needs no key substitution again).
  Json toJson() => {
        'provider': primary.provider.name,
        'configuredProvider': configuredProvider?.name,
        ...primary.toJson(),
        'styleUrl': null,
        'problem': problem,
        'offline': offline.toJson(),
        'fallback': fallback.toJson(),
      };
}
