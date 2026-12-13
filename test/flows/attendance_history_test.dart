import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/attendance/src/attendance_data.dart';
import 'package:staff_app/features/attendance/src/attendance_domain.dart';

import 'attendance_late_tiers_test.dart' show novemberAnswer;
import 'helpers.dart';

/// FR-M-130 (owner report 2026-12-13): past days and days marked absent came from the server but were never stored,
/// because `countedPresent` (a boolean on the wire) was read as a number. Now every day of the month is kept, from
/// the sync feed and from the month fetch alike, and an absent day shows as absent.
void main() {
  Map<String, Object?> absentDay(String date) => {
        'id': 'ad-$date',
        'businessDate': date,
        'status': 'absent',
        'firstIn': null,
        'lastOut': null,
        'breakMin': 0,
        'lateMin': 0,
        'halfDay': false,
        'flags': const <String>[],
        'countedPresent': false,
      };

  test('a server day with a boolean countedPresent is stored (sync feed)', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    await h.read(syncHandlerRegistryProvider).pullFor('attendance_day')!.upsert(db, 'x', absentDay('2026-11-10'));
    final row = await (db.select(db.attendanceDays)..where((t) => t.businessDate.equals('2026-11-10'))).getSingle();
    expect((row.status, row.countedPresent), ('absent', 0));
    await h.dispose();
  });

  test('the month fetch stores every day, absent ones shown as absent; one unreadable day drops nothing else', () async {
    final h = Harness();
    await h.signIn();
    final answer = novemberAnswer();
    final days = [
      ...(answer['days']! as List).cast<Map<String, Object?>>(),
      absentDay('2026-11-10'),
      {'businessDate': '2026-11-12', 'status': 'present', 'firstIn': 42}, // unreadable
    ];
    h.api.myMonths['2026-11'] = {...answer, 'days': days};
    final sub = h.container.listen(attendanceMonthProvider('2026-11'), (_, _) {});
    expect(await h.read(attendanceServiceProvider).refreshMonth('2026-11'), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final v = h.read(attendanceMonthProvider('2026-11'))!;
    final byDate = {for (final d in v.days) d.date: d};
    expect(byDate['2026-11-10']!.row.status, 'absent');
    expect(markOfStatus('absent'), DayMark.absent);
    final db = h.read(databaseProvider);
    expect((await db.select(db.attendanceDays).get()).length, days.length - 1, reason: 'all but the unreadable day');
    sub.close();
    await h.dispose();
  });
}
