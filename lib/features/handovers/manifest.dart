import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/feature/feature_manifest.dart';
import '../../core/permissions/permission_service.dart';
import '../../core/settings/ui_prefs.dart';
import '../../core/theme/tag_colors.dart' show ActionTone;
import '../../core/ui/common.dart';
import '../../l10n/app_localizations.dart';
import 'src/handovers.dart';

/// Customer handovers between staff (FR-HND-001…004). Accept / reject is
/// online-only; everything else is visible offline.
final handoversManifest = FeatureManifest(
  name: 'handovers',
  flag: 'module.handovers',
  permissions: const [Perm.handoverRequest],
  routes: [GoRoute(path: '/handovers', builder: (_, _) => const HandoversScreen())],
  pullHandlers: [HandoverPullHandler()],
  alertSources: [
    AlertSourceDef(
      id: 'handovers-pending',
      read: (ref) => [
        for (final h in ref.watch(pendingHandoversProvider))
          AppAlert(id: 'handover/${h.serverId}', kind: AlertKind.handover, icon: Icons.swap_horiz_rounded, title: (l, f) => l.handoverFrom(h.fromUserName), subtitle: (l, f) => l.alertHandoverWaiting, route: '/handovers'),
      ],
    ),
  ],
  todayCards: [TodayCardDef(id: 'handover-banner', order: 5, alert: true, builder: (_) => const _HandoverBanner())],
  meEntries: [MeEntryDef(id: 'handovers', section: MeSection.money, order: 30, builder: (_) => const _HandoverMeEntry())],
  quickActions: [
    QuickActionDef(id: 'handovers', order: 130, icon: Icons.swap_horiz_rounded, tone: ActionTone.brand, label: (l) => l.meHandovers, route: '/handovers', badge: (ref) => ref.watch(pendingHandoversProvider).length),
  ],
);

class _HandoverBanner extends ConsumerWidget {
  const _HandoverBanner();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingHandoversProvider);
    if (pending.isEmpty) return const SizedBox.shrink();
    return InfoBanner(
      icon: Icons.swap_horizontal_circle_rounded,
      tone: BannerTone.info,
      text: AppLocalizations.of(context).todayHandoverBanner(pending.first.fromUserName),
      onTap: () => context.push('/handovers'),
    );
  }
}

class _HandoverMeEntry extends ConsumerWidget {
  const _HandoverMeEntry();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final n = ref.watch(pendingHandoversProvider).length;
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push('/handovers'),
      child: ListTile(
        minTileHeight: 64,
        leading: const Icon(Icons.swap_horiz_rounded),
        title: Text(l.meHandovers),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (n > 0) Badge(label: Text(f.num(n))),
          const Icon(Icons.chevron_right_rounded),
        ]),
      ),
    );
  }
}
