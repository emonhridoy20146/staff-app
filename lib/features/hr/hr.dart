/// Public barrel of the `hr` feature (ERP HR: my attendance, weekly off, payslip, advance, target).
library;

export 'manifest.dart';
export 'src/hr_data.dart' show hrShownProvider, hrAvailabilityProvider, HrError, HrAvailability;
export 'src/hr_domain.dart' show HrMonth, HrSummary, HrDay, HrSchedule, HrOffDayPlan, OffDayWindow, OffDayWindowState, Payslip, PayslipMonth, Advances, HrPerformance, workingDaysLeft, perWorkingDayPoisha;
