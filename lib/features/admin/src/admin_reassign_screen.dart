import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_actions.dart';
import 'admin_domain.dart' show AdminResult;
import 'admin_ops_data.dart' show adminStaffProvider, filterStaff;
import 'admin_ops_domain.dart' show StaffUser;
import 'admin_ops_screens.dart' show AdminGate, RowsCard, emptyLine;
import 'admin_reassign_data.dart';
import 'admin_reassign_domain.dart';
import 'admin_widgets.dart';

/// Move customers to another staff member (FR-M-138, `POST /assignments/bulk`, assignment.manage), opened from a
/// field staff member's page: their customers with checkboxes (filter, select all), the receiving staff member
/// (active field staff, never the same person), a reason, then a confirmation that names the count and both people
/// before anything is sent. Sent once (the screen is blocked while it goes); the server's "moved N, left M" is shown
/// in words. Online only like the rest of the Admin tab (ADR-M55, an ADR-M08 exception).
class AdminMoveCustomersScreen extends ConsumerStatefulWidget {
  const AdminMoveCustomersScreen({super.key, required this.userId, this.name});
  final String userId;
  final String? name;

  @override
  ConsumerState<AdminMoveCustomersScreen> createState() => _AdminMoveCustomersScreenState();
}

class _AdminMoveCustomersScreenState extends ConsumerState<AdminMoveCustomersScreen> {
  final _picked = <String>{};
  final _reason = TextEditingController();
  String _q = '';
  StaffUser? _to;
  MoveFormError? _error;
  MoveResult? _result;
  bool _busy = false;

  String get _from => widget.name ?? widget.userId;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  String _errorText(AppLocalizations l, MoveFormError e) => switch (e) {
    MoveFormError.noCustomers => l.adminMovePickCustomers,
    MoveFormError.tooMany => l.adminMoveTooMany(ref.read(fmtProvider).num(maxMoveCustomers)),
    MoveFormError.noReceiver => l.adminMovePickReceiver,
    MoveFormError.sameReceiver => l.adminMoveSamePerson,
    MoveFormError.reasonShort => l.adminMoveReasonError,
  };

  Future<void> _pickReceiver() async {
    final picked = await showModalBottomSheet<StaffUser>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ReceiverPicker(fromUserId: widget.userId),
    );
    if (picked != null && mounted) {
      setState(() {
        _to = picked;
        if (_error == MoveFormError.noReceiver || _error == MoveFormError.sameReceiver) _error = null;
      });
    }
  }

  Future<void> _send(List<MoveCustomer> all) async {
    final l = AppLocalizations.of(context);
    final f = ref.read(fmtProvider);
    final ids = pickedInOrder(all, _picked);
    final error = checkMoveForm(count: ids.length, fromUserId: widget.userId, toUserId: _to?.id, reason: _reason.text);
    setState(() => _error = error);
    if (error != null) return;
    final to = _to!;
    final reason = _reason.text.trim();
    final ok = await askDecision(
      context,
      title: l.adminMoveConfirmTitle,
      details: [l.adminMoveConfirmLine(f.num(ids.length), _from, to.name), l.adminMoveReasonLine(reason)],
      confirmLabel: l.adminMoveSend,
    );
    if (ok == null || !mounted) return;
    setState(() => _busy = true);
    MoveResult? answer;
    final sent = await runDecision(context, ref, () async {
      final (r, failure) = await ref.read(adminReassignServiceProvider).move(fromUserId: widget.userId, toUserId: to.id, customerIds: ids, reason: reason);
      answer = r;
      return failure;
    }, done: l.adminMoveSent);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (sent && answer != null) {
        _result = answer;
        _picked.clear();
        _reason.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AdminGate(
      title: l.adminMoveTitle,
      anyOf: const [Perm.assignmentManage],
      // Watched inside the gate: nothing is asked without the key.
      builder: (context) => _body(context, ref.watch(adminAssignedCustomersProvider(widget.userId))),
    );
  }

  Widget _body(BuildContext context, AsyncValue<AdminResult<List<MoveCustomer>>> value) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final all = value.value?.data ?? const <MoveCustomer>[];
    final count = pickedInOrder(all, _picked).length;
    return Column(
      children: [
        Expanded(
          child: PullToRefresh(
            onRefresh: () => adminRefresh(ref, adminAssignedCustomersProvider(widget.userId)),
            child: AdminBody<List<MoveCustomer>>(
              value: value,
              onRetry: () => ref.invalidate(adminAssignedCustomersProvider(widget.userId)),
              builder: (rows) {
                final shown = filterMoveCustomers(rows, _q);
                final allShownPicked = shown.isNotEmpty && shown.every((c) => _picked.contains(c.id));
                return [
                  Text(l.adminMoveFrom(_from, f.num(rows.length)), key: const Key('admin-move-from'), style: t.titleMedium),
                  const SizedBox(height: Space.s8),
                  if (_result case final r?) ...[
                    InfoBanner(
                      key: const Key('admin-move-result'),
                      icon: Icons.check_circle_rounded,
                      tone: BannerTone.success,
                      text: r.skipped == 0 ? l.adminMoveResultAll(f.num(r.assigned)) : l.adminMoveResult(f.num(r.assigned), f.num(r.skipped)),
                    ),
                    const SizedBox(height: Space.s12),
                  ],
                  Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      key: const Key('admin-move-to'),
                      minTileHeight: 56,
                      leading: const Icon(Icons.person_rounded),
                      title: Text(_to?.name ?? l.adminMovePickReceiver),
                      subtitle: Text([l.adminMoveReceiver, ?_to?.employeeCode].join(' · ')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      enabled: !_busy,
                      onTap: _pickReceiver,
                    ),
                  ),
                  const SizedBox(height: Space.s12),
                  TextField(
                    key: const Key('admin-move-reason'),
                    controller: _reason,
                    enabled: !_busy,
                    maxLength: maxMoveReason,
                    minLines: 1,
                    maxLines: 3,
                    onChanged: (_) {
                      if (_error == MoveFormError.reasonShort) setState(() => _error = null);
                    },
                    decoration: InputDecoration(
                      labelText: l.adminMoveReason,
                      border: const OutlineInputBorder(),
                      errorText: _error == MoveFormError.reasonShort ? l.adminMoveReasonError : null,
                    ),
                  ),
                  if (rows.isEmpty)
                    emptyLine(l.adminMoveNoCustomers, key: const Key('admin-move-empty'))
                  else ...[
                    TextField(
                      key: const Key('admin-move-filter'),
                      onChanged: (v) => setState(() => _q = v),
                      decoration: InputDecoration(
                        hintText: l.adminMoveFilterHint,
                        prefixIcon: const Icon(Icons.filter_list_rounded),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: Space.s8),
                    Card(
                      margin: EdgeInsets.zero,
                      child: CheckboxListTile(
                        key: const Key('admin-move-all'),
                        value: allShownPicked,
                        enabled: !_busy && shown.isNotEmpty,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(l.adminMoveSelectAll(f.num(shown.length))),
                        onChanged: (v) => setState(() {
                          for (final c in shown) {
                            if (v == true) {
                              _picked.add(c.id);
                            } else {
                              _picked.remove(c.id);
                            }
                          }
                          if (_error == MoveFormError.noCustomers) _error = null;
                        }),
                      ),
                    ),
                    const SizedBox(height: Space.s8),
                    if (shown.isEmpty)
                      emptyLine(l.adminNothingHere)
                    else
                      RowsCard(
                        children: [
                          for (final c in shown)
                            CheckboxListTile(
                              key: Key('admin-move-c-${c.id}'),
                              value: _picked.contains(c.id),
                              enabled: !_busy,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(c.name),
                              subtitle: Text(
                                [
                                  c.code,
                                  if (c.areaName.isNotEmpty) c.areaName,
                                  l.adminMoveDue(f.money(c.outstandingPoisha)),
                                ].where((s) => s.isNotEmpty).join(' · '),
                              ),
                              onChanged: (v) => setState(() {
                                if (v == true) {
                                  _picked.add(c.id);
                                } else {
                                  _picked.remove(c.id);
                                }
                                if (_error == MoveFormError.noCustomers) _error = null;
                              }),
                            ),
                        ],
                      ),
                  ],
                ];
              },
            ),
          ),
        ),
        // The count picked and the send button stay in reach however long the list is.
        Material(
          color: cs.surfaceContainer,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error case final e?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.s4),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline_rounded, size: 18, color: cs.error),
                          const SizedBox(width: Space.s4),
                          Expanded(
                            child: Text(
                              _errorText(l, e),
                              key: const Key('admin-move-error'),
                              style: t.bodyMedium!.copyWith(color: cs.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(l.adminMovePicked(f.num(count)), key: const Key('admin-move-count'), style: t.bodyMedium),
                  const SizedBox(height: Space.s4),
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      key: const Key('admin-move-send'),
                      onPressed: _busy || value.value?.data == null ? null : () => _send(all),
                      icon: const Icon(Icons.move_up_rounded),
                      label: Text(l.adminMoveSend),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Who can receive the customers: active field staff, not the person they come from; filter by name, phone or code.
class _ReceiverPicker extends ConsumerStatefulWidget {
  const _ReceiverPicker({required this.fromUserId});
  final String fromUserId;

  @override
  ConsumerState<_ReceiverPicker> createState() => _ReceiverPickerState();
}

class _ReceiverPickerState extends ConsumerState<_ReceiverPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FractionallySizedBox(
      heightFactor: 0.85,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s8),
            child: TextField(
              key: const Key('admin-move-staff-filter'),
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: l.adminStaffFilterHint,
                prefixIcon: const Icon(Icons.filter_list_rounded),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: AdminBody<List<StaffUser>>(
              value: ref.watch(adminStaffProvider),
              onRetry: () => ref.invalidate(adminStaffProvider),
              builder: (all) {
                final rows = filterStaff(moveReceivers(all, widget.fromUserId), _q);
                return [
                  if (rows.isEmpty)
                    emptyLine(l.adminMoveNoReceiver)
                  else
                    RowsCard(
                      children: [
                        for (final u in rows)
                          ListTile(
                            key: Key('admin-move-pick-${u.id}'),
                            leading: const Icon(Icons.person_rounded),
                            title: Text(u.name),
                            subtitle: u.employeeCode == null ? null : Text(u.employeeCode!),
                            onTap: () => Navigator.of(context).pop(u),
                          ),
                      ],
                    ),
                ];
              },
            ),
          ),
        ],
      ),
    );
  }
}
