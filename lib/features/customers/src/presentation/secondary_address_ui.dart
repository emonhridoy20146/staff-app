import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/api/field_api.dart';
import '../../../../core/permissions/permission_service.dart';
import '../../../../core/settings/ui_prefs.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/ui/common.dart';
import '../../../../l10n/app_localizations.dart';
import '../domain/customer.dart';
import '../domain/promise_cycle.dart' show PersonRef;
import '../domain/secondary_address.dart';
import '../secondary_address_service.dart';

/// "Name · code" of a person, or the name alone.
String _person(PersonRef p) => p.branchCode == null ? p.name : '${p.name} · ${p.branchCode}';

/// What a change or request is, in a few words ("নতুন ঠিকানার অনুরোধ", "মুছে ফেলার অনুরোধ", "যোগ", …).
String addressChangeKindLabel(AppLocalizations l, AddressChange c) => switch ((c.kind, c.mode)) {
      ('remove', 'direct') => l.addrKindRemovedByOffice,
      ('remove', _) => l.addrKindRemoveRequest,
      ('set', _) || (_, 'add') => l.addrKindAdded,
      (_, 'direct') => l.addrKindSetByOffice,
      _ => c.offlineConflict ? l.addrKindConflictRequest : l.addrKindEditRequest,
    };

String addressStatusLabel(AppLocalizations l, String s) => switch (s) {
      'applied' => l.addrStatusApplied,
      'pending' => l.addrStatusPending,
      'approved' => l.addrStatusApproved,
      'rejected' => l.addrStatusRejected,
      'superseded' => l.addrStatusSuperseded,
      _ => s,
    };

AppStatus _statusTone(String s) => switch (s) {
      'approved' || 'applied' => AppStatus.paid,
      'rejected' => AppStatus.overdue,
      'pending' => AppStatus.dueToday,
      _ => AppStatus.pending,
    };

/// A small label chip in a status colour.
class _Chip extends StatelessWidget {
  const _Chip(this.text, {required this.status, this.icon});
  final String text;
  final AppStatus status;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final st = context.statusColors.of(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: 2),
      decoration: BoxDecoration(color: st.bg, borderRadius: Radii.brSm),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: st.fg), const SizedBox(width: Space.s4)],
        Flexible(child: Text(text, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: st.fg, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

/// The ERP / second-address label in front of an address.
class _SourceLabel extends StatelessWidget {
  const _SourceLabel(this.text, {required this.erp});
  final String text;
  final bool erp;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: 1),
      decoration: BoxDecoration(color: erp ? cs.surfaceContainerHighest : cs.secondaryContainer, borderRadius: Radii.brSm),
      child: Text(text, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: erp ? cs.onSurfaceVariant : cs.onSecondaryContainer, fontWeight: FontWeight.w700)),
    );
  }
}

/// The customer page's addresses (FR-M-101): the ERP address (labelled, never changed here), its detail line, the
/// second address with who added or changed it, the open request, and the actions the user may take.
class CustomerAddresses extends ConsumerWidget {
  const CustomerAddresses({super.key, required this.customer});
  final Customer customer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final access = ref.watch(accessProvider);
    final second = customer.secondaryAddress;
    final pending = customer.secondaryAddressPending;
    final manage = access.can(Perm.customerAddressManage);
    final actions = addressActions(current: second, pending: pending, canRequest: access.can(Perm.customerAddressRequest) && !manage);

    Widget line({required Widget label, required Widget body, Widget? trailing}) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.only(top: 2), child: Icon(Icons.place_rounded, size: 20, color: cs.onSurfaceVariant)),
            const SizedBox(width: Space.s8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [label, const SizedBox(height: 2), body])),
            ?trailing,
          ],
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // Always shown, so a customer without an address in the ERP says so instead of a lone icon.
      line(
        label: Semantics(label: l.addrErpLabelLong, child: ExcludeSemantics(child: _SourceLabel(l.addrErpLabel, erp: true))),
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            customer.address ?? l.detailNoAddress,
            key: const Key('detail-address'),
            style: customer.address == null ? t.bodyMedium!.copyWith(color: cs.onSurfaceVariant, fontStyle: FontStyle.italic) : t.bodyMedium,
          ),
          if (customer.detailedAddress != null) Text(customer.detailedAddress!, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
        ]),
        trailing: customer.distanceM == null ? null : Text(f.distance(customer.distanceM!), style: t.labelMedium!.copyWith(color: cs.onSurfaceVariant)),
      ),
      if (second != null) ...[
        const SizedBox(height: Space.s12),
        // Own bordered card (owner 2026-12-05): the second address must not read as faint text.
        Container(
          key: const Key('detail-secondary-card'),
          width: double.infinity,
          padding: const EdgeInsets.all(Space.s12),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border.all(color: cs.outline),
            borderRadius: Radii.brMd,
          ),
          child: line(
          label: Wrap(spacing: Space.s8, runSpacing: Space.s4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            _SourceLabel(l.addrSecondaryLabel, erp: false),
            if (second.local) _Chip(l.addrWaitingSend, status: AppStatus.pending, icon: Icons.cloud_upload_rounded),
            if (pending != null) _Chip(l.addrPendingChip, status: AppStatus.dueToday, icon: Icons.hourglass_top_rounded),
          ]),
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(second.text, key: const Key('detail-secondary-address'), style: t.bodyLarge),
            if (second.by != null)
              Text(
                [
                  second.updatedBy != null ? l.addrChangedBy(_person(second.by!)) : l.addrAddedBy(_person(second.by!)),
                  if (second.fromOffice) l.addrOffice,
                  if (second.at != null) f.dateTime(second.at!),
                ].join(' · '),
                key: const Key('detail-secondary-by'),
                style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
              ),
          ]),
          ),
        ),
      ],
      if (pending != null) ...[
        const SizedBox(height: Space.s8),
        _PendingCard(pending: pending, showChip: second == null),
      ],
      if (actions.isNotEmpty || manage || second != null || pending != null) ...[
        const SizedBox(height: Space.s4),
        Wrap(spacing: Space.s4, runSpacing: 0, children: [
          if (actions.contains(AddressAction.add))
            TextButton.icon(
              key: const Key('address-add'),
              onPressed: () => showAddressSheet(context, customer: customer, mode: AddressSheetMode.add),
              icon: const Icon(Icons.add_home_rounded),
              label: Text(l.addrAdd),
            ),
          if (actions.contains(AddressAction.requestEdit))
            TextButton.icon(
              key: const Key('address-request-edit'),
              onPressed: () => showAddressSheet(context, customer: customer, mode: AddressSheetMode.requestEdit),
              icon: const Icon(Icons.edit_location_alt_rounded),
              label: Text(l.addrRequestEdit),
            ),
          if (actions.contains(AddressAction.requestRemove))
            TextButton.icon(
              key: const Key('address-request-remove'),
              onPressed: () => showAddressSheet(context, customer: customer, mode: AddressSheetMode.requestRemove),
              icon: const Icon(Icons.wrong_location_rounded),
              label: Text(l.addrRequestRemove),
            ),
          if (manage)
            TextButton.icon(
              key: const Key('address-direct-edit'),
              onPressed: () => showAddressSheet(context, customer: customer, mode: AddressSheetMode.directEdit),
              icon: Icon(second == null ? Icons.add_home_rounded : Icons.edit_location_alt_rounded),
              label: Text(second == null ? l.addrAdd : l.addrEditDirect),
            ),
          if (manage && second != null)
            TextButton.icon(
              key: const Key('address-direct-remove'),
              onPressed: () => showAddressSheet(context, customer: customer, mode: AddressSheetMode.directRemove),
              icon: const Icon(Icons.wrong_location_rounded),
              label: Text(l.addrRemoveDirect),
            ),
          if (second != null || pending != null)
            TextButton.icon(
              key: const Key('address-history'),
              onPressed: () => context.push('/customers/${customer.id}/address-history'),
              icon: const Icon(Icons.history_rounded),
              label: Text(l.addrHistory),
            ),
        ]),
      ],
    ]);
  }
}

/// The open request under the address: what was asked, who asked and why.
class _PendingCard extends ConsumerWidget {
  const _PendingCard({required this.pending, required this.showChip});
  final SecondaryAddressPending pending;
  final bool showChip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final st = context.statusColors.of(AppStatus.dueToday);
    return Container(
      key: const Key('detail-address-pending'),
      padding: const EdgeInsets.all(Space.s12),
      decoration: BoxDecoration(color: st.bg, borderRadius: Radii.brMd),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(pending.local ? Icons.cloud_upload_rounded : Icons.hourglass_top_rounded, size: 18, color: st.fg),
          const SizedBox(width: Space.s8),
          Expanded(child: Text(pending.local ? l.addrRequestWaitingSend : l.addrPendingChip, style: t.labelLarge!.copyWith(color: st.fg))),
        ]),
        const SizedBox(height: Space.s4),
        Text(pending.remove ? l.addrPendingRemove : l.addrPendingEdit(pending.text ?? ''), style: t.bodyMedium!.copyWith(color: st.fg)),
        if (pending.offlineConflict)
          Text(l.addrOfflineConflict, key: const Key('detail-address-conflict'), style: t.bodySmall!.copyWith(color: st.fg))
        else if (pending.reason.isNotEmpty)
          Text(l.addrReasonIs(pending.reason), style: t.bodySmall!.copyWith(color: st.fg)),
        if (pending.requestedBy != null)
          Text([_person(pending.requestedBy!), if (pending.requestedAt != null) f.dateTime(pending.requestedAt!)].join(' · '), style: t.bodySmall!.copyWith(color: st.fg)),
      ]),
    );
  }
}

/// The second address under a list row (list, search, map sheet, pickers): one line, only when there is one.
class SecondaryAddressLine extends StatelessWidget {
  const SecondaryAddressLine({super.key, required this.customer});
  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final a = customer.secondaryAddress;
    if (a == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final waiting = customer.secondaryAddressPending != null;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Semantics(
        label: '${l.addrSecondaryLabel}: ${a.text}${waiting ? ', ${l.addrPendingChip}' : ''}',
        child: ExcludeSemantics(
          child: Row(children: [
            Icon(Icons.home_work_rounded, size: 14, color: cs.onSurfaceVariant),
            const SizedBox(width: Space.s4),
            Expanded(
              child: Text(
                a.text,
                key: ValueKey('row-secondary-${customer.id}'),
                style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (waiting) ...[const SizedBox(width: Space.s4), Icon(Icons.hourglass_top_rounded, size: 14, color: context.statusColors.of(AppStatus.dueToday).fg)],
          ]),
        ),
      ),
    );
  }
}

enum AddressSheetMode { add, requestEdit, requestRemove, directEdit, directRemove }

Future<void> showAddressSheet(BuildContext context, {required Customer customer, required AddressSheetMode mode}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AddressSheet(customer: customer, mode: mode),
    );

class _AddressSheet extends ConsumerStatefulWidget {
  const _AddressSheet({required this.customer, required this.mode});
  final Customer customer;
  final AddressSheetMode mode;
  @override
  ConsumerState<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends ConsumerState<_AddressSheet> {
  late final _text = TextEditingController(text: widget.mode == AddressSheetMode.requestEdit || widget.mode == AddressSheetMode.directEdit ? widget.customer.secondaryAddress?.text ?? '' : '');
  final _reason = TextEditingController();
  bool _tried = false;
  bool _saving = false;

  AddressSheetMode get _mode => widget.mode;
  bool get _hasText => _mode != AddressSheetMode.requestRemove && _mode != AddressSheetMode.directRemove;
  bool get _needsReason =>
      _mode == AddressSheetMode.requestEdit ||
      _mode == AddressSheetMode.requestRemove ||
      _mode == AddressSheetMode.directRemove ||
      (_mode == AddressSheetMode.directEdit && widget.customer.secondaryAddress != null);

  @override
  void dispose() {
    _text.dispose();
    _reason.dispose();
    super.dispose();
  }

  String? _textError(AppLocalizations l) {
    if (!_hasText || !_tried) return null;
    if ((_mode == AddressSheetMode.requestEdit || _mode == AddressSheetMode.directEdit) && normalizeAddressText(_text.text) == widget.customer.secondaryAddress?.text) {
      return l.addrErrSame;
    }
    return switch (checkAddressText(_text.text)) {
      AddressTextError.empty => l.addrErrEmpty,
      AddressTextError.tooLong => l.addrErrTooLong('$secondaryAddressMax'),
      null => null,
    };
  }

  String? _reasonError(AppLocalizations l) {
    if (!_needsReason || !_tried) return null;
    return switch (checkAddressReason(_reason.text)) {
      AddressReasonError.tooShort => l.addrErrReasonShort('$addressReasonMin'),
      AddressReasonError.tooLong => l.addrErrReasonLong('$addressReasonMax'),
      null => null,
    };
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    setState(() => _tried = true);
    if (_textError(l) != null || _reasonError(l) != null) return;
    if (_mode == AddressSheetMode.directEdit && normalizeAddressText(_text.text) == widget.customer.secondaryAddress?.text) {
      setState(() => _tried = true);
      return;
    }
    setState(() => _saving = true);
    final svc = ref.read(secondaryAddressServiceProvider);
    final id = widget.customer.id;
    final reason = _needsReason ? _reason.text : null;
    String? message;
    switch (_mode) {
      case AddressSheetMode.add:
        message = await svc.add(customerId: id, text: _text.text) ? l.addrSaved : l.errorGeneric;
      case AddressSheetMode.requestEdit:
        message = await svc.request(customerId: id, text: _text.text, reason: reason!) ? l.addrRequested : l.errorGeneric;
      case AddressSheetMode.requestRemove:
        message = await svc.request(customerId: id, reason: reason!) ? l.addrRequested : l.errorGeneric;
      case AddressSheetMode.directEdit:
        final adding = widget.customer.secondaryAddress == null;
        message = await svc.manage(customerId: id, text: _text.text, reason: reason) ? (adding ? l.addrSaved : l.addrChanged) : l.errorGeneric;
      case AddressSheetMode.directRemove:
        message = await svc.manage(customerId: id, reason: reason) ? l.addrRemoved : l.errorGeneric;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final failed = message == l.errorGeneric;
    if (failed) {
      setState(() => _saving = false);
    } else {
      Navigator.of(context).pop();
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final (title, note, button) = switch (_mode) {
      AddressSheetMode.add => (l.addrAddTitle, l.addrAddNote, l.actionSave),
      AddressSheetMode.requestEdit => (l.addrRequestEditTitle, l.addrRequestNote, l.addrSendRequest),
      AddressSheetMode.requestRemove => (l.addrRequestRemoveTitle, l.addrRequestNote, l.addrSendRequest),
      AddressSheetMode.directEdit => (widget.customer.secondaryAddress == null ? l.addrAddTitle : l.addrEditDirectTitle, l.addrDirectNote, l.actionSave),
      AddressSheetMode.directRemove => (l.addrRemoveDirectTitle, l.addrDirectNote, l.addrRemoveDirect),
    };
    final current = widget.customer.secondaryAddress;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.screen, Space.s16, Space.screen, Space.s24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: t.titleLarge),
          const SizedBox(height: Space.s4),
          Text(note, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: Space.s12),
          if (widget.customer.address != null) Text('${l.addrErpLabel}: ${widget.customer.address}', style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
          if (current != null && !_hasText) Text('${l.addrSecondaryLabel}: ${current.text}', key: const Key('address-sheet-current'), style: t.bodyMedium),
          const SizedBox(height: Space.s12),
          if (_hasText)
            TextField(
              key: const Key('address-text'),
              controller: _text,
              minLines: 2,
              maxLines: 4,
              maxLength: secondaryAddressMax,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: l.addrSecondaryLabel, errorText: _textError(l), border: const OutlineInputBorder()),
              onChanged: (_) => _tried ? setState(() {}) : null,
            ),
          if (_needsReason) ...[
            const SizedBox(height: Space.s8),
            TextField(
              key: const Key('address-reason'),
              controller: _reason,
              minLines: 1,
              maxLines: 3,
              maxLength: addressReasonMax,
              decoration: InputDecoration(labelText: l.addrReasonLabel, errorText: _reasonError(l), border: const OutlineInputBorder()),
              onChanged: (_) => _tried ? setState(() {}) : null,
            ),
          ],
          const SizedBox(height: Space.s12),
          FilledButton(
            key: const Key('address-save'),
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(Sizes.primaryButton),
              backgroundColor: _mode == AddressSheetMode.directRemove ? cs.error : null,
              foregroundColor: _mode == AddressSheetMode.directRemove ? cs.onError : null,
            ),
            child: Text(button),
          ),
        ]),
      ),
    );
  }
}

/// Every change of a customer's second address (online; FR-M-101): adds, requests with their decision, office
/// changes, newest first. Offline it says history needs internet and the customer page keeps what the phone has.
class AddressHistoryScreen extends ConsumerWidget {
  const AddressHistoryScreen({super.key, required this.customerId});
  final String customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final value = ref.watch(addressHistoryProvider(customerId));
    return Scaffold(
      appBar: AppBar(title: Text(l.addrHistory)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(addressHistoryProvider(customerId).future).then((_) {}, onError: (_) {}),
        child: value.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(Space.screen), children: [
            InfoBanner(
              key: const Key('address-history-error'),
              icon: e is ApiException && e.isNetwork ? Icons.cloud_off_rounded : Icons.error_outline_rounded,
              tone: BannerTone.warning,
              text: e is ApiException && e.isNetwork ? l.addrHistoryOffline : l.errorGeneric,
              onTap: () => ref.invalidate(addressHistoryProvider(customerId)),
            ),
          ]),
          data: (items) => items.isEmpty
              ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: [EmptyState(icon: Icons.history_rounded, title: l.addrHistory, body: l.addrHistoryEmpty)])
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s32),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.cardGap),
                  itemBuilder: (_, i) {
                    final c = items[i];
                    return Card(
                      key: ValueKey('address-history-${c.id}'),
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(Space.s12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(child: Text(addressChangeKindLabel(l, c), style: t.titleSmall)),
                            _Chip(addressStatusLabel(l, c.status), status: _statusTone(c.status)),
                          ]),
                          if (c.text != null) ...[const SizedBox(height: Space.s4), Text(c.text!, style: t.bodyMedium)],
                          if (c.previousText != null) Text(l.addrPrevious(c.previousText!), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                          if (c.offlineConflict)
                            Text(l.addrOfflineConflictShort, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant))
                          else if (c.reason != null && c.reason!.isNotEmpty)
                            Text(l.addrReasonIs(c.reason!), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                          const SizedBox(height: Space.s4),
                          Text(
                            [if (c.requestedBy != null) _person(c.requestedBy!), if (c.source == 'office') l.addrOffice, if (c.requestedAt != null) f.dateTime(c.requestedAt!)].join(' · '),
                            style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                          ),
                          if (c.decidedBy != null)
                            Text(
                              [l.addrDecidedBy(_person(c.decidedBy!)), if (c.decidedAt != null) f.dateTime(c.decidedAt!), if (c.decisionReason != null && c.decisionReason!.isNotEmpty) c.decisionReason!].join(' · '),
                              style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                            ),
                        ]),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
