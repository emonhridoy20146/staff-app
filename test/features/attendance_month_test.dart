import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/time/clock.dart';
import 'package:staff_app/features/attendance/src/attendance_domain.dart';

/// FR-M-107 (field-api FR-ATT-019, contract 1.79.0): every date of the month on the attendance screen.
void main() {
  test('every date of a month, leap February and year end', () {
    expect(datesOfMonth('2026-12'), hasLength(31));
    expect(datesOfMonth('2026-12').first, '2026-12-01');
    expect(datesOfMonth('2026-12').last, '2026-12-31');
    expect(datesOfMonth('2028-02'), hasLength(29));
    expect(datesOfMonth('2027-02'), hasLength(28));
    expect(weekdayOf('2026-12-04'), DateTime.friday);
  });

  test('past, today and future from the Dhaka business date; the row turns at Dhaka midnight (18:00 UTC)', () {
    final before = FixedClock(DateTime.utc(2026, 12, 9, 17, 59)).businessDate(); // 23:59 Dhaka on the 9th
    final after = FixedClock(DateTime.utc(2026, 12, 9, 18)).businessDate(); // 00:00 Dhaka on the 10th
    expect(before, '2026-12-09');
    expect(after, '2026-12-10');
    expect(tenseOf('2026-12-10', before), DateTense.future);
    expect(tenseOf('2026-12-10', after), DateTense.today);
    expect(tenseOf('2026-12-09', after), DateTense.past);
  });

  test('monthDates: stored days for the past and today, the planned kind for the dates to come', () {
    final e = monthDates<String>('2026-12', today: '2026-12-09', days: {'2026-12-03': 'absent', '2026-12-09': 'today', '2026-12-20': 'ignored'}, upcoming: {'2026-12-11': 'weekly_off', '2026-12-16': 'holiday'});
    expect(e, hasLength(31));
    expect((e[2].tense, e[2].day), (DateTense.past, 'absent'));
    expect((e[0].day, e[0].tense), (null, DateTense.past), reason: 'a past date the phone has no day for is still listed');
    expect((e[8].tense, e[8].day), (DateTense.today, 'today'));
    expect((e[10].tense, e[10].plannedKind), (DateTense.future, 'weekly_off'));
    expect((e[19].day, e[19].plannedKind), (null, null), reason: 'a future date never takes a stored day');
    expect(e[15].plannedKind, 'holiday');
  });

  test('marks: the wire status in words; late and half day from the late kind; planned kinds', () {
    expect(markOfStatus('absent'), DayMark.absent);
    expect(markOfStatus('leave'), DayMark.leave);
    expect(markOfStatus('holiday'), DayMark.holiday);
    expect(markOfStatus('weekly_off'), DayMark.weeklyOff);
    expect(markOfStatus('present'), DayMark.present);
    expect(markOfStatus('late'), DayMark.late);
    expect(markOfStatus('present', lateKind: LateKind.small), DayMark.late);
    expect(markOfStatus('late', lateKind: LateKind.big, halfDay: true), DayMark.halfDay);
    expect(markOfStatus('on_duty'), DayMark.onDuty);
    expect(markOfStatus('on_break'), DayMark.onBreak);
    expect(markOfStatus('off_duty'), DayMark.offDuty);
    expect(markOfStatus('not_started'), DayMark.notStarted);
    expect(markOfStatus(null), DayMark.noData);
    expect(plannedMark('weekly_off'), DayMark.weeklyOff);
    expect(plannedMark('holiday'), DayMark.holiday);
    expect(plannedMark('leave'), DayMark.leave);
    expect(plannedMark('working'), DayMark.upcoming);
    expect(plannedMark(null), DayMark.upcoming);
  });

  test('upcomingKinds reads the server list and ignores what an older server or bad data sends', () {
    expect(upcomingKinds([
      {'businessDate': '2026-12-10', 'kind': 'working'},
      {'businessDate': '2026-12-11', 'kind': 'weekly_off'},
      {'kind': 'holiday'},
      'x',
    ]), {'2026-12-10': 'working', '2026-12-11': 'weekly_off'});
    expect(upcomingKinds(null), isEmpty);
  });
}
