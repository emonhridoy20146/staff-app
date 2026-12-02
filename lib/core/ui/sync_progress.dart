import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../settings/ui_prefs.dart';
import '../sync/sync_engine.dart';
import '../theme/status_colors.dart';
import '../theme/tokens.dart';

/// A snapshot entity in words ("গ্রাহক", "হাজিরা", …); anything else is "অন্যান্য".
String bootstrapEntityLabel(AppLocalizations l, String entity) => switch (entity) {
      'attendance_day' => l.syncEntityAttendance,
      'cowork_session' => l.syncEntityCowork,
      'customer' => l.syncEntityCustomers,
      'location_proposal' => l.syncEntityPins,
      'promise' => l.syncEntityPromises,
      'visit' => l.syncEntityVisits,
      'task' => l.syncEntityTasks,
      _ => l.syncEntityOther,
    };

/// The first download and a full resync (FR-M-094): the percentage, what is loading now with how many records are
/// stored, the records of every entity so far, then "সম্পন্ন". Only real numbers: see [BootstrapProgress].
/// [compact] (the customer list while a resync runs): the bar and the current line only.
class SyncProgressView extends ConsumerWidget {
  const SyncProgressView({super.key, required this.progress, this.compact = false});
  final BootstrapProgress progress;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final p = progress;
    final pct = f.pct(p.fraction);
    final cur = p.current;
    final now = p.done
        ? l.syncProgressDone
        : (cur == null ? l.syncProgressStarting : l.syncProgressLoading(bootstrapEntityLabel(l, cur), f.count(p.counts[cur] ?? 0)));
    return Semantics(
      key: const Key('sync-progress'),
      liveRegion: true,
      container: true,
      label: '$pct. $now',
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Text(now, key: const Key('sync-progress-now'), style: t.bodyLarge)),
          const SizedBox(width: Space.s8),
          Text(pct, key: const Key('sync-progress-pct'), style: t.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: Space.s8),
        ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(Radii.full)),
          child: LinearProgressIndicator(value: p.fraction, minHeight: 8),
        ),
        if (!compact && p.counts.isNotEmpty) ...[
          const SizedBox(height: Space.s16),
          for (final e in p.counts.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.s2),
              child: Row(children: [
                Icon(
                  p.done || e.key != cur ? Icons.check_circle_rounded : Icons.downloading_rounded,
                  size: 20,
                  color: p.done || e.key != cur ? context.semanticColors.success.fg : cs.primary,
                ),
                const SizedBox(width: Space.s8),
                Expanded(child: Text(bootstrapEntityLabel(l, e.key), style: t.bodyMedium)),
                Text(f.count(e.value), style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
              ]),
            ),
        ],
      ]),
    );
  }
}
