/// Attendance rules (pure). Events: work_in, break_start, break_end, work_out.
library;

import 'dart:convert';

enum AttendanceEventType { workIn, breakStart, breakEnd, workOut }

extension AttendanceEventTypeX on AttendanceEventType {
  String get wire => switch (this) {
        AttendanceEventType.workIn => 'work_in',
        AttendanceEventType.breakStart => 'break_start',
        AttendanceEventType.breakEnd => 'break_end',
        AttendanceEventType.workOut => 'work_out',
      };
  static AttendanceEventType fromWire(String s) => AttendanceEventType.values.firstWhere((e) => e.wire == s);
}

enum DayStatus { notStarted, onDuty, onBreak, offDuty }

class BreakSpan {
  const BreakSpan(this.start, this.end);
  final DateTime start;
  final DateTime? end;
  Duration length(DateTime now) => (end ?? now).difference(start);
}

class AttendanceDay {
  const AttendanceDay({required this.status, this.firstIn, this.lastOut, this.breaks = const [], this.lateMin = 0, this.lateKind = LateKind.none, this.override});
  final DayStatus status;
  final DateTime? firstIn;
  final DateTime? lastOut;
  final List<BreakSpan> breaks;
  final int lateMin;

  /// Small or big late (FR-ATT-015, contract 1.55.0); [LateKind.none] when on time.
  final LateKind lateKind;

  /// FR-M-093 (1.60.0): an admin set this day's result; the server's day then wins over the phone's estimate.
  final DayOverride? override;

  /// A big late day is a half duty day (while `attendance.bigLateIsHalfDay` is on); so is a half-day override.
  bool get halfDay => lateKind == LateKind.big || (override?.isHalfDay ?? false);

  AttendanceDay withLate(int minutes, LateKind kind, {DayOverride? override}) =>
      AttendanceDay(status: status, firstIn: firstIn, lastOut: lastOut, breaks: breaks, lateMin: minutes, lateKind: kind, override: override ?? this.override);

  Duration breakTotal(DateTime now) => breaks.fold(Duration.zero, (s, b) => s + b.length(now));
  BreakSpan? get openBreak => breaks.isNotEmpty && breaks.last.end == null ? breaks.last : null;
  Duration dutyTotal(DateTime now) =>
      firstIn == null ? Duration.zero : (lastOut ?? now).difference(firstIn!) - breakTotal(lastOut ?? now);
}

class AttendanceEventIn {
  const AttendanceEventIn(this.type, this.at);
  final AttendanceEventType type;
  final DateTime at;
}

/// Allowed next events for a status.
Set<AttendanceEventType> allowedNext(DayStatus s) => switch (s) {
      DayStatus.notStarted => {AttendanceEventType.workIn},
      DayStatus.onDuty => {AttendanceEventType.breakStart, AttendanceEventType.workOut},
      DayStatus.onBreak => {AttendanceEventType.breakEnd},
      DayStatus.offDuty => {AttendanceEventType.workIn},
    };

/// Folds the day's events (ordered by time). [dutyStart] like "09:00"
/// (Dhaka), [graceMin] from settings; [dhakaMidnightUtc] = 00:00 Dhaka of
/// the business day in UTC. [rules] split a late into small or big.
AttendanceDay computeDay(
  List<AttendanceEventIn> events, {
  required DateTime dhakaMidnightUtc,
  String dutyStart = '09:00',
  int graceMin = 15,
  LateRules rules = const LateRules(),
}) {
  var status = DayStatus.notStarted;
  DateTime? firstIn;
  DateTime? lastOut;
  final breaks = <BreakSpan>[];
  for (final e in events) {
    if (!allowedNext(status).contains(e.type)) continue; // ignore impossible sequences
    switch (e.type) {
      case AttendanceEventType.workIn:
        firstIn ??= e.at;
        lastOut = null;
        status = DayStatus.onDuty;
      case AttendanceEventType.breakStart:
        breaks.add(BreakSpan(e.at, null));
        status = DayStatus.onBreak;
      case AttendanceEventType.breakEnd:
        final b = breaks.removeLast();
        breaks.add(BreakSpan(b.start, e.at));
        status = DayStatus.onDuty;
      case AttendanceEventType.workOut:
        lastOut = e.at;
        status = DayStatus.offDuty;
    }
  }
  var late = 0;
  if (firstIn != null) {
    final p = dutyStart.split(':').map(int.parse).toList();
    final start = dhakaMidnightUtc.add(Duration(hours: p[0], minutes: p[1]));
    final diff = firstIn.difference(start).inMinutes;
    if (diff > graceMin) late = diff;
  }
  return AttendanceDay(status: status, firstIn: firstIn, lastOut: lastOut, breaks: breaks, lateMin: late, lateKind: classifyLate(late, rules));
}

// ── late tiers (FR-ATT-015, contract 1.55.0, owner 2026-11-30) ───────────────
//
// Within the grace a work-in is not late. A late of less than
// `bigLateAfterMin` from the shift start is small: every `smallLatesPerAbsent`
// small lates of a month make one absent day. A late of `bigLateAfterMin` or
// more is big: that day is a half duty day (0.5 day deducted, so two big lates
// make one absent day). Counting starts again every month. The numbers come
// from the server's settings or the month's `rules`; the defaults below are
// only used until the server has sent them.

enum LateKind { none, small, big }

extension LateKindX on LateKind {
  String get wire => name;
  static LateKind? fromWire(Object? s) => switch (s) {
        'none' => LateKind.none,
        'small' => LateKind.small,
        'big' => LateKind.big,
        _ => null,
      };
}

/// The late rules in force: the month's `rules` (GET /attendance/me/month) or
/// the settings `attendance.bigLateAfterMin`, `attendance.smallLatesPerAbsent`
/// (0 = small lates are never deducted), `attendance.bigLateIsHalfDay`
/// (false = every late is small).
class LateRules {
  const LateRules({this.bigLateAfterMin = 120, this.smallLatesPerAbsent = 3, this.bigLateIsHalfDay = true});

  factory LateRules.fromJson(Map<String, dynamic> j, {LateRules fallback = const LateRules()}) {
    final big = j['bigLateAfterMin'];
    final small = j['smallLatesPerAbsent'];
    final half = j['bigLateIsHalfDay'];
    return LateRules(
      bigLateAfterMin: big is num && big > 0 ? big.toInt() : fallback.bigLateAfterMin,
      smallLatesPerAbsent: small is num && small >= 0 ? small.toInt() : fallback.smallLatesPerAbsent,
      bigLateIsHalfDay: half is bool ? half : fallback.bigLateIsHalfDay,
    );
  }

  /// From the server settings snapshot (namespaced keys).
  factory LateRules.fromSettings(Map<String, dynamic> settings) => LateRules.fromJson({
        'bigLateAfterMin': settings['attendance.bigLateAfterMin'],
        'smallLatesPerAbsent': settings['attendance.smallLatesPerAbsent'],
        'bigLateIsHalfDay': settings['attendance.bigLateIsHalfDay'],
      });

  final int bigLateAfterMin;
  final int smallLatesPerAbsent;
  final bool bigLateIsHalfDay;

  /// Big lates that make one absent day: a big late is half a day, so 2. Null when big lates do not exist.
  int? get bigLatesPerAbsent => bigLateIsHalfDay ? 2 : null;

  Map<String, dynamic> toJson() => {'bigLateAfterMin': bigLateAfterMin, 'smallLatesPerAbsent': smallLatesPerAbsent, 'bigLateIsHalfDay': bigLateIsHalfDay};

  @override
  bool operator ==(Object other) =>
      other is LateRules && other.bigLateAfterMin == bigLateAfterMin && other.smallLatesPerAbsent == smallLatesPerAbsent && other.bigLateIsHalfDay == bigLateIsHalfDay;

  @override
  int get hashCode => Object.hash(bigLateAfterMin, smallLatesPerAbsent, bigLateIsHalfDay);
}

/// [lateMin] are minutes from the shift start, already 0 within the grace.
LateKind classifyLate(int lateMin, LateRules rules) {
  if (lateMin <= 0) return LateKind.none;
  if (rules.bigLateIsHalfDay && lateMin >= rules.bigLateAfterMin) return LateKind.big;
  return LateKind.small;
}

/// The kind of a stored day: the server's `lateKind` when it sent one (1.55.0), otherwise worked out from
/// `lateMin` with [rules] (a day stored from an older server).
LateKind lateKindOf({required String? wire, required int lateMin, required LateRules rules}) =>
    LateKindX.fromWire(wire) ?? classifyLate(lateMin, rules);

/// One month's late counters (`AttendanceSummaryRow`, 1.55.0), from the server or worked out on the phone from
/// the synced days ([LateMonthSummary.fromDays]).
class LateMonthSummary {
  const LateMonthSummary({
    required this.smallLateCount,
    required this.bigLateCount,
    required this.bigLateHalfDays,
    required this.smallLateAbsences,
    required this.bigLateAbsentDays,
    required this.lateDeductionDays,
    this.absenceDates = const {},
  });

  /// `summary` of GET /attendance/me/month; null when the server sent none (an exempt user).
  static LateMonthSummary? fromJson(Object? j) {
    if (j is! Map) return null;
    int i(String k) => (j[k] as num?)?.toInt() ?? 0;
    double d(String k) => (j[k] as num?)?.toDouble() ?? 0;
    final small = i('smallLateCount');
    final big = i('bigLateCount');
    final half = j['bigLateHalfDays'] is num ? i('bigLateHalfDays') : big;
    final smallAbs = i('smallLateAbsences');
    final bigAbs = j['bigLateAbsentDays'] is num ? d('bigLateAbsentDays') : half * 0.5;
    return LateMonthSummary(
      smallLateCount: small,
      bigLateCount: big,
      bigLateHalfDays: half,
      smallLateAbsences: smallAbs,
      bigLateAbsentDays: bigAbs,
      lateDeductionDays: j['lateDeductionDays'] is num ? d('lateDeductionDays') : smallAbs + bigAbs,
    );
  }

  /// Works the month out from its days (any order; only days of [month] `YYYY-MM` count), the same way the
  /// server does. [absenceDates] are the small late days that complete a group (the 3rd, 6th, … with 3).
  factory LateMonthSummary.fromDays(Iterable<({String date, int lateMin, LateKind kind})> days, {required String month, required LateRules rules}) {
    final inMonth = [for (final d in days) if (d.date.startsWith(month)) d]..sort((a, b) => a.date.compareTo(b.date));
    final small = [for (final d in inMonth) if (d.kind == LateKind.small) d.date];
    final big = inMonth.where((d) => d.kind == LateKind.big).length;
    final per = rules.smallLatesPerAbsent;
    final dates = <String>{if (per > 0) for (var i = per - 1; i < small.length; i += per) small[i]};
    final half = rules.bigLateIsHalfDay ? big : 0;
    final smallAbs = per > 0 ? small.length ~/ per : 0;
    return LateMonthSummary(
      smallLateCount: small.length,
      bigLateCount: big,
      bigLateHalfDays: half,
      smallLateAbsences: smallAbs,
      bigLateAbsentDays: half * 0.5,
      lateDeductionDays: smallAbs + half * 0.5,
      absenceDates: dates,
    );
  }

  final int smallLateCount;
  final int bigLateCount;
  final int bigLateHalfDays;
  final int smallLateAbsences;
  final double bigLateAbsentDays;
  final double lateDeductionDays;
  final Set<String> absenceDates;

  bool get anyLate => smallLateCount > 0 || bigLateCount > 0;

  /// Small lates towards the next absent day (2 of 3); null when small lates are never deducted.
  int? smallProgress(LateRules r) => r.smallLatesPerAbsent > 0 ? smallLateCount % r.smallLatesPerAbsent : null;

  /// Half days towards the next whole absent day (1 of 2); null when big lates do not exist.
  int? bigProgress(LateRules r) => r.bigLatesPerAbsent == null ? null : bigLateHalfDays % r.bigLatesPerAbsent!;

  Map<String, dynamic> toJson() => {
        'smallLateCount': smallLateCount,
        'bigLateCount': bigLateCount,
        'bigLateHalfDays': bigLateHalfDays,
        'smallLateAbsences': smallLateAbsences,
        'bigLateAbsentDays': bigLateAbsentDays,
        'lateDeductionDays': lateDeductionDays,
      };
}

/// `YYYY-MM` shifted by [delta] months.
String shiftMonth(String ym, int delta) {
  final p = ym.split('-').map(int.parse).toList();
  final total = p[0] * 12 + (p[1] - 1) + delta;
  return '${total ~/ 12}-${(total % 12 + 1).toString().padLeft(2, '0')}';
}

// ── the whole month on the attendance screen (FR-M-107, field-api FR-ATT-019, contract 1.79.0) ──────────────────
//
// Every date of a month is listed: the past ones and today from the days the phone holds, the dates still to come
// muted, with the kind of day the server says they will be (weekly off, holiday, approved leave).

/// Every date (`YYYY-MM-DD`) of a `YYYY-MM` month, oldest first.
List<String> datesOfMonth(String month) {
  final p = month.split('-').map(int.parse).toList();
  final last = DateTime.utc(p[0], p[1] + 1, 0).day;
  return [for (var d = 1; d <= last; d++) '$month-${d.toString().padLeft(2, '0')}'];
}

/// Weekday of a business date, 1 = Monday … 7 = Sunday (as [DateTime.weekday]).
int weekdayOf(String ymd) => DateTime.parse('${ymd}T00:00:00Z').weekday;

enum DateTense { past, today, future }

/// [today] is the Dhaka business date (core/time clock), so the row turns at Dhaka midnight.
DateTense tenseOf(String date, String today) {
  final c = date.compareTo(today);
  return c < 0 ? DateTense.past : (c == 0 ? DateTense.today : DateTense.future);
}

/// What a date row says first. Words and an icon, never colour alone.
enum DayMark { present, late, halfDay, absent, leave, holiday, weeklyOff, onDuty, onBreak, offDuty, notStarted, noData, upcoming }

/// The mark of a day the server (or this phone, for today) knows, from its wire `status`
/// (not_started, on_duty, on_break, off_duty, present, late, absent, leave, holiday, weekly_off).
/// An admin's override is already in the server's status.
DayMark markOfStatus(String? status, {LateKind lateKind = LateKind.none, bool halfDay = false}) => switch (status) {
      'absent' => DayMark.absent,
      'leave' => DayMark.leave,
      'holiday' => DayMark.holiday,
      'weekly_off' => DayMark.weeklyOff,
      'on_duty' => DayMark.onDuty,
      'on_break' => DayMark.onBreak,
      'off_duty' => DayMark.offDuty,
      'not_started' => DayMark.notStarted,
      'present' || 'late' => halfDay ? DayMark.halfDay : (lateKind != LateKind.none || status == 'late' ? DayMark.late : DayMark.present),
      null => DayMark.noData,
      _ => DayMark.present,
    };

/// The mark of a date still to come from the server's `upcoming[].kind`; a plain working day (or an older server
/// that sends nothing) is just "upcoming".
DayMark plannedMark(String? kind) => switch (kind) {
      'weekly_off' => DayMark.weeklyOff,
      'holiday' => DayMark.holiday,
      'leave' => DayMark.leave,
      _ => DayMark.upcoming,
    };

/// One date of the month on the attendance screen; [T] is the stored day (the data layer's month day).
class MonthDateEntry<T> {
  const MonthDateEntry({required this.date, required this.tense, this.day, this.plannedKind});
  final String date;
  final DateTense tense;

  /// The day the phone holds (past days and today); null when none was synced or fetched.
  final T? day;

  /// A date still to come: the server's `kind` (working, weekly_off, holiday, leave); null when unknown.
  final String? plannedKind;
}

/// Every date of [month]: past dates and today with the stored day (or none), dates after [today] with their planned
/// kind. [days] are the phone's days of the month by date, [upcoming] the server's kinds of the dates to come.
List<MonthDateEntry<T>> monthDates<T>(String month, {required String today, required Map<String, T> days, Map<String, String> upcoming = const {}}) => [
      for (final d in datesOfMonth(month))
        switch (tenseOf(d, today)) {
          DateTense.future => MonthDateEntry<T>(date: d, tense: DateTense.future, plannedKind: upcoming[d]),
          final t => MonthDateEntry<T>(date: d, tense: t, day: days[d]),
        },
    ];

/// The server's `upcoming` (contract 1.79.0) as date → kind; empty for an older server.
Map<String, String> upcomingKinds(Object? json) => {
      if (json is List)
        for (final x in json.whereType<Map<String, dynamic>>())
          if (x['businessDate'] is String && x['kind'] is String) x['businessDate'] as String: x['kind'] as String,
    };

// ── admin override (FR-M-093, contract 1.60.0) ───────────────────────────────
//
// An admin can set a day's result (present, half day, absent, leave, …) with a reason. The server's day then carries
// `override {status, reason, byName, at}` (null when none), the flag `overridden` and `countedPresent` (how much of a
// present day it counts: 1, 0.5 or 0). The phone shows who changed it and why, and never puts its own estimate over
// it. A half-day override is `status: present` with `halfDay: true` on the day.

/// The admin's decision on a day.
class DayOverride {
  const DayOverride({required this.status, required this.reason, this.byName, this.at, this.halfDay = false, this.fromErp = false});

  /// The `override` of an `AttendanceDay` (null, or not an object: no override). [halfDay] is the day's own flag.
  static DayOverride? fromJson(Object? j, {bool halfDay = false}) {
    if (j is! Map || j['status'] is! String) return null;
    return DayOverride(
      status: j['status'] as String,
      reason: (j['reason'] as String?) ?? '',
      byName: j['byName'] as String?,
      at: DateTime.tryParse((j['at'] as String?) ?? '')?.toUtc(),
      halfDay: halfDay || j['halfDay'] == true,
      fromErp: j['source'] == 'erp',
    );
  }

  /// The stored column (see [toJson]); null or unreadable is no override.
  static DayOverride? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  /// Wire status: present | absent | leave | holiday | weekly_off | late | … (an unknown one is shown as sent).
  final String status;
  final String reason;
  final String? byName;
  final DateTime? at;

  /// Present for half a day.
  final bool halfDay;

  /// Corrected by an ERP user in the ERP (contract 1.63.0 `source: erp`); [byName] is then the ERP user.
  final bool fromErp;

  bool get isHalfDay => halfDay && status == 'present';

  Map<String, dynamic> toJson() => {'status': status, 'reason': reason, 'byName': byName, 'at': at?.toIso8601String(), 'halfDay': halfDay, if (fromErp) 'source': 'erp'};
}

/// FR-M-130: the server's `countedPresent` as the phone stores it. The contract (1.60.0) sends a boolean: true is a
/// present day (half of one on a half day), false is none. Until this fix the phone read it as a number, threw on
/// every server day and stored none of them (owner report 2026-12-13: past days "no data", absent days missing). A
/// number (an older fixture) is kept; anything else is null (worked out from the day).
double? countedPresentFromWire(Object? v, {required bool halfDay}) => switch (v) {
      true => halfDay ? 0.5 : 1,
      false => 0,
      num n => n.toDouble(),
      _ => null,
    };

/// How much of a present day a stored day counts: the server's `countedPresent` when it sent one (1.60.0), otherwise
/// worked out from the day (a work-in is a present day, half of one on a half day).
double countedPresentOf({required double? counted, required DateTime? firstIn, required bool halfDay}) =>
    counted ?? (firstIn == null ? 0 : (halfDay ? 0.5 : 1));
