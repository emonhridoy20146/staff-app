import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/status_badge.dart';
import '../../../core/ui/money_text.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'hr_data.dart';
import 'hr_domain.dart';
import 'hr_widgets.dart';

/// "আমার বেতন (payslip)" (FR-M-092 screen 3, contract 1.59.0 GET /me/payslips): one month's payroll line as the
/// ERP made it — the salary components (the mobile allowance among them), what attendance took off with the
/// days behind each amount ("৫০০ × ৩.৫ দিন"), what was added (off-day pay, bonuses), the advance taken off and
/// what is left of it, the net, what is paid and what is not, and whether the month is still a draft.
///
/// Every figure is the ERP's: the phone only shows and explains it (CLAUDE.md §2.4).
class HrPayslipScreen extends ConsumerStatefulWidget {
  const HrPayslipScreen({super.key, this.month});
  final String? month;

  @override
  ConsumerState<HrPayslipScreen> createState() => _HrPayslipScreenState();
}

class _HrPayslipScreenState extends ConsumerState<HrPayslipScreen> {
  /// Last month by default: this month's payroll is normally not made yet.
  late String _month = widget.month ?? shiftHrMonth(ref.read(clockProvider).businessDate().substring(0, 7), -1);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ask = (what: HrWhat.payslips, month: _month);
    final view = ref.watch(hrPayslipsViewProvider(_month));
    final data = view.data;
    final slip = data?.first;

    return Scaffold(
      appBar: AppBar(title: Text(l.hrPayslipTitle)),
      body: PullToRefresh(
        onRefresh: () => ref.refresh(hrRefreshProvider(ask).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s32),
          children: [
            HrMonthSwitcher(month: _month, onChange: (m) => setState(() => _month = m)),
            const SizedBox(height: Space.s8),
            if (view.loading)
              const Padding(padding: EdgeInsets.all(Space.s48), child: Center(child: CircularProgressIndicator()))
            else if (data == null)
              HrEmpty(error: view.error ?? HrError.failed, onRetry: () => ref.invalidate(hrRefreshProvider(ask)))
            else ...[
              if (view.error == HrError.offline)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.cardGap),
                  child: InfoBanner(icon: Icons.cloud_off_rounded, tone: BannerTone.warning, text: l.hrOfflineShowingSaved),
                ),
              if (!data.linked)
                InfoBanner(icon: Icons.link_off_rounded, tone: BannerTone.warning, text: l.hrNotLinked)
              else if (slip == null)
                EmptyState(key: const Key('hr-no-payslip'), icon: Icons.receipt_long_rounded, title: l.hrPayNone, body: l.hrPayNoneBody)
              else ...[
                _NetCard(slip: slip, savedAt: view.savedAt, stale: data.stale, erpFetchedAt: data.erpFetchedAt, offline: view.error != null),
                const SizedBox(height: Space.cardGap),
                _ComponentsCard(slip: slip),
                const SizedBox(height: Space.cardGap),
                _DeductionsCard(slip: slip),
                const SizedBox(height: Space.cardGap),
                _AdditionsCard(slip: slip),
                if (slip.advance.deductionPoisha > 0 || slip.advance.carriedForwardPoisha > 0) ...[
                  const SizedBox(height: Space.cardGap),
                  _AdvanceOnSlipCard(slip: slip),
                ],
                const SizedBox(height: Space.cardGap),
                HrRulesCard(offDayDutyPayPoisha: slip.additions.offDayPayPoisha),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// The net pay, whether it is paid, and whether the month is final.
class _NetCard extends ConsumerWidget {
  const _NetCard({required this.slip, this.savedAt, this.stale = false, this.erpFetchedAt, this.offline = false});
  final Payslip slip;
  final DateTime? savedAt;
  final bool stale;
  final DateTime? erpFetchedAt;
  final bool offline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      key: const Key('hr-payslip-net'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(l.hrPayNet, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant))),
          StatusPill(
            key: Key(slip.finalized ? 'hr-pay-final' : 'hr-pay-draft'),
            icon: slip.finalized ? Icons.verified_rounded : Icons.edit_note_rounded,
            label: slip.finalized ? l.hrPayFinalized : l.hrPayDraft,
            status: slip.finalized ? AppStatus.paid : AppStatus.pending,
          ),
        ]),
        const SizedBox(height: Space.s4),
        MoneyText(slip.netPoisha, style: t.headlineMedium!.copyWith(fontWeight: FontWeight.w700)),
        if (!slip.finalized) ...[
          const SizedBox(height: Space.s4),
          Text(l.hrPayDraftHint, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
        ],
        const Divider(height: Space.s24),
        HrKV(label: l.hrPayPaid, value: f.money(slip.paidPoisha), color: slip.paidPoisha > 0 ? context.semanticColors.success.fg : null),
        HrKV(
          label: l.hrPayUnpaid,
          value: f.money(slip.unpaidPoisha),
          color: slip.unpaidPoisha > 0 ? context.statusColors.of(AppStatus.dueToday).fg : null,
        ),
        const SizedBox(height: Space.s8),
        HrSourceLine(source: HrSource.erp, erpFetchedAt: erpFetchedAt, stale: stale, savedAt: savedAt, offline: offline),
      ]),
    );
  }
}

/// What the salary is made of, and the ERP's per-day rate (the owner's gross ÷ 30).
class _ComponentsCard extends ConsumerWidget {
  const _ComponentsCard({required this.slip});
  final Payslip slip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      key: const Key('hr-payslip-components'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.hrPayComponents, style: t.titleSmall),
        const SizedBox(height: Space.s4),
        for (final c in slip.components) HrKV(label: payComponentLabel(l, c.key), value: f.money(c.amountPoisha)),
        const Divider(height: Space.s24),
        HrKV(label: l.hrPayGross, value: f.money(slip.grossPoisha), strong: true),
        if (slip.perDayRatePoisha > 0) ...[
          const SizedBox(height: Space.s4),
          Text(l.hrPayPerDay(f.money(slip.perDayRatePoisha)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
        ],
      ]),
    );
  }
}

/// What attendance took off, each line with the days behind it.
class _DeductionsCard extends ConsumerWidget {
  const _DeductionsCard({required this.slip});
  final Payslip slip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final lines = deductionLines(slip);
    final danger = context.statusColors.of(AppStatus.overdue).fg;
    return AppCard(
      key: const Key('hr-payslip-deductions'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.hrPayDeductions, style: t.titleSmall),
        const SizedBox(height: Space.s4),
        if (lines.isEmpty)
          Text(l.hrPayNoDeductions, style: t.bodyMedium!.copyWith(color: context.semanticColors.success.fg))
        else
          for (final line in lines) ...[
            HrKV(label: deductionLabel(l, line.kind), value: f.money(line.amountPoisha), color: line.amountPoisha > 0 ? danger : null),
            // "৫৮০.৬৫ × ১ দিন": why that amount, in the user's own numbers.
            if (line.days > 0 && slip.perDayRatePoisha > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s4),
                child: Text(
                  l.hrPayExplain(f.money(slip.perDayRatePoisha), f.dec(line.days)),
                  style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
          ],
        const Divider(height: Space.s24),
        HrKV(label: l.hrPayDeductionTotal, value: f.money(slip.deductions.appliedPoisha), strong: true, color: slip.deductions.appliedPoisha > 0 ? danger : null),
        if (slip.deductions.capped) ...[
          const SizedBox(height: Space.s4),
          Text(l.hrPayCapped(f.money(slip.deductions.totalPoisha)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
        ],
      ]),
    );
  }
}

/// What was added: off-day duty pay and bonuses.
class _AdditionsCard extends ConsumerWidget {
  const _AdditionsCard({required this.slip});
  final Payslip slip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final a = slip.additions;
    final good = context.semanticColors.success.fg;
    return AppCard(
      key: const Key('hr-payslip-additions'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.hrPayAdditions, style: t.titleSmall),
        const SizedBox(height: Space.s4),
        if (a.totalPoisha == 0)
          Text(l.hrPayNoAdditions, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant))
        else ...[
          if (a.offDayPayPoisha != 0) ...[
            HrKV(label: l.hrPayOffDayPay, value: f.money(a.offDayPayPoisha), color: good),
            if (slip.attendance.offDayDuties > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s4),
                child: Text(l.hrPayOffDayPayExplain(f.dec(slip.attendance.offDayDuties)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
              ),
          ],
          if (a.performanceBonusPoisha != 0) HrKV(label: l.hrPayPerformanceBonus, value: f.money(a.performanceBonusPoisha), color: good),
          if (a.overtimeBonusPoisha != 0) HrKV(label: l.hrPayOvertimeBonus, value: f.money(a.overtimeBonusPoisha), color: good),
          const Divider(height: Space.s24),
          HrKV(label: l.hrPayAdditionTotal, value: f.money(a.totalPoisha), strong: true, color: good),
        ],
      ]),
    );
  }
}

/// The advance this month's pay carried: what was taken off and what is still owed.
class _AdvanceOnSlipCard extends ConsumerWidget {
  const _AdvanceOnSlipCard({required this.slip});
  final Payslip slip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final adv = slip.advance;
    return AppCard(
      key: const Key('hr-payslip-advance'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.hrAdvanceTitle, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: Space.s4),
        HrKV(label: l.hrAdvanceDeductedThisMonth, value: f.money(adv.deductionPoisha), color: context.statusColors.of(AppStatus.overdue).fg),
        HrKV(label: l.hrAdvanceLeftAfter, value: f.money(adv.carriedForwardPoisha), strong: true),
      ]),
    );
  }
}

/// "আমার অগ্রিম" (FR-M-092 screen 4): what is still owed on salary advances and what the next payslip will take
/// off. Same answer as the payslip screen (GET /me/payslips), so it needs no extra call.
class HrAdvancesScreen extends ConsumerStatefulWidget {
  const HrAdvancesScreen({super.key, this.month});
  final String? month;

  @override
  ConsumerState<HrAdvancesScreen> createState() => _HrAdvancesScreenState();
}

class _HrAdvancesScreenState extends ConsumerState<HrAdvancesScreen> {
  /// The advances come with any month's payslip answer; this month's is the freshest.
  late final String _month = widget.month ?? ref.read(clockProvider).businessDate().substring(0, 7);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final ask = (what: HrWhat.payslips, month: _month);
    final view = ref.watch(hrPayslipsViewProvider(_month));
    final data = view.data;
    final adv = data?.advances;

    return Scaffold(
      appBar: AppBar(title: Text(l.hrAdvanceTitle)),
      body: PullToRefresh(
        onRefresh: () => ref.refresh(hrRefreshProvider(ask).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s16, Space.screen, Space.s32),
          children: [
            if (view.loading)
              const Padding(padding: EdgeInsets.all(Space.s48), child: Center(child: CircularProgressIndicator()))
            else if (data == null || adv == null)
              HrEmpty(error: view.error ?? HrError.failed, onRetry: () => ref.invalidate(hrRefreshProvider(ask)))
            else ...[
              if (view.error == HrError.offline)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.cardGap),
                  child: InfoBanner(icon: Icons.cloud_off_rounded, tone: BannerTone.warning, text: l.hrOfflineShowingSaved),
                ),
              if (!data.linked)
                InfoBanner(icon: Icons.link_off_rounded, tone: BannerTone.warning, text: l.hrNotLinked)
              else if (adv.isEmpty)
                EmptyState(key: const Key('hr-no-advance'), icon: Icons.savings_rounded, title: l.hrAdvanceNone, body: '')
              else ...[
                AppCard(
                  key: const Key('hr-advance-summary'),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.hrAdvanceOutstanding, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
                    const SizedBox(height: Space.s4),
                    MoneyText(
                      adv.outstandingPoisha,
                      style: t.headlineMedium!.copyWith(fontWeight: FontWeight.w700, color: adv.outstandingPoisha > 0 ? context.statusColors.of(AppStatus.overdue).fg : null),
                    ),
                    const Divider(height: Space.s24),
                    HrKV(label: l.hrAdvanceTaken, value: f.money(adv.advancedPoisha)),
                    HrKV(label: l.hrAdvanceRecovered, value: f.money(adv.recoveredPoisha)),
                    if (adv.plannedNextDeductionPoisha > 0)
                      HrKV(
                        label: l.hrAdvanceNextDeduction,
                        value: f.money(adv.plannedNextDeductionPoisha),
                        strong: true,
                        color: context.statusColors.of(AppStatus.dueToday).fg,
                      ),
                    const SizedBox(height: Space.s8),
                    HrSourceLine(source: HrSource.erp, erpFetchedAt: data.erpFetchedAt, stale: data.stale, savedAt: view.savedAt, offline: view.error != null),
                  ]),
                ),
                if (adv.items.isNotEmpty) ...[
                  const SizedBox(height: Space.s16),
                  SectionHeader(l.hrAdvanceItems, count: f.num(adv.items.length)),
                  const SizedBox(height: Space.s8),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Column(children: [
                      for (var i = 0; i < adv.items.length; i++) ...[
                        if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
                        _AdvanceTile(item: adv.items[i]),
                      ],
                    ]),
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _AdvanceTile extends ConsumerWidget {
  const _AdvanceTile({required this.item});
  final AdvanceItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Sizes.minTarget),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.date(item.date, withYear: true), style: t.bodyLarge),
              if (item.plannedMonthlyDeductionPoisha > 0)
                Text(l.hrAdvanceMonthly(f.money(item.plannedMonthlyDeductionPoisha)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
              if (item.notes?.isNotEmpty ?? false) Text(item.notes!, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
            ]),
          ),
          const SizedBox(width: Space.s8),
          MoneyText(item.amountPoisha, style: t.titleMedium!),
        ]),
      ),
    );
  }
}

/// The ERP's component keys in the user's words; a key the app does not know is shown as it came.
String payComponentLabel(AppLocalizations l, String key) => switch (key) {
      'basic_salary' => l.hrPayBasic,
      'house_rent_allowance' => l.hrPayHouseRent,
      'medical_allowance' => l.hrPayMedical,
      'transport_allowance' => l.hrPayTransport,
      'mobile_allowance' => l.hrPayMobile,
      'other_allowance' => l.hrPayOther,
      _ => key,
    };

String deductionLabel(AppLocalizations l, DeductionKind k) => switch (k) {
      DeductionKind.absent => l.hrPayDeductAbsent,
      DeductionKind.halfDay => l.hrPayDeductHalfDay,
      DeductionKind.late => l.hrPayDeductLate,
      DeductionKind.notEmployed => l.hrPayDeductNotEmployed,
    };
