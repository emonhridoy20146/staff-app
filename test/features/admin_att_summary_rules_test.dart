import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/admin/src/admin_att_summary_domain.dart';

/// FR-M-137: the pure rules of the branch attendance month (`AttendanceSummaryRow`, contract 1.55.0 / 1.60.0).
void main() {
  AttSummaryRow row(String id, String name, {int absent = 0, int late = 0}) => AttSummaryRow.fromJson({'userId': id, 'userName': name, 'absent': absent, 'late': late});

  test('a row is read as the server counted it; missing figures are zero', () {
    final r = AttSummaryRow.fromJson({
      'userId': 'u-1', 'userName': 'সজীব আহমেদ', 'present': 20, 'late': 3, 'absent': 1, 'leave': 2, 'holiday': 1, 'weeklyOff': 4, //
      'lateMin': 160, 'overtimeMin': 75, 'offDaysWorked': 1, 'smallLateCount': 2, 'bigLateCount': 1, 'bigLateHalfDays': 1,
      'manualHalfDays': 2, 'lateDeductionDays': 0.5, 'lateAbsences': 0,
    });
    expect([r.present, r.late, r.absent, r.leave, r.holiday, r.weeklyOff], [20, 3, 1, 2, 1, 4]);
    expect(r.halfDays, 3, reason: 'half days by the late rule and set by an admin');
    expect(r.lateDeductionDays, 0.5);
    expect(r.overtimeMin, 75);
    final empty = AttSummaryRow.fromJson({'userId': 'u-2'});
    expect([empty.present, empty.absent, empty.halfDays], [0, 0, 0]);
    expect(empty.lateDeductionDays, 0);
  });

  test('an older server without lateDeductionDays: the whole days of lateAbsences', () {
    expect(AttSummaryRow.fromJson({'userId': 'u', 'lateAbsences': 2}).lateDeductionDays, 2);
    expect(AttSummaryRow.fromJson({'userId': 'u', 'lateAbsences': 2, 'lateDeductionDays': 2.5}).lateDeductionDays, 2.5);
  });

  test('most absences first, then most late, then the name; or most late first; or by name', () {
    final rows = [row('a', 'খ', absent: 1, late: 5), row('b', 'ক', absent: 3), row('c', 'গ', absent: 1, late: 5), row('d', 'ঘ', absent: 1, late: 2)];
    expect(sortAttSummary(rows, AttSummarySort.absent).map((r) => r.userId), ['b', 'a', 'c', 'd']);
    expect(sortAttSummary(rows, AttSummarySort.late).map((r) => r.userId), ['a', 'c', 'd', 'b']);
    expect(sortAttSummary(rows, AttSummarySort.name).map((r) => r.userId), ['b', 'a', 'c', 'd']);
    expect(rows.first.userId, 'a', reason: 'the list given is not changed');
    expect(attSummarySortOf('late'), AttSummarySort.late);
    expect(attSummarySortOf('x'), isNull);
  });

  test("the month's totals", () {
    final s = attSummaryTotals([row('a', 'ক', absent: 2, late: 1), row('b', 'খ', absent: 1)]);
    expect((s.people, s.absent, s.late, s.leave), (2, 3, 1, 0));
    expect(attSummaryTotals(const []).people, 0);
  });

  test('a month in a link: never after the current one, the current one when broken', () {
    expect(attSummaryMonth('2026-10', '2026-11'), '2026-10');
    expect(attSummaryMonth('2026-11', '2026-11'), '2026-11');
    expect(attSummaryMonth('2026-12', '2026-11'), '2026-11');
    expect(attSummaryMonth('2026-13', '2026-11'), '2026-11');
    expect(attSummaryMonth('nov', '2026-11'), '2026-11');
    expect(attSummaryMonth(null, '2026-11'), '2026-11');
  });
}
