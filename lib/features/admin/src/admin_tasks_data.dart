import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';
import '../../../core/providers.dart';
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_ops_data.dart' show allPages;
import 'admin_tasks_domain.dart';

/// Tasks from the office in the Admin tab (FR-M-135, contract 1.20.0, ADR-M55): reads and decisions online only,
/// like the rest of the tab. Nothing is queued or optimistic; every action shows the server's answer.

/// One list of tasks (every page) and the counts of all four lists.
typedef TasksView = ({List<AdminTask> rows, TaskCounts counts});

final adminTasksProvider = StreamProvider.autoDispose.family<AdminResult<TasksView>, TaskTab>((ref, tab) {
  final branch = ref.watch(adminBranchProvider);
  return adminStream<TasksView>(
    ref,
    'tasks.$branch.${tab.name}',
    (api, _) => allPages((c) => api.listTasks(status: taskTabStatus(tab), branchId: branch, cursor: c)),
    (raw) {
      final m = raw as Json;
      return (
        rows: [for (final j in (m['items'] as List?) ?? const []) if (j is Json) AdminTask.fromJson(j)],
        counts: TaskCounts.fromJson(m['counts']),
      );
    },
  );
});

final adminTaskProvider = StreamProvider.autoDispose.family<AdminResult<AdminTask>, String>((ref, id) {
  return adminStream<AdminTask>(ref, 'task.$id', (api, _) => api.getTask(id), (raw) => AdminTask.fromJson(raw as Json));
});

/// The office's task actions. Each answers the task as the server now has it, or why it was refused. Never throws.
class AdminTasksService {
  AdminTasksService(this._ref);
  final Ref _ref;

  Future<(AdminTask?, AdminFailure?)> _run(Future<Json> Function(FieldApi api) f) async {
    final svc = _ref.read(adminServiceProvider);
    try {
      final t = AdminTask.fromJson(await f(_ref.read(fieldApiProvider)));
      svc.report(null);
      _refreshLists();
      return (t, null);
    } catch (e) {
      svc.report(e);
      return (null, adminFailureOf(e));
    }
  }

  void _refreshLists() {
    for (final t in TaskTab.values) {
      _ref.invalidate(adminTasksProvider(t));
    }
  }

  /// The idempotency key of one new task: made once when the form opens and sent again on every retry.
  String newClientId() => const Uuid().v7();

  Future<(AdminTask?, AdminFailure?)> create({required String clientId, required String assigneeId, required String title, String? note, String? dueDate}) => _run(
        (api) => api.createTask(clientId: clientId, assigneeId: assigneeId, title: title.trim(), note: note == null || note.trim().isEmpty ? null : note.trim(), dueDate: dueDate),
      );

  Future<(AdminTask?, AdminFailure?)> verify(String id) => _run((api) => api.verifyTask(id));

  Future<(AdminTask?, AdminFailure?)> reject(String id, String reason) => _run((api) => api.rejectTask(id, reason: reason.trim()));

  Future<(AdminTask?, AdminFailure?)> cancel(String id) => _run((api) => api.cancelTask(id));
}

final adminTasksServiceProvider = Provider<AdminTasksService>(AdminTasksService.new);
