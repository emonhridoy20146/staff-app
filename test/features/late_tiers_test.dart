import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/format/dates.dart';
import 'package:staff_app/core/format/digits.dart';
import 'package:staff_app/features/attendance/src/attendance_domain.dart';

/// FR-ATT-015 (owner 2026-11-30, contract 1.55.0), FR-M-087: within the grace not late; a late under
/// `bigLateAfterMin` is small (every `smallLatesPerAbsent` = 1 absent day); `bigLateAfterMin` or more is big (half
/// duty, 0.5 day); counting starts again every month. Replaces the "every 2 late days = 1 absent day" rule.
void main() {
  const rules = LateRules();

  group('classifyLate', () {
    test('0 is none, under 2 h is small, 2 h and more is big', () {
      expect(classifyLate(0, rules), LateKind.none);
      expect(classifyLate(16, rules), LateKind.small);
      expect(classifyLate(119, rules), LateKind.small);
      expect(classifyLate(120, rules), LateKind.big);
      expect(classifyLate(130, rules), LateKind.big);
    });

    test('the limit comes from the rules; with bigLateIsHalfDay off every late is small', () {
      expect(classifyLate(90, const LateRules(bigLateAfterMin: 90)), LateKind.big);
      expect(classifyLate(300, const LateRules(bigLateIsHalfDay: false)), LateKind.small);
    });

    test("a stored day keeps the server's kind; a day from an older server is worked out from lateMin", () {
      expect(lateKindOf(wire: 'small', lateMin: 200, rules: rules), LateKind.small);
      expect(lateKindOf(wire: null, lateMin: 200, rules: rules), LateKind.big);
      expect(lateKindOf(wire: 'odd', lateMin: 20, rules: rules), LateKind.small);
      expect(lateKindOf(wire: 'none', lateMin: 0, rules: rules), LateKind.none);
    });
  });

  group('computeDay', () {
    // 2026-11-30 00:00 Dhaka = 2026-11-29 18:00 UTC; shift 09:00 Dhaka = 03:00 UTC.
    final midnight = DateTime.utc(2026, 11, 29, 18);
    AttendanceDay inAt(int h, int m) =>
        computeDay([AttendanceEventIn(AttendanceEventType.workIn, DateTime.utc(2026, 11, 30, h, m))], dhakaMidnightUtc: midnight, rules: rules);

    test('15 min grace is not late; 18 min is small; 2 h 10 min is big and a half day', () {
      expect(inAt(3, 15).lateKind, LateKind.none);
      expect(inAt(3, 15).lateMin, 0);
      expect((inAt(3, 18).lateMin, inAt(3, 18).lateKind), (18, LateKind.small));
      final big = inAt(5, 10);
      expect((big.lateMin, big.lateKind, big.halfDay), (130, LateKind.big, true));
    });

    test('a work-in just after Dhaka midnight belongs to the new day and is not late', () {
      final d = computeDay([AttendanceEventIn(AttendanceEventType.workIn, DateTime.utc(2026, 11, 29, 18, 1))], dhakaMidnightUtc: midnight, rules: rules);
      expect(d.lateKind, LateKind.none);
    });
  });

  group('LateMonthSummary.fromDays', () {
    final days = [
      (date: '2026-11-02', lateMin: 20, kind: LateKind.small),
      (date: '2026-11-03', lateMin: 0, kind: LateKind.none),
      (date: '2026-11-05', lateMin: 130, kind: LateKind.big),
      (date: '2026-11-09', lateMin: 40, kind: LateKind.small),
      (date: '2026-11-12', lateMin: 30, kind: LateKind.small),
      (date: '2026-11-17', lateMin: 25, kind: LateKind.small),
      (date: '2026-11-20', lateMin: 50, kind: LateKind.small),
      (date: '2026-10-30', lateMin: 30, kind: LateKind.small),
      (date: '2026-10-31', lateMin: 200, kind: LateKind.big),
    ];

    test("the owner's example: 5 small (2/3), 1 big (1/2) → 1.5 days deducted", () {
      final s = LateMonthSummary.fromDays(days.reversed, month: '2026-11', rules: rules);
      expect((s.smallLateCount, s.bigLateCount, s.bigLateHalfDays), (5, 1, 1));
      expect((s.smallLateAbsences, s.bigLateAbsentDays, s.lateDeductionDays), (1, 0.5, 1.5));
      expect(s.smallProgress(rules), 2);
      expect(s.bigProgress(rules), 1);
      // The 3rd small late of the month completes the group; big lates never do.
      expect(s.absenceDates, {'2026-11-12'});
    });

    test('every month starts again: October counts only its own days', () {
      final s = LateMonthSummary.fromDays(days, month: '2026-10', rules: rules);
      expect((s.smallLateCount, s.bigLateCount, s.lateDeductionDays), (1, 1, 0.5));
      expect(s.absenceDates, isEmpty);
      expect(LateMonthSummary.fromDays(days, month: '2026-09', rules: rules).anyLate, isFalse);
    });

    test('two big lates are one absent day; small lates off (0) deduct nothing', () {
      final two = [(date: '2026-11-01', lateMin: 150, kind: LateKind.big), (date: '2026-11-02', lateMin: 125, kind: LateKind.big)];
      expect(LateMonthSummary.fromDays(two, month: '2026-11', rules: rules).lateDeductionDays, 1.0);
      final off = LateMonthSummary.fromDays(days, month: '2026-11', rules: const LateRules(smallLatesPerAbsent: 0));
      expect((off.smallLateAbsences, off.lateDeductionDays, off.smallProgress(const LateRules(smallLatesPerAbsent: 0))), (0, 0.5, null));
      expect(off.absenceDates, isEmpty);
    });
  });

  group('server answers', () {
    test('summary from GET /attendance/me/month; null for an exempt user', () {
      final s = LateMonthSummary.fromJson({
        'smallLateCount': 2, 'bigLateCount': 1, 'bigLateHalfDays': 1, 'smallLateAbsences': 0, 'bigLateAbsentDays': 0.5, 'lateDeductionDays': 0.5, //
      })!;
      expect((s.smallLateCount, s.bigLateCount, s.lateDeductionDays), (2, 1, 0.5));
      expect(LateMonthSummary.fromJson(null), isNull);
    });

    test('rules from the month answer and from the settings snapshot; bad values fall back', () {
      expect(LateRules.fromJson({'bigLateAfterMin': 90, 'smallLatesPerAbsent': 4, 'bigLateIsHalfDay': false}), const LateRules(bigLateAfterMin: 90, smallLatesPerAbsent: 4, bigLateIsHalfDay: false));
      expect(LateRules.fromSettings({'attendance.bigLateAfterMin': 150, 'attendance.smallLatesPerAbsent': 0}), const LateRules(bigLateAfterMin: 150, smallLatesPerAbsent: 0));
      expect(LateRules.fromSettings(const {}), rules);
      expect(LateRules.fromJson({'bigLateAfterMin': -1, 'smallLatesPerAbsent': 'x'}), rules);
      expect(const LateRules(bigLateIsHalfDay: false).bigLatesPerAbsent, isNull);
    });
  });

  test('month arithmetic and the late in words', () {
    expect(shiftMonth('2026-01', -1), '2025-12');
    expect(shiftMonth('2026-12', 1), '2027-01');
    expect(formatDurationLong(const Duration(minutes: 130), 'bn', DigitStyle.bangla), '২ ঘণ্টা ১০ মিনিট');
    expect(formatDurationLong(const Duration(minutes: 18), 'bn', DigitStyle.bangla), '১৮ মিনিট');
    expect(formatDurationLong(const Duration(minutes: 120), 'en', DigitStyle.latin), '2 h');
  });
}
