import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/settings/ui_prefs.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../data/customer_repository.dart';

/// The always-visible lines under an invoice title (FR-M-103): invoice date and expiry, then for an open
/// installment invoice the remaining count with the next installment, and the missed lines in the overdue
/// colour. The missed text is the only overdue text here, so an amount is never shown twice.
///
/// [today] is the Dhaka business date (`Clock.businessDate()`).
class InvoiceSummary extends ConsumerWidget {
  const InvoiceSummary({super.key, required this.plan, required this.today});
  final PlanWithSchedule plan;
  final String today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final p = plan;
    final key = p.plan.erpPlanId;
    final invoiceDate = p.invoiceDate;
    final open = !p.closedInErp && p.dues.remainingCount > 0;
    final g = open ? p.glance(today) : null;
    final installment = !p.credit && !p.cash;
    final remaining = open && installment ? l.planRemainingInstallments(f.num(p.dues.remainingCount)) : null;
    final next = g?.next;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          [
            ?(invoiceDate == null ? null : l.planInvoiceDate(f.date(invoiceDate, withYear: true))),
            // A cash sale has no due date (contract 1.44.0).
            if (!p.cash) p.credit ? l.planPayBy(f.date(p.plan.finalDueDate, withYear: true)) : l.planExpiry(f.date(p.plan.finalDueDate, withYear: true)),
            if (p.plan.writtenOffPoisha > 0) l.planWrittenOff(f.money(p.plan.writtenOffPoisha)),
          ].join(' · '),
          key: Key('plan-dates-$key'),
          style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
        ),
        if (remaining != null || (installment && next != null)) ...[
          const SizedBox(height: Space.s4),
          Text(
            [?remaining, if (installment && next != null) l.planNextInstallment(f.date(next.dueDate, withYear: true), f.money(next.leftPoisha))].join(' · '),
            key: Key('plan-next-$key'),
            style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
          ),
        ],
        if (g != null && g.missedCount > 0) ...[
          const SizedBox(height: Space.s4),
          Text(
            l.planMissed(f.num(g.missedCount), f.money(g.missedPoisha)),
            key: Key('plan-missed-$key'),
            style: t.bodySmall!.copyWith(color: context.statusColors.of(AppStatus.overdue).fg, fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }
}
