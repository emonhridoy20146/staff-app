import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/map/map_config_provider.dart';
import '../../../core/map/offline_area.dart';
import '../../../core/map/tile_cache.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../customers/customers.dart';

/// Bytes the map tiles take on this phone (Settings row and the offline map screen).
final mapTileCacheBytesProvider = FutureProvider<int>((ref) => mapTileCacheBytes());

/// "12.3" for [bytes] in MB, one decimal.
String megabytes(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

/// Offline map (FR-M-142): how much the tile cache takes, clearing it, and, only where the server's map config
/// allows it, saving the area of my customers for use without a network (never the public OSM servers).
class OfflineMapScreen extends ConsumerStatefulWidget {
  const OfflineMapScreen({super.key});
  @override
  ConsumerState<OfflineMapScreen> createState() => _OfflineMapScreenState();
}

class _OfflineMapScreenState extends ConsumerState<OfflineMapScreen> {
  OfflineCancel? _running;
  (int, int)? _progress;

  Future<void> _clear() async {
    final done = AppLocalizations.of(context).offlineMapCleared;
    await clearMapTileCache();
    ref.invalidate(mapTileCacheBytesProvider);
    if (mounted) showAppSnack(context, done);
  }

  Future<void> _download(OfflineAreaPlan plan) async {
    final l = AppLocalizations.of(context);
    final cancel = OfflineCancel();
    final clock = ref.read(clockProvider);
    setState(() {
      _running = cancel;
      _progress = (0, plan.tiles);
    });
    final r = await downloadOfflineArea(
      plan,
      ref.read(mapConfigProvider).primary,
      nowUtc: clock.nowUtc,
      cancel: cancel,
      onProgress: (d, t) {
        if (mounted) setState(() => _progress = (d, t));
      },
    );
    if (!mounted) return;
    setState(() => _running = null);
    ref.invalidate(mapTileCacheBytesProvider);
    switch (r) {
      case OfflineDownloadResult.done:
        showAppSnack(context, l.offlineMapDone);
      case OfflineDownloadResult.cancelled:
        showAppSnack(context, l.offlineMapCancelled, icon: Icons.info_outline_rounded);
      case OfflineDownloadResult.failed:
        showAppSnack(context, l.offlineMapFailed, icon: Icons.error_outline_rounded);
    }
  }

  @override
  void dispose() {
    _running?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final cfg = ref.watch(mapConfigProvider);
    final used = ref.watch(mapTileCacheBytesProvider).value ?? 0;
    final pins = [
      for (final c in ref.watch(branchCustomersProvider).value ?? const <Customer>[])
        if (c.hasPin) LatLng(c.row.lat!, c.row.lng!),
    ];
    final plan = planOfflineArea(pins, cfg);
    final running = _running != null;
    final progress = _progress;

    return Scaffold(
      appBar: AppBar(title: Text(l.offlineMapTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          Text(l.offlineMapHint, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: Space.s16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Space.s16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Icon(Icons.sd_storage_rounded, color: cs.primary),
                  const SizedBox(width: Space.s12),
                  Expanded(child: Text(l.offlineMapUsed(f.num(megabytes(used))), key: const Key('offline-map-used'), style: t.titleMedium)),
                ]),
                const SizedBox(height: Space.s4),
                Text(l.offlineMapCap(f.num(mapTileCacheMaxBytes ~/ (1024 * 1024))), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: Space.s12),
                OutlinedButton.icon(
                  key: const Key('offline-map-clear'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(Sizes.minTarget)),
                  onPressed: running ? null : _clear,
                  icon: const Icon(Icons.delete_sweep_rounded),
                  label: Text(l.offlineMapClear),
                ),
                const SizedBox(height: Space.s4),
                Text(l.offlineMapClearHint, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
              ]),
            ),
          ),
          const SizedBox(height: Space.s16),
          // "Download my area" exists only where the map config allows saving areas (never public OSM tiles).
          if (!cfg.offlineAllowed)
            InfoBanner(key: const Key('offline-map-not-allowed'), icon: Icons.info_outline_rounded, tone: BannerTone.info, text: l.offlineMapNotAllowed)
          else
            Card(
              key: const Key('offline-map-download-card'),
              child: Padding(
                padding: const EdgeInsets.all(Space.s16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(l.offlineMapDownload, style: t.titleMedium),
                  const SizedBox(height: Space.s4),
                  Text(l.offlineMapDownloadHint, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(height: Space.s12),
                  Text(
                    switch (plan.refusal) {
                      OfflineRefusal.noPins => l.offlineMapNoPins,
                      OfflineRefusal.tooBig => l.offlineMapTooBig(f.num(plan.areaKm2.round()), f.num(plan.maxAreaKm2)),
                      OfflineRefusal.tooMany => l.offlineMapTooMany,
                      OfflineRefusal.notAllowed => l.offlineMapNotAllowed,
                      null => l.offlineMapEstimate(f.count(plan.tiles), f.num(megabytes(plan.estimatedBytes)), f.num(plan.areaKm2.round())),
                    },
                    key: const Key('offline-map-estimate'),
                    style: t.bodyMedium,
                  ),
                  if (running && progress != null) ...[
                    const SizedBox(height: Space.s12),
                    LinearProgressIndicator(value: progress.$2 == 0 ? null : progress.$1 / progress.$2),
                    const SizedBox(height: Space.s4),
                    Semantics(liveRegion: true, child: Text(l.offlineMapProgress(f.count(progress.$1), f.count(progress.$2)), style: t.bodySmall)),
                  ],
                  const SizedBox(height: Space.s12),
                  if (running)
                    OutlinedButton.icon(
                      key: const Key('offline-map-cancel'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(Sizes.minTarget)),
                      onPressed: () => _running?.cancel(),
                      icon: const Icon(Icons.close_rounded),
                      label: Text(l.actionCancel),
                    )
                  else
                    FilledButton.icon(
                      key: const Key('offline-map-download'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(Sizes.minTarget)),
                      onPressed: plan.ok ? () => unawaited(_download(plan)) : null,
                      icon: const Icon(Icons.download_rounded),
                      label: Text(l.offlineMapDownload),
                    ),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
