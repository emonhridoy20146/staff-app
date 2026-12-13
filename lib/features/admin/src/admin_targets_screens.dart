import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/money.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/busy.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_actions.dart' show adminActionFailureText;
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_more_domain.dart' show shiftMonth;
import 'admin_ops_data.dart';
import 'admin_ops_domain.dart';
import 'admin_ops_screens.dart' show AdminGate, RowsCard, emptyLine;
import 'admin_targets_domain.dart';
import 'admin_widgets.dart';

/// Targets (owner request 2026-12-03, contract 1.62.0): two tabs. **Monthly (ERP)** — everyone's sales and
/// collection targets and achievement from `GET /hr/performance`, each as a bar with the "expected by today"
/// marker and the pace in words; with `target.manage` a person's target is set or removed in a sheet
/// (`PUT /hr/targets`, after a confirmation naming the person, month and amounts). **Daily (field)** — today's FOS
/// daily target per person with the field month to date; a person opens their daily target (FR-M-139). ERP and
/// field money are shown apart, never added.
class AdminTargetsScreen extends ConsumerStatefulWidget {
  const AdminTargetsScreen({super.key});

  @override
  ConsumerState<AdminTargetsScreen> createState() => _AdminTargetsScreenState();
}

class _AdminTargetsScreenState extends ConsumerState<AdminTargetsScreen> {
  bool _monthly = true;
  late String _month = ref.read(clockProvider).businessDate().substring(0, 7);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AdminGate(
      title: l.adminTargetsTitle,
      anyOf: const [Perm.targetView],
      builder: (context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, 0),
          child: SegmentedButton<bool>(
            key: const Key('admin-targets-tab'),
            segments: [
              ButtonSegment(value: true, label: Text(l.adminTargetsMonthly), icon: const Icon(Icons.calendar_month_rounded)),
              ButtonSegment(value: false, label: Text(l.adminTargetsDaily), icon: const Icon(Icons.today_rounded)),
            ],
            selected: {_monthly},
            onSelectionChanged: (v) => setState(() => _monthly = v.first),
          ),
        ),
        Expanded(child: _monthly ? _MonthlyTab(month: _month, onMonth: (m) => setState(() => _month = m)) : const _DailyTab()),
      ]),
    );
  }
}

String paceLabel(AppLocalizations l, Pace p) => switch (p) {
      Pace.ahead => l.adminPaceAhead,
      Pace.onPace => l.adminPaceOn,
      Pace.behind => l.adminPaceBehind,
      Pace.noTarget => l.adminPaceNoTarget,
    };

StatusStyle paceTone(BuildContext context, Pace p) {
  final sem = context.semanticColors;
  final cs = Theme.of(context).colorScheme;
  return switch (p) {
    Pace.ahead => sem.success,
    Pace.onPace => sem.info,
    Pace.behind => sem.danger,
    Pace.noTarget => StatusStyle(fg: cs.onSurfaceVariant, bg: cs.surfaceContainerHighest),
  };
}

/// One target as a line: label, "৳X of ৳Y · 42 %", a bar with a tick at the share of the month gone, and the
/// pace in words (colour is never the only cue). One TalkBack label for all of it.
class TargetProgress extends ConsumerWidget {
  const TargetProgress({super.key, required this.label, required this.done, required this.target, required this.pct, required this.expectedPct});
  final String label;
  final int done;
  final int? target;
  final double? pct;
  final double expectedPct;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final pace = target == null ? Pace.noTarget : paceOf(pct, expectedPct);
    final tone = paceTone(context, pace);
    final figures = target == null ? l.adminTargetNone(f.money(done)) : l.adminTargetProgress(f.money(done), f.money(target!), pct == null ? '—' : '${f.dec(pct!)}%');
    return Semantics(
      container: true,
      label: '$label: $figures. ${paceLabel(l, pace)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(label, style: t.labelLarge)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
              decoration: BoxDecoration(color: tone.bg, borderRadius: Radii.brXs),
              child: Text(paceLabel(l, pace), style: t.labelMedium!.copyWith(color: tone.fg)),
            ),
          ]),
          const SizedBox(height: Space.s4),
          LayoutBuilder(
            builder: (context, c) => SizedBox(
              height: 12,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  top: 2,
                  bottom: 2,
                  child: ClipRRect(
                    borderRadius: Radii.brXs,
                    child: LinearProgressIndicator(value: barOf(pct), color: tone.fg, backgroundColor: cs.surfaceContainerHighest),
                  ),
                ),
                if (target != null)
                  Positioned(
                    left: (c.maxWidth * (expectedPct / 100).clamp(0.0, 1.0) - 1).clamp(0.0, c.maxWidth - 2),
                    top: 0,
                    bottom: 0,
                    child: Container(width: 2, color: cs.onSurface),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: Space.s4),
          Text(figures, style: t.bodyMedium),
        ]),
      ),
    );
  }
}

// ── Monthly (ERP) ───────────────────────────────────────────────────────────

class _MonthlyTab extends ConsumerWidget {
  const _MonthlyTab({required this.month, required this.onMonth});
  final String month;
  final ValueChanged<String> onMonth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final current = ref.read(clockProvider).businessDate().substring(0, 7);
    final value = ref.watch(adminTeamPerfProvider(month));
    final failure = value.value?.failure;
    final hrOff = failure?.error == AdminError.forbidden && failure?.rule == 'FEATURE_DISABLED';
    final manage = ref.watch(accessProvider).can(Perm.targetManage);
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(key: const Key('admin-targets-prev'), tooltip: l.adminPrevMonth, icon: const Icon(Icons.chevron_left_rounded), onPressed: () => onMonth(shiftMonth(month, -1))),
        Text(f.month(month), key: const Key('admin-targets-month'), style: t.titleSmall),
        IconButton(
          key: const Key('admin-targets-next'),
          tooltip: l.adminNextMonth,
          icon: const Icon(Icons.chevron_right_rounded),
          // Next month too: targets are set ahead.
          onPressed: month.compareTo(shiftMonth(current, 1)) >= 0 ? null : () => onMonth(shiftMonth(month, 1)),
        ),
      ]),
      Expanded(
        child: hrOff && value.value?.data == null
            ? ListView(padding: const EdgeInsets.all(Space.screen), children: [
                InfoBanner(key: const Key('admin-targets-hr-off'), icon: Icons.link_off_rounded, tone: BannerTone.info, text: l.adminTargetsHrOff),
              ])
            : PullToRefresh(
                onRefresh: () => adminRefresh(ref, adminTeamPerfProvider(month)),
                child: AdminBody<TeamPerf>(
                  value: value,
                  onRetry: () => ref.invalidate(adminTeamPerfProvider(month)),
                  builder: (p) => [
                    AppCard(
                      key: const Key('admin-targets-summary'),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l.adminTargetsExpected(f.dec(p.expectedPct.roundToDouble())), style: t.titleSmall),
                        const SizedBox(height: Space.s4),
                        Text(l.adminTargetsCounts(f.num(p.linkedCount), f.num(p.items.length), f.num(p.behindCount)), style: t.bodyMedium),
                        const SizedBox(height: Space.s4),
                        Text(l.adminTargetsErpNote, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                      ]),
                    ),
                    if (p.stale) ...[
                      const SizedBox(height: Space.s8),
                      InfoBanner(
                        key: const Key('admin-targets-stale'),
                        icon: Icons.cloud_off_rounded,
                        tone: BannerTone.warning,
                        text: l.adminTargetsStale(p.erpFetchedAt == null ? '—' : f.dateTime(p.erpFetchedAt!)),
                      ),
                    ],
                    const SizedBox(height: Space.s8),
                    if (p.items.isEmpty)
                      emptyLine(l.adminNothingHere)
                    else
                      for (final r in p.items) _PersonCard(r: r, month: month, expectedPct: p.expectedPct, manage: manage),
                  ],
                ),
              ),
      ),
    ]);
  }
}

class _PersonCard extends ConsumerWidget {
  const _PersonCard({required this.r, required this.month, required this.expectedPct, required this.manage});
  final TeamPerfRow r;
  final String month;
  final double expectedPct;
  final bool manage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final who = ref.watch(adminStaffLabelProvider)(r.userId, r.name, code: r.branchCode);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.cardGap),
      child: AppCard(
        key: Key('admin-teamperf-${r.userId}'),
        onTap: manage && r.linked ? () => showTargetSheet(context, r: r, month: month) : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(who, style: t.titleSmall)),
            if (manage && r.linked) Icon(Icons.edit_rounded, size: 20, color: cs.primary, semanticLabel: l.adminTargetEdit),
          ]),
          if (!r.linked)
            Padding(
              padding: const EdgeInsets.only(top: Space.s4),
              child: Text(l.adminTargetNotLinked, key: Key('admin-teamperf-unlinked-${r.userId}'), style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
            )
          else ...[
            const SizedBox(height: Space.s4),
            TargetProgress(label: l.adminHrCollectionTarget, done: r.collectionsPoisha, target: r.collectionTargetPoisha, pct: r.collectionPct, expectedPct: expectedPct),
            TargetProgress(label: l.adminHrSalesTarget, done: r.salesPoisha, target: r.salesTargetPoisha, pct: r.salesPct, expectedPct: expectedPct),
          ],
        ]),
      ),
    );
  }
}

Future<void> showTargetSheet(BuildContext context, {required TeamPerfRow r, required String month}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom), child: TargetSheet(r: r, month: month)),
    );

/// Set or remove one person's monthly ERP target. Amounts in taka (Bangla or Latin digits); saved only after a
/// confirmation naming the person, the month and both amounts; the list shows the ERP's answer afterwards.
class TargetSheet extends ConsumerStatefulWidget {
  const TargetSheet({super.key, required this.r, required this.month});
  final TeamPerfRow r;
  final String month;

  @override
  ConsumerState<TargetSheet> createState() => _TargetSheetState();
}

class _TargetSheetState extends ConsumerState<TargetSheet> {
  late final _collection = TextEditingController(text: _taka(widget.r.collectionTargetPoisha));
  late final _sales = TextEditingController(text: _taka(widget.r.salesTargetPoisha));
  final _notes = TextEditingController();
  bool _busy = false;
  String? _error;

  static String _taka(int? p) => p == null ? '' : (p % 100 == 0 ? '${p ~/ 100}' : (p / 100).toStringAsFixed(2));

  @override
  void dispose() {
    _collection.dispose();
    _sales.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _send({required bool remove}) async {
    final l = AppLocalizations.of(context);
    final f = ref.read(fmtProvider);
    final who = ref.read(adminStaffLabelProvider)(widget.r.userId, widget.r.name, code: widget.r.branchCode);
    int? coll;
    int? sales;
    if (!remove) {
      coll = _collection.text.trim().isEmpty ? null : parseMoneyInput(_collection.text);
      sales = _sales.text.trim().isEmpty ? null : parseMoneyInput(_sales.text);
      final bad = (_collection.text.trim().isNotEmpty && coll == null) || (_sales.text.trim().isNotEmpty && sales == null);
      if (bad || (coll == null && sales == null)) {
        setState(() => _error = l.adminTargetAmountError);
        return;
      }
    }
    setState(() => _error = null);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(remove ? l.adminTargetRemoveTitle : l.adminTargetSetTitle),
        content: Text([
          who,
          f.month(widget.month),
          if (!remove) '${l.adminHrCollectionTarget}: ${coll == null ? '—' : f.money(coll)}',
          if (!remove) '${l.adminHrSalesTarget}: ${sales == null ? '—' : f.money(sales)}',
          l.adminTargetErpNote,
        ].join('\n')),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: Text(l.actionCancel)),
          FilledButton(key: const Key('admin-target-confirm'), onPressed: () => Navigator.of(c).pop(true), child: Text(remove ? l.adminTargetRemove : l.actionSave)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final (status, failure) = await ref.read(adminOpsServiceProvider).setMonthlyTarget(
          month: widget.month,
          userId: widget.r.userId,
          salesPoisha: remove ? null : sales,
          collectionPoisha: remove ? null : coll,
          notes: _notes.text,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    final messenger = ScaffoldMessenger.of(context);
    if (failure != null || status != 'saved') {
      final text = failure != null
          ? (failure.rule == 'FEATURE_DISABLED' ? l.adminTargetsHrOff : (failure.rule == 'ERP_REJECTED' ? l.adminTargetErpRejected(failure.message ?? '') : adminActionFailureText(l, failure)))
          : (status == 'not_linked' ? l.adminTargetNotLinked : l.adminNotFound);
      setState(() => _error = text);
      return;
    }
    ref.invalidate(adminTeamPerfProvider(widget.month));
    messenger.showSnackBar(SnackBar(content: Text(remove ? l.adminTargetRemoved : l.adminTargetSaved)));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final r = widget.r;
    InputDecoration money(String label) => InputDecoration(labelText: label, prefixText: '৳ ', border: const OutlineInputBorder());
    return SafeArea(
      child: SingleChildScrollView(
        key: Key('admin-target-sheet-${r.userId}'),
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(ref.watch(adminStaffLabelProvider)(r.userId, r.name, code: r.branchCode), style: t.titleLarge),
          Text(l.adminTargetFor(f.month(widget.month)), style: t.bodyMedium),
          const SizedBox(height: Space.s16),
          TextField(
            key: const Key('admin-target-collection'),
            controller: _collection,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.,]'))],
            decoration: money(l.adminHrCollectionTarget),
          ),
          const SizedBox(height: Space.s12),
          TextField(
            key: const Key('admin-target-sales'),
            controller: _sales,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.,]'))],
            decoration: money(l.adminHrSalesTarget),
          ),
          const SizedBox(height: Space.s12),
          TextField(
            key: const Key('admin-target-notes'),
            controller: _notes,
            enabled: !_busy,
            maxLength: 500,
            decoration: InputDecoration(labelText: l.adminTargetNotes, border: const OutlineInputBorder()),
          ),
          if (_error != null) ...[
            InfoBanner(key: const Key('admin-target-error'), icon: Icons.error_outline_rounded, tone: BannerTone.danger, text: _error!),
            const SizedBox(height: Space.s8),
          ],
          SizedBox(
            height: 48,
            child: FilledButton(
              key: const Key('admin-target-save'),
              onPressed: _busy ? null : () => _send(remove: false),
              child: BusyLabel(busy: _busy, label: l.actionSave),
            ),
          ),
          if (r.hasErpTarget) ...[
            const SizedBox(height: Space.s8),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                key: const Key('admin-target-remove'),
                onPressed: _busy ? null : () => _send(remove: true),
                child: Text(l.adminTargetRemove),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

// ── Daily (field) ───────────────────────────────────────────────────────────

class _DailyTab extends ConsumerWidget {
  const _DailyTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final today = ref.read(clockProvider).businessDate();
    final month = today.substring(0, 7);
    // The field month to date comes with the ERP answer; without ERP HR the daily targets still show.
    final perf = ref.watch(adminTeamPerfProvider(month)).value?.data;
    final fos = {for (final r in perf?.items ?? const <TeamPerfRow>[]) r.userId: r};
    final who = ref.watch(adminStaffLabelProvider);
    return PullToRefresh(
      onRefresh: () => adminRefresh(ref, adminTargetsProvider(today)),
      child: AdminBody<List<TargetRow>>(
        value: ref.watch(adminTargetsProvider(today)),
        onRetry: () => ref.invalidate(adminTargetsProvider(today)),
        builder: (rows) => [
          Text(l.adminTargetsNote, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: Space.s8),
          if (rows.isEmpty)
            emptyLine(l.adminNothingHere)
          else
            RowsCard(children: [
              for (final tr in rows)
                ListTile(
                  key: Key('admin-target-${tr.userId}'),
                  title: Text(who(tr.userId, tr.name)),
                  subtitle: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(!tr.workingDay ? l.adminDayOff : [l.adminVisitsTarget(f.dec(tr.visits)), tr.personal ? l.adminTargetPersonal : l.adminTargetBranch].join(' · ')),
                    if (fos[tr.userId] case final p? when p.hasFos)
                      TargetProgress(
                        key: Key('admin-target-fos-${tr.userId}'),
                        label: l.adminFieldMonthToDate,
                        done: p.fosCollectedPoisha ?? 0,
                        target: p.fosTargetToDatePoisha,
                        pct: p.fosPct,
                        // The daily targets are already summed to date: 100 % is on pace.
                        expectedPct: 100,
                      ),
                  ]),
                  trailing: Text(tr.workingDay ? f.money(tr.amountPoisha) : '—'),
                  // FR-M-139: the person's daily target, its history, and (target.manage) set or clear it.
                  onTap: () => context.push(Uri(path: '/admin/targets/daily/${tr.userId}', queryParameters: {'name': tr.name}).toString()),
                ),
            ]),
        ],
      ),
    );
  }
}
