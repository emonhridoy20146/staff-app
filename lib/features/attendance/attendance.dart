/// Public barrel of the `attendance` feature.
library;

export 'manifest.dart';
export 'src/attendance_data.dart' show locationAllowedFor, locationAllowedNowProvider, attendanceShownProvider, todayAttendanceProvider, attendanceServiceProvider, minuteTickerProvider, recentAttendanceDaysProvider, lateRulesProvider, linkAttendanceSelfie, releaseHeldAttendance, SelfieRequired;
export 'src/attendance_domain.dart' show AttendanceDay, DayStatus, AttendanceEventType, computeDay, AttendanceEventIn, LateKind, LateRules, LateMonthSummary;
export 'src/attendance_widgets.dart' show DutyGlance, DutyDetails, DutyOfficeOverStrip, AttendanceCard, dutyStateOf;
export 'src/late_widgets.dart' show MonthLateCard;
