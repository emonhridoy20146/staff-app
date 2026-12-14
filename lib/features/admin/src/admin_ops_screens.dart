import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/providers.dart' show clockProvider;
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_actions.dart';
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_ops_data.dart';
import 'admin_ops_domain.dart';
import 'admin_widgets.dart';

/// Admin phase 2, operations (FR-M-099): collections review, cash, promises, the inbox. Online only (ADR-M55).

/// A screen gated by [anyOf]; without one of them it says "no permission" and asks nothing.
class AdminGate extends ConsumerWidget {
  const AdminGate({super.key, required this.title, required this.anyOf, required this.builder, this.actions, this.flag});
  final String title;
  final List<String> anyOf;

  /// A module flag that must be on as well (null = none).
  final String? flag;
  /// Built only once access is granted, so nothing is fetched without the key.
  final WidgetBuilder builder;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(accessProvider);
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: ref.watch(adminVisibleProvider) && anyOf.any(a.can) && a.flag(flag) ? Builder(builder: builder) : AdminErrorView(failure: const AdminFailure(AdminError.forbidden), onRetry: () {}),
    );
  }
}

/// A list card of rows with dividers.
class RowsCard extends StatelessWidget {
  const RowsCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16), children[i]],
      ],
    ),
  );
}

Widget emptyLine(String text, {Key? key}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: Space.s16),
  child: Text(text, key: key),
);

String methodLabel(AppLocalizations l, String m) => switch (m) {
  'cash' => l.adminMethodCash,
  'bkash' => 'bKash',
  'nagad' => 'Nagad',
  'rocket' => 'Rocket',
  'bank_transfer' => l.adminMethodBank,
  _ => m,
};

String collectionStatusLabel(AppLocalizations l, String s) => switch (s) {
  'received' || 'posting' => l.adminPendingInErp,
  'posted' || 'resolved_posted' => l.adminErpPosted,
  'conflict' => l.adminStatusConflict,
  'posting_failed' => l.adminStatusPostFailed,
  'voided' || 'resolved_voided' => l.adminStatusVoided,
  'resolved_refund' => l.adminStatusRefunded,
  _ => s,
};

// ── Collections ─────────────────────────────────────────────────────────────

class AdminCollectionsScreen extends ConsumerStatefulWidget {
  const AdminCollectionsScreen({super.key, this.filter});
  final String? filter;

  @override
  ConsumerState<AdminCollectionsScreen> createState() => _AdminCollectionsScreenState();
}

class _AdminCollectionsScreenState extends ConsumerState<AdminCollectionsScreen> {
  late CollectionFilter _filter = CollectionFilter.values.where((f) => f.name == widget.filter).firstOrNull ?? CollectionFilter.today;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    String label(CollectionFilter c) => switch (c) {
      CollectionFilter.today => l.adminFilterToday,
      CollectionFilter.pendingInErp => l.adminPendingInErp,
      CollectionFilter.conflicts => l.adminStatusConflict,
    };
    return AdminGate(
      title: l.adminCollectionsTitle,
      anyOf: const [Perm.collectionView],
      builder: (context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, 0),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: Space.s8,
                children: [
                  for (final c in CollectionFilter.values)
                    ChoiceChip(
                      key: Key('admin-col-filter-${c.name}'),
                      label: Text(label(c)),
                      selected: _filter == c,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: (_) => setState(() => _filter = c),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: PullToRefresh(
              onRefresh: () => adminRefresh(ref, adminCollectionsProvider(_filter)),
              child: AdminBody<CollectionsPage>(
                value: ref.watch(adminCollectionsProvider(_filter)),
                onRetry: () => ref.invalidate(adminCollectionsProvider(_filter)),
                builder: (page) {
                  final rows = page.rows;
                  // FR-M-123: the server's total of the whole query when it sends one; the page's own sum was
                  // shown as "today's total" although only the first 50 rows were on the phone.
                  final total = page.totalPoisha ?? rows.where((r) => !r.status.contains('void')).fold<int>(0, (s, r) => s + r.amountPoisha);
                  return [
                    if (rows.isEmpty)
                      emptyLine(l.adminNothingHere, key: const Key('admin-col-empty'))
                    else ...[
                      Text(
                        page.totalPoisha != null && page.more ? l.adminRowsTotalOfAll(f.num(rows.length), f.money(total)) : l.adminRowsTotal(f.num(rows.length), f.money(total)),
                        key: const Key('admin-col-total'),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      if (page.more) ...[
                        const SizedBox(height: Space.s4),
                        Text(l.adminFirstPageOnly(f.num(rows.length)), key: const Key('admin-col-more'), style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ],
                      // FR-M-154 (UX audit item 21): the whole filter by ERP stage, three figures side by side, never one sum.
                      if (page.stages case final st?) ...[
                        const SizedBox(height: Space.s8),
                        _StageLine(stages: st),
                      ],
                      // By collector, each with its own posted and waiting money (this page's rows).
                      for (final g in groupByCollector(rows)) ...[
                        const SizedBox(height: Space.s12),
                        _CollectorHeader(group: g),
                        const SizedBox(height: Space.s4),
                        RowsCard(children: [for (final r in g.rows) _CollectionTile(c: r, filter: _filter)]),
                      ],
                    ],
                  ];
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "ERP-তে উঠেছে ৳X (n) · ERP-তে বাকি ৳Y (n) · সমস্যা n": the server's three stage figures, each on its own.
class _StageLine extends ConsumerWidget {
  const _StageLine({required this.stages});
  final StageTotals stages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final st = context.statusColors;
    Widget fig(String key, String label, StageTotal v, Color color) => Text(
          l.adminStageFigure(label, f.money(v.poisha), f.num(v.count)),
          key: Key('admin-col-stage-$key'),
          style: AppTheme.tabular(t.bodyMedium!).copyWith(color: color),
        );
    return Wrap(spacing: Space.s16, runSpacing: Space.s4, children: [
      fig('posted', l.adminErpPosted, stages.posted, context.semanticColors.success.fg),
      fig('waiting', l.adminPendingInErp, stages.waiting, st.of(AppStatus.pending).fg),
      if (stages.problem.count > 0) fig('problem', l.adminStatusConflict, stages.problem, cs.error),
    ]);
  }
}

/// One collector's name with their own posted and waiting money on this page, side by side.
class _CollectorHeader extends ConsumerWidget {
  const _CollectorHeader({required this.group});
  final CollectorGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final g = group;
    return Semantics(
      header: true,
      child: Column(
        key: Key('admin-col-group-${g.collectorId ?? g.collectorName}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(ref.watch(adminStaffLabelProvider)(g.collectorId, g.collectorName), style: t.titleSmall),
          Text(
            [
              l.adminStageFigureShort(l.adminErpPosted, f.money(g.postedPoisha)),
              l.adminStageFigureShort(l.adminPendingInErp, f.money(g.waitingPoisha)),
              if (g.problemCount > 0) l.adminGroupProblems(f.num(g.problemCount)),
            ].join(' · '),
            style: AppTheme.tabular(t.bodySmall!).copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _CollectionTile extends ConsumerWidget {
  const _CollectionTile({required this.c, required this.filter});
  final AdminCollection c;
  final CollectionFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final cs = Theme.of(context).colorScheme;
    final lines = [
      [ref.watch(adminStaffLabelProvider)(c.collectorId, c.collectorName), methodLabel(l, c.method), if (c.recordedAt != null) f.time(c.recordedAt!)].where((s) => s.isNotEmpty).join(' · '),
      // FR-M-154: how long money has waited for the ERP.
      if (collectionStage(c.status) == 'waiting' && c.recordedAt != null)
        '${collectionStatusLabel(l, c.status)} · ${l.adminWaitingFor(f.duration(ref.watch(clockProvider).nowUtc().difference(c.recordedAt!)))}'
      else
        collectionStatusLabel(l, c.status),
      if (c.conflictMessage != null && c.conflictMessage!.isNotEmpty) c.conflictMessage!,
    ];
    return ListTile(
      key: Key('admin-col-${c.id}'),
      minVerticalPadding: Space.s8,
      title: Text(c.customerName.isEmpty ? c.customerCode : c.customerName),
      subtitle: Text(lines.join('\n')),
      isThreeLine: lines.length > 1,
      trailing: Text(f.money(c.amountPoisha), style: Theme.of(context).textTheme.titleSmall!.copyWith(color: c.isConflict ? cs.error : null)),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _CollectionSheet(c: c, filter: filter),
      ),
    );
  }
}

/// One collection with the office's money actions. Each names the amount and the customer before it is sent,
/// and the list changes only after the server answered (never optimistic, CLAUDE.md §2.4).
class _CollectionSheet extends ConsumerStatefulWidget {
  const _CollectionSheet({required this.c, required this.filter});
  final AdminCollection c;
  final CollectionFilter filter;

  @override
  ConsumerState<_CollectionSheet> createState() => _CollectionSheetState();
}

class _CollectionSheetState extends ConsumerState<_CollectionSheet> {
  bool _busy = false;

  /// One key per resolve decision of this sheet, kept for its retries (CLAUDE.md §2.2).
  final _keys = <ResolveAction, String>{};

  Future<void> _void() async {
    final l = AppLocalizations.of(context);
    final f = ref.read(fmtProvider);
    final c = widget.c;
    final reason = await askDecision(
      context,
      title: l.adminVoidTitle,
      details: [l.adminMoneyLine(f.money(c.amountPoisha), c.customerName), l.adminReceiptLine(c.receiptNo, ref.read(adminStaffLabelProvider)(c.collectorId, c.collectorName))],
      confirmLabel: l.adminVoidConfirm,
      reasonRequired: true,
      danger: true,
    );
    if (reason == null || !mounted) return;
    await _send(() => ref.read(adminOpsServiceProvider).voidCollection(c.id, reason), l.adminVoidDone);
  }

  Future<void> _resolve(ResolveAction a) async {
    final l = AppLocalizations.of(context);
    final f = ref.read(fmtProvider);
    final c = widget.c;
    final reason = await askDecision(
      context,
      title: resolveLabel(l, a),
      details: [l.adminMoneyLine(f.money(c.amountPoisha), c.customerName), l.adminReceiptLine(c.receiptNo, ref.read(adminStaffLabelProvider)(c.collectorId, c.collectorName)), ?c.conflictMessage],
      confirmLabel: resolveLabel(l, a),
      reasonRequired: true,
      danger: a == ResolveAction.voidIt || a == ResolveAction.refund,
    );
    if (reason == null || !mounted) return;
    final key = _keys[a] ??= ref.read(adminOpsServiceProvider).newDecisionKey();
    await _send(() => ref.read(adminOpsServiceProvider).resolveCollection(c.id, a, reason, key: key), l.adminResolveDone);
  }

  Future<void> _send(Future<AdminFailure?> Function() send, String done) async {
    setState(() => _busy = true);
    final ok = await runDecision(context, ref, send, done: done);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      for (final f in CollectionFilter.values) {
        ref.invalidate(adminCollectionsProvider(f));
      }
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final a = ref.watch(accessProvider);
    final t = Theme.of(context).textTheme;
    final c = widget.c;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(c.customerName, style: t.titleMedium),
            if (c.customerCode.isNotEmpty) Text(c.customerCode, style: t.bodyMedium),
            const SizedBox(height: Space.s8),
            Text(f.money(c.amountPoisha), style: t.headlineSmall!.copyWith(fontWeight: FontWeight.w700)),
            if (c.pendingInErp) const Align(alignment: Alignment.centerLeft, child: PendingInErpChip()),
            const SizedBox(height: Space.s8),
            KeyValueRow(label: l.adminReceiptNo, value: Text(c.receiptNo)),
            KeyValueRow(label: l.adminCollector, value: Text(ref.watch(adminStaffLabelProvider)(c.collectorId, c.collectorName))),
            KeyValueRow(label: l.adminMethod, value: Text(methodLabel(l, c.method))),
            KeyValueRow(label: l.adminDayStatus, value: Text(collectionStatusLabel(l, c.status))),
            if (c.recordedAt != null) KeyValueRow(label: l.adminRecordedAt, value: Text(f.dateTime(c.recordedAt!))),
            if (c.conflictMessage != null) ...[
              const SizedBox(height: Space.s8),
              InfoBanner(icon: Icons.report_rounded, tone: BannerTone.danger, text: c.conflictMessage!),
            ],
            if (c.flags.isNotEmpty) Text(c.flags.join(', '), style: t.bodySmall),
            const SizedBox(height: Space.s16),
            if (c.isConflict && a.can(Perm.collectionResolve))
              for (final r in ResolveAction.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.s8),
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      key: Key('admin-resolve-${resolveActionKey(r)}'),
                      onPressed: _busy ? null : () => _resolve(r),
                      child: Text(resolveLabel(l, r)),
                    ),
                  ),
                ),
            if (c.voidable && !c.isConflict && a.can(Perm.collectionVoid))
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  key: const Key('admin-void'),
                  onPressed: _busy ? null : _void,
                  icon: const Icon(Icons.block_rounded),
                  label: Text(l.adminVoidTitle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String resolveLabel(AppLocalizations l, ResolveAction a) => switch (a) {
  ResolveAction.retryPost => l.adminResolveRetry,
  ResolveAction.postAsAdvance => l.adminResolveAdvance,
  ResolveAction.refund => l.adminResolveRefund,
  ResolveAction.voidIt => l.adminVoidTitle,
};

// ── Cash ────────────────────────────────────────────────────────────────────

class AdminCashScreen extends ConsumerWidget {
  const AdminCashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final sem = context.semanticColors;
    return AdminGate(
      title: l.adminCashTitle,
      anyOf: const [Perm.cashView],
      builder: (context) => PullToRefresh(
        onRefresh: () => adminRefresh(ref, adminCashProvider),
        child: AdminBody(
          value: ref.watch(adminCashProvider),
          onRetry: () => ref.invalidate(adminCashProvider),
          builder: (d) => [
            SectionHeader(l.adminCashInHand, count: f.money(d.positions.fold<int>(0, (s, p) => s + p.onHandPoisha))),
            if (d.positions.isEmpty)
              emptyLine(l.adminNothingHere)
            else
              RowsCard(
                children: [
                  for (final p in d.positions)
                    ListTile(
                      key: Key('admin-cash-${p.userId}'),
                      title: Text(ref.watch(adminStaffLabelProvider)(p.userId, p.userName)),
                      subtitle: Text(
                        [
                          if (p.limitPoisha > 0) l.adminCashLimit(f.money(p.limitPoisha)),
                          if (p.oldestUndepositedAt != null) l.adminSince(f.dateTime(p.oldestUndepositedAt!)),
                        ].join(' · '),
                      ),
                      trailing: Text(
                        f.money(p.onHandPoisha),
                        style: Theme.of(context).textTheme.titleSmall!.copyWith(
                          color: switch (p.state) {
                            'exceeded' => sem.danger.fg,
                            'warning' => sem.warning.fg,
                            _ => null,
                          },
                        ),
                      ),
                    ),
                ],
              ),
            SectionHeader(l.adminDepositsTitle),
            if (d.deposits.isEmpty)
              emptyLine(l.adminNothingHere)
            else
              RowsCard(
                children: [
                  for (final dep in d.deposits)
                    ListTile(
                      title: Text(ref.watch(adminStaffLabelProvider)(dep.userId, dep.userName)),
                      subtitle: Text(
                        [
                          if (dep.depositedAt != null) f.dateTime(dep.depositedAt!),
                          if (dep.nonCashPoisha > 0) l.adminNonCash(f.money(dep.nonCashPoisha)),
                        ].join(' · '),
                      ),
                      trailing: Text(f.money(dep.amountPoisha)),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
