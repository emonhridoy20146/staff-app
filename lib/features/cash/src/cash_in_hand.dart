import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/money.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/db/app_database.dart';
import '../../collections/collections.dart';
import '../../customers/customers.dart' show customerProvider;
import '../../../core/permissions/permission_service.dart';
import '../../../core/theme/status_colors.dart';
import 'cash.dart' show unsentDepositProvider, depositsProvider, showDepositSheet, DepositTile;
import 'deposit_rules.dart' show DepositState, depositStateOf;
import 'deposit_today.dart';
import 'cash_actions.dart';
import 'cash_in_hand_data.dart';

/// The Deposit screen (owner request 2026-12-09, FR-M-106; was FR-M-049's "কোন আদায়ের টাকা হাতে আছে"): opened from
/// Home's "জমা" shortcut. One place to deposit and see what it is about: cash in hand (with its limit), today's
/// collected and deposited, the deposits still waiting to post in the ERP and those posted, then the collections behind
/// the cash in hand, each with its customer, invoice and receipt (a tap opens the customer). Offline-first: every
/// number is this phone's; the server's live list only adds what this phone does not hold.
class DepositScreen extends ConsumerStatefulWidget {
  const DepositScreen({super.key});
  @override
  ConsumerState<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends ConsumerState<DepositScreen> {
  CashInHand? _data;
  CashInHandError? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final (data, err) = await ref.read(cashInHandServiceProvider).load();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _data = data;
      _error = err;
    });
  }

  bool _reloading = false;
  bool _reloadAgain = false;

  /// Asks the server's list again without the loading state. The headline is the server's figure of that moment
  /// plus what this phone has not sent, so the server part must be asked again whenever the phone's part moves:
  /// a deposit of everything showed ৳0, and once it was sent the old server figure was back on the screen while
  /// Home said ৳0 (study 2026-12-12, FR-M-049). When the server cannot be asked, the old list is dropped and the
  /// phone's own figure stands, the same one Home shows.
  Future<void> _reloadQuietly() async {
    if (_reloading) {
      _reloadAgain = true;
      return;
    }
    _reloading = true;
    try {
      do {
        _reloadAgain = false;
        final (data, err) = await ref.read(cashInHandServiceProvider).load();
        if (!mounted) return;
        setState(() {
          _loading = false;
          _data = data;
          _error = err;
        });
      } while (_reloadAgain);
    } finally {
      _reloading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final access = ref.watch(accessProvider);
    ref.listen(cashOnHandProvider, (prev, next) {
      final a = prev?.value, b = next.value;
      if (a != null && b != null && (a.onHand != b.onHand || a.serverOnHand != b.serverOnHand)) unawaited(_reloadQuietly());
    });
    final d = _data;
    // Offline-first (FR-M-049, owner report 2026-12-03): the total and the list come from this phone first.
    // The server's list, when it can be had, adds what this phone does not hold (e.g. from another device).
    final local = ref.watch(cashOnHandProvider).value;
    // FR-M-059: a deposit saved here and not sent yet locks everything in hand; so does a deposit per line.
    final depositWaiting = ref.watch(unsentDepositProvider).value ?? false;
    final locked = ref.watch(depositLockedIdsProvider).value ?? const <String>{};
    final nonCash = ref.watch(nonCashInHandProvider).value ?? const <CollectionRow>[];
    final localCash = ref.watch(cashInHandLocalProvider).value ?? const <CollectionRow>[];
    final totals = ref.watch(todayTotalsProvider).value ?? const DayTotals();
    final depositedToday = ref.watch(todayDepositedProvider).value ?? 0;
    final deposits = ref.watch(depositsProvider).value ?? const <DepositRow>[];
    final pending = [for (final x in deposits) if (depositStateOf(status: x.status, syncState: x.syncState) != DepositState.verified) x];
    final posted = [for (final x in deposits) if (depositStateOf(status: x.status, syncState: x.syncState) == DepositState.verified) x];
    final canDeposit = access.can(Perm.cashDepositRecord);
    final view = cashInHandView(server: d, local: local, localCash: localCash);
    final limit = local?.limit ?? 0;
    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(title: Text(l.depositScreenTitle)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s16, Space.screen, Space.s32),
          children: [
            if (depositWaiting) ...[
              InfoBanner(icon: Icons.lock_clock_rounded, tone: BannerTone.info, text: l.cashDepositWaitingLock),
              const SizedBox(height: Space.cardGap),
            ],
            if (d == null && !_loading) ...[
              InfoBanner(
                key: const Key('cash-in-hand-offline'),
                icon: _error == CashInHandError.offline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
                tone: BannerTone.info,
                text: _error == CashInHandError.offline ? l.cashInHandOffline : l.cashInHandServerFailed,
              ),
              const SizedBox(height: Space.cardGap),
            ],
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l.cashOnHand, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
                Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(f.money(view.onHandPoisha), key: const Key('cash-in-hand-total'), style: AppTheme.tabular(t.headlineMedium!).copyWith(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: Space.s8),
                  Text(l.boardCount(f.num(view.count)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                ]),
                if (limit > 0) ...[
                  const SizedBox(height: Space.s8),
                  ClipRRect(
                    borderRadius: const BorderRadius.all(Radius.circular(Radii.full)),
                    child: LinearProgressIndicator(value: (view.onHandPoisha / limit).clamp(0.0, 1.0), minHeight: 8, color: _meterColor(context, view.onHandPoisha, limit)),
                  ),
                  const SizedBox(height: Space.s4),
                  Text(l.cashLimit(f.money(limit)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                ],
                if (d != null && d.pendingDepositsPoisha > 0) ...[
                  const SizedBox(height: Space.s4),
                  Text(l.cashInHandPendingDeposits(f.money(d.pendingDepositsPoisha)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                ],
                if (d == null && _loading) ...[
                  const SizedBox(height: Space.s8),
                  const LinearProgressIndicator(),
                ],
                const SizedBox(height: Space.s12),
                const Divider(height: 1),
                const SizedBox(height: Space.s12),
                // Today in three plain numbers, side by side (tabular figures; they shrink rather than wrap).
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _Stat(statKey: 'deposit-today-cash', label: l.cashTodayCash, value: f.money(totals.cash))),
                  const SizedBox(width: Space.s8),
                  Expanded(child: _Stat(statKey: 'deposit-today-noncash', label: l.cashTodayMobile, value: f.money(totals.mobile))),
                  const SizedBox(width: Space.s8),
                  Expanded(child: _Stat(statKey: 'deposit-today-deposited', label: l.todayDepositedShort, value: f.money(depositedToday))),
                ]),
                if (canDeposit) ...[
                  const SizedBox(height: Space.s16),
                  FilledButton.icon(
                    key: const Key('deposit-open-sheet'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(Sizes.minTarget)),
                    onPressed: () => showDepositSheet(context),
                    icon: const Icon(Icons.savings_rounded),
                    label: Text(l.depositNow),
                  ),
                ],
              ]),
            ),
            if (view.unsentLocal.isNotEmpty) ...[
              const SizedBox(height: Space.cardGap),
              InfoBanner(icon: Icons.cloud_upload_outlined, tone: BannerTone.warning, text: l.cashInHandUnsent),
            ],
            // Deposits not posted in the ERP yet (FR-M-059): money rule — "pending in ERP" until posted.
            if (pending.isNotEmpty) ...[
              SectionHeader(l.depositPendingTitle, key: const Key('deposit-pending'), count: f.num(pending.length)),
              _DepositList(deposits: pending),
            ],
            if (posted.isNotEmpty) ...[
              SectionHeader(l.depositPostedTitle, key: const Key('deposit-posted'), count: f.num(posted.length)),
              _DepositList(deposits: posted.take(10).toList()),
            ],
            SectionHeader(l.cashInHandTitle, count: f.num(view.count)),
            if (view.isEmpty)
              EmptyState(icon: Icons.account_balance_wallet_outlined, title: l.cashInHandEmpty, body: '')
            else
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  for (var i = 0; i < view.localRows.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
                    _LocalTile(row: view.localRows[i], onChanged: _reloadQuietly, locked: depositWaiting || locked.contains(view.localRows[i].serverId)),
                  ],
                  for (var i = 0; i < view.serverItems.length; i++) ...[
                    if (i > 0 || view.localRows.isNotEmpty) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
                    _Tile(item: view.serverItems[i], lang: lang, onChanged: _load, locked: depositWaiting || locked.contains(view.serverItems[i].collectionId)),
                  ],
                ]),
              ),
            if (d != null && d.notListed > 0) ...[
              const SizedBox(height: Space.s12),
              Text(l.cashInHandMore(f.num(d.notListed)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
            ],
            // FR-M-059: mobile banking and bank money also stays in hand until the deposit; from this phone's copy.
            if (nonCash.isNotEmpty) ...[
              SectionHeader(l.cashInHandNonCashTitle, count: f.num(nonCash.length)),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  for (var i = 0; i < nonCash.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
                    _LocalTile(row: nonCash[i], onChanged: _reloadQuietly, locked: depositWaiting),
                  ],
                ]),
              ),
            ],
            const SizedBox(height: Space.s12),
            Text(l.cashInHandHow, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }

  Color _meterColor(BuildContext context, int onHand, int limit) {
    final sem = context.semanticColors;
    return switch (cashState(onHand, limit)) {
      CashState.exceeded => sem.danger.fg,
      CashState.warning => sem.warning.fg,
      CashState.ok => Theme.of(context).colorScheme.primary,
    };
  }
}

/// A small label over a tabular figure; the figure scales down instead of wrapping (font scale 1.3, 360 dp).
class _Stat extends StatelessWidget {
  const _Stat({required this.statKey, required this.label, required this.value});
  final String statKey;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: '$label $value',
      excludeSemantics: true,
      child: Column(key: Key(statKey), crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis),
        FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(value, maxLines: 1, style: AppTheme.tabular(t.titleSmall!))),
      ]),
    );
  }
}

class _DepositList extends StatelessWidget {
  const _DepositList({required this.deposits});
  final List<DepositRow> deposits;
  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.s16),
          child: Column(children: [
            for (var i = 0; i < deposits.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              DepositTile(deposits[i], key: ValueKey('deposit-${deposits[i].clientId}')),
            ],
          ]),
        ),
      );
}

/// What the cash-in-hand screen shows (FR-M-049), offline-first.
///
/// * The total is this phone's figure ([CashOnHand.onHand]: the last server figure + cash saved here and not
///   sent − deposits saved here and not sent). When the server's live list came back, its own total replaces
///   the cached server part, and what is still unsent on this phone is added on top.
/// * The list is the server's items plus every cash collection on this phone the server list does not have
///   (not sent yet, or sent but not in the list yet). With no server list, it is this phone's list alone.
class CashInHandView {
  const CashInHandView({required this.onHandPoisha, required this.localRows, required this.serverItems, required this.unsentLocal});
  final int onHandPoisha;
  final List<CollectionRow> localRows;
  final List<CashInHandItem> serverItems;
  final List<CollectionRow> unsentLocal;
  int get count => localRows.length + serverItems.length;
  bool get isEmpty => count == 0;
}

CashInHandView cashInHandView({required CashInHand? server, required CashOnHand? local, required List<CollectionRow> localCash}) {
  final unsent = [for (final r in localCash) if (r.serverId == null || r.syncState == 'queued' || r.syncState == 'sending') r];
  if (server == null) {
    return CashInHandView(onHandPoisha: local?.onHand ?? 0, localRows: localCash, serverItems: const [], unsentLocal: unsent);
  }
  final known = {for (final i in server.items) i.collectionId};
  final extra = [for (final r in localCash) if (r.serverId == null || !known.contains(r.serverId)) r];
  final notCounted = local == null ? 0 : local.onHand - local.serverOnHand;
  return CashInHandView(onHandPoisha: server.onHandPoisha + notCounted, localRows: extra, serverItems: server.items, unsentLocal: unsent);
}

class _Tile extends ConsumerWidget {
  const _Tile({required this.item, required this.lang, required this.onChanged, required this.locked});
  final CashInHandItem item;
  final String lang;
  final Future<void> Function() onChanged;

  /// Handed in by a deposit this phone has saved (FR-M-059): no change, no delete.
  final bool locked;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final id = item.customerId;
    // UX audit item 13 (FR-M-149): the customer's own name from this phone when it holds the customer; the server's
    // name (or code) only when it does not.
    final local = id == null ? null : ref.watch(customerProvider(id)).value;
    final name = local?.nameOf(lang) ?? item.nameOf(lang);
    final lines = [
      if (item.erpPlanId.isNotEmpty) l.cashInHandInvoice(item.erpPlanId),
      if (item.recordedAt != null) f.dateTime(item.recordedAt!),
    ];
    return ListTile(
      onTap: id == null ? null : () => context.push('/customers/$id'),
      minTileHeight: Sizes.row2,
      title: Text(name, key: const Key('cash-item-name'), style: t.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(lines.join(' · '), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
        // The whole receipt number, on two lines if it must: its end is what a staff member reads out (FR-M-149).
        Text(item.receiptNo, key: const Key('cash-item-receipt'), style: AppTheme.tabular(t.bodySmall!).copyWith(color: cs.onSurfaceVariant), maxLines: 2),
        if (item.partly) Text(l.cashInHandPartOf(f.money(item.amountPoisha)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        // One line at the end (the "left of" note sits under the receipt number): fits the tile at font scale 1.3.
        Text(f.money(item.inHandPoisha), style: AppTheme.tabular(t.titleMedium!)),
        // Until a deposit covers it, the cash can still be changed or deleted (FR-M-058).
        if (!item.partly && item.collectionId.isNotEmpty && !locked)
          _ActionsMenu(
            target: _Target(collectionId: item.collectionId, customerId: item.customerId ?? '', amountPoisha: item.amountPoisha, customerName: name),
            onChanged: onChanged,
          ),
      ]),
    );
  }
}

/// A mobile banking or bank collection still in hand, from this phone's copy (FR-M-059).
class _LocalTile extends ConsumerWidget {
  const _LocalTile({required this.row, required this.onChanged, required this.locked});
  final Future<void> Function() onChanged;
  final CollectionRow row;
  final bool locked;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final method = PaymentMethodX.fromWire(row.method);
    final serverId = row.serverId;
    return ListTile(
      onTap: () => context.push('/customers/${row.customerId}'),
      minTileHeight: Sizes.row2,
      leading: Icon(methodIcon(method), color: methodColor(method)),
      title: Text(row.customerName.isNotEmpty ? row.customerName : row.customerCode, style: t.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text([methodLabel(l, method), f.dateTime(row.recordedAt)].join(' · '), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(serverId == null ? l.cashInHandNotSent : row.receiptNo, style: AppTheme.tabular(t.bodySmall!).copyWith(color: cs.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis),
      ]),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(f.money(row.amountPoisha), style: AppTheme.tabular(t.titleMedium!)),
        // Until the deposit hands it in, it can be changed or deleted like cash (online, once sent).
        if (serverId != null && !locked)
          _ActionsMenu(target: _Target(collectionId: serverId, customerId: row.customerId, amountPoisha: row.amountPoisha, customerName: row.customerName), onChanged: onChanged),
      ]),
    );
  }
}

class _Target {
  const _Target({required this.collectionId, required this.customerId, required this.amountPoisha, required this.customerName});
  final String collectionId;
  final String customerId;
  final int amountPoisha;
  final String customerName;
}

/// Change / Delete of a collection still in hand (FR-M-058, any method since FR-M-059).
class _ActionsMenu extends ConsumerWidget {
  const _ActionsMenu({required this.target, required this.onChanged});
  final _Target target;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return PopupMenuButton<String>(
      tooltip: '',
      onSelected: (v) => v == 'edit' ? _edit(context, ref) : _delete(context, ref),
      itemBuilder: (_) => [
        PopupMenuItem(value: 'edit', child: ListTile(leading: const Icon(Icons.edit_rounded), title: Text(l.cashActionEdit), contentPadding: EdgeInsets.zero)),
        PopupMenuItem(value: 'delete', child: ListTile(leading: const Icon(Icons.delete_outline_rounded), title: Text(l.cashActionDelete), contentPadding: EdgeInsets.zero)),
      ],
    );
  }

  void _say(BuildContext context, CashActionError? e) {
    final l = AppLocalizations.of(context);
    if (e == null) return showAppSnack(context, l.cashActionDone, icon: Icons.check_circle_rounded);
    final text = switch (e) {
      CashActionError.offline => l.cashActionOffline,
      CashActionError.covered => l.cashActionCovered,
      CashActionError.notEditable => l.cashActionNotEditable,
      CashActionError.posted => l.cashActionPosted,
      CashActionError.busy => l.cashActionBusy,
      CashActionError.notAllowed => l.cashActionNotAllowed,
      CashActionError.failed => l.cashActionFailed,
    };
    showAppSnack(context, text, icon: Icons.error_outline_rounded);
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final amount = TextEditingController(text: target.amountPoisha % 100 == 0 ? '${target.amountPoisha ~/ 100}' : (target.amountPoisha / 100).toStringAsFixed(2));
    final note = TextEditingController();
    final payer = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.cashEditTitle),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l.cashEditAmount)),
            const SizedBox(height: Space.s12),
            TextField(controller: payer, decoration: InputDecoration(labelText: l.cashEditPayer)),
            const SizedBox(height: Space.s12),
            TextField(controller: note, decoration: InputDecoration(labelText: l.cashEditNote)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.actionCancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.cashEditSave)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final poisha = parseMoneyInput(amount.text);
    final changed = poisha != null && poisha > 0 && poisha != target.amountPoisha ? poisha : null;
    final n = note.text.trim().isEmpty ? null : note.text.trim();
    final p = payer.text.trim().isEmpty ? null : payer.text.trim();
    if (changed == null && n == null && p == null) return;
    final err = await ref.read(cashActionsServiceProvider).edit(target.collectionId, customerId: target.customerId, oldAmountPoisha: target.amountPoisha, amountPoisha: changed, note: n, payerName: p);
    if (!context.mounted) return;
    _say(context, err);
    if (err == null) await onChanged();
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final f = ref.read(fmtProvider);
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.cashDeleteTitle),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.cashDeleteBody(f.money(target.amountPoisha), target.customerName)),
          const SizedBox(height: Space.s12),
          TextField(controller: reason, decoration: InputDecoration(labelText: l.cashDeleteReason)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.actionCancel)),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error, foregroundColor: Theme.of(c).colorScheme.onError), onPressed: () => Navigator.pop(c, true), child: Text(l.cashDeleteConfirm)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await ref.read(cashActionsServiceProvider).withdraw(target.collectionId, customerId: target.customerId, amountPoisha: target.amountPoisha, reason: reason.text.trim().isEmpty ? null : reason.text.trim());
    if (!context.mounted) return;
    _say(context, err);
    if (err == null) await onChanged();
  }
}
