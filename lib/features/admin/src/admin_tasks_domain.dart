import '../../../core/api/api_models.dart';

/// Tasks from the office in the Admin tab (FR-M-135, contract 1.20.0): the office's view of `Task`, read online
/// only. Pure parsing and rules; no I/O.

String _str(Object? v) => v == null ? '' : '$v';
String? _strOrNull(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;
int _int(Object? v) => v is num ? v.toInt() : 0;

/// The four lists of the tasks screen, in display order: what waits for the office's check first.
enum TaskTab { waiting, open, done, cancelled }

/// The `TaskStatus` a tab lists.
String taskTabStatus(TaskTab t) => switch (t) {
      TaskTab.waiting => 'resolve_requested',
      TaskTab.open => 'open',
      TaskTab.done => 'resolved',
      TaskTab.cancelled => 'cancelled',
    };

TaskTab? taskTabOf(String? name) => TaskTab.values.where((t) => t.name == name).firstOrNull;

/// `TaskCounts`: how many tasks of each status (for the same branch and person whatever the list shows).
class TaskCounts {
  const TaskCounts({this.open = 0, this.waiting = 0, this.resolved = 0, this.cancelled = 0, this.overdue = 0});
  factory TaskCounts.fromJson(Object? raw) {
    final j = raw is Map ? raw : const {};
    return TaskCounts(open: _int(j['open']), waiting: _int(j['resolve_requested']), resolved: _int(j['resolved']), cancelled: _int(j['cancelled']), overdue: _int(j['overdue']));
  }
  final int open;
  final int waiting;
  final int resolved;
  final int cancelled;

  /// Still going and past the due date.
  final int overdue;

  int of(TaskTab t) => switch (t) {
        TaskTab.waiting => waiting,
        TaskTab.open => open,
        TaskTab.done => resolved,
        TaskTab.cancelled => cancelled,
      };
}

/// One line of a task's history (`TaskEvent`).
class AdminTaskEvent {
  const AdminTaskEvent({required this.type, required this.byName, this.at, this.note});
  factory AdminTaskEvent.fromJson(Json j) => AdminTaskEvent(
        type: _str(j['type']),
        byName: _str((j['by'] as Map?)?['name']),
        at: _time(j['at']),
        note: _strOrNull(j['note']),
      );

  /// created, edited, resolve_requested, verified, rejected, cancelled.
  final String type;
  final String byName;
  final DateTime? at;
  final String? note;
}

/// A task as the office sees it (`Task`).
class AdminTask {
  const AdminTask({
    required this.id,
    required this.title,
    required this.status,
    required this.assigneeId,
    required this.assigneeName,
    this.assigneeCode = '',
    this.branchId = '',
    this.createdByName = '',
    this.note,
    this.dueDate,
    this.overdue = false,
    this.resolveNote,
    this.resolveRequestedAt,
    this.decisionNote,
    this.decidedAt,
    this.events = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory AdminTask.fromJson(Json j) {
    final a = (j['assignee'] as Map?) ?? const {};
    return AdminTask(
      id: _str(j['id']),
      title: _str(j['title']),
      status: _str(j['status']),
      assigneeId: _str(a['id']),
      assigneeName: _str(a['name']),
      assigneeCode: _str(a['employeeCode']),
      branchId: _str(j['branchId']),
      createdByName: _str((j['createdBy'] as Map?)?['name']),
      note: _strOrNull(j['note']),
      dueDate: _strOrNull(j['dueDate']),
      overdue: j['overdue'] == true,
      resolveNote: _strOrNull(j['resolveNote']),
      resolveRequestedAt: _time(j['resolveRequestedAt']),
      decisionNote: _strOrNull(j['decisionNote']),
      decidedAt: _time(j['decidedAt']),
      events: [for (final e in (j['events'] as List?) ?? const []) if (e is Json) AdminTaskEvent.fromJson(e)],
      createdAt: _time(j['createdAt']),
      updatedAt: _time(j['updatedAt']),
    );
  }

  final String id;
  final String title;

  /// open, resolve_requested, resolved, cancelled.
  final String status;
  final String assigneeId;
  final String assigneeName;
  final String assigneeCode;
  final String branchId;
  final String createdByName;
  final String? note;

  /// Dhaka date `YYYY-MM-DD`.
  final String? dueDate;

  /// The server's flag: unfinished and past the due date.
  final bool overdue;
  final String? resolveNote;
  final DateTime? resolveRequestedAt;
  final String? decisionNote;
  final DateTime? decidedAt;
  final List<AdminTaskEvent> events;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get going => status == 'open' || status == 'resolve_requested';

  /// The server's flag, or (when the answer is from an earlier day) an unfinished task whose due date has passed.
  bool isOverdue(String today) => going && (overdue || (dueDate != null && dueDate!.compareTo(today) < 0));

  /// Verify and reject are for a task the staff member marked done.
  bool get canDecide => status == 'resolve_requested';

  /// Cancel is for a task still going.
  bool get canCancel => going;

  /// "Name · code" of the assignee.
  String get who => [assigneeName, assigneeCode].where((s) => s.isNotEmpty).join(' · ');
}

/// A list of tasks: overdue ones first, otherwise the server's order (newest first).
List<AdminTask> sortTasks(List<AdminTask> rows, String today) {
  final late = [for (final t in rows) if (t.isOverdue(today)) t];
  return [...late, for (final t in rows) if (!t.isOverdue(today)) t];
}

/// Of two answers about the same task, the later one (the decision's own answer, or a list read after it).
AdminTask newerTask(AdminTask a, AdminTask? b) {
  if (b == null || b.id != a.id) return a;
  final at = a.updatedAt, bt = b.updatedAt;
  if (at == null) return b;
  if (bt == null) return a;
  return bt.isAfter(at) ? b : a;
}

/// Why a new task cannot be sent yet.
enum TaskFormError { noAssignee, noTitle, dueInPast }

/// The checks of the new-task form, as the server makes them: a person, a title (1–120 after trimming) and a due date
/// that is today or later (Dhaka).
TaskFormError? checkTaskForm({required String? assigneeId, required String title, required String? dueDate, required String today}) {
  if (assigneeId == null || assigneeId.isEmpty) return TaskFormError.noAssignee;
  final t = title.trim();
  if (t.isEmpty || t.length > 120) return TaskFormError.noTitle;
  if (dueDate != null && dueDate.compareTo(today) < 0) return TaskFormError.dueInPast;
  return null;
}

/// `YYYY-MM-DD` of a picked calendar day (its year, month and day; the time is ignored).
String ymdOfDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
