import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/sync/outbox.dart' show moneyMutationEntities;
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../visits/visits.dart' show isVisitPhotoLink;
import 'sync_centre.dart' show syncEntityIcon, syncEntityLabel;

/// Every item not sent yet or refused, oldest first (FR-M-111).
final unsentRowsProvider = StreamProvider<List<OutboxRow>>((ref) => ref.watch(outboxReaderProvider).watchUnsentRows());

/// The customer an item is about, from this phone's copy: `name · code`, or null.
final _customerLabelProvider = FutureProvider.family<String?, String>((ref, serverId) async {
  final db = ref.watch(databaseProvider);
  final c = await (db.select(db.customers)..where((t) => t.serverId.equals(serverId))).getSingleOrNull();
  if (c == null) return null;
  return '${c.nameBn} · ${c.code}';
});

/// What an item waits for (its `dependsOn`), any state.
final _dependsOnProvider = FutureProvider.family<List<OutboxRow>, String>((ref, json) {
  final ids = [for (final x in (jsonDecode(json) as List)) x as String];
  return ref.watch(outboxReaderProvider).byIds(ids);
});

String syncStateLabel(AppLocalizations l, String state) => switch (state) {
      'held' => l.syncStateHeld,
      'pending' => l.syncStatePending,
      'sending' => l.syncStateSending,
      'failed' => l.syncStateFailed,
      _ => l.syncStateDone,
    };

/// Opens the list of every waiting or refused item of [entity] (FR-M-111).
Future<void> showSyncEntityItems(BuildContext context, String entity) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EntityItemsSheet(entity: entity),
    );

/// Opens everything this phone holds about one item (FR-M-111).
Future<void> showSyncItemDetail(BuildContext context, OutboxRow row) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DetailSheet(mutationId: row.mutationId, initial: row),
    );

/// One line of the item's own summary: the customer when the payload names one.
String? _customerIdOf(OutboxRow row) {
  final p = _payload(row);
  final id = p['customerId'];
  return id is String && id.isNotEmpty ? id : null;
}

Map<String, Object?> _payload(OutboxRow row) {
  try {
    final d = jsonDecode(row.payloadJson);
    return d is Map<String, Object?> ? d : {'value': d};
  } on FormatException {
    return {'value': row.payloadJson};
  }
}

/// The payload as flat `path → text` lines, money and times in words (FR-M-111).
List<(String, String)> flattenPayload(Object? value, Fmt f, [String path = '']) {
  if (value is Map) {
    return [
      for (final e in value.entries) ...flattenPayload(e.value, f, path.isEmpty ? '${e.key}' : '$path.${e.key}'),
    ];
  }
  if (value is List) {
    if (value.isEmpty) return [(path, '—')];
    return [for (var i = 0; i < value.length; i++) ...flattenPayload(value[i], f, '$path[${i + 1}]')];
  }
  return [(path, _valueText(path, value, f))];
}

final _isoTime = RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}');

String _valueText(String path, Object? v, Fmt f) {
  if (v == null) return '—';
  if (v is int && path.toLowerCase().endsWith('poisha')) return f.money(v);
  if (v is String && _isoTime.hasMatch(v)) {
    final t = DateTime.tryParse(v);
    if (t != null) return f.dateTime(t.toUtc());
  }
  final s = '$v';
  // A long value (a signature, a path) is cut so the sheet stays readable; the ID line keeps the full key.
  return s.length > 300 ? '${s.substring(0, 300)}…' : s;
}

class _EntityItemsSheet extends ConsumerWidget {
  const _EntityItemsSheet({required this.entity});
  final String entity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final rows = [for (final r in ref.watch(unsentRowsProvider).value ?? const <OutboxRow>[]) if (r.entity == entity) r];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s32),
        children: [
          Row(children: [
            Icon(syncEntityIcon(entity)),
            const SizedBox(width: Space.s12),
            Expanded(child: Text(syncEntityLabel(l, entity), style: t.titleLarge)),
            Text(f.num(rows.length), style: t.titleLarge),
          ]),
          const SizedBox(height: Space.s4),
          Text(l.syncTapForDetail, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: Space.s12),
          if (rows.isEmpty)
            ListTile(leading: Icon(Icons.cloud_done_rounded, color: cs.primary), title: Text(l.syncNothingWaiting))
          else
            for (final r in rows) _ItemTile(row: r),
        ],
      ),
    );
  }
}

class _ItemTile extends ConsumerWidget {
  const _ItemTile({required this.row});
  final OutboxRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final customerId = _customerIdOf(row);
    final who = customerId == null ? null : ref.watch(_customerLabelProvider(customerId)).value;
    final failed = row.state == 'failed';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minTileHeight: Sizes.row2,
      onTap: () => showSyncItemDetail(context, row),
      title: Text(who ?? syncEntityLabel(l, row.entity, op: row.op), style: t.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${f.dateTime(row.createdAt)} · ${syncStateLabel(l, row.state)}',
        style: t.bodySmall!.copyWith(color: failed ? cs.error : cs.onSurfaceVariant),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _DetailSheet extends ConsumerWidget {
  const _DetailSheet({required this.mutationId, required this.initial});
  final String mutationId;
  final OutboxRow initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    // Follows the live row: a retry or a send while the sheet is open shows at once.
    final live = (ref.watch(unsentRowsProvider).value ?? const <OutboxRow>[]).where((r) => r.mutationId == mutationId);
    final row = live.isEmpty ? initial : live.first;
    final gone = live.isEmpty;
    final state = gone ? 'done' : row.state;
    final customerId = _customerIdOf(row);
    final who = customerId == null ? null : ref.watch(_customerLabelProvider(customerId)).value;
    final deps = ref.watch(_dependsOnProvider(row.dependsOnJson)).value ?? const <OutboxRow>[];
    final failed = state == 'failed';
    final money = moneyMutationEntities.contains(row.entity);
    final lines = flattenPayload(_payload(row), f);

    Widget field(String label, String value, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.s4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 120, child: Text(label, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant))),
            const SizedBox(width: Space.s8),
            Expanded(child: SelectableText(value, style: t.bodyMedium!.copyWith(color: color))),
          ]),
        );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s32),
        children: [
          Row(children: [
            Icon(syncEntityIcon(row.entity), color: failed ? cs.error : null),
            const SizedBox(width: Space.s12),
            Expanded(child: Text(syncEntityLabel(l, row.entity, op: row.op), style: t.titleLarge)),
          ]),
          const SizedBox(height: Space.s4),
          Text(l.syncDetailTitle, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: Space.s12),
          // FR-M-112: a photo link an older build sent as a visit; the visit itself is on the server.
          if (failed && isVisitPhotoLink(row.entity, row.op)) ...[
            InfoBanner(icon: Icons.info_outline_rounded, text: l.syncVisitPhotoNote),
            const SizedBox(height: Space.s12),
          ],
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              field(l.syncDetailState, syncStateLabel(l, state), color: failed ? cs.error : null),
              if (who != null) field(l.syncDetailCustomer, who),
              field(l.syncDetailSaved, f.dateTime(row.createdAt)),
              field(l.syncDetailAttempts, f.num(row.attempts)),
              if (!gone && state != 'failed')
                field(l.syncDetailNextTry, row.nextAttemptAt == null ? l.syncDetailNextTryNow : f.dateTime(row.nextAttemptAt!)),
              field(l.syncDetailError, row.lastError ?? l.syncDetailNone, color: row.lastError == null ? null : cs.error),
              if (deps.isNotEmpty)
                field(l.syncDetailWaitsFor, [for (final d in deps) '${syncEntityLabel(l, d.entity)} · ${syncStateLabel(l, d.state)}'].join('\n')),
              field(l.syncDetailOp, row.op),
              field(l.syncDetailId, row.mutationId),
            ]),
          ),
          SectionHeader(l.syncDetailData),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (k, v) in lines) field(k, v)]),
          ),
          const SizedBox(height: Space.s16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(Sizes.minTarget)),
            onPressed: () => Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert({
              'entity': row.entity,
              'op': row.op,
              'state': state,
              'mutationId': row.mutationId,
              'createdAt': row.createdAt.toUtc().toIso8601String(),
              'attempts': row.attempts,
              'lastError': row.lastError,
              'payload': _payload(row),
            }))),
            icon: const Icon(Icons.copy_rounded),
            label: Text(l.syncDetailCopy),
          ),
          if (failed) ...[
            const SizedBox(height: Space.s12),
            // A refused deposit is not sent again as it was (FR-M-059): its card offers a new deposit.
            if (row.entity != 'deposit')
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(Sizes.minTarget)),
              onPressed: () {
                unawaited(ref.read(syncEngineProvider).retryFailed(row.mutationId));
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l.actionRetry),
            ),
            const SizedBox(height: Space.s12),
            if (money)
              Row(children: [
                Icon(Icons.lock_rounded, size: 18, color: cs.onSurfaceVariant),
                const SizedBox(width: Space.s8),
                Expanded(child: Text(l.syncDiscardMoneyLocked, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant))),
              ])
            else
              DiscardButton(row: row, closeSheet: true),
          ],
        ],
      ),
    );
  }
}

/// Deletes a refused, non-money item after a confirm (FR-M-111, ADR-M62).
class DiscardButton extends ConsumerWidget {
  const DiscardButton({super.key, required this.row, this.closeSheet = false, this.compact = false});
  final OutboxRow row;
  final bool closeSheet;
  final bool compact;

  Future<void> _discard(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.syncDiscardTitle),
        content: Text(l.syncDiscardBody(syncEntityLabel(l, row.entity, op: row.op))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.actionCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error, foregroundColor: Theme.of(c).colorScheme.onError),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.syncDiscardConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final done = await ref.read(syncEngineProvider).discardFailed(row.mutationId);
    if (!context.mounted) return;
    if (closeSheet) Navigator.of(context).pop();
    if (done) showAppSnack(context, l.syncDiscardDone);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    if (compact) {
      return TextButton(
        style: TextButton.styleFrom(foregroundColor: cs.error),
        onPressed: () => _discard(context, ref),
        child: Text(l.syncDiscardAction),
      );
    }
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(foregroundColor: cs.error, minimumSize: const Size.fromHeight(Sizes.minTarget)),
      onPressed: () => _discard(context, ref),
      icon: const Icon(Icons.delete_outline_rounded),
      label: Text(l.syncDiscardAction),
    );
  }
}
