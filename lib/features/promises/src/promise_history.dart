import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/back_button.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import '../../customers/customers.dart';
import 'promises.dart' show promiseMakerLabel;
import 'promise_history_data.dart';

/// "ভাঙা ×N"-style status of one history row: icon, tone and words (✅ kept · 🟠 partial · 🔴 broken · ⏳ open).
({IconData icon, StatusStyle style, String label}) historyStatusLook(BuildContext context, String status) {
  final l = AppLocalizations.of(context);
  final sem = context.semanticColors;
  final cs = Theme.of(context).colorScheme;
  final neutral = StatusStyle(fg: cs.onSurfaceVariant, bg: cs.surfaceContainerHigh);
  return switch (status) {
    'kept' => (icon: Icons.check_circle_rounded, style: sem.success, label: l.promiseStatusKept),
    'partially_kept' => (icon: Icons.incomplete_circle_rounded, style: sem.warning, label: l.promiseStatusPartial),
    'broken' => (icon: Icons.heart_broken_rounded, style: sem.danger, label: l.promiseStatusBroken),
    'cancelled' => (icon: Icons.block_rounded, style: neutral, label: l.promiseStatusCancelled),
    'superseded' => (icon: Icons.swap_horiz_rounded, style: neutral, label: l.promiseStatusSuperseded),
    'rejected' => (icon: Icons.error_outline_rounded, style: sem.danger, label: l.promiseStatusRejected),
    _ => (icon: Icons.hourglass_top_rounded, style: context.statusColors.of(AppStatus.promised), label: l.promiseStatusOpen),
  };
}

/// What the phone knows of a customer's promises: its own rows plus the latest promise of the server's cycle
/// (`promiseCycle.latest`) when no row names it, so a customer whose promises were all made elsewhere still shows
/// the one their state comes from, offline.
List<PromiseHistoryItem> knownPromises(List<PromiseHistoryItem> local, PromiseCycle cycle) {
  final l = cycle.latest;
  if (l == null || local.any((x) => x.id == l.id || x.clientId == l.id)) return local;
  final item = PromiseHistoryItem(
    id: l.id,
    status: l.status,
    createdDate: l.createdDate,
    promisedDate: l.promisedDate,
    amountPoisha: l.promisedAmountPoisha,
    paidTowardsPoisha: l.paidTowardsPoisha,
    createdByName: l.createdByName,
    createdBy: l.createdBy,
    maker: l.maker,
    owner: l.owner,
    sortKey: l.createdDate,
  );
  return [...local, item]..sort((a, b) => b.sortKey.compareTo(a.sortKey));
}

/// This month's promises in words: "এই মাসে ৩ promise · ১ রেখেছেন · ১ ভাঙা · ১ আংশিক".
String monthSummaryText(AppLocalizations l, Fmt f, PromiseMonth m) {
  if (m.isEmpty) return l.promiseMonthNone;
  return [
    l.promiseMonthMade(f.num(m.made)),
    if (m.kept > 0) l.promiseMonthKept(f.num(m.kept)),
    if (m.broken > 0) l.promiseMonthBroken(f.num(m.broken)),
    if (m.partial > 0) l.promiseMonthPartial(f.num(m.partial)),
  ].join(' · ');
}

/// The customer page's "Promise history" section (FR-M-086): where the customer stands (the row's marker), this
/// month in one line, the latest few promises the phone knows (offline) and "সব দেখুন" to the full history.
class PromiseHistorySection extends ConsumerWidget {
  const PromiseHistorySection({super.key, required this.customerId});
  final String customerId;
  static const _latest = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final c = ref.watch(customerProvider(customerId)).value;
    final items = knownPromises(ref.watch(localPromiseHistoryProvider(customerId)).value ?? const <PromiseHistoryItem>[], c?.promiseCycle ?? PromiseCycle.none);
    final month = (c?.promiseCycle ?? PromiseCycle.none).monthOn(ref.watch(todayProvider));
    return Card(
      key: const Key('promise-history-section'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.s16, Space.s16, Space.s16, Space.s8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(Icons.handshake_rounded, size: 20, color: cs.onSurfaceVariant),
            const SizedBox(width: Space.s8),
            Expanded(child: Semantics(header: true, child: Text(l.promiseHistoryTitle, style: t.titleSmall))),
          ]),
          const SizedBox(height: Space.s8),
          Text(monthSummaryText(l, f, month), key: const Key('promise-month-summary'), style: t.bodyMedium),
          if (c != null) ...[
            const SizedBox(height: Space.s8),
            Align(alignment: AlignmentDirectional.centerStart, child: PromiseCycleMark(customer: c)),
          ],
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.s8),
              child: Text(l.promiseHistoryEmpty, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
            )
          else
            for (final p in items.take(_latest)) ...[const Divider(height: Space.s16), PromiseHistoryTile(item: p, dense: true, branchCode: c?.row.branchCode)],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              key: const Key('promise-history-all'),
              style: TextButton.styleFrom(minimumSize: const Size(Sizes.minTarget, Sizes.minTarget)),
              onPressed: () => context.push('/promises/history/$customerId'),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(l.promiseHistorySeeAll),
            ),
          ),
        ]),
      ),
    );
  }
}

/// One promise of the history: status icon, amount and promised date, who made it and when, paid towards it, the
/// follow-up attempt and the note. TalkBack reads it as one line.
class PromiseHistoryTile extends ConsumerWidget {
  const PromiseHistoryTile({super.key, required this.item, this.dense = false, this.branchCode});
  final PromiseHistoryItem item;
  final bool dense;

  /// The customer's branch code, after the maker's name.
  final String? branchCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final look = historyStatusLook(context, item.status);
    final title = l.promiseHistoryRow(f.money(item.amountPoisha), item.promisedDate.isEmpty ? '—' : f.date(item.promisedDate));
    final lines = [
      [
        ?promiseMakerLabel(
          l,
          mine: item.mine,
          makerId: item.maker?.id ?? item.createdBy,
          makerName: (item.maker?.name.isNotEmpty ?? false) ? item.maker!.name : item.createdByName,
          myId: ref.watch(myCustomerUserIdProvider),
          branchCode: item.maker?.branchCode ?? branchCode,
        ),
        if (item.createdDate != null) l.promiseHistoryMadeOn(f.date(item.createdDate!)),
      ].join(' · '),
      // 1.64.0: the customer's assignee then, when someone else made the promise.
      if (item.owner != null && item.owner!.name.isNotEmpty && (item.maker?.id ?? item.createdBy) != null && item.owner!.id != (item.maker?.id ?? item.createdBy))
        l.promiseOwnerIs(_person(item.owner!)),
      // Who paid towards it: field collections (with "pending in ERP" until the ERP has them) and ERP payments.
      for (final c in item.collections)
        l.promisePaidByCollection(f.money(c.amountPoisha), c.date.isEmpty ? '—' : f.date(c.date), c.collector == null ? '—' : _person(c.collector!)) + (c.inErp ? '' : ' · ${l.promisePendingInErp}'),
      for (final p in item.erpPayments)
        [
          l.promisePaidByErp(f.money(p.amountPoisha), p.date.isEmpty ? '—' : f.date(p.date)),
          if (p.collector != null) l.promiseCollectedBy(_person(p.collector!)) else if (p.office) l.promisePaidAtOffice,
          if (p.registeredBy != null) l.promiseRegisteredBy(p.registeredByCode == null ? p.registeredBy! : '${p.registeredBy} · ${p.registeredByCode}'),
        ].join(' · '),
      if (item.paidTowardsPoisha > 0 || item.status == 'partially_kept')
        l.promiseHistoryPaidTowards(f.money(item.paidTowardsPoisha), f.money(item.amountPoisha)),
      if (item.note != null && item.note!.trim().isNotEmpty) item.note!.trim(),
    ].where((x) => x.isNotEmpty).toList();
    final status = [look.label, if (item.attempt > 1) '↪ ${l.promiseAttempt(f.num(item.attempt))}', if (item.queued) l.statusQueued].join(' · ');
    return Semantics(
      container: true,
      label: [title, status, ...lines].join(', '),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Sizes.minTarget),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: dense ? Space.s4 : Space.s12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: Space.s32,
              height: Space.s32,
              decoration: BoxDecoration(color: look.style.bg, borderRadius: Radii.brMd),
              child: Icon(look.icon, size: 18, color: look.style.fg),
            ),
            const SizedBox(width: Space.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: AppTheme.tabular(t.titleSmall!)),
                Text(status, style: t.labelMedium!.copyWith(color: look.style.fg, fontWeight: FontWeight.w700)),
                for (final x in lines) Text(x, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The full promise history of one customer (FR-M-086): the server's pages (online, `GET /promises?customerId=`,
/// newest first, "আরও দেখুন" for the next page), merged with what this phone knows, so it also shows offline with
/// a banner that says the list may not be complete.
class PromiseHistoryScreen extends ConsumerStatefulWidget {
  const PromiseHistoryScreen({super.key, required this.customerId});
  final String customerId;
  @override
  ConsumerState<PromiseHistoryScreen> createState() => _PromiseHistoryScreenState();
}

class _PromiseHistoryScreenState extends ConsumerState<PromiseHistoryScreen> {
  final _server = <PromiseHistoryItem>[];
  String? _cursor;
  bool _loading = true;
  bool _loaded = false;
  HistoryError? _error;

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  Future<void> _load({required bool first}) async {
    setState(() => _loading = true);
    final (page, err) = await ref.read(promiseHistoryServiceProvider).page(widget.customerId, cursor: first ? null : _cursor);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
      if (page != null) {
        if (first) _server.clear();
        _server.addAll(page.items);
        _cursor = page.nextCursor;
        _loaded = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final c = ref.watch(customerProvider(widget.customerId)).value;
    final local = ref.watch(localPromiseHistoryProvider(widget.customerId)).value ?? const <PromiseHistoryItem>[];
    final items = mergeHistory(_server, knownPromises(local, c?.promiseCycle ?? PromiseCycle.none));
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Navigator.of(context).canPop() ? const AppBackButton() : null,
        leadingWidth: Sizes.minTarget + Space.s16 + Space.s8,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.promiseHistoryTitle),
          if (c != null) Text(c.nameOf(lang), style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
      body: PullToRefresh(
        onRefresh: () => _load(first: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s48),
          children: [
            if (_error != null) ...[
              InfoBanner(
                icon: _error == HistoryError.offline ? Icons.cloud_off_rounded : Icons.error_outline_rounded,
                tone: BannerTone.warning,
                text: switch (_error!) {
                  HistoryError.offline => l.promiseHistoryOffline,
                  HistoryError.notFound => l.promiseHistoryNotFound,
                  HistoryError.failed => l.promiseHistoryFailed,
                },
              ),
              const SizedBox(height: Space.cardGap),
            ],
            if (c != null) ...[
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(Space.s16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(monthSummaryText(l, ref.watch(fmtProvider), c.promiseCycle.monthOn(ref.watch(todayProvider))), style: t.bodyLarge),
                    const SizedBox(height: Space.s8),
                    PromiseCycleMark(customer: c),
                  ]),
                ),
              ),
              const SizedBox(height: Space.cardGap),
            ],
            if (items.isEmpty && _loading)
              const Padding(padding: EdgeInsets.all(Space.s48), child: Center(child: CircularProgressIndicator()))
            else if (items.isEmpty)
              EmptyState(icon: Icons.handshake_outlined, title: l.promiseHistoryEmpty, body: '')
            else
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.s16),
                  child: Column(children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      PromiseHistoryTile(key: ValueKey('promise-history-${items[i].id}'), item: items[i], branchCode: c?.row.branchCode),
                    ],
                  ]),
                ),
              ),
            if (_loaded && _cursor != null) ...[
              const SizedBox(height: Space.s12),
              OutlinedButton.icon(
                key: const Key('promise-history-more'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(Sizes.minTarget)),
                onPressed: _loading ? null : () => _load(first: false),
                icon: _loading ? const SizedBox.square(dimension: Space.s20, child: CircularProgressIndicator(strokeWidth: 2.5)) : const Icon(Icons.expand_more_rounded),
                label: Text(l.promiseHistoryMore),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _person(PersonRef p) => p.branchCode == null ? p.name : '${p.name} · ${p.branchCode}';
