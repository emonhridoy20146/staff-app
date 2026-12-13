import 'dart:async';
import 'dart:io' show IOException;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../theme/tokens.dart';
import 'map_config.dart';
import 'map_config_provider.dart';
import 'tile_cache.dart';

/// The Android application id; the tile servers see it in the User-Agent (OSM's policy asks for a real one).
const mapUserAgentPackage = 'bd.howlader.staff_app';

/// Refused or broken tiles in a row before the map switches to the fallback (OpenStreetMap).
const mapTileFailuresBeforeFallback = 6;

/// Counts tiles the map service refused or sent broken, in a row (FR-M-142). A tile that loads resets it. A tile
/// that failed for want of a network is not counted: OSM would not load either, and the cached tiles still show.
class TileFailureCounter {
  TileFailureCounter({this.limit = mapTileFailuresBeforeFallback});
  final int limit;
  int _inARow = 0;
  int get inARow => _inARow;

  static bool isServiceFailure(Object error) {
    if (error is NetworkImageLoadException) return true;
    if (error is IOException || error is TimeoutException) return false;
    // package:http's ClientException (no connection, aborted) is not an IOException.
    if ('$error'.startsWith('ClientException')) return false;
    return true;
  }

  /// True when the map should switch to the fallback now.
  bool failed(Object error) {
    if (!isServiceFailure(error)) return false;
    _inARow++;
    return _inARow >= limit;
  }

  void loaded() => _inARow = 0;
}

/// Every map of the app (FR-M-142, ADR-M65): the map service from the server's map config (else the legacy tile
/// provider, else OpenStreetMap), its min/max zoom, the on-device tile cache, the switch to the fallback when the
/// service's tiles keep failing (with a notice), and the attribution, always visible. Screens pass their layers
/// in [children] and their own callbacks; nothing else about a map is decided by a screen.
///
/// With tiles disabled (widget tests, screenshots) there is no tile layer; the rest is the same.
class AppMap extends ConsumerStatefulWidget {
  const AppMap({
    super.key,
    this.mapController,
    required this.initialCenter,
    this.initialZoom = 13,
    this.initialCameraFit,
    this.interactionOptions = const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
    this.onTap,
    this.onLongPress,
    this.onPositionChanged,
    this.onMapEvent,
    this.onMapReady,
    this.children = const [],
    this.attributionAlignment = Alignment.bottomLeft,
    this.attributionPadding = EdgeInsets.zero,
  });

  final MapController? mapController;
  final LatLng initialCenter;
  final double initialZoom;
  final CameraFit? initialCameraFit;
  final InteractionOptions interactionOptions;
  final TapCallback? onTap;
  final LongPressCallback? onLongPress;
  final PositionCallback? onPositionChanged;
  final MapEventCallback? onMapEvent;
  final VoidCallback? onMapReady;

  /// Layers drawn above the tiles (markers, lines, circles, other features' layers).
  final List<Widget> children;
  final Alignment attributionAlignment;

  /// Room kept free under the attribution and the notice (a card the screen lays over the map's bottom).
  final EdgeInsets attributionPadding;

  @override
  ConsumerState<AppMap> createState() => _AppMapState();
}

class _AppMapState extends ConsumerState<AppMap> {
  final _failures = TileFailureCounter();

  /// One tile provider (one HTTP client) per service URL. Its [TileLayer] is keyed by the URL and disposes it.
  NetworkTileProvider? _tiles;
  String? _tilesUrl;

  NetworkTileProvider _tilesFor(String url) {
    if (_tiles == null || _tilesUrl != url) {
      _tilesUrl = url;
      _failures.loaded();
      _tiles = NetworkTileProvider(cachingProvider: const AppTileCache());
    }
    return _tiles!;
  }

  void _onTileError(TileImage tile, Object error, StackTrace? stack) {
    if (!mounted || ref.read(mapFallbackActiveProvider)) return;
    final cfg = ref.read(mapConfigProvider);
    if (cfg.primary.tileUrl == cfg.fallback.tileUrl) return;
    if (_failures.failed(error)) ref.read(mapFallbackActiveProvider.notifier).state = true;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tilesOn = ref.watch(mapTilesEnabledProvider);
    final src = ref.watch(activeMapSourceProvider);
    final fellBack = ref.watch(mapFallbackActiveProvider);
    return FlutterMap(
      mapController: widget.mapController,
      options: MapOptions(
        initialCenter: widget.initialCenter,
        initialZoom: widget.initialZoom.clamp(src.minZoom.toDouble(), src.maxZoom.toDouble()),
        initialCameraFit: widget.initialCameraFit,
        minZoom: src.minZoom.toDouble(),
        maxZoom: src.maxZoom.toDouble(),
        backgroundColor: cs.surfaceContainer,
        interactionOptions: widget.interactionOptions,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onPositionChanged: widget.onPositionChanged,
        onMapEvent: widget.onMapEvent,
        onMapReady: widget.onMapReady,
      ),
      children: [
        if (tilesOn)
          TileLayer(
            // A new service is a new layer (its own requests and provider; the old one is disposed with it).
            key: ValueKey(src.tileUrl),
            urlTemplate: src.tileUrl,
            subdomains: src.subdomains,
            maxNativeZoom: src.maxZoom,
            userAgentPackageName: mapUserAgentPackage,
            tileProvider: _tilesFor(src.tileUrl),
            errorTileCallback: _onTileError,
            tileBuilder: (context, tileWidget, tile) {
              if (tile.loadFinishedAt != null && !tile.loadError) _failures.loaded();
              return tileWidget;
            },
          ),
        ...widget.children,
        Padding(
          padding: widget.attributionPadding,
          child: Stack(fit: StackFit.expand, children: [
            if (fellBack) const _FallbackNotice(),
            MapAttribution(source: src, alignment: widget.attributionAlignment),
          ]),
        ),
      ],
    );
  }
}

/// The map service's attribution, always on the map (contract: "Must be shown on the map").
class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key, required this.source, this.alignment = Alignment.bottomLeft});
  final MapSource source;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    // OSM's own line in the reader's language; any other service's exactly as the server sent it.
    final text = source.attribution == MapSource.osm.attribution ? l.mapAttribution : source.attribution;
    return Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.all(Space.s4),
        child: DecoratedBox(
          key: const Key('map-attribution'),
          decoration: BoxDecoration(color: cs.surface.withValues(alpha: 0.85), borderRadius: Radii.brSm),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s4, vertical: 2),
            child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: cs.onSurfaceVariant)),
          ),
        ),
      ),
    );
  }
}

/// "The map service is not available, showing the backup map": icon and words, never colour alone.
class _FallbackNotice extends StatelessWidget {
  const _FallbackNotice();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.s4, 0, Space.s4, Space.s32),
        child: Semantics(
          liveRegion: true,
          child: Material(
            key: const Key('map-fallback-notice'),
            color: cs.surface,
            elevation: 2,
            borderRadius: Radii.brSm,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.layers_clear_rounded, size: 16, color: cs.onSurfaceVariant),
                const SizedBox(width: Space.s4),
                Flexible(child: Text(l.mapFallbackNotice, style: Theme.of(context).textTheme.labelMedium)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
