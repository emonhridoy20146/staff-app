import 'admin_domain.dart';

/// One staff member's month of attendance on the admin's staff page (FR-M-098 amendment, owner request
/// 2026-12-03): a calendar from `GET /attendance/days?userId&from&to`, each day coloured by what it counts as (the
/// admin override wins), with a mark on overridden days and the month's override changes as a log.

/// What a day in the calendar counts as.
enum CalKind { present, late, halfDay, absent, leave, off, open, noRecord, future }

/// The kind of [date] for [day] (null: the server has no row for it). The override in force wins over the derived
/// status; a big late day (half day) is its own kind; a day without a row is "no record" up to yesterday and still
/// open today; a date after [today] is future.
CalKind calKindOf(AdminDay? day, String date, String today) {
  if (date.compareTo(today) > 0) return CalKind.future;
  if (day == null) return date == today ? CalKind.open : CalKind.noRecord;
  final o = day.override;
  if (o != null) {
    return switch (o.rawStatus) {
      'present' => CalKind.present,
      'half_day' => CalKind.halfDay,
      'absent' => CalKind.absent,
      'leave' => CalKind.leave,
      'holiday' || 'weekly_off' => CalKind.off,
      'late' => CalKind.late,
      _ => _derived(day),
    };
  }
  return _derived(day);
}

CalKind _derived(AdminDay d) {
  if (d.halfDay) return CalKind.halfDay;
  return switch (d.status) {
    'present' || 'off_duty' => d.isLate ? CalKind.late : CalKind.present,
    'late' => CalKind.late,
    'absent' => CalKind.absent,
    'leave' => CalKind.leave,
    'holiday' || 'weekly_off' => CalKind.off,
    'on_duty' || 'on_break' => d.isLate ? CalKind.late : CalKind.open,
    'not_started' => CalKind.open,
    _ => CalKind.noRecord,
  };
}

/// Days in `YYYY-MM`.
int daysInMonth(String month) {
  final p = month.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1] + 1, 0).day;
}

/// The month's first and last date (`YYYY-MM-DD`).
(String, String) monthRange(String month) => ('$month-01', '$month-${daysInMonth(month).toString().padLeft(2, '0')}');

/// The calendar's cells, weeks starting on Saturday (the Bangladesh office week; Friday is the usual weekly off):
/// nulls before the 1st and after the last day so the length is a multiple of 7.
List<String?> monthCells(String month) {
  final p = month.split('-').map(int.parse).toList();
  final first = DateTime.utc(p[0], p[1], 1);
  // DateTime.weekday: Mon 1 … Sun 7; Saturday (6) → column 0.
  final lead = (first.weekday + 1) % 7;
  final n = daysInMonth(month);
  final cells = <String?>[
    for (var i = 0; i < lead; i++) null,
    for (var d = 1; d <= n; d++) '$month-${d.toString().padLeft(2, '0')}',
  ];
  while (cells.length % 7 != 0) {
    cells.add(null);
  }
  return cells;
}

/// The counts under the calendar (future days left out).
typedef MonthTally = ({int present, int late, int halfDay, int absent, int leave, int off, int overridden});

MonthTally tallyMonth(String month, Map<String, AdminDay> days, String today) {
  var present = 0, late = 0, half = 0, absent = 0, leave = 0, off = 0, overridden = 0;
  for (final date in monthCells(month).whereType<String>()) {
    final d = days[date];
    if (d?.override != null && date.compareTo(today) <= 0) overridden++;
    switch (calKindOf(d, date, today)) {
      case CalKind.present:
        present++;
      case CalKind.late:
        late++;
      case CalKind.halfDay:
        half++;
      case CalKind.absent:
        absent++;
      case CalKind.leave:
        leave++;
      case CalKind.off:
        off++;
      case CalKind.open || CalKind.noRecord || CalKind.future:
        break;
    }
  }
  return (present: present, late: late, halfDay: half, absent: absent, leave: leave, off: off, overridden: overridden);
}

/// The month's changes from `GET /attendance/overrides` (1.63.0), newest first, as the log shows them.
List<({String date, OverrideChange change})> overrideLogOf(Object? raw) => [
      for (final i in ((raw as Map?)?['items'] as List?) ?? const [])
        if (i is Map<String, dynamic> && i['businessDate'] is String) (date: i['businessDate'] as String, change: OverrideChange.fromJson(i)),
    ];

/// Every override change in the month, newest first, with its day.
List<({String date, OverrideChange change})> monthOverrideLog(Map<String, AdminDay> days) {
  final out = [
    for (final d in days.values)
      for (final c in d.history) (date: d.date, change: c),
  ];
  out.sort((a, b) {
    final at = (b.change.at ?? DateTime.utc(0)).compareTo(a.change.at ?? DateTime.utc(0));
    return at != 0 ? at : b.date.compareTo(a.date);
  });
  return out;
}
