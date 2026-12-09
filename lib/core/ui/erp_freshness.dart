import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../providers.dart';
import '../settings/ui_prefs.dart';
import '../sync/fresh_pull.dart';
import '../theme/tokens.dart';
import 'common.dart';

/// "এইমাত্র" / "১০ মিনিট আগে" for an ERP time (FR-M-088).
String erpAgeText(AppLocalizations l, Fmt f, DateTime at, DateTime now) => switch (ErpAge.between(at, now)) {
      ErpAgeJustNow() => l.erpAgeJustNow,
      ErpAgeMinutes(:final n) => l.erpAgeMinutes(f.num(n)),
      ErpAgeHours(:final n) => l.erpAgeHours(f.num(n)),
      ErpAgeDays(:final n) => l.erpAgeDays(f.num(n)),
    };

/// The short line a pull-to-refresh ends with (FR-M-088), and its icon.
(String, IconData) freshPullMessage(AppLocalizations l, Fmt f, FreshPullResult r, DateTime now) {
  String age() => erpAgeText(l, f, r.lastSyncAt!, now);
  final known = r.lastSyncAt != null;
  return switch (r.kind) {
    FreshPullKind.updated => (l.freshPullUpdated(known ? age() : l.erpAgeJustNow), Icons.check_circle_rounded),
    FreshPullKind.partial => (l.freshPullPartial, Icons.hourglass_bottom_rounded),
    FreshPullKind.recent => (known ? l.freshPullRecent(age()) : l.freshPullSynced, Icons.check_circle_rounded),
    FreshPullKind.busy => (known ? l.freshPullBusy(age()) : l.freshPullSynced, Icons.hourglass_top_rounded),
    FreshPullKind.erpUnavailable => (known ? l.freshPullErpDown(age()) : l.freshPullErpDownNoTime, Icons.cloud_off_rounded),
    FreshPullKind.synced => (l.freshPullSynced, Icons.cloud_done_rounded),
    FreshPullKind.offline => (l.freshPullOffline, Icons.cloud_off_rounded),
    FreshPullKind.failed => (l.freshPullFailed(r.code ?? '—'), Icons.error_outline_rounded),
  };
}

/// The pull gesture of Home and the customer list (FR-M-088): a sync whose pull asks the server to read the ERP
/// first, then a short result line. The phone's data stays on screen and usable the whole time.
Future<void> freshPullFromGesture(BuildContext context, WidgetRef ref) async {
  final r = await ref.read(syncEngineProvider).freshSync();
  if (!context.mounted) return;
  final (text, icon) = freshPullMessage(AppLocalizations.of(context), ref.read(fmtProvider), r, ref.read(clockProvider).nowUtc());
  showAppSnack(context, text, icon: icon);
}

/// When the server last finished an ERP sync, as the last pull-to-refresh said (FR-M-088).
final erpLastSyncAtProvider = StreamProvider<DateTime?>((ref) => ref.watch(syncEngineProvider).watchErpLastSyncAt());

/// A quiet "ERP আপডেট ১০ মিনিট আগে" line (Home header, on the date line since 2026-12-09); only as wide as it needs. Nothing until a pull-to-refresh has told the time.
class ErpUpdatedLine extends ConsumerWidget {
  const ErpUpdatedLine({super.key, required this.now});

  /// The screen's current time (it already ticks every minute).
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final at = ref.watch(erpLastSyncAtProvider).value;
    if (at == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final age = erpAgeText(l, ref.watch(fmtProvider), at, now);
    return Semantics(
      label: l.homeErpUpdatedLabel(age),
      excludeSemantics: true,
      child: Row(key: const Key('home-erp-updated'), mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.history_rounded, size: 16, color: cs.onSurfaceVariant),
        const SizedBox(width: Space.s4),
        Flexible(
          child: Text(l.homeErpUpdated(age), style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ]),
    );
  }
}
