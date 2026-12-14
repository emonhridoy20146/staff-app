import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../attendance/attendance.dart';
import '../customer_providers.dart';

/// FR-M-143 (ADR-M66): off duty the phone reads no location (CLAUDE.md §2.6), so the lists show no distance; this
/// one line says why and when they come back. Nothing while distances can be shown, nor for a user who gives no
/// attendance (they cannot start duty; their lists simply have no distances).
class DistanceOffDutyHint extends ConsumerWidget {
  const DistanceOffDutyHint({super.key, this.padding = EdgeInsets.zero});
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(distancesAllowedProvider) || !ref.watch(attendanceShownProvider)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: padding,
      child: Row(key: const Key('distance-off-duty-hint'), children: [
        Icon(Icons.location_off_outlined, size: 18, color: cs.onSurfaceVariant),
        const SizedBox(width: Space.s8),
        Expanded(child: Text(l.distanceOffDutyHint, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant))),
      ]),
    );
  }
}
