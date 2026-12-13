import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/auth.dart' show sessionProvider;
import '../../customers/customers.dart' show branchListProvider;
import '../../requests/requests.dart'
    show RequestTimelineTile, requestErrorText, requestNoteMax, requestCommentMax, requestQueueLabel, requestStatusLabel, requestTypeIcon, requestTypeLabel, validateComment;
import 'admin_actions.dart';
import 'admin_ops_data.dart' show adminStaffProvider, filterStaff;
import 'admin_ops_domain.dart' show StaffUser;
import 'admin_ops_screens.dart';
import 'admin_requests_data.dart';
import 'admin_requests_domain.dart';
import 'admin_widgets.dart';

/// Staff requests in the Admin tab (FR-M-136, contract 1.48.0): what waits for the office first, what is with me,
/// resolved and closed, with the counts; one request with its whole timeline and the office's actions (assign,
/// forward, resolve, close, reopen, comment) as the user's keys allow. Online only like the rest of the Admin tab
/// (ADR-M55, an ADR-M08 exception): every action is confirmed first and follows the server.

const _flag = 'module.requests';

String requestTabLabel(AppLocalizations l, RequestTab t) => switch (t) {
      RequestTab.action => l.adminRequestTabAction,
      RequestTab.mine => l.adminRequestTabMine,
      RequestTab.resolved => l.requestStatusResolved,
      RequestTab.closed => l.requestStatusClosed,
    };

/// A request's status as colour + icon + word (never colour alone).
class AdminRequestStatusChip extends StatelessWidget {
  const AdminRequestStatusChip({super.key, required this.request});
  final AdminRequest request;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = context.semanticColors;
    final cs = Theme.of(context).colorScheme;
    final label = requestStatusLabel(l, request.status);
    final (fg, bg, icon) = switch (request.status) {
      'resolved' => (s.success.fg, s.success.bg, Icons.check_circle_rounded),
      'closed' => (cs.onSurfaceVariant, cs.surfaceContainerHigh, Icons.block_rounded),
      'forwarded' => (s.warning.fg, s.warning.bg, Icons.forward_rounded),
      'in_progress' => (s.warning.fg, s.warning.bg, Icons.assignment_ind_rounded),
      'reopened' => (s.danger.fg, s.danger.bg, Icons.replay_rounded),
      _ => (s.info.fg, s.info.bg, Icons.radio_button_unchecked_rounded),
    };
    return _Pill(key: Key('admin-request-status-${request.id}'), fg: fg, bg: bg, icon: icon, label: label);
  }
}

/// "Super admin · very important" beside an important request (colour + icon + word).
class _ImportantMark extends StatelessWidget {
  const _ImportantMark();

  @override
  Widget build(BuildContext context) {
    final s = context.semanticColors;
    return _Pill(fg: s.danger.fg, bg: s.danger.bg, icon: Icons.priority_high_rounded, label: AppLocalizations.of(context).requestPriorityImportantShort);
  }
}

class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.fg, required this.bg, required this.icon, required this.label});
  final Color fg;
  final Color bg;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
        decoration: BoxDecoration(color: bg, borderRadius: const BorderRadius.all(Radius.circular(Radii.full))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: Space.s4),
          Flexible(child: Text(label, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: fg, height: 1.2))),
        ]),
      );
}

/// Where the request is now: the person it is with, else its queue in words.
String requestWithLabel(AppLocalizations l, AdminRequest r) => r.assignee?.name ?? requestQueueLabel(l, r.queue.isEmpty ? r.level : r.queue);

// ── List ────────────────────────────────────────────────────────────────────

class AdminRequestsScreen extends ConsumerStatefulWidget {
  const AdminRequestsScreen({super.key, this.tab});
  final String? tab;

  @override
  ConsumerState<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends ConsumerState<AdminRequestsScreen> {
  late RequestTab _tab = requestTabOf(widget.tab) ?? RequestTab.action;
  RequestCounts? _counts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final value = ref.watch(adminRequestsProvider(_tab));
    // The counts of the list on screen, else those of the last list read (the chips keep their numbers on a switch).
    final counts = value.value?.data?.counts ?? _counts;
    if (value.value?.data?.counts case final c?) _counts = c;
    return AdminGate(
      title: l.adminRequestsTitle,
      anyOf: const [Perm.requestView],
      flag: _flag,
      builder: (context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, 0),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(spacing: Space.s8, children: [
              for (final t in RequestTab.values)
                ChoiceChip(
                  key: Key('admin-requests-tab-${t.name}'),
                  label: Text(counts == null ? requestTabLabel(l, t) : l.adminTaskTabCount(requestTabLabel(l, t), f.num(counts.of(t)))),
                  selected: _tab == t,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _tab = t),
                ),
            ]),
          ),
        ),
        Expanded(
          child: PullToRefresh(
            onRefresh: () => adminRefresh(ref, adminRequestsProvider(_tab)),
            child: AdminBody<RequestsView>(
              value: value,
              onRetry: () => ref.invalidate(adminRequestsProvider(_tab)),
              builder: (v) => [
                if (v.rows.isEmpty)
                  emptyLine(l.adminNothingHere, key: const Key('admin-requests-empty'))
                else
                  RowsCard(children: [for (final r in v.rows) _RequestTile(request: r)]),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

class _RequestTile extends ConsumerWidget {
  const _RequestTile({required this.request});
  final AdminRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final r = request;
    final now = ref.read(clockProvider).nowUtc();
    return ListTile(
      key: Key('admin-request-${r.id}'),
      minVerticalPadding: Space.s12,
      leading: Icon(requestTypeIcon(r.type)),
      title: Text(r.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text([?r.createdBy?.name, if (r.type.isNotEmpty) requestTypeLabel(l, r.type), if (r.createdAt != null) l.adminRequestAge(f.duration(r.age(now)))].join(' · ')),
        const SizedBox(height: Space.s4),
        Wrap(spacing: Space.s8, runSpacing: Space.s4, children: [
          AdminRequestStatusChip(request: r),
          if (r.important) const _ImportantMark(),
        ]),
      ]),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.push('/admin/requests/${r.id}'),
    );
  }
}

// ── Detail ──────────────────────────────────────────────────────────────────

class AdminRequestDetailScreen extends ConsumerStatefulWidget {
  const AdminRequestDetailScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<AdminRequestDetailScreen> createState() => _AdminRequestDetailScreenState();
}

enum _Action { assign, forward, resolve, close, reopen }

class _AdminRequestDetailScreenState extends ConsumerState<AdminRequestDetailScreen> {
  /// The server's answer to the last action: newer than the cached read the screen shows first after it (FR-M-122:
  /// a finished request never shows live buttons again).
  AdminRequest? _fresh;

  final _comment = TextEditingController();

  /// The idempotency key of the comment being written: made when it is first sent and kept on every retry until the
  /// server took it (a repeat is a replay, never a second comment).
  String? _commentClientId;
  String? _commentError;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _settle(AdminRequest? answer) {
    if (!mounted) return;
    if (answer != null) setState(() => _fresh = answer);
    // Refused (e.g. someone else closed it): the request is asked again so the screen shows it as it is.
    ref.invalidate(adminRequestProvider(widget.id));
  }

  Future<StaffUser?> _pickPerson() =>
      showModalBottomSheet<StaffUser>(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => const _PersonPicker());

  Future<ForwardTarget?> _pickTarget(AdminRequest r) async {
    final l = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s8),
            child: Text(l.adminRequestForwardTo, style: Theme.of(c).textTheme.titleMedium),
          ),
          for (final q in const ['area_manager', 'super_admin'])
            if (!(r.assignee == null && r.queue == q))
              ListTile(
                key: Key('admin-request-forward-$q'),
                minTileHeight: 56,
                leading: Icon(q == 'super_admin' ? Icons.priority_high_rounded : Icons.supervisor_account_rounded),
                title: Text(requestQueueLabel(l, q)),
                onTap: () => Navigator.of(c).pop(q),
              ),
          ListTile(
            key: const Key('admin-request-forward-person'),
            minTileHeight: 56,
            leading: const Icon(Icons.person_rounded),
            title: Text(l.adminRequestForwardPerson),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(c).pop('person'),
          ),
          const SizedBox(height: Space.s8),
        ]),
      ),
    );
    if (choice == null || !mounted) return null;
    if (choice != 'person') return ForwardToQueue(choice);
    final u = await _pickPerson();
    return u == null ? null : ForwardToPerson(u.id, u.name);
  }

  Future<void> _act(AdminRequest r, _Action a) async {
    final l = AppLocalizations.of(context);
    StaffUser? person;
    ForwardTarget? target;
    if (a == _Action.assign) {
      person = await _pickPerson();
      if (person == null) return;
    }
    if (a == _Action.forward) {
      target = await _pickTarget(r);
      if (target == null) return;
    }
    if (!mounted) return;
    final noteRequired = a == _Action.forward || a == _Action.resolve || a == _Action.reopen;
    final to = switch (target) {
      ForwardToQueue(:final queue) => requestQueueLabel(l, queue),
      ForwardToPerson(:final name) => name,
      null => '',
    };
    final note = await askDecision(
      context,
      title: switch (a) {
        _Action.assign => l.adminRequestAssignTitle(person!.name),
        _Action.forward => l.adminRequestForwardTitle(to),
        _Action.resolve => l.adminRequestResolveTitle,
        _Action.close => l.adminRequestCloseTitle,
        _Action.reopen => l.requestReopenTitle,
      },
      details: [
        r.title,
        if (r.createdBy != null) r.createdBy!.name,
        if (a == _Action.resolve) l.adminRequestResolveHelp,
        if (a == _Action.close) l.adminRequestCloseHelp,
        if (a == _Action.reopen) l.adminRequestReopenHelp,
      ],
      confirmLabel: switch (a) {
        _Action.assign => l.adminRequestAssign,
        _Action.forward => l.adminRequestForward,
        _Action.resolve => l.adminRequestResolve,
        _Action.close => l.adminRequestClose,
        _Action.reopen => l.requestReopen,
      },
      reasonRequired: noteRequired,
      reasonOptional: !noteRequired,
      reasonLabel: noteRequired ? l.adminRequestNote : l.adminTaskNoteHint,
      reasonError: l.adminRequestNoteRequired,
      reasonValid: (s) => requiredRequestNote(s) != null,
      reasonMax: requestNoteMax,
      danger: a == _Action.close,
    );
    if (note == null || !mounted) return;
    final svc = ref.read(adminRequestsServiceProvider);
    AdminRequest? answer;
    await runDecision(
      context,
      ref,
      () async {
        final (req, failure) = await switch (a) {
          _Action.assign => svc.assign(r.id, userId: person!.id, note: note),
          _Action.forward => svc.forward(r.id, target!, note: note),
          _Action.resolve => svc.resolve(r.id, note: note),
          _Action.close => svc.close(r.id, note: note),
          _Action.reopen => svc.reopen(r.id, note: note),
        };
        answer = req;
        return failure;
      },
      done: switch (a) {
        _Action.assign => l.adminRequestAssigned,
        _Action.forward => l.adminRequestForwarded,
        _Action.resolve => l.adminRequestResolved,
        _Action.close => l.adminRequestClosed,
        _Action.reopen => l.requestReopenDone,
      },
    );
    _settle(answer);
  }

  Future<void> _sendComment(AdminRequest r) async {
    final l = AppLocalizations.of(context);
    final v = validateComment(_comment.text);
    setState(() => _commentError = v.error == null ? null : requestErrorText(l, v.error!));
    if (v.text == null) return;
    final svc = ref.read(adminRequestsServiceProvider);
    final clientId = _commentClientId ??= svc.newClientId();
    AdminRequest? answer;
    final ok = await runDecision(
      context,
      ref,
      () async {
        final (req, failure) = await svc.comment(r.id, clientId: clientId, text: v.text!);
        answer = req;
        return failure;
      },
      done: l.adminRequestCommented,
    );
    if (!mounted) return;
    if (ok) {
      _comment.clear();
      _commentClientId = null;
    }
    _settle(answer);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final access = ref.watch(accessProvider);
    final me = ref.watch(sessionProvider.select((s) => s.user?.id));
    final branches = ref.watch(branchListProvider);
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return AdminGate(
      title: l.requestDetailTitle,
      anyOf: const [Perm.requestView],
      flag: _flag,
      builder: (context) => PullToRefresh(
        onRefresh: () => adminRefresh(ref, adminRequestProvider(widget.id)),
        child: AdminBody<AdminRequest>(
          value: ref.watch(adminRequestProvider(widget.id)),
          onRetry: () => ref.invalidate(adminRequestProvider(widget.id)),
          builder: (data) {
            final r = newerRequest(data, _fresh);
            final can = RequestRights.of(r, me: me, manage: access.can(Perm.requestManage), important: access.can(Perm.requestImportantManage));
            Widget button(_Action a, IconData icon, String label, {bool filled = false}) => SizedBox(
                  height: 48,
                  child: filled
                      ? FilledButton.icon(key: Key('admin-request-${a.name}'), onPressed: () => _act(r, a), icon: Icon(icon), label: Text(label))
                      : OutlinedButton.icon(key: Key('admin-request-${a.name}'), onPressed: () => _act(r, a), icon: Icon(icon), label: Text(label)),
                );
            return [
              AppCard(
                key: const Key('admin-request-card'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.title, style: tt.titleLarge),
                  const SizedBox(height: Space.s8),
                  Wrap(spacing: Space.s8, runSpacing: Space.s4, children: [
                    AdminRequestStatusChip(request: r),
                    if (r.important) const _ImportantMark(),
                  ]),
                  const SizedBox(height: Space.s12),
                  if (r.createdBy != null) KeyValueRow(label: l.adminRequestFromLabel, value: Text(r.createdBy!.name, key: const Key('admin-request-creator'))),
                  if (r.type.isNotEmpty) KeyValueRow(label: l.requestTypeLabel, value: Text(requestTypeLabel(l, r.type))),
                  if (r.branchId.isNotEmpty) KeyValueRow(label: l.adminRequestBranchLabel, value: Text(branches[r.branchId] ?? r.branchId)),
                  KeyValueRow(label: l.adminRequestWithLabel, value: Text(requestWithLabel(l, r), key: const Key('admin-request-with'))),
                  if (r.createdAt != null) KeyValueRow(label: l.adminRequestSentLabel, value: Text(f.dateTime(r.createdAt!))),
                  if (r.body.isNotEmpty) ...[
                    const SizedBox(height: Space.s12),
                    Text(l.requestDetailsField, style: tt.titleSmall),
                    const SizedBox(height: Space.s4),
                    Text(r.body, key: const Key('admin-request-body'), style: tt.bodyLarge),
                  ],
                  if (r.resolutionNote != null) ...[
                    const SizedBox(height: Space.s12),
                    Text(l.adminRequestResolution, style: tt.titleSmall),
                    const SizedBox(height: Space.s4),
                    Text(r.resolutionNote!, style: tt.bodyLarge),
                  ],
                ]),
              ),
              const SizedBox(height: Space.s16),
              if (can.assign || can.forward)
                Row(children: [
                  if (can.assign) Expanded(child: button(_Action.assign, Icons.assignment_ind_rounded, l.adminRequestAssign)),
                  if (can.assign && can.forward) const SizedBox(width: Space.s8),
                  if (can.forward) Expanded(child: button(_Action.forward, Icons.forward_rounded, l.adminRequestForward)),
                ]),
              if (can.resolve) ...[
                const SizedBox(height: Space.s8),
                button(_Action.resolve, Icons.check_circle_rounded, l.adminRequestResolve, filled: true),
              ],
              if (can.reopen) ...[
                const SizedBox(height: Space.s8),
                button(_Action.reopen, Icons.replay_rounded, l.requestReopen),
              ],
              if (can.close)
                SizedBox(
                  height: 48,
                  child: TextButton.icon(
                    key: const Key('admin-request-close'),
                    style: TextButton.styleFrom(foregroundColor: cs.error),
                    onPressed: () => _act(r, _Action.close),
                    icon: const Icon(Icons.block_rounded),
                    label: Text(l.adminRequestClose),
                  ),
                ),
              if (!can.anyAction && !r.finished)
                InfoBanner(
                  key: const Key('admin-request-view-only'),
                  icon: Icons.visibility_rounded,
                  tone: BannerTone.info,
                  text: r.level == 'super_admin' && access.can(Perm.requestManage) ? l.adminRequestSuperAdminLevel : l.adminRequestViewOnly,
                ),
              SectionHeader(l.taskHistory),
              AppCard(
                key: const Key('admin-request-timeline'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final (i, e) in r.timeline.indexed)
                    RequestTimelineTile(key: Key('admin-request-event-$i'), event: e, me: me, last: i == r.timeline.length - 1),
                ]),
              ),
              if (can.comment) ...[
                const SizedBox(height: Space.s16),
                TextField(
                  key: const Key('admin-request-comment-field'),
                  controller: _comment,
                  minLines: 2,
                  maxLines: 6,
                  maxLength: requestCommentMax,
                  onChanged: (_) {
                    if (_commentError != null) setState(() => _commentError = null);
                  },
                  decoration: InputDecoration(labelText: l.requestCommentHint, errorText: _commentError, border: const OutlineInputBorder()),
                ),
                const SizedBox(height: Space.s8),
                SizedBox(
                  height: 48,
                  child: FilledButton.tonalIcon(
                    key: const Key('admin-request-comment-send'),
                    onPressed: () => _sendComment(r),
                    icon: const Icon(Icons.send_rounded),
                    label: Text(l.requestCommentSend),
                  ),
                ),
              ],
            ];
          },
        ),
      ),
    );
  }
}

/// Active people a request can go to (the server checks that they work with requests), with a filter by name,
/// phone or code.
class _PersonPicker extends ConsumerStatefulWidget {
  const _PersonPicker();

  @override
  ConsumerState<_PersonPicker> createState() => _PersonPickerState();
}

class _PersonPickerState extends ConsumerState<_PersonPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FractionallySizedBox(
      heightFactor: 0.85,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l.adminRequestPickPerson, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: Space.s8),
            TextField(
              key: const Key('admin-request-person-filter'),
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(hintText: l.adminStaffFilterHint, prefixIcon: const Icon(Icons.filter_list_rounded), border: const OutlineInputBorder()),
            ),
          ]),
        ),
        Expanded(
          child: AdminBody<List<StaffUser>>(
            value: ref.watch(adminStaffProvider),
            onRetry: () => ref.invalidate(adminStaffProvider),
            builder: (all) {
              final rows = filterStaff([for (final u in all) if (u.active) u], _q);
              return [
                if (rows.isEmpty)
                  emptyLine(l.adminRequestNoPeople)
                else
                  RowsCard(children: [
                    for (final u in rows)
                      ListTile(
                        key: Key('admin-request-pick-${u.id}'),
                        leading: const Icon(Icons.person_rounded),
                        title: Text(u.name),
                        subtitle: u.employeeCode == null ? null : Text(u.employeeCode!),
                        onTap: () => Navigator.of(context).pop(u),
                      ),
                  ]),
              ];
            },
          ),
        ),
      ]),
    );
  }
}
