import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/settings/ui_prefs.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../customer_providers.dart';
import '../domain/customer.dart';
import '../domain/promise_cycle.dart';

/// The words of a customer's promise marker (FR-M-086, contract 1.54.0 §3.9p), or null when the row shows none.
/// One place for the row chip, the Promise screen and TalkBack, so they always say the same.
String? promiseMarkerText(AppLocalizations l, Fmt f, Customer c, PromiseMarker m, String today) {
  final cy = c.promiseCycle;
  final days = f.daySpan(cy.daysSinceBrokenOn(today) ?? 0);
  final date = cy.latest?.promisedDate ?? c.row.openPromiseDate;
  return switch (m) {
    PromiseMarker.none => null,
    PromiseMarker.broken => cy.breakCount > 1 ? l.promiseMarkBrokenTimes(f.num(cy.breakCount), days) : l.promiseMarkBroken(days),
    PromiseMarker.partial => l.promiseMarkPartial(
        f.money(cy.latest?.paidTowardsPoisha ?? 0),
        f.money(cy.latest?.promisedAmountPoisha ?? 0),
        days,
      ),
    PromiseMarker.paidPromiseOpen => date == null ? l.promiseMarkPaidOpenNoDate : l.promiseMarkPaidOpen(f.date(date)),
    PromiseMarker.paidEarlierPromiseOpen => date == null ? l.promiseMarkAgainNoDate : l.promiseMarkAgain(f.date(date)),
    PromiseMarker.open => date == null ? l.promiseMarkOpenNoDate : l.promiseMarkOpen(f.date(date)),
  };
}

/// The tone of a marker: red broken, amber partial, green only when money came after the open promise, the
/// promised tone for an open promise. Never green for money that was not for the current promise.
StatusStyle promiseMarkerStyle(BuildContext context, PromiseMarker m) => switch (m) {
      PromiseMarker.broken => context.semanticColors.danger,
      PromiseMarker.partial => context.semanticColors.warning,
      PromiseMarker.paidPromiseOpen => context.semanticColors.success,
      _ => context.statusColors.of(AppStatus.promised),
    };

IconData promiseMarkerIcon(PromiseMarker m) => switch (m) {
      PromiseMarker.broken => Icons.heart_broken_rounded,
      PromiseMarker.partial => Icons.incomplete_circle_rounded,
      PromiseMarker.paidPromiseOpen => Icons.check_circle_rounded,
      PromiseMarker.paidEarlierPromiseOpen => Icons.replay_rounded,
      _ => Icons.schedule_rounded,
    };

/// The promise chip of a customer row (FR-M-086): red "ভেঙেছে ×N · N দিন", amber "আংশিক ৳…/৳… · N দিন", "আবার
/// promise {date}" when the customer paid earlier this month and promised again (the paid mark is muted then),
/// "পরিশোধ · promise খোলা" (tick and clock) when money came after the open promise, "promise {date}" for an
/// open promise. Nothing for none or resolved.
class PromiseCycleMark extends ConsumerWidget {
  const PromiseCycleMark({super.key, required this.customer});
  final Customer customer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = workMarksFor(ref, customer).marker;
    final text = promiseMarkerText(AppLocalizations.of(context), ref.watch(fmtProvider), customer, m, ref.watch(todayProvider));
    if (text == null) return const SizedBox.shrink();
    return PromiseMarkerChip(key: ValueKey('promise-mark-${m.name}'), marker: m, text: text);
  }
}

/// A marker as a small chip: icon and words in the marker's tone (both, never colour alone). For a paid-and-open
/// marker a second icon (clock) follows the tick.
class PromiseMarkerChip extends StatelessWidget {
  const PromiseMarkerChip({super.key, required this.marker, required this.text});
  final PromiseMarker marker;
  final String text;

  @override
  Widget build(BuildContext context) {
    final st = promiseMarkerStyle(context, marker);
    final t = Theme.of(context).textTheme;
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(color: st.bg, borderRadius: Radii.brSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(promiseMarkerIcon(marker), size: 18, color: st.fg),
            if (marker == PromiseMarker.paidPromiseOpen) Icon(Icons.schedule_rounded, size: 18, color: st.fg),
            const SizedBox(width: Space.s4),
            Flexible(
              child: Text(text, style: t.labelLarge!.copyWith(color: st.fg, fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          ]),
        ),
      ),
    );
  }
}
