import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/status_badge.dart';
import '../../../l10n/app_localizations.dart';
import 'hr_data.dart';
import 'hr_domain.dart';

/// Shared pieces of the ERP HR screens (FR-M-092): what the office's answer is worth (ERP or the app's own
/// figures, how old it is), the words for each refusal, and the Me entry.

/// The words for one refusal. `featureOff` is never shown as an error on a screen the user opened from Me —
/// the Me card hides itself once the server has said it (see [hrShownProvider]).
String hrErrorText(AppLocalizations l, HrError e) => switch (e) {
      HrError.offline => l.hrOffline,
      HrError.featureOff => l.hrFeatureOff,
      HrError.notLinked => l.hrNotLinked,
      HrError.erpUnavailable => l.hrErpDown,
      HrError.failed => l.errorGeneric,
    };

IconData hrErrorIcon(HrError e) => switch (e) {
      HrError.offline => Icons.wifi_off_rounded,
      HrError.featureOff => Icons.lock_outline_rounded,
      HrError.notLinked => Icons.link_off_rounded,
      HrError.erpUnavailable => Icons.cloud_off_rounded,
      HrError.failed => Icons.error_outline_rounded,
    };

/// A month's answer that could not be shown at all: why, and a way to try again.
class HrEmpty extends StatelessWidget {
  const HrEmpty({super.key, required this.error, required this.onRetry});
  final HrError error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyState(
      icon: hrErrorIcon(error),
      title: hrErrorText(l, error),
      body: error == HrError.notLinked ? l.hrNotLinkedBody : '',
      action: error == HrError.featureOff || error == HrError.notLinked
          ? null
          : OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: Text(l.actionRetry)),
    );
  }
}

/// Where the figures on screen come from: the ERP as the office counts it, or the app's own count while the
/// link is off or the ERP is quiet; plus how old the answer is (contract §3.9t wording).
class HrSourceLine extends ConsumerWidget {
  const HrSourceLine({
    super.key,
    required this.source,
    this.reason,
    this.erpFetchedAt,
    this.stale = false,
    this.savedAt,
    this.offline = false,
  });

  final HrSource source;
  final HrLocalReason? reason;
  final DateTime? erpFetchedAt;
  final bool stale;

  /// When this phone stored the answer (shown when it is not fresh).
  final DateTime? savedAt;

  /// The last fetch did not get through.
  final bool offline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final erp = source == HrSource.erp;
    final lines = [
      erp ? l.hrSourceErp : l.hrSourceLocal,
      if (!erp && reason != null) _reasonText(l, reason!),
      if (stale && erpFetchedAt != null) l.hrStale(f.dateTime(erpFetchedAt!)),
      if (offline && savedAt != null) l.hrSavedAt(f.dateTime(savedAt!)),
    ];
    return Semantics(
      label: lines.join('. '),
      child: ExcludeSemantics(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(erp ? Icons.verified_outlined : Icons.smartphone_rounded, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: Space.s4),
          Expanded(child: Text(lines.join(' · '), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant))),
        ]),
      ),
    );
  }

  static String _reasonText(AppLocalizations l, HrLocalReason r) => switch (r) {
        HrLocalReason.hrSyncOff => l.hrReasonSyncOff,
        HrLocalReason.notLinked => l.hrReasonNotLinked,
        HrLocalReason.erpHrOff => l.hrReasonErpHrOff,
        HrLocalReason.erpUnavailable => l.hrReasonErpDown,
        HrLocalReason.unknown => l.hrReasonUnknown,
      };
}

/// "বেতন চূড়ান্ত": the ERP payroll month is finalized, so nothing in it changes any more.
class HrLockedChip extends StatelessWidget {
  const HrLockedChip({super.key});
  @override
  Widget build(BuildContext context) =>
      StatusPill(icon: Icons.lock_rounded, label: AppLocalizations.of(context).hrLocked, status: AppStatus.pending);
}

/// The month arrows of every HR screen (never past this month).
class HrMonthSwitcher extends ConsumerWidget {
  const HrMonthSwitcher({super.key, required this.month, required this.onChange});
  final String month;
  final void Function(String month) onChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final current = ref.watch(clockProvider).businessDate().substring(0, 7);
    return Row(children: [
      IconButton(
        key: const Key('hr-month-prev'),
        tooltip: l.monthPrev,
        onPressed: () => onChange(shiftHrMonth(month, -1)),
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      Expanded(child: Text(f.month(month), style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center)),
      IconButton(
        key: const Key('hr-month-next'),
        tooltip: l.monthNext,
        onPressed: month.compareTo(current) >= 0 ? null : () => onChange(shiftHrMonth(month, 1)),
        icon: const Icon(Icons.chevron_right_rounded),
      ),
    ]);
  }
}

/// `2026-11` shifted by [delta] months.
String shiftHrMonth(String ym, int delta) {
  final p = ym.split('-').map(int.parse).toList();
  final total = p[0] * 12 + (p[1] - 1) + delta;
  return '${total ~/ 12}-${(total % 12 + 1).toString().padLeft(2, '0')}';
}

/// The office's rules in the user's own words (the owner's list), shown on the attendance and salary screens so
/// a deduction is never a surprise. Built from what the ERP sent where it sent it ([offDayDutyRate]).
class HrRulesCard extends ConsumerWidget {
  const HrRulesCard({super.key, this.offDayDutyPayPoisha});

  /// The off-day duty pay of this month as the ERP counted it; without it the owner's ৩০০ টাকা is shown.
  final int? offDayDutyPayPoisha;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final rules = [
      l.hrRulePerDay,
      l.hrRuleAbsent,
      l.hrRuleBigLate,
      l.hrRuleSmallLate,
      offDayDutyPayPoisha != null && offDayDutyPayPoisha! > 0 ? l.hrRuleOffDayDutyPaid(f.money(offDayDutyPayPoisha!)) : l.hrRuleOffDayDuty,
      l.hrRuleOvertime,
    ];
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.gavel_rounded, size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: Space.s8),
          Text(l.hrRulesTitle, style: t.titleSmall),
        ]),
        const SizedBox(height: Space.s8),
        for (final r in rules)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s4),
            child: Text('• $r', style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          ),
      ]),
    );
  }
}

/// One figure with its label, used across the HR cards.
class HrKV extends StatelessWidget {
  const HrKV({super.key, required this.label, required this.value, this.color, this.strong = false});
  final String label;
  final String value;
  final Color? color;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.s4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(label, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant))),
        const SizedBox(width: Space.s8),
        Text(
          value,
          style: (strong ? t.titleMedium! : t.bodyLarge!).copyWith(color: color, fontWeight: strong ? FontWeight.w700 : null),
          textAlign: TextAlign.end,
        ),
      ]),
    );
  }
}

/// The five ERP HR screens as one Me entry (FR-M-092). Hidden once the server has said the feature is off.
class HrMeEntry extends ConsumerWidget {
  const HrMeEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final rows = <(String, IconData, String)>[
      (l.hrAttendanceTitle, Icons.event_available_rounded, '/hr/attendance'),
      (l.hrOffDayTitle, Icons.beach_access_rounded, '/hr/off-days'),
      (l.hrPayslipTitle, Icons.payments_rounded, '/hr/payslip'),
      (l.hrAdvanceTitle, Icons.savings_rounded, '/hr/advances'),
      (l.hrTargetTitle, Icons.track_changes_rounded, '/hr/target'),
    ];
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
          ListTile(
            key: Key('hr-me-${rows[i].$3}'),
            minTileHeight: i == 0 ? 64 : 56,
            leading: Icon(rows[i].$2),
            title: Text(rows[i].$1),
            subtitle: i == 0 ? Text(l.hrMeSubtitle) : null,
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(rows[i].$3),
          ),
        ],
      ]),
    );
  }
}
