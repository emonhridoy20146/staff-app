import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/admin/src/admin_ops_domain.dart' show actionReasonValid;
import 'package:staff_app/features/admin/src/admin_tasks_domain.dart';

/// FR-M-135: the pure rules of the office's task screens (contract 1.20.0 `Task`, `TaskCounts`).
void main() {
  Map<String, Object?> task({String id = 't-1', String status = 'open', String? due, bool overdue = false, String updatedAt = '2026-11-15T04:00:00Z'}) => {
        'id': id, 'branchId': 'br-01', 'title': 'কাজ', 'status': status, 'overdue': overdue, 'dueDate': due, //
        'assignee': {'id': 'u-1', 'name': 'সজীব আহমেদ', 'employeeCode': 'FS021'},
        'createdBy': {'id': 'u-sa', 'name': 'অফিস'},
        'note': '  ', 'resolveNote': 'জমা দিয়েছি', 'resolveRequestedAt': '2026-11-15T03:00:00Z',
        'events': [
          {'type': 'created', 'by': {'id': 'u-sa', 'name': 'অফিস'}, 'at': '2026-11-14T03:00:00Z', 'note': null},
          {'type': 'rejected', 'by': {'id': 'u-sa', 'name': 'অফিস'}, 'at': '2026-11-14T05:00:00Z', 'note': 'আবার করুন'},
          'bad',
        ],
        'createdAt': '2026-11-14T03:00:00Z', 'updatedAt': updatedAt,
      };

  test('a Task is read as the office sees it', () {
    final t = AdminTask.fromJson(task(status: 'resolve_requested', due: '2026-11-16'));
    expect(t.who, 'সজীব আহমেদ · FS021');
    expect(t.note, isNull, reason: 'a blank note is no note');
    expect(t.resolveNote, 'জমা দিয়েছি');
    expect(t.events.map((e) => e.type), ['created', 'rejected']);
    expect(t.events.last.note, 'আবার করুন');
    expect(t.createdByName, 'অফিস');
    expect(t.canDecide, isTrue);
    expect(t.canCancel, isTrue);
  });

  test('only a task marked done can be verified or rejected; a finished one cannot be cancelled', () {
    expect(AdminTask.fromJson(task()).canDecide, isFalse);
    expect(AdminTask.fromJson(task()).canCancel, isTrue);
    for (final s in ['resolved', 'cancelled']) {
      final t = AdminTask.fromJson(task(status: s));
      expect(t.canDecide, isFalse, reason: s);
      expect(t.canCancel, isFalse, reason: s);
    }
  });

  test('overdue: the server flag, or a due date before today (Dhaka) on an unfinished task', () {
    expect(AdminTask.fromJson(task(overdue: true)).isOverdue('2026-11-15'), isTrue);
    expect(AdminTask.fromJson(task(due: '2026-11-14')).isOverdue('2026-11-15'), isTrue);
    expect(AdminTask.fromJson(task(due: '2026-11-15')).isOverdue('2026-11-15'), isFalse, reason: 'due today is not late yet');
    expect(AdminTask.fromJson(task(due: '2026-11-14', status: 'resolved')).isOverdue('2026-11-15'), isFalse);
    expect(AdminTask.fromJson(task(due: '2026-11-14', status: 'cancelled', overdue: true)).isOverdue('2026-11-15'), isFalse);
  });

  test('the open list shows overdue tasks first, otherwise in the server order', () {
    final rows = [
      AdminTask.fromJson(task(id: 'a')),
      AdminTask.fromJson(task(id: 'b', due: '2026-11-10')),
      AdminTask.fromJson(task(id: 'c')),
      AdminTask.fromJson(task(id: 'd', overdue: true)),
    ];
    expect(sortTasks(rows, '2026-11-15').map((t) => t.id), ['b', 'd', 'a', 'c']);
  });

  test('counts of every list, missing ones as zero', () {
    final c = TaskCounts.fromJson({'open': 4, 'resolve_requested': 2, 'resolved': 9, 'overdue': 1});
    expect([for (final t in TaskTab.values) c.of(t)], [2, 4, 9, 0]);
    expect(c.overdue, 1);
    expect(TaskCounts.fromJson(null).of(TaskTab.open), 0);
    expect([for (final t in TaskTab.values) taskTabStatus(t)], ['resolve_requested', 'open', 'resolved', 'cancelled']);
    expect(taskTabOf('done'), TaskTab.done);
    expect(taskTabOf('x'), isNull);
  });

  test("a decision's own answer wins over an older cached read of the same task", () {
    final cached = AdminTask.fromJson(task(status: 'resolve_requested', updatedAt: '2026-11-15T03:00:00Z'));
    final answer = AdminTask.fromJson(task(status: 'resolved', updatedAt: '2026-11-15T04:00:00Z'));
    expect(newerTask(cached, answer).status, 'resolved');
    expect(newerTask(answer, cached).status, 'resolved');
    expect(newerTask(cached, null).status, 'resolve_requested');
    expect(newerTask(cached, AdminTask.fromJson(task(id: 'other', status: 'resolved'))).status, 'resolve_requested');
  });

  test('a new task needs a person, a title of 1-120 characters, and a due date of today or later', () {
    TaskFormError? check({String? who = 'u-1', String title = 'কাজ', String? due}) => checkTaskForm(assigneeId: who, title: title, dueDate: due, today: '2026-11-15');
    expect(check(), isNull);
    expect(check(who: null), TaskFormError.noAssignee);
    expect(check(title: '   '), TaskFormError.noTitle);
    expect(check(title: 'ক' * 121), TaskFormError.noTitle);
    expect(check(title: 'ক' * 120), isNull);
    expect(check(due: '2026-11-14'), TaskFormError.dueInPast);
    expect(check(due: '2026-11-15'), isNull, reason: 'today is allowed');
    expect(ymdOfDay(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
  });

  test("reject's reason follows the server: at least five characters after trimming", () {
    expect(actionReasonValid('  abcd '), isFalse);
    expect(actionReasonValid('abcde'), isTrue);
  });
}
