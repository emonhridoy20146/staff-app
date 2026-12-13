import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_actions.dart';
import 'admin_ops_data.dart' show adminStaffProvider, filterStaff;
import 'admin_ops_domain.dart' show StaffUser;
import 'admin_ops_screens.dart';
import 'admin_tasks_data.dart';
import 'admin_tasks_domain.dart';
import 'admin_widgets.dart';

/// Tasks from the office (FR-M-135, contract 1.20.0): what waits for the office's check first, then what is open
/// (overdue marked), done and cancelled; one task with its history and the decisions; a new task. Online only like
/// the rest of the Admin tab (ADR-M55, an ADR-M08 exception): every action is confirmed first and follows the server.

String taskTabLabel(AppLocalizations l, TaskTab t) => switch (t) {
      TaskTab.waiting => l.adminTaskTabWaiting,
      TaskTab.open => l.adminTaskTabOpen,
      TaskTab.done => l.adminTaskTabDone,
      TaskTab.cancelled => l.adminTaskTabCancelled,
    };

/// A task's status as colour + icon + word (never colour alone).
class AdminTaskStatusChip extends StatelessWidget {
  const AdminTaskStatusChip({super.key, required this.task, required this.today});
  final AdminTask task;
  final String today;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = context.semanticColors;
    final cs = Theme.of(context).colorScheme;
    final (fg, bg, icon, label) = switch (task.status) {
      'resolved' => (s.success.fg, s.success.bg, Icons.check_circle_rounded, l.adminTaskTabDone),
      'cancelled' => (cs.onSurfaceVariant, cs.surfaceContainerHigh, Icons.block_rounded, l.adminTaskTabCancelled),
      'resolve_requested' => (s.warning.fg, s.warning.bg, Icons.hourglass_top_rounded, l.adminTaskTabWaiting),
      _ => task.isOverdue(today)
          ? (s.danger.fg, s.danger.bg, Icons.error_rounded, l.taskStatusOverdue)
          : (s.info.fg, s.info.bg, Icons.radio_button_unchecked_rounded, l.adminTaskTabOpen),
    };
    return Container(
      key: Key('admin-task-status-${task.id}'),
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
      decoration: BoxDecoration(color: bg, borderRadius: const BorderRadius.all(Radius.circular(Radii.full))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: fg),
        const SizedBox(width: Space.s4),
        Flexible(child: Text(label, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: fg, height: 1.2))),
      ]),
    );
  }
}

/// "Overdue" beside a due date (colour + icon + word), shown also on a waiting task whose date has passed.
class _OverdueMark extends StatelessWidget {
  const _OverdueMark();

  @override
  Widget build(BuildContext context) {
    final s = context.semanticColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
      decoration: BoxDecoration(color: s.danger.bg, borderRadius: const BorderRadius.all(Radius.circular(Radii.full))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.error_rounded, size: 14, color: s.danger.fg),
        const SizedBox(width: Space.s4),
        Text(AppLocalizations.of(context).taskStatusOverdue, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: s.danger.fg, height: 1.2)),
      ]),
    );
  }
}

// ── List ────────────────────────────────────────────────────────────────────

class AdminTasksScreen extends ConsumerStatefulWidget {
  const AdminTasksScreen({super.key, this.tab});
  final String? tab;

  @override
  ConsumerState<AdminTasksScreen> createState() => _AdminTasksScreenState();
}

class _AdminTasksScreenState extends ConsumerState<AdminTasksScreen> {
  late TaskTab _tab = taskTabOf(widget.tab) ?? TaskTab.waiting;
  TaskCounts? _counts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final today = ref.watch(businessDateProvider);
    final canManage = ref.watch(accessProvider).can(Perm.taskManage);
    final value = ref.watch(adminTasksProvider(_tab));
    // The counts of the list on screen, else those of the last list read (the chips keep their numbers on a switch).
    final counts = value.value?.data?.counts ?? _counts;
    if (value.value?.data?.counts case final c?) _counts = c;
    return AdminGate(
      title: l.adminTasksTitle,
      anyOf: const [Perm.taskView],
      actions: [
        if (canManage) IconButton(key: const Key('admin-task-new'), tooltip: l.adminTaskNew, icon: const Icon(Icons.add_rounded), onPressed: () => context.push('/admin/tasks/new')),
      ],
      builder: (context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, 0),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(spacing: Space.s8, children: [
              for (final t in TaskTab.values)
                ChoiceChip(
                  key: Key('admin-task-tab-${t.name}'),
                  label: Text(counts == null ? taskTabLabel(l, t) : l.adminTaskTabCount(taskTabLabel(l, t), f.num(counts.of(t)))),
                  selected: _tab == t,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _tab = t),
                ),
            ]),
          ),
        ),
        Expanded(
          child: PullToRefresh(
            onRefresh: () => adminRefresh(ref, adminTasksProvider(_tab)),
            child: AdminBody<TasksView>(
              value: value,
              onRetry: () => ref.invalidate(adminTasksProvider(_tab)),
              builder: (v) {
                final rows = _tab == TaskTab.open ? sortTasks(v.rows, today) : v.rows;
                return [
                  if (canManage) ...[
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(key: const Key('admin-task-compose'), onPressed: () => context.push('/admin/tasks/new'), icon: const Icon(Icons.add_task_rounded), label: Text(l.adminTaskNew)),
                    ),
                    const SizedBox(height: Space.s12),
                  ],
                  if (_tab == TaskTab.waiting && rows.isNotEmpty) ...[
                    InfoBanner(icon: Icons.hourglass_top_rounded, tone: BannerTone.warning, text: l.adminTaskWaitingHelp),
                    const SizedBox(height: Space.s12),
                  ],
                  if (_tab == TaskTab.open && v.counts.overdue > 0) ...[
                    InfoBanner(key: const Key('admin-task-overdue'), icon: Icons.error_rounded, tone: BannerTone.danger, text: l.adminTaskOverdueCount(f.num(v.counts.overdue))),
                    const SizedBox(height: Space.s12),
                  ],
                  if (rows.isEmpty)
                    emptyLine(l.adminNothingHere, key: const Key('admin-task-empty'))
                  else
                    RowsCard(children: [for (final t in rows) _TaskTile(task: t, today: today)]),
                ];
              },
            ),
          ),
        ),
      ]),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  const _TaskTile({required this.task, required this.today});
  final AdminTask task;
  final String today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = task;
    return ListTile(
      key: Key('admin-task-${t.id}'),
      minVerticalPadding: Space.s12,
      title: Text(t.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text([t.who, if (t.dueDate != null) l.taskDue(f.date(t.dueDate!)) else l.taskNoDue].join(' · ')),
        if (t.status == 'resolve_requested' && t.resolveNote != null) Text(t.resolveNote!, maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: Space.s4),
        AdminTaskStatusChip(task: t, today: today),
      ]),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.push('/admin/tasks/${t.id}'),
    );
  }
}

// ── Detail ──────────────────────────────────────────────────────────────────

class AdminTaskDetailScreen extends ConsumerStatefulWidget {
  const AdminTaskDetailScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<AdminTaskDetailScreen> createState() => _AdminTaskDetailScreenState();
}

enum _TaskAction { verify, reject, cancel }

class _AdminTaskDetailScreenState extends ConsumerState<AdminTaskDetailScreen> {
  /// The server's answer to the last decision: newer than the cached read the screen shows first after it
  /// (FR-M-122: a decided task never shows live buttons again).
  AdminTask? _fresh;

  Future<void> _decide(AdminTask t, _TaskAction a) async {
    final l = AppLocalizations.of(context);
    final reason = await askDecision(
      context,
      title: switch (a) { _TaskAction.verify => l.adminTaskVerifyTitle, _TaskAction.reject => l.adminTaskRejectTitle, _TaskAction.cancel => l.adminTaskCancelTitle },
      details: [
        t.title,
        t.who,
        if (a == _TaskAction.reject) l.adminTaskRejectHelp,
        if (a == _TaskAction.cancel) l.adminTaskCancelHelp,
      ],
      confirmLabel: switch (a) { _TaskAction.verify => l.adminTaskVerify, _TaskAction.reject => l.adminTaskReject, _TaskAction.cancel => l.adminTaskCancel },
      reasonRequired: a == _TaskAction.reject,
      danger: a == _TaskAction.cancel,
    );
    if (reason == null || !mounted) return;
    final svc = ref.read(adminTasksServiceProvider);
    AdminTask? answer;
    final ok = await runDecision(
      context,
      ref,
      () async {
        final (task, failure) = await switch (a) {
          _TaskAction.verify => svc.verify(t.id),
          _TaskAction.reject => svc.reject(t.id, reason),
          _TaskAction.cancel => svc.cancel(t.id),
        };
        answer = task;
        return failure;
      },
      done: switch (a) { _TaskAction.verify => l.adminTaskVerified, _TaskAction.reject => l.adminTaskRejected, _TaskAction.cancel => l.adminTaskCancelled },
    );
    if (!mounted) return;
    if (ok && answer != null) setState(() => _fresh = answer);
    // Refused (e.g. TASK_CHANGED, someone else decided): the task is asked again so the screen shows it as it is.
    ref.invalidate(adminTaskProvider(widget.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final today = ref.watch(businessDateProvider);
    final canManage = ref.watch(accessProvider).can(Perm.taskManage);
    final tt = Theme.of(context).textTheme;
    final muted = tt.bodyMedium!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return AdminGate(
      title: l.taskTitle,
      anyOf: const [Perm.taskView],
      builder: (context) => PullToRefresh(
        onRefresh: () => adminRefresh(ref, adminTaskProvider(widget.id)),
        child: AdminBody<AdminTask>(
          value: ref.watch(adminTaskProvider(widget.id)),
          onRetry: () => ref.invalidate(adminTaskProvider(widget.id)),
          builder: (data) {
            final t = newerTask(data, _fresh);
            return [
              AppCard(
                key: const Key('admin-task-card'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.title, style: tt.titleLarge),
                  const SizedBox(height: Space.s8),
                  AdminTaskStatusChip(task: t, today: today),
                  const SizedBox(height: Space.s12),
                  KeyValueRow(label: l.adminTaskAssignee, value: Text(t.who, key: const Key('admin-task-assignee'))),
                  KeyValueRow(
                    label: l.adminTaskDueLabel,
                    value: Wrap(spacing: Space.s8, runSpacing: Space.s4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      Text(t.dueDate == null ? l.taskNoDue : f.date(t.dueDate!)),
                      if (t.isOverdue(today)) const _OverdueMark(),
                    ]),
                  ),
                  if (t.createdAt != null) Text(l.adminTaskGivenBy(t.createdByName, f.dateTime(t.createdAt!)), style: muted),
                  if (t.note != null) ...[
                    const SizedBox(height: Space.s12),
                    Text(l.adminTaskNote, style: tt.titleSmall),
                    const SizedBox(height: Space.s4),
                    Text(t.note!, key: const Key('admin-task-note'), style: tt.bodyLarge),
                  ],
                ]),
              ),
              if (t.resolveNote != null || t.status == 'resolve_requested') ...[
                const SizedBox(height: Space.cardGap),
                AppCard(
                  key: const Key('admin-task-resolve'),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.adminTaskResolveNote, style: tt.titleSmall),
                    const SizedBox(height: Space.s4),
                    Text(t.resolveNote ?? l.taskNoteNone, style: tt.bodyLarge),
                    if (t.resolveRequestedAt != null) ...[const SizedBox(height: Space.s4), Text(l.adminTaskResolveAt(f.dateTime(t.resolveRequestedAt!)), style: muted)],
                  ]),
                ),
              ],
              if (canManage && t.canDecide) ...[
                const SizedBox(height: Space.s16),
                Row(children: [
                  Expanded(
                    child: SizedBox(height: 48, child: OutlinedButton.icon(key: const Key('admin-task-reject'), onPressed: () => _decide(t, _TaskAction.reject), icon: const Icon(Icons.undo_rounded), label: Text(l.adminTaskReject))),
                  ),
                  const SizedBox(width: Space.s8),
                  Expanded(
                    child: SizedBox(height: 48, child: FilledButton.icon(key: const Key('admin-task-verify'), onPressed: () => _decide(t, _TaskAction.verify), icon: const Icon(Icons.check_circle_rounded), label: Text(l.adminTaskVerify))),
                  ),
                ]),
              ],
              if (canManage && t.canCancel) ...[
                const SizedBox(height: Space.s8),
                SizedBox(
                  height: 48,
                  child: TextButton.icon(
                    key: const Key('admin-task-cancel'),
                    style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                    onPressed: () => _decide(t, _TaskAction.cancel),
                    icon: const Icon(Icons.block_rounded),
                    label: Text(l.adminTaskCancel),
                  ),
                ),
              ],
              if (t.events.isNotEmpty) ...[
                SectionHeader(l.taskHistory),
                RowsCard(children: [
                  for (final (i, e) in t.events.indexed)
                    ListTile(
                      key: Key('admin-task-event-$i'),
                      leading: Icon(_eventIcon(e.type)),
                      title: Text(_eventLabel(l, e.type)),
                      subtitle: Text([
                        [e.byName, if (e.at != null) f.dateTime(e.at!)].where((s) => s.isNotEmpty).join(' · '),
                        ?e.note,
                      ].join('\n')),
                    ),
                ]),
              ],
            ];
          },
        ),
      ),
    );
  }

  static IconData _eventIcon(String type) => switch (type) {
        'created' => Icons.assignment_add,
        'edited' => Icons.edit_rounded,
        'resolve_requested' => Icons.hourglass_top_rounded,
        'verified' => Icons.check_circle_rounded,
        'rejected' => Icons.undo_rounded,
        'cancelled' => Icons.block_rounded,
        _ => Icons.circle_outlined,
      };

  static String _eventLabel(AppLocalizations l, String type) => switch (type) {
        'created' => l.taskEventCreated,
        'edited' => l.taskEventEdited,
        'resolve_requested' => l.taskEventResolveRequested,
        'verified' => l.taskEventVerified,
        'rejected' => l.taskEventRejected,
        'cancelled' => l.taskEventCancelled,
        _ => type,
      };
}

// ── New task ────────────────────────────────────────────────────────────────

class AdminTaskNewScreen extends ConsumerStatefulWidget {
  const AdminTaskNewScreen({super.key});

  @override
  ConsumerState<AdminTaskNewScreen> createState() => _AdminTaskNewScreenState();
}

class _AdminTaskNewScreenState extends ConsumerState<AdminTaskNewScreen> {
  /// Made once when the form opens; every retry of this task sends the same key (a repeat is a replay, never a
  /// second task).
  late final String _clientId = ref.read(adminTasksServiceProvider).newClientId();
  final _title = TextEditingController();
  final _note = TextEditingController();
  StaffUser? _assignee;
  String? _due;
  TaskFormError? _error;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  String _today() => ref.read(clockProvider).businessDate();

  Future<void> _pickStaff() async {
    final picked = await showModalBottomSheet<StaffUser>(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => const _StaffPicker());
    if (picked != null && mounted) {
      setState(() {
        _assignee = picked;
        if (_error == TaskFormError.noAssignee) _error = null;
      });
    }
  }

  Future<void> _pickDue() async {
    final today = _today();
    final picked = await showDatePicker(
      context: context,
      initialDate: parseBusinessDate(_due != null && _due!.compareTo(today) >= 0 ? _due! : today),
      firstDate: parseBusinessDate(today),
      lastDate: parseBusinessDate(shiftBusinessDate(today, 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _due = ymdOfDay(picked);
        if (_error == TaskFormError.dueInPast) _error = null;
      });
    }
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final f = ref.read(fmtProvider);
    final error = checkTaskForm(assigneeId: _assignee?.id, title: _title.text, dueDate: _due, today: _today());
    setState(() => _error = error);
    if (error != null) return;
    final who = _assignee!;
    final ok = await askDecision(
      context,
      title: l.adminTaskGiveTitle(who.name),
      details: [_title.text.trim(), if (_due != null) l.taskDue(f.date(_due!)) else l.taskNoDue],
      confirmLabel: l.adminTaskGive,
    );
    if (ok == null || !mounted) return;
    setState(() => _busy = true);
    AdminTask? created;
    final sent = await runDecision(
      context,
      ref,
      () async {
        final (task, failure) = await ref.read(adminTasksServiceProvider).create(clientId: _clientId, assigneeId: who.id, title: _title.text, note: _note.text, dueDate: _due);
        created = task;
        return failure;
      },
      done: l.adminTaskGiven,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (sent && created != null) context.pushReplacement('/admin/tasks/${created!.id}');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final cs = Theme.of(context).colorScheme;
    final who = _assignee;
    return AdminGate(
      title: l.adminTaskNew,
      anyOf: const [Perm.taskManage],
      builder: (context) => ListView(
        padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s32),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              key: const Key('admin-task-assignee-pick'),
              minTileHeight: 56,
              leading: const Icon(Icons.person_rounded),
              title: Text(who?.name ?? l.adminTaskPickStaff),
              subtitle: Text(who == null ? l.adminTaskAssignee : [l.adminTaskAssignee, ?who.employeeCode].join(' · ')),
              trailing: const Icon(Icons.chevron_right_rounded),
              enabled: !_busy,
              onTap: _pickStaff,
            ),
          ),
          if (_error == TaskFormError.noAssignee)
            Padding(
              padding: const EdgeInsets.only(top: Space.s4, left: Space.s16),
              child: Text(l.adminTaskStaffRequired, key: const Key('admin-task-error-assignee'), style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: cs.error)),
            ),
          const SizedBox(height: Space.s16),
          TextField(
            key: const Key('admin-task-title'),
            controller: _title,
            enabled: !_busy,
            maxLength: 120,
            onChanged: (_) {
              if (_error == TaskFormError.noTitle) setState(() => _error = null);
            },
            decoration: InputDecoration(labelText: l.adminTaskTitleLabel, border: const OutlineInputBorder(), errorText: _error == TaskFormError.noTitle ? l.adminTaskTitleRequired : null),
          ),
          const SizedBox(height: Space.s8),
          TextField(
            key: const Key('admin-task-note'),
            controller: _note,
            enabled: !_busy,
            minLines: 3,
            maxLines: 8,
            maxLength: 2000,
            decoration: InputDecoration(labelText: l.adminTaskNoteHint, border: const OutlineInputBorder()),
          ),
          const SizedBox(height: Space.s8),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              key: const Key('admin-task-due'),
              minTileHeight: 56,
              leading: const Icon(Icons.event_rounded),
              title: Text(_due == null ? l.taskNoDue : f.date(_due!, withYear: true)),
              subtitle: Text(_error == TaskFormError.dueInPast ? l.adminTaskDuePast : l.adminTaskDueLabel, style: _error == TaskFormError.dueInPast ? TextStyle(color: cs.error) : null),
              enabled: !_busy,
              onTap: _pickDue,
              trailing: _due == null
                  ? Text(l.adminTaskDuePick)
                  : IconButton(key: const Key('admin-task-due-clear'), tooltip: l.adminTaskDueClear, icon: const Icon(Icons.close_rounded), onPressed: _busy ? null : () => setState(() => _due = null)),
            ),
          ),
          const SizedBox(height: Space.s24),
          SizedBox(height: 48, child: FilledButton(key: const Key('admin-task-send'), onPressed: _busy ? null : _send, child: Text(l.adminTaskGive))),
        ],
      ),
    );
  }
}

/// Field staff who can get a task (active), with a filter by name, phone or code.
class _StaffPicker extends ConsumerStatefulWidget {
  const _StaffPicker();

  @override
  ConsumerState<_StaffPicker> createState() => _StaffPickerState();
}

class _StaffPickerState extends ConsumerState<_StaffPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FractionallySizedBox(
      heightFactor: 0.85,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s8),
          child: TextField(
            key: const Key('admin-task-staff-filter'),
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(hintText: l.adminStaffFilterHint, prefixIcon: const Icon(Icons.filter_list_rounded), border: const OutlineInputBorder()),
          ),
        ),
        Expanded(
          child: AdminBody<List<StaffUser>>(
            value: ref.watch(adminStaffProvider),
            onRetry: () => ref.invalidate(adminStaffProvider),
            builder: (all) {
              final rows = filterStaff([for (final u in all) if (u.role == 'field_staff' && u.active) u], _q);
              return [
                if (rows.isEmpty)
                  emptyLine(l.adminTaskNoStaff)
                else
                  RowsCard(children: [
                    for (final u in rows)
                      ListTile(
                        key: Key('admin-task-pick-${u.id}'),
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
