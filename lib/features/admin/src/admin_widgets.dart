import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderBase;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tag_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_data.dart';
import 'admin_domain.dart';

/// Shared pieces of the admin screens (FR-M-098): the online-only state line, the error views, tiles and KPI cells.

String adminErrorText(AppLocalizations l, AdminFailure f) => switch (f.error) {
      AdminError.offline => l.adminOfflineNoData,
      AdminError.server => l.adminServerProblem,
      AdminError.forbidden => l.adminForbidden,
      AdminError.notFound => l.adminNotFound,
      AdminError.refused => l.adminFailed,
      AdminError.failed => l.adminFailed,
    };

IconData adminErrorIcon(AdminError e) => switch (e) {
      AdminError.offline => Icons.cloud_off_rounded,
      AdminError.server => Icons.dns_rounded,
      AdminError.forbidden => Icons.lock_rounded,
      AdminError.notFound => Icons.search_off_rounded,
      _ => Icons.error_outline_rounded,
    };

/// The line on top of every admin screen: "as of <time>", or why the shown answer is old.
class AdminStateLine extends ConsumerWidget {
  const AdminStateLine({super.key, required this.result});
  final AdminResult<Object> result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final at = result.at;
    final failure = result.failure;
    if (failure != null && at != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: Space.cardGap),
        child: InfoBanner(
          key: const Key('admin-stale'),
          icon: adminErrorIcon(failure.error),
          tone: BannerTone.warning,
          text: switch (failure.error) {
            AdminError.offline => l.adminOfflineShowingLast(f.time(at)),
            AdminError.server => l.adminServerShowingLast(f.time(at)),
            _ => '${adminErrorText(l, failure)} ${l.adminAsOf(f.time(at))}',
          },
        ),
      );
    }
    if (at == null) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final p = result.progress;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s8),
      child: Row(children: [
        Icon(result.refreshing ? Icons.sync_rounded : Icons.schedule_rounded, size: 16, color: cs.onSurfaceVariant),
        const SizedBox(width: Space.s4),
        Expanded(
          child: Text(
            result.refreshing
                ? (p == null ? l.adminAsOfUpdating(f.time(at)) : l.adminAsOfUpdatingProgress(f.time(at), f.num(p.done), f.num(p.total), f.pct(p.ratio)))
                : l.adminAsOf(f.time(at)),
            key: Key(result.refreshing ? 'admin-updating' : 'admin-as-of'),
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      ]),
    );
  }
}

/// No answer at all: offline, no permission, or an error, with a retry where it can help.
class AdminErrorView extends StatelessWidget {
  const AdminErrorView({super.key, required this.failure, required this.onRetry});
  final AdminFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyState(
      key: Key('admin-error-${failure.error.name}'),
      icon: adminErrorIcon(failure.error),
      title: switch (failure.error) {
        AdminError.offline => l.adminNoInternet,
        AdminError.server => l.adminServerTitle,
        _ => l.adminTitle,
      },
      body: adminErrorText(l, failure),
      action: failure.error == AdminError.forbidden ? null : OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: Text(l.actionRetry)),
    );
  }
}

/// Loading, error or content of an [AdminResult] screen body.
class AdminBody<T extends Object> extends StatelessWidget {
  const AdminBody({super.key, required this.value, required this.onRetry, required this.builder});
  final AsyncValue<AdminResult<T>> value;
  final VoidCallback onRetry;
  final List<Widget> Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    final r = value.value;
    final children = <Widget>[
      if (r == null || (r.data == null && r.failure == null))
        AdminLoading(progress: r?.progress)
      else if (r.data == null)
        AdminErrorView(failure: r.failure ?? const AdminFailure(AdminError.failed), onRetry: onRetry)
      else ...[
        if (r.refreshing) Padding(padding: const EdgeInsets.only(bottom: Space.s8), child: LinearProgressIndicator(key: const Key('admin-refreshing'), value: r.progress?.ratio)),
        AdminStateLine(result: r),
        ...builder(r.data as T),
      ],
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s32),
      children: children,
    );
  }
}

/// First load with nothing cached: a spinner, and "লোড হচ্ছে 3/7 · 42 %" when the fetch has several parts.
class AdminLoading extends ConsumerWidget {
  const AdminLoading({super.key, this.progress});
  final AdminProgress? progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final p = progress;
    return Padding(
      key: const Key('admin-loading'),
      padding: const EdgeInsets.all(Space.s48),
      child: Column(children: [
        CircularProgressIndicator(value: p == null || p.total == 0 ? null : p.ratio),
        if (p != null && p.total > 0) ...[
          const SizedBox(height: Space.s12),
          Text(l.adminLoadingProgress(f.num(p.done), f.num(p.total), f.pct(p.ratio)), key: const Key('admin-progress'), textAlign: TextAlign.center),
        ],
      ]),
    );
  }
}

/// Pull to refresh on an admin screen: asks the server again and waits for its answer (the cached one the screen
/// shows meanwhile does not end the gesture). Gives up waiting after [timeout].
Future<void> adminRefresh(WidgetRef ref, ProviderBase<AsyncValue<AdminResult<Object?>>> provider, {Duration timeout = const Duration(seconds: 45)}) async {
  final done = Completer<void>();
  ref.invalidate(provider);
  final sub = ref.listenManual<AsyncValue<AdminResult<Object?>>>(provider, (_, next) {
    final r = next.value;
    if (r != null && !r.refreshing && !done.isCompleted) done.complete();
  });
  try {
    await done.future.timeout(timeout, onTimeout: () {});
  } finally {
    sub.close();
  }
}

/// A row of the admin hub: icon in its tonal square, title, one line, and where a tap goes. [grouped] rows sit
/// inside an [AdminTileGroup] card (no card of their own); otherwise the row is its own card.
class AdminTile extends StatelessWidget {
  const AdminTile({super.key, required this.icon, required this.tone, required this.title, required this.hint, required this.route, this.grouped = false, this.count, this.countTone});
  final IconData icon;

  /// What waits there (from `GET /admin/summary`); nothing shown when null or 0.
  final int? count;
  final StatusStyle? countTone;
  final ActionTone tone;
  final String title;
  final String hint;
  final String route;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final c = context.actionColors.of(tone);
    final row = InkWell(
      onTap: () => context.push(route),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: c.bg, borderRadius: Radii.brMd),
              child: Icon(icon, color: c.fg, size: 22),
            ),
            const SizedBox(width: Space.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t.titleSmall),
                const SizedBox(height: 2),
                Text(hint, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
              ]),
            ),
            if (count != null && count! > 0) ...[
              const SizedBox(width: Space.s8),
              _CountPill(count: count!, tone: countTone ?? context.semanticColors.danger),
            ],
            const SizedBox(width: Space.s8),
            Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
          ]),
        ),
      ),
    );
    if (grouped) return Semantics(button: true, value: count != null && count! > 0 ? '$count' : null, child: row);
    return Card(margin: const EdgeInsets.only(bottom: Space.s8), clipBehavior: Clip.antiAlias, child: row);
  }
}

/// One section of the hub: its rows in a single card, divided after the icon column (settings-list style).
class AdminTileGroup extends StatelessWidget {
  const AdminTileGroup({super.key, required this.tiles});
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: Space.s16 + 40 + Space.s12),
            tiles[i],
          ],
        ]),
      );
}

/// One figure: label, value, an optional second line, and a tone for figures that need attention.
class KpiCell extends StatelessWidget {
  const KpiCell({super.key, required this.label, required this.value, this.sub, this.color, this.icon, this.route});

  /// FR-M-158 (UX audit item 17): the list behind the figure; a tap opens it (the screen checks its own permission).
  final String? route;
  final String label;
  final String value;
  final String? sub;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final to = route;
    final body = Container(
        constraints: const BoxConstraints(minHeight: Sizes.minTarget),
        padding: const EdgeInsets.all(Space.s12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            if (icon != null) ...[Icon(icon, size: 16, color: color ?? cs.onSurfaceVariant), const SizedBox(width: Space.s4)],
            Expanded(child: Text(label, style: t.labelMedium!.copyWith(color: cs.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis)),
            if (to != null) Icon(Icons.chevron_right_rounded, size: 18, color: cs.onSurfaceVariant),
          ]),
          const SizedBox(height: Space.s4),
          Text(value, style: t.titleMedium!.copyWith(color: color, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
          if (sub != null) Text(sub!, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      );
    return Semantics(
      container: true,
      button: to != null,
      label: [label, value, ?sub].join(', '),
      excludeSemantics: true,
      child: Material(
        color: cs.surfaceContainer,
        borderRadius: Radii.brMd,
        child: to == null ? body : InkWell(borderRadius: Radii.brMd, onTap: () => context.push(to), child: body),
      ),
    );
  }
}

/// Cells two per row (one per row when the text is large), so 320 dp and font scale 1.3 still fit.
class KpiGrid extends StatelessWidget {
  const KpiGrid({super.key, required this.cells});
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final perRow = c.maxWidth < 300 * scale ? 1 : 2;
      final w = (c.maxWidth - Space.s8 * (perRow - 1)) / perRow;
      return Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [for (final cell in cells) SizedBox(width: w, child: cell)]);
    });
  }
}

/// "Pending in ERP" chip: field money that is not official until the ERP posts it (CLAUDE.md §2.4).
class PendingInErpChip extends StatelessWidget {
  const PendingInErpChip({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.statusColors.of(AppStatus.pending);
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
      decoration: BoxDecoration(color: st.bg, borderRadius: const BorderRadius.all(Radius.circular(Radii.full))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.cloud_upload_rounded, size: 16, color: st.fg),
        const SizedBox(width: Space.s4),
        Text(l.adminPendingInErp, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: st.fg)),
      ]),
    );
  }
}

/// "08:10" in Dhaka time, or a dash.
String timeOrDash(Fmt f, DateTime? t) => t == null ? '—' : f.time(t);

/// The online state the admin screens care about (the sync engine's last answer).
final adminOnlineProvider = Provider<bool>((ref) => ref.watch(adminReachabilityProvider));

/// "ERP: Rahim" — a day (or a change) made by an ERP user in the ERP, not by an admin in FOS (contract 1.63.0
/// `source: erp`). Icon and words in the info tone.
class ErpSourceBadge extends StatelessWidget {
  const ErpSourceBadge({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tone = context.semanticColors.info;
    return Container(
      key: const Key('admin-erp-source'),
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
      decoration: BoxDecoration(color: tone.bg, borderRadius: Radii.brXs, border: Border.all(color: tone.fg)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.cloud_sync_rounded, size: 14, color: tone.fg),
        const SizedBox(width: Space.s4),
        Text(l.adminErpSource(name), style: Theme.of(context).textTheme.labelMedium!.copyWith(color: tone.fg, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _CountPill extends ConsumerWidget {
  const _CountPill({required this.count, required this.tone});
  final int count;
  final StatusStyle tone;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
        constraints: const BoxConstraints(minWidth: 28),
        padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
        decoration: BoxDecoration(color: tone.bg, borderRadius: Radii.brXl, border: Border.all(color: tone.fg)),
        child: Text(ref.watch(fmtProvider).num(count), textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelLarge!.copyWith(color: tone.fg, fontWeight: FontWeight.w700)),
      );
}
