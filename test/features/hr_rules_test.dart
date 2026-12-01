import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/hr/src/hr_domain.dart';

/// ERP HR rules on the phone (FR-M-092, contract 1.59.0): the off-day choosing window, the working days a
/// target still has, and how an ERP answer is read. The ERP owns every amount; these tests only check that the
/// phone reads and explains it without inventing figures (CLAUDE.md §2.4).
void main() {
  group('off-day choosing window (FR-HR-003)', () {
    // The off day is Friday 2026-11-20. The window opens 00:00 Dhaka on the 18th and closes 12:00 Dhaka on the
    // 20th. Dhaka is UTC+6, so those are 2026-11-17T18:00Z and 2026-11-20T06:00Z.
    const offDay = '2026-11-20';

    test('opens at 00:00 Dhaka two days before and closes at 12:00 Dhaka on the day', () {
      final w = OffDayWindow.of(offDay, DateTime.utc(2026, 11, 19, 10));
      expect(w.opensAt, DateTime.utc(2026, 11, 17, 18));
      expect(w.closesAt, DateTime.utc(2026, 11, 20, 6));
      expect(w.state, OffDayWindowState.open);
      expect(w.isOpen, isTrue);
    });

    test('before it opens, nothing can be chosen', () {
      // 23:59 Dhaka on the 17th = one minute before it opens.
      final w = OffDayWindow.of(offDay, DateTime.utc(2026, 11, 17, 17, 59));
      expect(w.state, OffDayWindowState.notOpenYet);
      expect(w.isOpen, isFalse);
    });

    test('the edges: the opening minute is in, noon on the day is out', () {
      expect(OffDayWindow.of(offDay, DateTime.utc(2026, 11, 17, 18)).state, OffDayWindowState.open);
      // 11:59 Dhaka on the day itself: still open.
      expect(OffDayWindow.of(offDay, DateTime.utc(2026, 11, 20, 5, 59)).state, OffDayWindowState.open);
      // 12:00 Dhaka exactly: closed.
      expect(OffDayWindow.of(offDay, DateTime.utc(2026, 11, 20, 6)).state, OffDayWindowState.closed);
      expect(OffDayWindow.of(offDay, DateTime.utc(2026, 11, 20, 6, 1)).state, OffDayWindowState.closed);
    });

    test('the time left runs down to noon and never goes below zero', () {
      final w = OffDayWindow.of(offDay, DateTime.utc(2026, 11, 20, 4));
      expect(w.leftFrom(DateTime.utc(2026, 11, 20, 4)), const Duration(hours: 2));
      expect(w.leftFrom(DateTime.utc(2026, 11, 20, 5, 30)), const Duration(minutes: 30));
      expect(w.leftFrom(DateTime.utc(2026, 11, 20, 9)), Duration.zero);
    });

    test('a window across a month end is still two days before and noon on the day', () {
      final w = OffDayWindow.of('2026-12-01', DateTime.utc(2026, 11, 29, 20));
      expect(w.opensAt, DateTime.utc(2026, 11, 28, 18));
      expect(w.closesAt, DateTime.utc(2026, 12, 1, 6));
      expect(w.state, OffDayWindowState.open);
    });
  });

  group('working days left for a target (FR-HR-005)', () {
    // November 2026: the 1st is a Sunday, so the 30th is a Monday.
    test('counts today and skips weekly offs and holidays', () {
      // From Monday the 23rd to Monday the 30th: 8 days, Fridays (27th) and Saturdays (28th) off → 6.
      expect(workingDaysLeft('2026-11', '2026-11-23', weeklyOffs: [5, 6]), 6);
      // One of those days is a holiday as well.
      expect(workingDaysLeft('2026-11', '2026-11-23', weeklyOffs: [5, 6], holidays: {'2026-11-24'}), 5);
    });

    test('without weekly offs every day left counts, today included', () {
      expect(workingDaysLeft('2026-11', '2026-11-30'), 1);
      expect(workingDaysLeft('2026-11', '2026-11-01'), 30);
    });

    test('a month already over has none left; a month still to come counts from its first day', () {
      expect(workingDaysLeft('2026-10', '2026-11-05'), 0);
      expect(workingDaysLeft('2026-12', '2026-11-30', weeklyOffs: [5]), 27, reason: 'December 2026 has 4 Fridays');
    });

    test('a weekly off of Sunday (0) is counted with the contract numbering', () {
      // 2026-11-23 is a Monday; Sundays are the 29th. Mon 23 – Mon 30 = 8 days − one Sunday = 7.
      expect(workingDaysLeft('2026-11', '2026-11-23', weeklyOffs: [0]), 7);
    });
  });

  group('what is left per working day', () {
    test('spreads the rest over the days left and rounds up', () {
      expect(perWorkingDayPoisha(100000, 4), 25000);
      expect(perWorkingDayPoisha(100001, 4), 25001, reason: 'rounded up, never short of the target');
    });

    test('nothing left, or no day left, gives nothing to show', () {
      expect(perWorkingDayPoisha(0, 5), isNull);
      expect(perWorkingDayPoisha(-500, 5), isNull);
      expect(perWorkingDayPoisha(100000, 0), isNull);
    });
  });

  group('reading the ERP month (FR-HR-002)', () {
    // The contract's own example (05-api-contract §3.9t).
    final answer = {
      'month': '2026-11',
      'source': 'erp',
      'reason': null,
      'erpFetchedAt': '2026-11-15T04:00:00.000Z',
      'stale': false,
      'days': [
        {
          'businessDate': '2026-11-13',
          'status': 'half_day',
          'dayKind': 'working',
          'holidayName': null,
          'shiftStart': '10:00',
          'shiftEnd': '19:00',
          'firstIn': '2026-11-13T12:30:00+06:00',
          'lastOut': '2026-11-13T19:00:00+06:00',
          'lateMin': 150,
          'lateKind': 'big',
          'halfDay': true,
          'offDayDuty': false,
          'overtimeMin': 0,
          'planChoice': null,
          'source': 'app',
          'corrected': false,
          'correction': null,
          'locked': false,
        },
        {
          'businessDate': '2026-11-14',
          'status': 'off_day_duty',
          'dayKind': 'weekly_off',
          'lateMin': 0,
          'lateKind': 'none',
          'halfDay': false,
          'offDayDuty': true,
          'overtimeMin': 360,
          'planChoice': 'work',
          'corrected': true,
          'correction': {'reason': 'ভুল এন্ট্রি', 'byName': 'মোস্তফা কামাল', 'at': '2026-11-15T05:00:00.000Z'},
          'locked': false,
        },
      ],
      'summary': {
        'presentDays': 3, 'absentDays': 1, 'halfDays': 1, 'manualHalfDays': 0, 'holidays': 1, 'weeklyOffs': 2, //
        'offDayDuties': 1, 'pendingDays': 0, 'smallLates': 1, 'bigLates': 1, 'lateDeductionDays': 0.5,
        'overtimeNormalMin': 10, 'overtimeOffDayMin': 360, 'overtimeDays': 2, 'payableDays': 27.5,
        'offDayDutyRate': '1.50', 'offDayDutyPayPoisha': 75000, 'locked': false,
      },
    };

    test('days, the ERP times and the correction are read as sent', () {
      final m = HrMonth.fromJson(answer);
      expect((m.month, m.source, m.reason, m.stale), ('2026-11', HrSource.erp, null, false));
      expect(m.erpFetchedAt, DateTime.utc(2026, 11, 15, 4));
      final d = m.days.first;
      expect((d.status, d.lateMin, d.lateKind, d.halfDay), ('half_day', 150, HrLateKind.big, true));
      expect(d.firstIn, DateTime.utc(2026, 11, 13, 6, 30), reason: '12:30 Dhaka is 06:30 UTC');
      final off = m.days[1];
      expect((off.offDayDuty, off.overtimeMin, off.planChoice, off.isOffDay), (true, 360, 'work', true));
      expect((off.corrected, off.correctionByName), (true, 'মোস্তফা কামাল'));
    });

    test('the summary keeps the ERP figures and adds what attendance takes off', () {
      final s = HrMonth.fromJson(answer).summary!;
      expect((s.presentDays, s.absentDays, s.halfDays, s.lateDeductionDays), (3.0, 1.0, 1.0, 0.5));
      expect((s.payableDays, s.offDayDutyRate, s.offDayDutyPayPoisha), (27.5, '1.50', 75000));
      // 1 absent + half of one half day + 0.5 late = 2 days.
      expect(s.deductionDays, 2.0);
    });

    test('the newest day comes first for the list', () {
      expect(HrMonth.fromJson(answer).daysNewestFirst.first.businessDate, '2026-11-14');
    });

    test("the app's own figures (source local) say why, and carry no pay fields", () {
      final m = HrMonth.fromJson({
        'month': '2026-11',
        'source': 'local',
        'reason': 'erp_unavailable',
        'stale': true,
        'days': <Object>[],
        'summary': {'presentDays': 2, 'payableDays': null, 'offDayDutyRate': null, 'offDayDutyPayPoisha': null},
      });
      expect((m.source, m.reason, m.stale), (HrSource.local, HrLocalReason.erpUnavailable, true));
      expect(m.summary!.payableDays, isNull);
      expect(m.summary!.offDayDutyPayPoisha, isNull);
    });

    test('a reason the app does not know yet is still a local answer', () {
      expect(localReasonOf('something_new'), HrLocalReason.unknown);
      expect(localReasonOf('hr_sync_off'), HrLocalReason.hrSyncOff);
      expect(localReasonOf(null), isNull);
    });

    test('a month with no summary at all does not crash the screen', () {
      final m = HrMonth.fromJson({'month': '2026-11', 'source': 'erp', 'days': <Object>[]});
      expect(m.summary, isNull);
      expect(m.days, isEmpty);
    });
  });

  group('reading the payslip (FR-HR-004)', () {
    // The contract's own example (05-api-contract §3.9t): gross 18 000 ৳, per day 580.65 ৳.
    final payslip = {
      'month': '2026-10',
      'status': 'finalized',
      'finalizedAt': '2026-11-02T04:00:00.000Z',
      'components': [
        {'key': 'basic_salary', 'amountPoisha': 1200000},
        {'key': 'mobile_allowance', 'amountPoisha': 50000},
      ],
      'grossPoisha': 1800000,
      'perDayRatePoisha': 58065,
      'attendance': {'daysInMonth': 31, 'absentDays': 1, 'halfDays': 1, 'smallLates': 3, 'smallLateDeductionDays': 1, 'notEmployedDays': 0, 'offDayDuties': 1, 'pendingDays': 0, 'holidays': 1, 'weeklyOffs': 4},
      'deductions': {'absentPoisha': 58065, 'halfDayPoisha': 29032, 'latePoisha': 58065, 'notEmployedPoisha': 0, 'totalPoisha': 145162, 'appliedPoisha': 145162, 'capped': false},
      'additions': {'offDayPayPoisha': 87097, 'performanceBonusPoisha': 50000, 'overtimeBonusPoisha': 0, 'totalPoisha': 137097},
      'advance': {'outstandingPoisha': 350000, 'plannedPoisha': 100000, 'deductionPoisha': 100000, 'carriedForwardPoisha': 250000},
      'netPoisha': 1750000,
      'paidPoisha': 1000000,
      'unpaidPoisha': 750000,
      'updatedAt': '2026-11-02T04:00:00.000Z',
    };

    test('every amount is the ERP\'s and is read as sent', () {
      final p = Payslip.fromJson(payslip);
      expect((p.month, p.status, p.finalized), ('2026-10', 'finalized', true));
      expect((p.grossPoisha, p.perDayRatePoisha, p.netPoisha), (1800000, 58065, 1750000));
      expect((p.paidPoisha, p.unpaidPoisha, p.fullyPaid), (1000000, 750000, false));
      expect(p.components.map((c) => c.key), ['basic_salary', 'mobile_allowance']);
      expect(p.components.last.amountPoisha, 50000, reason: 'the mobile allowance is a component like any other');
      expect((p.advance.deductionPoisha, p.advance.carriedForwardPoisha), (100000, 250000));
      expect((p.additions.offDayPayPoisha, p.additions.performanceBonusPoisha), (87097, 50000));
    });

    test('deduction lines carry the days behind each amount, in the owner\'s order', () {
      final lines = deductionLines(Payslip.fromJson(payslip));
      expect(lines.map((l) => l.kind), [DeductionKind.absent, DeductionKind.halfDay, DeductionKind.late]);
      // One absent day at the ERP's per-day rate.
      expect((lines[0].days, lines[0].amountPoisha), (1.0, 58065));
      // One half day costs half a day.
      expect((lines[1].days, lines[1].amountPoisha), (0.5, 29032));
      // Three small lates make one day (the ERP counted the day, the phone only shows it).
      expect((lines[2].days, lines[2].amountPoisha), (1.0, 58065));
    });

    test('a line with neither days nor money is left out', () {
      final lines = deductionLines(Payslip.fromJson({...payslip, 'attendance': const <String, Object?>{}, 'deductions': const <String, Object?>{}}));
      expect(lines, isEmpty);
    });

    test('a draft payslip and a month the ERP has no payroll for', () {
      final draft = PayslipMonth.fromJson({'month': '2026-11', 'linked': true, 'stale': false, 'items': [{...payslip, 'status': 'draft', 'finalizedAt': null}], 'advances': const <String, Object?>{}});
      expect(draft.first!.finalized, isFalse);
      final none = PayslipMonth.fromJson({'month': '2026-11', 'linked': true, 'items': <Object>[], 'advances': const <String, Object?>{}});
      expect(none.items, isEmpty);
      expect(none.first, isNull);
      expect(none.advances.isEmpty, isTrue);
    });

    test('advances: owed, taken, recovered and what the next payslip will take', () {
      final a = Advances.fromJson({
        'outstandingPoisha': 350000, 'advancedPoisha': 650000, 'recoveredPoisha': 300000, 'plannedNextDeductionPoisha': 100000, //
        'items': [{'id': '41', 'date': '2026-09-10', 'amountPoisha': 500000, 'plannedMonthlyDeductionPoisha': 100000, 'notes': 'family'}],
      });
      expect((a.outstandingPoisha, a.advancedPoisha, a.recoveredPoisha, a.plannedNextDeductionPoisha), (350000, 650000, 300000, 100000));
      expect(a.isEmpty, isFalse);
      expect((a.items.single.date, a.items.single.amountPoisha, a.items.single.notes), ('2026-09-10', 500000, 'family'));
    });
  });

  group('reading the target (FR-HR-005)', () {
    final perf = {
      'userId': 'u-1',
      'month': '2026-11',
      'linked': true,
      'erpFetchedAt': '2026-11-30T04:00:00.000Z',
      'stale': false,
      'salesTargetPoisha': 50000000,
      'collectionTargetPoisha': 30000000,
      'notes': 'festival month',
      'salesPoisha': 12500000,
      'collectionsPoisha': 12345678,
      'salesAchievementPct': 25,
      'collectionAchievementPct': 41.15,
      'branches': [
        {'branchId': 'b-1', 'erpBranchId': '3', 'name': {'en': 'Barishal', 'bn': 'বরিশাল'}, 'erpBranchName': 'Barishal', 'salesPoisha': 10000000, 'salesCount': 4, 'collectionsPoisha': 12000000},
        {'branchId': null, 'erpBranchId': '9', 'name': null, 'erpBranchName': 'Pirojpur', 'salesPoisha': 2500000, 'salesCount': 1, 'collectionsPoisha': 345678},
      ],
    };

    test('the ERP\'s percentages are shown, not worked out again', () {
      final p = HrPerformance.fromJson(perf);
      expect((p.salesAchievementPct, p.collectionAchievementPct), (25.0, 41.15));
      expect(p.hasTarget, isTrue);
      expect(p.notes, 'festival month');
    });

    test('what is still to be done, and nothing once the target is met', () {
      final p = HrPerformance.fromJson(perf);
      expect(p.salesLeftPoisha, 37500000);
      expect(p.collectionLeftPoisha, 30000000 - 12345678);
      final met = HrPerformance.fromJson({...perf, 'collectionsPoisha': 31000000});
      expect(met.collectionLeftPoisha, 0);
    });

    test('a branch the app knows is named in the user\'s language; one it does not keeps the ERP name', () {
      final p = HrPerformance.fromJson(perf);
      expect(p.branches.first.label('bn'), 'বরিশাল');
      expect(p.branches.first.label('en'), 'Barishal');
      expect(p.branches.last.label('bn'), 'Pirojpur', reason: 'no FOS branch: the ERP name is all there is');
      expect(p.branches.last.branchId, isNull);
    });

    test('no target set: nothing to achieve and no percentage', () {
      final p = HrPerformance.fromJson({'month': '2026-11', 'linked': true, 'salesTargetPoisha': null, 'collectionTargetPoisha': null, 'salesPoisha': 0, 'collectionsPoisha': 0, 'branches': <Object>[]});
      expect(p.hasTarget, isFalse);
      expect(p.salesAchievementPct, isNull);
      expect(p.salesLeftPoisha, 0);
    });

    test('an account the office has not joined to the ERP', () {
      final p = HrPerformance.fromJson({'month': '2026-11', 'linked': false, 'salesPoisha': 0, 'collectionsPoisha': 0, 'branches': <Object>[]});
      expect(p.linked, isFalse);
    });
  });

  group('reading the schedule (FR-HR-002)', () {
    test('shift, weekly offs and the month\'s holidays', () {
      final s = HrSchedule.fromJson({
        'month': '2026-11', 'source': 'erp', 'reason': null, 'erpFetchedAt': '2026-11-01T04:00:00.000Z', 'stale': false, //
        'shift': {'scope': 'employee', 'start': '09:30', 'end': '18:30', 'graceMin': 5},
        'weeklyOffs': [5, 6], 'weeklyOffsScope': 'employee',
        'holidays': [{'date': '2026-11-20', 'name': 'Local fair'}],
      });
      expect(s.source, HrSource.erp);
      expect(s.weeklyOffs, [5, 6]);
      expect(s.weeklyOffsScope, 'employee');
      expect((s.shift!.scope, s.shift!.start, s.shift!.end, s.shift!.graceMin), ('employee', '09:30', '18:30', 5));
      expect(s.isHoliday('2026-11-20'), isTrue);
      expect(s.isHoliday('2026-11-21'), isFalse);
    });

    test('the app\'s own shift when the ERP link is off', () {
      final s = HrSchedule.fromJson({'month': '2026-11', 'source': 'local', 'reason': 'hr_sync_off', 'shift': {'scope': 'local', 'start': '09:00', 'end': '18:00', 'graceMin': 15}, 'weeklyOffs': [5], 'weeklyOffsScope': 'local', 'holidays': <Object>[]});
      expect((s.source, s.reason), (HrSource.local, HrLocalReason.hrSyncOff));
      expect(s.shift!.scope, 'local');
    });
  });

  group('reading an off-day plan (FR-HR-003)', () {
    test('the plan, who set it and the server\'s window', () {
      final p = HrOffDayPlan.fromJson({
        'date': '2026-11-16', 'plan': 'work', 'chosenAt': null, 'source': 'field', 'editable': true, //
        'opensAt': '2026-11-13T18:00:00.000Z', 'closesAt': '2026-11-16T06:00:00.000Z',
      });
      expect((p.date, p.plan, p.willWork, p.editable, p.source), ('2026-11-16', 'work', true, true, 'field'));
      expect(p.closesAt, DateTime.utc(2026, 11, 16, 6));
    });

    test('a day left off is the default', () {
      final p = HrOffDayPlan.fromJson({'date': '2026-11-16', 'plan': 'off', 'editable': false});
      expect((p.willWork, p.editable), (false, false));
    });
  });
}
