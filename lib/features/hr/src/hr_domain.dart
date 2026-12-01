import '../../../core/api/api_models.dart';
import '../../../core/time/clock.dart';

/// ERP HR (contract 1.59.0, FR-HR-002..005, FR-M-092). Every figure here is the ERP's: the phone parses and
/// explains it, never recomputes pay (CLAUDE.md §2.4). All money is poisha.
int _i(Object? v) => ((v as num?) ?? 0).toInt();
int? _iOrNull(Object? v) => (v as num?)?.toInt();
double _d(Object? v) => ((v as num?) ?? 0).toDouble();
double? _dOrNull(Object? v) => (v as num?)?.toDouble();
String? _s(Object? v) => v as String?;

/// Where an answer came from: the ERP, or the app's own figures while the ERP is off or unreachable.
enum HrSource { erp, local }

HrSource _source(Object? v) => v == 'erp' ? HrSource.erp : HrSource.local;

/// Why [HrSource.local] (contract: `hr_sync_off`, `not_linked`, `erp_hr_off`, `erp_unavailable`).
enum HrLocalReason { hrSyncOff, notLinked, erpHrOff, erpUnavailable, unknown }

HrLocalReason? localReasonOf(String? wire) => switch (wire) {
      null => null,
      'hr_sync_off' => HrLocalReason.hrSyncOff,
      'not_linked' => HrLocalReason.notLinked,
      'erp_hr_off' => HrLocalReason.erpHrOff,
      'erp_unavailable' => HrLocalReason.erpUnavailable,
      _ => HrLocalReason.unknown,
    };

/// The late of one day as the ERP graded it.
enum HrLateKind { none, small, big }

HrLateKind _lateKind(Object? v) => switch (v) {
      'small' => HrLateKind.small,
      'big' => HrLateKind.big,
      _ => HrLateKind.none,
    };

/// One day of the month (`HrDay`).
class HrDay {
  const HrDay({
    required this.businessDate,
    required this.status,
    this.dayKind,
    this.holidayName,
    this.shiftStart,
    this.shiftEnd,
    this.firstIn,
    this.lastOut,
    this.lateMin = 0,
    this.lateKind = HrLateKind.none,
    this.halfDay = false,
    this.offDayDuty = false,
    this.overtimeMin = 0,
    this.planChoice,
    this.corrected = false,
    this.correctionReason,
    this.correctionByName,
    this.locked = false,
  });

  factory HrDay.fromJson(Json j) => HrDay(
        businessDate: j['businessDate'] as String,
        status: (j['status'] as String?) ?? 'pending',
        dayKind: _s(j['dayKind']),
        holidayName: _s(j['holidayName']),
        shiftStart: _s(j['shiftStart']),
        shiftEnd: _s(j['shiftEnd']),
        firstIn: DateTime.tryParse(_s(j['firstIn']) ?? '')?.toUtc(),
        lastOut: DateTime.tryParse(_s(j['lastOut']) ?? '')?.toUtc(),
        lateMin: _i(j['lateMin']),
        lateKind: _lateKind(j['lateKind']),
        halfDay: (j['halfDay'] as bool?) ?? false,
        offDayDuty: (j['offDayDuty'] as bool?) ?? false,
        overtimeMin: _i(j['overtimeMin']),
        planChoice: _s(j['planChoice']),
        corrected: (j['corrected'] as bool?) ?? false,
        correctionReason: _s((j['correction'] as Json?)?['reason']),
        correctionByName: _s((j['correction'] as Json?)?['byName']),
        locked: (j['locked'] as bool?) ?? false,
      );

  final String businessDate;

  /// ERP: `present` | `half_day` | `absent` | `holiday` | `weekly_off` | `off_day_duty` | `pending` |
  /// `not_employed`; with [HrSource.local] the app's own day status.
  final String status;
  final String? dayKind;
  final String? holidayName;
  final String? shiftStart;
  final String? shiftEnd;
  final DateTime? firstIn;
  final DateTime? lastOut;
  final int lateMin;
  final HrLateKind lateKind;
  final bool halfDay;

  /// Worked on a weekly off day or a holiday (the owner's +৩০০ rule).
  final bool offDayDuty;
  final int overtimeMin;

  /// `work` | `off`: what the staff member had chosen for this off day.
  final String? planChoice;
  final bool corrected;
  final String? correctionReason;
  final String? correctionByName;

  /// The ERP payroll month is finalized: nothing on this day can change any more.
  final bool locked;

  bool get isOffDay => status == 'weekly_off' || status == 'holiday' || dayKind == 'weekly_off' || dayKind == 'holiday';
}

/// The month as the ERP counts it (`HrSummary`). Pay fields are null with [HrSource.local].
class HrSummary {
  const HrSummary({
    this.presentDays = 0,
    this.absentDays = 0,
    this.halfDays = 0,
    this.manualHalfDays = 0,
    this.holidays = 0,
    this.weeklyOffs = 0,
    this.offDayDuties = 0,
    this.pendingDays = 0,
    this.smallLates = 0,
    this.bigLates = 0,
    this.lateDeductionDays = 0,
    this.overtimeNormalMin = 0,
    this.overtimeOffDayMin = 0,
    this.overtimeDays = 0,
    this.payableDays,
    this.offDayDutyRate,
    this.offDayDutyPayPoisha,
    this.locked = false,
  });

  factory HrSummary.fromJson(Json j) => HrSummary(
        presentDays: _d(j['presentDays']),
        absentDays: _d(j['absentDays']),
        halfDays: _d(j['halfDays']),
        manualHalfDays: _d(j['manualHalfDays']),
        holidays: _d(j['holidays']),
        weeklyOffs: _d(j['weeklyOffs']),
        offDayDuties: _d(j['offDayDuties']),
        pendingDays: _d(j['pendingDays']),
        smallLates: _d(j['smallLates']),
        bigLates: _d(j['bigLates']),
        lateDeductionDays: _d(j['lateDeductionDays']),
        overtimeNormalMin: _i(j['overtimeNormalMin']),
        overtimeOffDayMin: _i(j['overtimeOffDayMin']),
        overtimeDays: _d(j['overtimeDays']),
        payableDays: _dOrNull(j['payableDays']),
        offDayDutyRate: _s(j['offDayDutyRate']),
        offDayDutyPayPoisha: _iOrNull(j['offDayDutyPayPoisha']),
        locked: (j['locked'] as bool?) ?? false,
      );

  final double presentDays;
  final double absentDays;
  final double halfDays;
  final double manualHalfDays;
  final double holidays;
  final double weeklyOffs;
  final double offDayDuties;
  final double pendingDays;
  final double smallLates;
  final double bigLates;

  /// Days deducted for late (small groups + half days), as the ERP counted them.
  final double lateDeductionDays;
  final int overtimeNormalMin;
  final int overtimeOffDayMin;
  final double overtimeDays;

  /// Days that will be paid; null when the figures are the app's own.
  final double? payableDays;

  /// Display only, as the ERP sends it (e.g. "1.50").
  final String? offDayDutyRate;
  final int? offDayDutyPayPoisha;
  final bool locked;

  /// What attendance takes off the month: absent days, half days and the late groups.
  double get deductionDays => absentDays + halfDays * 0.5 + lateDeductionDays;
}

/// `GET /hr/me/attendance` (`HrAttendanceMonth`).
class HrMonth {
  const HrMonth({
    required this.month,
    required this.source,
    this.reason,
    this.erpFetchedAt,
    this.stale = false,
    this.days = const [],
    this.summary,
  });

  factory HrMonth.fromJson(Json j) => HrMonth(
        month: (j['month'] as String?) ?? '',
        source: _source(j['source']),
        reason: localReasonOf(_s(j['reason'])),
        erpFetchedAt: DateTime.tryParse(_s(j['erpFetchedAt']) ?? '')?.toUtc(),
        stale: (j['stale'] as bool?) ?? false,
        days: [for (final d in (j['days'] as List?) ?? const []) if (d is Json && d['businessDate'] is String) HrDay.fromJson(d)],
        summary: j['summary'] is Json ? HrSummary.fromJson(j['summary'] as Json) : null,
      );

  final String month;
  final HrSource source;
  final HrLocalReason? reason;
  final DateTime? erpFetchedAt;

  /// The ERP could not be reached now and this is its last answer.
  final bool stale;
  final List<HrDay> days;
  final HrSummary? summary;

  /// Newest day first (the month list reads downwards from today).
  List<HrDay> get daysNewestFirst => [...days]..sort((a, b) => b.businessDate.compareTo(a.businessDate));
}

/// The shift that applies (`HrShift`).
class HrShift {
  const HrShift({required this.scope, required this.start, required this.end, this.graceMin});
  factory HrShift.fromJson(Json j) => HrShift(
        scope: (j['scope'] as String?) ?? 'local',
        start: (j['start'] as String?) ?? '',
        end: (j['end'] as String?) ?? '',
        graceMin: _iOrNull(j['graceMin']),
      );

  /// `employee` | `branch` | `default` | `local`.
  final String scope;
  final String start;
  final String end;
  final int? graceMin;
}

/// One holiday of the month.
class HrHoliday {
  const HrHoliday({required this.date, required this.name});
  factory HrHoliday.fromJson(Json j) => HrHoliday(date: (j['date'] as String?) ?? '', name: (j['name'] as String?) ?? '');
  final String date;
  final String name;
}

/// `GET /hr/me/schedule` (`HrSchedule`): my shift, weekly offs (0 = Sunday) and the month's holidays.
class HrSchedule {
  const HrSchedule({
    required this.month,
    required this.source,
    this.reason,
    this.erpFetchedAt,
    this.stale = false,
    this.shift,
    this.weeklyOffs = const [],
    this.weeklyOffsScope = 'none',
    this.holidays = const [],
  });

  factory HrSchedule.fromJson(Json j) => HrSchedule(
        month: (j['month'] as String?) ?? '',
        source: _source(j['source']),
        reason: localReasonOf(_s(j['reason'])),
        erpFetchedAt: DateTime.tryParse(_s(j['erpFetchedAt']) ?? '')?.toUtc(),
        stale: (j['stale'] as bool?) ?? false,
        shift: j['shift'] is Json ? HrShift.fromJson(j['shift'] as Json) : null,
        weeklyOffs: [for (final w in (j['weeklyOffs'] as List?) ?? const []) if (w is num) w.toInt()],
        weeklyOffsScope: (j['weeklyOffsScope'] as String?) ?? 'none',
        holidays: [for (final h in (j['holidays'] as List?) ?? const []) if (h is Json) HrHoliday.fromJson(h)],
      );

  final String month;
  final HrSource source;
  final HrLocalReason? reason;
  final DateTime? erpFetchedAt;
  final bool stale;
  final HrShift? shift;

  /// 0 = Sunday … 6 = Saturday.
  final List<int> weeklyOffs;
  final String weeklyOffsScope;
  final List<HrHoliday> holidays;

  bool isHoliday(String ymd) => holidays.any((h) => h.date == ymd);
}

/// What the staff member said about an off day (`HrOffDayPlan`). `work` = they will come, `off` = they stay off.
class HrOffDayPlan {
  const HrOffDayPlan({
    required this.date,
    required this.plan,
    this.chosenAt,
    this.source,
    this.editable = false,
    this.opensAt,
    this.closesAt,
  });

  factory HrOffDayPlan.fromJson(Json j) => HrOffDayPlan(
        date: (j['date'] as String?) ?? '',
        plan: (j['plan'] as String?) ?? 'off',
        chosenAt: DateTime.tryParse(_s(j['chosenAt']) ?? '')?.toUtc(),
        source: _s(j['source']),
        editable: (j['editable'] as bool?) ?? false,
        opensAt: DateTime.tryParse(_s(j['opensAt']) ?? '')?.toUtc(),
        closesAt: DateTime.tryParse(_s(j['closesAt']) ?? '')?.toUtc(),
      );

  final String date;

  /// `work` | `off`.
  final String plan;
  final DateTime? chosenAt;

  /// Who set it in the ERP (`field`, …).
  final String? source;

  /// The server's verdict when it answered; [OffDayWindow] is what the phone shows while offline.
  final bool editable;
  final DateTime? opensAt;
  final DateTime? closesAt;

  bool get willWork => plan == 'work';
}

/// Where the choosing window of one off day stands (FR-HR-003): it opens at 00:00 Dhaka two days before the day
/// and closes at 12:00 Dhaka on the day itself.
enum OffDayWindowState { notOpenYet, open, closed }

/// The window of one off day, worked out on the phone so the screen is right offline too. The server's
/// `opensAt` / `closesAt` say the same; a 422 `OFF_DAY_PLAN_WINDOW` always wins over this.
class OffDayWindow {
  const OffDayWindow({required this.state, required this.opensAt, required this.closesAt});

  factory OffDayWindow.of(String date, DateTime nowUtc) {
    final day = parseBusinessDate(date);
    // 00:00 Dhaka two days before = the start of that Dhaka day in UTC.
    final opens = businessDayStartUtc(businessDateOf(day.subtract(const Duration(days: 2))));
    final closes = businessDayStartUtc(date).add(const Duration(hours: 12));
    final now = nowUtc.toUtc();
    return OffDayWindow(
      state: now.isBefore(opens)
          ? OffDayWindowState.notOpenYet
          : (now.isBefore(closes) ? OffDayWindowState.open : OffDayWindowState.closed),
      opensAt: opens,
      closesAt: closes,
    );
  }

  final OffDayWindowState state;
  final DateTime opensAt;
  final DateTime closesAt;

  bool get isOpen => state == OffDayWindowState.open;

  /// How long is left to choose; zero once it is closed.
  Duration leftFrom(DateTime nowUtc) {
    final left = closesAt.difference(nowUtc.toUtc());
    return left.isNegative ? Duration.zero : left;
  }
}

/// One line of the salary (`basic_salary`, `mobile_allowance`, …).
class PayComponent {
  const PayComponent({required this.key, required this.amountPoisha});
  factory PayComponent.fromJson(Json j) => PayComponent(key: (j['key'] as String?) ?? '', amountPoisha: _i(j['amountPoisha']));
  final String key;
  final int amountPoisha;
}

/// The attendance the ERP priced the month on (`HrPayslip.attendance`).
class PayAttendance {
  const PayAttendance({
    this.daysInMonth = 0,
    this.notEmployedDays = 0,
    this.absentDays = 0,
    this.halfDays = 0,
    this.smallLates = 0,
    this.smallLateDeductionDays = 0,
    this.holidays = 0,
    this.weeklyOffs = 0,
    this.offDayDuties = 0,
    this.pendingDays = 0,
  });

  factory PayAttendance.fromJson(Json j) => PayAttendance(
        daysInMonth: _d(j['daysInMonth']),
        notEmployedDays: _d(j['notEmployedDays']),
        absentDays: _d(j['absentDays']),
        halfDays: _d(j['halfDays']),
        smallLates: _d(j['smallLates']),
        smallLateDeductionDays: _d(j['smallLateDeductionDays']),
        holidays: _d(j['holidays']),
        weeklyOffs: _d(j['weeklyOffs']),
        offDayDuties: _d(j['offDayDuties']),
        pendingDays: _d(j['pendingDays']),
      );

  final double daysInMonth;
  final double notEmployedDays;
  final double absentDays;
  final double halfDays;
  final double smallLates;
  final double smallLateDeductionDays;
  final double holidays;
  final double weeklyOffs;
  final double offDayDuties;
  final double pendingDays;
}

class PayDeductions {
  const PayDeductions({
    this.absentPoisha = 0,
    this.halfDayPoisha = 0,
    this.latePoisha = 0,
    this.notEmployedPoisha = 0,
    this.totalPoisha = 0,
    this.appliedPoisha = 0,
    this.capped = false,
  });

  factory PayDeductions.fromJson(Json j) => PayDeductions(
        absentPoisha: _i(j['absentPoisha']),
        halfDayPoisha: _i(j['halfDayPoisha']),
        latePoisha: _i(j['latePoisha']),
        notEmployedPoisha: _i(j['notEmployedPoisha']),
        totalPoisha: _i(j['totalPoisha']),
        appliedPoisha: _i(j['appliedPoisha']),
        capped: (j['capped'] as bool?) ?? false,
      );

  final int absentPoisha;
  final int halfDayPoisha;
  final int latePoisha;
  final int notEmployedPoisha;
  final int totalPoisha;

  /// What was actually taken off (the ERP caps deductions).
  final int appliedPoisha;
  final bool capped;
}

class PayAdditions {
  const PayAdditions({this.offDayPayPoisha = 0, this.performanceBonusPoisha = 0, this.overtimeBonusPoisha = 0, this.totalPoisha = 0});
  factory PayAdditions.fromJson(Json j) => PayAdditions(
        offDayPayPoisha: _i(j['offDayPayPoisha']),
        performanceBonusPoisha: _i(j['performanceBonusPoisha']),
        overtimeBonusPoisha: _i(j['overtimeBonusPoisha']),
        totalPoisha: _i(j['totalPoisha']),
      );
  final int offDayPayPoisha;
  final int performanceBonusPoisha;
  final int overtimeBonusPoisha;
  final int totalPoisha;
}

class PayAdvance {
  const PayAdvance({this.outstandingPoisha = 0, this.plannedPoisha = 0, this.deductionPoisha = 0, this.carriedForwardPoisha = 0});
  factory PayAdvance.fromJson(Json j) => PayAdvance(
        outstandingPoisha: _i(j['outstandingPoisha']),
        plannedPoisha: _i(j['plannedPoisha']),
        deductionPoisha: _i(j['deductionPoisha']),
        carriedForwardPoisha: _i(j['carriedForwardPoisha']),
      );

  /// What was owed when the month was priced.
  final int outstandingPoisha;
  final int plannedPoisha;

  /// Taken off this month's pay.
  final int deductionPoisha;

  /// Still owed after this month.
  final int carriedForwardPoisha;
}

/// One ERP payroll line (`HrPayslip`). Never recomputed on the phone.
class Payslip {
  const Payslip({
    required this.month,
    required this.status,
    this.finalizedAt,
    this.components = const [],
    this.grossPoisha = 0,
    this.perDayRatePoisha = 0,
    this.attendance = const PayAttendance(),
    this.deductions = const PayDeductions(),
    this.additions = const PayAdditions(),
    this.advance = const PayAdvance(),
    this.netPoisha = 0,
    this.paidPoisha = 0,
    this.unpaidPoisha = 0,
    this.updatedAt,
  });

  factory Payslip.fromJson(Json j) => Payslip(
        month: (j['month'] as String?) ?? '',
        status: (j['status'] as String?) ?? 'draft',
        finalizedAt: DateTime.tryParse(_s(j['finalizedAt']) ?? '')?.toUtc(),
        components: [for (final c in (j['components'] as List?) ?? const []) if (c is Json) PayComponent.fromJson(c)],
        grossPoisha: _i(j['grossPoisha']),
        perDayRatePoisha: _i(j['perDayRatePoisha']),
        attendance: j['attendance'] is Json ? PayAttendance.fromJson(j['attendance'] as Json) : const PayAttendance(),
        deductions: j['deductions'] is Json ? PayDeductions.fromJson(j['deductions'] as Json) : const PayDeductions(),
        additions: j['additions'] is Json ? PayAdditions.fromJson(j['additions'] as Json) : const PayAdditions(),
        advance: j['advance'] is Json ? PayAdvance.fromJson(j['advance'] as Json) : const PayAdvance(),
        netPoisha: _i(j['netPoisha']),
        paidPoisha: _i(j['paidPoisha']),
        unpaidPoisha: _i(j['unpaidPoisha']),
        updatedAt: DateTime.tryParse(_s(j['updatedAt']) ?? '')?.toUtc(),
      );

  final String month;

  /// `draft` (may still change) | `finalized`.
  final String status;
  final DateTime? finalizedAt;
  final List<PayComponent> components;
  final int grossPoisha;

  /// The ERP's per-day rate (the owner's rule: gross ÷ 30).
  final int perDayRatePoisha;
  final PayAttendance attendance;
  final PayDeductions deductions;
  final PayAdditions additions;
  final PayAdvance advance;
  final int netPoisha;
  final int paidPoisha;
  final int unpaidPoisha;
  final DateTime? updatedAt;

  bool get finalized => status == 'finalized';
  bool get fullyPaid => unpaidPoisha <= 0 && paidPoisha > 0;
}

/// What a deduction line of the payslip is for.
enum DeductionKind { absent, halfDay, late, notEmployed }

/// One line of "what was taken off", with the days behind it so the screen can say "৫০০ × ৩.৫ দিন". The amount
/// is the ERP's; [days] only explains it.
class DeductionLine {
  const DeductionLine({required this.kind, required this.days, required this.amountPoisha});
  final DeductionKind kind;
  final double days;
  final int amountPoisha;
}

/// The payslip's deductions as lines to show, in the order the owner explains them (absent, half day, late,
/// not employed). A line with no amount and no days is left out.
List<DeductionLine> deductionLines(Payslip p) {
  final a = p.attendance;
  final d = p.deductions;
  final lines = [
    DeductionLine(kind: DeductionKind.absent, days: a.absentDays, amountPoisha: d.absentPoisha),
    // Each half day costs half a day's pay.
    DeductionLine(kind: DeductionKind.halfDay, days: a.halfDays * 0.5, amountPoisha: d.halfDayPoisha),
    DeductionLine(kind: DeductionKind.late, days: a.smallLateDeductionDays, amountPoisha: d.latePoisha),
    DeductionLine(kind: DeductionKind.notEmployed, days: a.notEmployedDays, amountPoisha: d.notEmployedPoisha),
  ];
  return [for (final l in lines) if (l.amountPoisha != 0 || l.days != 0) l];
}

/// One salary advance still being recovered.
class AdvanceItem {
  const AdvanceItem({required this.id, required this.date, required this.amountPoisha, this.plannedMonthlyDeductionPoisha = 0, this.notes});
  factory AdvanceItem.fromJson(Json j) => AdvanceItem(
        id: (j['id'] as String?) ?? '',
        date: (j['date'] as String?) ?? '',
        amountPoisha: _i(j['amountPoisha']),
        plannedMonthlyDeductionPoisha: _i(j['plannedMonthlyDeductionPoisha']),
        notes: _s(j['notes']),
      );
  final String id;
  final String date;
  final int amountPoisha;
  final int plannedMonthlyDeductionPoisha;
  final String? notes;
}

/// My advances and what is still owed (`HrPayslips.advances`).
class Advances {
  const Advances({
    this.outstandingPoisha = 0,
    this.advancedPoisha = 0,
    this.recoveredPoisha = 0,
    this.plannedNextDeductionPoisha = 0,
    this.items = const [],
  });

  factory Advances.fromJson(Json j) => Advances(
        outstandingPoisha: _i(j['outstandingPoisha']),
        advancedPoisha: _i(j['advancedPoisha']),
        recoveredPoisha: _i(j['recoveredPoisha']),
        plannedNextDeductionPoisha: _i(j['plannedNextDeductionPoisha']),
        items: [for (final a in (j['items'] as List?) ?? const []) if (a is Json) AdvanceItem.fromJson(a)],
      );

  /// Still owed.
  final int outstandingPoisha;

  /// Taken in all.
  final int advancedPoisha;
  final int recoveredPoisha;

  /// What the ERP plans to take off the next payslip.
  final int plannedNextDeductionPoisha;
  final List<AdvanceItem> items;

  bool get isEmpty => advancedPoisha == 0 && outstandingPoisha == 0 && items.isEmpty;
}

/// `GET /me/payslips` (`HrPayslips`).
class PayslipMonth {
  const PayslipMonth({
    required this.month,
    this.linked = false,
    this.erpFetchedAt,
    this.stale = false,
    this.items = const [],
    this.advances = const Advances(),
  });

  factory PayslipMonth.fromJson(Json j) => PayslipMonth(
        month: (j['month'] as String?) ?? '',
        linked: (j['linked'] as bool?) ?? false,
        erpFetchedAt: DateTime.tryParse(_s(j['erpFetchedAt']) ?? '')?.toUtc(),
        stale: (j['stale'] as bool?) ?? false,
        items: [for (final p in (j['items'] as List?) ?? const []) if (p is Json) Payslip.fromJson(p)],
        advances: j['advances'] is Json ? Advances.fromJson(j['advances'] as Json) : const Advances(),
      );

  final String month;

  /// Whether the office has joined this account to an ERP employee.
  final bool linked;
  final DateTime? erpFetchedAt;
  final bool stale;
  final List<Payslip> items;
  final Advances advances;

  Payslip? get first => items.isEmpty ? null : items.first;
}

/// One branch's share of my month (`HrPerformance.branches`).
class PerfBranch {
  const PerfBranch({this.branchId, required this.erpBranchId, this.name, this.erpBranchName, this.salesPoisha = 0, this.salesCount = 0, this.collectionsPoisha = 0});
  factory PerfBranch.fromJson(Json j) => PerfBranch(
        branchId: _s(j['branchId']),
        erpBranchId: (j['erpBranchId'] as String?) ?? '',
        name: j['name'] == null ? null : I18nText.fromJson(j['name']!),
        erpBranchName: _s(j['erpBranchName']),
        salesPoisha: _i(j['salesPoisha']),
        salesCount: _i(j['salesCount']),
        collectionsPoisha: _i(j['collectionsPoisha']),
      );
  final String? branchId;
  final String erpBranchId;
  final I18nText? name;
  final String? erpBranchName;
  final int salesPoisha;
  final int salesCount;
  final int collectionsPoisha;

  String label(String lang) => name?.of(lang) ?? (erpBranchName?.isNotEmpty ?? false ? erpBranchName! : erpBranchId);
}

/// `GET /hr/me/performance` (`HrPerformance`): the ERP's monthly target and achievement. Not the app's daily
/// targets (FR-COL-015), which stay as they are.
class HrPerformance {
  const HrPerformance({
    required this.month,
    this.linked = false,
    this.erpFetchedAt,
    this.stale = false,
    this.salesTargetPoisha,
    this.collectionTargetPoisha,
    this.notes,
    this.salesPoisha = 0,
    this.collectionsPoisha = 0,
    this.salesAchievementPct,
    this.collectionAchievementPct,
    this.branches = const [],
  });

  factory HrPerformance.fromJson(Json j) => HrPerformance(
        month: (j['month'] as String?) ?? '',
        linked: (j['linked'] as bool?) ?? false,
        erpFetchedAt: DateTime.tryParse(_s(j['erpFetchedAt']) ?? '')?.toUtc(),
        stale: (j['stale'] as bool?) ?? false,
        salesTargetPoisha: _iOrNull(j['salesTargetPoisha']),
        collectionTargetPoisha: _iOrNull(j['collectionTargetPoisha']),
        notes: _s(j['notes']),
        salesPoisha: _i(j['salesPoisha']),
        collectionsPoisha: _i(j['collectionsPoisha']),
        salesAchievementPct: _dOrNull(j['salesAchievementPct']),
        collectionAchievementPct: _dOrNull(j['collectionAchievementPct']),
        branches: [for (final b in (j['branches'] as List?) ?? const []) if (b is Json) PerfBranch.fromJson(b)],
      );

  final String month;
  final bool linked;
  final DateTime? erpFetchedAt;
  final bool stale;
  final int? salesTargetPoisha;
  final int? collectionTargetPoisha;
  final String? notes;
  final int salesPoisha;
  final int collectionsPoisha;

  /// The ERP's own percentages (0..100); null without a target.
  final double? salesAchievementPct;
  final double? collectionAchievementPct;
  final List<PerfBranch> branches;

  bool get hasTarget => (salesTargetPoisha ?? 0) > 0 || (collectionTargetPoisha ?? 0) > 0;

  /// What is still to be done; zero once the target is met.
  int get salesLeftPoisha => _left(salesTargetPoisha, salesPoisha);
  int get collectionLeftPoisha => _left(collectionTargetPoisha, collectionsPoisha);
  static int _left(int? target, int done) => target == null || target <= done ? 0 : target - done;
}

/// Working days still left in [month] from [today] (both Dhaka business dates), counting [today] itself:
/// every day that is not a weekly off ([weeklyOffs], 0 = Sunday) and not a holiday. A month already over gives 0.
int workingDaysLeft(String month, String today, {List<int> weeklyOffs = const [], Set<String> holidays = const {}}) {
  if (today.substring(0, 7).compareTo(month) > 0) return 0;
  final from = today.substring(0, 7) == month ? today : '$month-01';
  final last = lastDayOfMonth(month);
  var days = 0;
  for (var d = from; d.compareTo(last) <= 0; d = shiftBusinessDate(d, 1)) {
    // Dart: Monday = 1 … Sunday = 7; the contract: Sunday = 0 … Saturday = 6.
    final weekday = parseBusinessDate(d).weekday % 7;
    if (weeklyOffs.contains(weekday) || holidays.contains(d)) continue;
    days++;
  }
  return days;
}

/// Spread [leftPoisha] over the [days] working days that are left (rounded up to the poisha); null when there is
/// nothing left to do or no day left to do it in.
int? perWorkingDayPoisha(int leftPoisha, int days) => leftPoisha <= 0 || days <= 0 ? null : (leftPoisha + days - 1) ~/ days;
