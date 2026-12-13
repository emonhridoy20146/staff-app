import '../../../core/api/api_models.dart';

/// A branch's attendance month in the Admin tab (FR-M-137, `GET /attendance/summary`, attendance.view): one row per
/// staff member as the server counted the Dhaka month (`AttendanceSummaryRow`, contract 1.55.0 / 1.60.0). Pure
/// parsing and rules; no I/O. Nothing here is counted on the phone: every figure is the server's.

String _str(Object? v) => v == null ? '' : '$v';
int _int(Object? v) => v is num ? v.toInt() : 0;
double _dec(Object? v) => v is num ? v.toDouble() : 0;

/// One staff member's month (`AttendanceSummaryRow`). A missing figure (an older server) is 0.
class AttSummaryRow {
  const AttSummaryRow({
    required this.userId,
    required this.userName,
    this.present = 0,
    this.late = 0,
    this.absent = 0,
    this.leave = 0,
    this.holiday = 0,
    this.weeklyOff = 0,
    this.lateMin = 0,
    this.dutyMin = 0,
    this.overtimeMin = 0,
    this.overBreakDays = 0,
    this.offDaysWorked = 0,
    this.smallLateCount = 0,
    this.bigLateCount = 0,
    this.bigLateHalfDays = 0,
    this.manualHalfDays = 0,
    this.lateDeductionDays = 0,
  });

  factory AttSummaryRow.fromJson(Json j) => AttSummaryRow(
        userId: _str(j['userId']),
        userName: _str(j['userName']),
        present: _int(j['present']),
        late: _int(j['late']),
        absent: _int(j['absent']),
        leave: _int(j['leave']),
        holiday: _int(j['holiday']),
        weeklyOff: _int(j['weeklyOff']),
        lateMin: _int(j['lateMin']),
        dutyMin: _int(j['dutyMin']),
        overtimeMin: _int(j['overtimeMin']),
        overBreakDays: _int(j['overBreakDays']),
        offDaysWorked: _int(j['offDaysWorked']),
        smallLateCount: _int(j['smallLateCount']),
        bigLateCount: _int(j['bigLateCount']),
        bigLateHalfDays: _int(j['bigLateHalfDays']),
        manualHalfDays: _int(j['manualHalfDays']),
        // Since 1.55.0 the exact value (halves); `lateAbsences` (whole days) is the older servers' figure.
        lateDeductionDays: j['lateDeductionDays'] is num ? _dec(j['lateDeductionDays']) : _dec(j['lateAbsences']),
      );

  final String userId;
  final String userName;

  /// Days counted present (late days and half days included).
  final int present;

  /// Late days (small + big).
  final int late;
  final int absent;
  final int leave;
  final int holiday;
  final int weeklyOff;

  /// Minutes late in the month.
  final int lateMin;
  final int dutyMin;
  final int overtimeMin;
  final int overBreakDays;

  /// Weekly off days and holidays on which the person worked.
  final int offDaysWorked;
  final int smallLateCount;
  final int bigLateCount;

  /// Half duty days because of a big late.
  final int bigLateHalfDays;

  /// Days an admin set to half day.
  final int manualHalfDays;

  /// The days the late rule deducts for pay (halves); not part of [absent].
  final double lateDeductionDays;

  /// Every half day of the month: by the late rule and set by an admin.
  int get halfDays => bigLateHalfDays + manualHalfDays;
}

/// How the month's rows are ordered.
enum AttSummarySort { absent, late, name }

AttSummarySort? attSummarySortOf(String? name) => AttSummarySort.values.where((s) => s.name == name).firstOrNull;

/// The rows in [sort] order: most absences first (then most late days, then by name) by default; most late days
/// first (then most absences); or by name. Ties always fall back to the name, so the order never jumps on a refresh.
List<AttSummaryRow> sortAttSummary(List<AttSummaryRow> rows, AttSummarySort sort) {
  int byName(AttSummaryRow a, AttSummaryRow b) => a.userName.compareTo(b.userName);
  final out = [...rows];
  out.sort(switch (sort) {
    AttSummarySort.absent => (a, b) => b.absent != a.absent ? b.absent - a.absent : (b.late != a.late ? b.late - a.late : byName(a, b)),
    AttSummarySort.late => (a, b) => b.late != a.late ? b.late - a.late : (b.absent != a.absent ? b.absent - a.absent : byName(a, b)),
    AttSummarySort.name => byName,
  });
  return out;
}

/// The month's totals over every row (the header line).
typedef AttSummaryTotals = ({int people, int absent, int late, int leave});

AttSummaryTotals attSummaryTotals(List<AttSummaryRow> rows) => (
      people: rows.length,
      absent: rows.fold(0, (s, r) => s + r.absent),
      late: rows.fold(0, (s, r) => s + r.late),
      leave: rows.fold(0, (s, r) => s + r.leave),
    );

/// `YYYY-MM` when [s] is a month that is not after [current]; otherwise [current] (a link with a future or broken
/// month opens the current one).
String attSummaryMonth(String? s, String current) {
  if (s == null || !RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(s)) return current;
  return s.compareTo(current) > 0 ? current : s;
}
