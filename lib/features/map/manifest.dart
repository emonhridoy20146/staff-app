import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../core/feature/feature_manifest.dart';
import '../../core/theme/tag_colors.dart' show ActionTone;
import 'src/offline_map_screen.dart';

/// Customer map (FR-M-006). The tab itself is wired by the app shell.
/// FR-M-142: Settings → "Offline map" (tile cache size, clear, and "Download my area" where the map config allows).
final mapManifest = FeatureManifest(
  name: 'map',
  flag: 'module.customers',
  routes: [GoRoute(path: '/offline-map', builder: (_, _) => const OfflineMapScreen())],
  settingsRows: [
    SettingsRowDef(
      id: 'offline-map',
      section: SettingsSection.display,
      order: 50,
      icon: Icons.map_rounded,
      tone: ActionTone.teal,
      title: (l) => l.offlineMapTitle,
      hint: (l) => l.offlineMapHint,
      value: (ref, l, f) => l.offlineMapUsed(f.num(megabytes(ref.watch(mapTileCacheBytesProvider).value ?? 0))),
      route: '/offline-map',
    ),
  ],
);
