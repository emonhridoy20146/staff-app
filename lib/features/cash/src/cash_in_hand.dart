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
import 'cash.dart' show unsentDepositProvider;
import 'cash_actions.dart';
import 'cash_in_hand_data.dart';

/// "কোন আদায়ের টাকা হাতে আছে" (FR-M-049): the collections behind my cash on
/// hand, each with its customer, invoice and receipt. A tap opens the
/// customer.
class CashInHandScreen extends ConsumerStatefulWidget {
  const CashInHandScreen({super.key});
  @override
  ConsumerState<CashInHandScreen> createState() => _CashInHandScreenState();
}

class _CashInHandScreenState extends ConsumerState<CashInHandScreen> {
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final d = _data;
    // Offline-first (FR-M-049, owner report 2026-12-03): the total and the list come from this phone first.
    // The server's list, when it can be had, adds what this phone does not hold (e.g. from another device).
    final local = ref.watch(cashOnHandProvider).value;
    // FR-M-059: a deposit saved here and not sent yet locks everything in hand; so does a deposit per line.
    final depositWaiting = ref.watch(unsentDepositProvider).value ?? false;
    final locked = ref.watch(depositLockedIdsProvider).value ?? const <String>{};
    final nonCash = ref.watch(nonCashInHandProvider).value ?? const <CollectionRow>[];
    final localCash = ref.watch(cashInHandLocalProvider).value ?? const <CollectionRow>[];
    final view = cashInHandView(server: d, local: local, localCash: localCash);
    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(title: Text(l.cashInHandTitle)),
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
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.cashOnHand, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
                Text(f.money(view.onHandPoisha), key: const Key('cash-in-hand-total'), style: AppTheme.tabular(t.headlineMedium!)),
                Text(l.boardCount(f.num(view.count)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                if (d != null && d.pendingDepositsPoisha > 0) ...[
                  const SizedBox(height: Space.s8),
                  Text(l.cashInHandPendingDeposits(f.money(d.pendingDepositsPoisha)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                ],
                if (d == null && _loading) ...[
                  const SizedBox(height: Space.s8),
                  const LinearProgressIndicator(),
                ],
              ]),
            ),
            if (view.unsentLocal.isNotEmpty) ...[
              const SizedBox(height: Space.cardGap),
              InfoBanner(icon: Icons.cloud_upload_outlined, tone: BannerTone.warning, text: l.cashInHandUnsent),
            ],
            const SizedBox(height: Space.cardGap),
            if (view.isEmpty)
              EmptyState(icon: Icons.account_balance_wallet_outlined, title: l.cashInHandEmpty, body: '')
            else
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  for (var i = 0; i < view.localRows.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
                    _LocalTile(row: view.localRows[i], locked: depositWaiting || locked.contains(view.localRows[i].serverId)),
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
                    _LocalTile(row: nonCash[i], locked: depositWaiting),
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
    final lines = [
      if (item.erpPlanId.isNotEmpty) l.cashInHandInvoice(item.erpPlanId),
      if (item.recordedAt != null) f.dateTime(item.recordedAt!),
    ];
    return ListTile(
      onTap: id == null ? null : () => context.push('/customers/$id'),
      minTileHeight: Sizes.row2,
      title: Text(item.nameOf(lang), style: t.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(lines.join(' · '), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(item.receiptNo, style: AppTheme.tabular(t.bodySmall!).copyWith(color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
          Text(f.money(item.inHandPoisha), style: AppTheme.tabular(t.titleMedium!)),
          if (item.partly) Text(l.cashInHandPartOf(f.money(item.amountPoisha)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
        ]),
        // Until a deposit covers it, the cash can still be changed or deleted (FR-M-058).
        if (!item.partly && item.collectionId.isNotEmpty && !locked)
          _ActionsMenu(
            target: _Target(collectionId: item.collectionId, customerId: item.customerId ?? '', amountPoisha: item.amountPoisha, customerName: item.nameOf(lang)),
            onChanged: onChanged,
          ),
      ]),
    );
  }
}

/// A mobile banking or bank collection still in hand, from this phone's copy (FR-M-059).
class _LocalTile extends ConsumerWidget {
  const _LocalTile({required this.row, required this.locked});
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
          _ActionsMenu(target: _Target(collectionId: serverId, customerId: row.customerId, amountPoisha: row.amountPoisha, customerName: row.customerName), onChanged: () async {}),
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
