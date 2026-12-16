// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Howlader Electronics';

  @override
  String get appTagline => 'Field collection & visits';

  @override
  String get navToday => 'Today';

  @override
  String get navCustomers => 'Customers';

  @override
  String get navMap => 'Map';

  @override
  String get navMe => 'Me';

  @override
  String get actionCollect => 'Collect';

  @override
  String get actionVisit => 'Visit';

  @override
  String get actionPromise => 'Promise';

  @override
  String get actionNote => 'Note';

  @override
  String get actionCall => 'Call';

  @override
  String get actionNavigate => 'Navigate';

  @override
  String get actionDetails => 'Details';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionBack => 'Back';

  @override
  String get actionDone => 'Done';

  @override
  String get actionRetry => 'Try again';

  @override
  String get actionSyncNow => 'Sync now';

  @override
  String get actionAccept => 'Accept';

  @override
  String get actionReject => 'Reject';

  @override
  String get actionUndo => 'Undo';

  @override
  String get actionChange => 'Change';

  @override
  String get actionSeeAll => 'See all';

  @override
  String get actionReceiptPdf => 'Receipt as PDF (print or save)';

  @override
  String get actionShareReceipt => 'Share receipt';

  @override
  String get actionNewPromise => 'New promise';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle =>
      'Use the phone number and password from your branch manager';

  @override
  String get loginPhone => 'Phone number';

  @override
  String get loginPassword => 'Password';

  @override
  String get loginButton => 'Sign in';

  @override
  String get loginErrorInvalid => 'Phone number or password is wrong';

  @override
  String get loginErrorNetwork =>
      'No internet. The first sign-in needs internet.';

  @override
  String loginErrorLocked(String time) {
    return 'Too many wrong passwords. Try again after $time.';
  }

  @override
  String get loginErrorLockedNoTime =>
      'Too many wrong passwords. Try again a little later.';

  @override
  String loginErrorLockedIp(String time) {
    return 'Too many wrong attempts from this network. Try again after $time.';
  }

  @override
  String get loginErrorLockedIpNoTime =>
      'Too many wrong attempts from this network. Try again a little later.';

  @override
  String loginDeviceRequestId(String id) {
    return 'Request number: $id';
  }

  @override
  String get loginDeviceNotApproved =>
      'This phone is new. An approval request has been sent to the office. Sign in again once your manager approves it.';

  @override
  String get loginAccountDisabled =>
      'Your account has been turned off by the office. You can\'t collect money or do other work in the app. Work not yet sent stays safely on this phone and will be sent when the office turns the account back on. Talk to your branch manager.';

  @override
  String get loginDeviceRevoked =>
      'The office has removed this phone from your account. You can\'t collect money or do other work on it. Work not yet sent stays safely on this phone. Ask your branch manager to approve the phone again, then sign in.';

  @override
  String get loginRetry => 'Try again';

  @override
  String get loginErrorOtherUserUnsynced =>
      'This phone still has data from the previous user that hasn\'t been sent to the office. Ask that user to sign in on this phone and send everything, then sign in again.';

  @override
  String loginErrorForbidden(String code) {
    return 'Can\'t sign in (code: $code). Tell your branch manager this code.';
  }

  @override
  String get loginDemoHint => 'Demo: 01712345678 / demo1234';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get changePasswordTitle => 'Set a new password';

  @override
  String get changePasswordBody =>
      'For your security, choose a new password before you start.';

  @override
  String get changePasswordCurrent => 'Current password';

  @override
  String get changePasswordNew => 'New password (at least 8 characters)';

  @override
  String get changePasswordConfirm => 'Confirm new password';

  @override
  String get changePasswordMismatch => 'The two passwords do not match';

  @override
  String get changePasswordTooShort => 'Use at least 8 characters';

  @override
  String get changePasswordWrong => 'Current password is wrong';

  @override
  String get changePasswordOnline => 'Changing the password needs internet';

  @override
  String get pinSetupTitle => 'Set a 4-digit PIN';

  @override
  String get pinSetupBody =>
      'You will use this PIN to open the app quickly. It stays on this phone.';

  @override
  String get pinConfirmTitle => 'Enter the PIN again';

  @override
  String get pinMismatch => 'PINs did not match. Try again.';

  @override
  String get pinWeak => 'Too easy to guess. Avoid 1234 or 1111.';

  @override
  String get pinUnlockTitle => 'Enter your PIN';

  @override
  String get pinChecking => 'Checking your PIN and signing you in…';

  @override
  String pinUnlockGreeting(String name) {
    return 'Welcome back, $name';
  }

  @override
  String pinWrong(int left) {
    return 'Wrong PIN. $left tries left.';
  }

  @override
  String get pinLockedOut =>
      'Too many wrong PINs. Sign in with your password. Your saved work is safe.';

  @override
  String get pinForgot => 'Forgot PIN? Sign in with password';

  @override
  String get keypadBackspace => 'Delete';

  @override
  String get keypadClear => 'Clear';

  @override
  String get consentTitle => 'What this app records';

  @override
  String get consentIntro => 'Please read this before you start work.';

  @override
  String get consentDutyOnly =>
      'Location is recorded only while you are on duty (from work-in to work-out). Never outside duty hours.';

  @override
  String get consentWhy =>
      'It is used to show visits on the map, confirm collections and plan routes.';

  @override
  String get consentVisible =>
      'When tracking is on you will always see a notification and a status chip.';

  @override
  String get consentPhotos =>
      'Photos are taken only with the camera, with date, time and place.';

  @override
  String get consentRetention => 'Location points are deleted after 90 days.';

  @override
  String get consentAgree => 'I understand and agree';

  @override
  String consentVersion(String version) {
    return 'Privacy notice $version';
  }

  @override
  String get primerTitle => 'Allow these on your phone';

  @override
  String get primerBody =>
      'The app needs a few permissions to work in the field.';

  @override
  String get primerLocation => 'Location';

  @override
  String get primerLocationBody =>
      'To attach your position to collections and visits, and to share it while you are on duty. \"While using the app\" is enough: a visible notification keeps tracking on with the screen off.';

  @override
  String get primerCamera => 'Camera';

  @override
  String get primerCameraBody =>
      'For visit and deposit-slip photos. The gallery is never used.';

  @override
  String get primerNotifications => 'Notifications';

  @override
  String get primerNotificationsBody =>
      'For promise reminders and messages from your manager.';

  @override
  String get primerBattery => 'Battery optimisation';

  @override
  String get primerBatteryBody =>
      'Some phones stop apps in the background. We will show you how to keep this app running during duty.';

  @override
  String get primerAllow => 'Allow';

  @override
  String get primerAllowed => 'Allowed';

  @override
  String get primerLater => 'Later';

  @override
  String get bootstrapTitle => 'Getting your customers';

  @override
  String get bootstrapBody =>
      'Downloading your assigned customers so you can work offline.';

  @override
  String get bootstrapFailed =>
      'Could not download. Check internet and try again.';

  @override
  String greetingMorning(String name) {
    return 'Good morning, $name';
  }

  @override
  String greetingAfternoon(String name) {
    return 'Good afternoon, $name';
  }

  @override
  String greetingEvening(String name) {
    return 'Good evening, $name';
  }

  @override
  String get syncSynced => 'Synced';

  @override
  String get syncSyncing => 'Syncing…';

  @override
  String syncQueued(String count) {
    return '$count waiting';
  }

  @override
  String syncProblems(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': '1 problem',
      'other': '$count problems',
    });
    return '$_temp0';
  }

  @override
  String get syncOffline => 'Offline';

  @override
  String get networkOnline => 'Online';

  @override
  String get savedOnPhone => 'Saved on phone · will sync';

  @override
  String get reachedServer => 'Reached the server';

  @override
  String get dutyOff => 'Off duty';

  @override
  String get dutyOn => 'On duty';

  @override
  String dutyOnSince(String time) {
    return 'On duty · since $time';
  }

  @override
  String get dutyOnBreak => 'On break';

  @override
  String dutyBreakSince(String duration) {
    return 'On break · $duration';
  }

  @override
  String get dutyTracking => 'Tracking on';

  @override
  String get dutyStartWork => 'Start work';

  @override
  String get dutyEndWork => 'End work';

  @override
  String get dutyStartBreak => 'Start break';

  @override
  String get dutyEndBreak => 'End break';

  @override
  String get dutyDetails => 'Today\'s duty details';

  @override
  String get expandShow => 'Details';

  @override
  String get expandHide => 'Hide';

  @override
  String get todayCollectedDetails => 'Today\'s collection details';

  @override
  String get dutyRowShift => 'Office time';

  @override
  String get dutyRowIn => 'Attendance';

  @override
  String get dutyRowBreak => 'Break';

  @override
  String get dutyRowOut => 'Work end';

  @override
  String get dutyRowOvertime => 'Overtime';

  @override
  String get dutyOnTime => 'On time';

  @override
  String get dutyNotYet => 'Not yet';

  @override
  String dutyBreakOf(String taken, String limit) {
    return '$taken of $limit';
  }

  @override
  String get dutyOfficeOver => 'Office time is over. You can end work now.';

  @override
  String get dutyEndBreakFirst =>
      'End your break first, then you can end work.';

  @override
  String get dutyNotStarted => 'You have not started work today';

  @override
  String dutyEnded(String time) {
    return 'Work ended at $time';
  }

  @override
  String get todayDeposited => 'Deposited today';

  @override
  String get todayCashInHand => 'Cash in hand';

  @override
  String get todayCollected => 'Collected today';

  @override
  String todayOfTarget(String target) {
    return 'of $target';
  }

  @override
  String get todayVisits => 'Visits';

  @override
  String get todayCashOnHand => 'Cash on hand';

  @override
  String todayProblemsBanner(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': '1 problem needs your attention',
      'other': '$count problems need your attention',
    });
    return '$_temp0';
  }

  @override
  String todayHandoverBanner(String name) {
    return '$name is handing customers to you';
  }

  @override
  String get todayPromisedSection => 'Promised today';

  @override
  String get todayDueSection => 'Due today';

  @override
  String get todayOverdueSection => 'Overdue · nearest first';

  @override
  String get todayAllDone => 'All caught up';

  @override
  String get todayAllDoneBody => 'No promises or dues left for today.';

  @override
  String get homeKpiPromised => 'Promised';

  @override
  String get homeKpiDue => 'Due today';

  @override
  String get homeKpiOverdue => 'Overdue';

  @override
  String homeKpiLabel(String label, String count) {
    return '$label: $count customers';
  }

  @override
  String get homeWorkListTitle => 'Today\'s work list';

  @override
  String get homeWorkListBody => 'Promised, due today, then nearest overdue';

  @override
  String get homeLoading => 'Loading…';

  @override
  String homeTargetPct(String pct) {
    return '$pct% done';
  }

  @override
  String todayCashWarning(String pct) {
    return 'Cash on hand is $pct% of your limit. Please deposit soon.';
  }

  @override
  String get customersTitle => 'Customers';

  @override
  String get customersSearch => 'Name, code, mobile or invoice no.';

  @override
  String get filterAll => 'All';

  @override
  String get filterDueToday => 'Due today';

  @override
  String get filterOverdue => 'Overdue';

  @override
  String get filterPromisedToday => 'Promised today';

  @override
  String get filterMine => 'Mine';

  @override
  String get filterBadSuggested => 'Possibly bad';

  @override
  String get filterTagged => 'Tagged';

  @override
  String get filterNoPin => 'No pin';

  @override
  String get filterPaidThisMonth => 'Paid this month';

  @override
  String get filterNotPaidThisMonth => 'Not paid this month';

  @override
  String get sortBy => 'Sort';

  @override
  String get sortDistance => 'Nearest';

  @override
  String get sortDaysOverdue => 'Most overdue';

  @override
  String get sortAmount => 'Highest balance';

  @override
  String get sortName => 'Name';

  @override
  String get customersEmpty => 'No customers match';

  @override
  String get customersEmptyBody => 'Try another filter or search.';

  @override
  String get customersReload => 'Reload customers';

  @override
  String customersLoadingCount(String count) {
    return 'Loading customers… ($count so far)';
  }

  @override
  String get customersLoading => 'Loading your branch\'s customers…';

  @override
  String get customersLoadingBody =>
      'The first load can take a minute. Keep the internet on.';

  @override
  String get customersNone => 'No customers on this phone yet';

  @override
  String get customersNoneBody =>
      'Pull down or tap Reload to load your branch\'s customers.';

  @override
  String get customersLoadFailed => 'Couldn\'t load customers';

  @override
  String customersLoadFailedBody(String code) {
    return 'Check the internet, then pull down or tap Reload. Code: $code';
  }

  @override
  String customersCount(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': '1 customer',
      'other': '$count customers',
    });
    return '$_temp0';
  }

  @override
  String get statusOverdue => 'Overdue';

  @override
  String statusOverdueDays(String days) {
    return '$days overdue';
  }

  @override
  String get statusDueToday => 'Due today';

  @override
  String get statusPromised => 'Promised';

  @override
  String get statusCurrent => 'Current';

  @override
  String get statusPaid => 'Paid up';

  @override
  String get statusBadSuggested => 'Possibly bad';

  @override
  String get statusTagged => 'Tagged';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusMock => 'Fake GPS';

  @override
  String get statusQueued => 'On phone';

  @override
  String get statusSent => 'Waiting for ERP';

  @override
  String get statusPosted => 'Posted';

  @override
  String get statusConflict => 'Manager is reviewing';

  @override
  String get statusRejected => 'Not accepted';

  @override
  String get statusDeleted => 'Deleted by office';

  @override
  String get statusResolved => 'Resolved';

  @override
  String get statusVoided => 'Voided';

  @override
  String get statusVoidedByOffice => 'Voided by office';

  @override
  String get statusDeletedByYou => 'Deleted by you';

  @override
  String collectionVoidedBy(String name) {
    return 'by $name';
  }

  @override
  String get detailOutstanding => 'Total outstanding';

  @override
  String detailAsOfErp(String time) {
    return 'As per ERP · $time';
  }

  @override
  String detailPendingField(String amount) {
    return 'Your $amount is waiting to post in ERP';
  }

  @override
  String get detailPlans => 'Plans';

  @override
  String get detailInstallment => 'Installment';

  @override
  String detailInstallments(String paid, String total) {
    return '$paid of $total paid';
  }

  @override
  String detailFinalDue(String date) {
    return 'Final due $date';
  }

  @override
  String get detailSchedule => 'Schedule';

  @override
  String get detailTimeline => 'Timeline';

  @override
  String get detailNotes => 'Notes';

  @override
  String get detailVisits => 'Visits';

  @override
  String get detailPromises => 'Promises';

  @override
  String get detailGuarantor => 'Guarantor';

  @override
  String get detailNoPin => 'No map pin for this customer';

  @override
  String get detailBadSuggestion => 'Possibly bad customer';

  @override
  String detailBadSuggestionBody(String date, String amount) {
    return 'Final due date passed on $date with $amount outstanding. This is only a suggestion.';
  }

  @override
  String detailTaggedBy(String name, String reason) {
    return 'Tagged by $name: $reason';
  }

  @override
  String detailOpenPromise(String amount, String date) {
    return 'Promised $amount on $date';
  }

  @override
  String get detailNothingYet => 'Nothing here yet';

  @override
  String get scheduleDue => 'Due';

  @override
  String get schedulePaid => 'Paid';

  @override
  String get scheduleOverdue => 'Overdue';

  @override
  String get scheduleUpcoming => 'Upcoming';

  @override
  String get schedulePartial => 'Partly paid';

  @override
  String timelineErpPayment(String amount, String source) {
    return 'Paid $amount at $source';
  }

  @override
  String get timelineOffice => 'office';

  @override
  String get timelineField => 'field';

  @override
  String timelineCollection(String amount) {
    return 'Collected $amount';
  }

  @override
  String timelineVisit(String outcome) {
    return 'Visit · $outcome';
  }

  @override
  String timelinePromise(String amount, String date) {
    return 'Promise $amount for $date';
  }

  @override
  String get collectTitle => 'Collect payment';

  @override
  String get collectStepAmount => 'Amount';

  @override
  String get collectStepMethod => 'Method';

  @override
  String get collectStepReview => 'Review';

  @override
  String collectChipInstallment(String amount) {
    return 'Installment $amount';
  }

  @override
  String collectChipOverdue(String amount) {
    return 'Overdue $amount';
  }

  @override
  String collectChipPromise(String amount) {
    return 'Promise $amount';
  }

  @override
  String get collectOverOutstanding =>
      'More than the outstanding balance. It will be flagged for review.';

  @override
  String get collectEnterAmount => 'Enter amount';

  @override
  String get collectMethodCash => 'Cash';

  @override
  String get collectMethodBkash => 'bKash';

  @override
  String get collectMethodNagad => 'Nagad';

  @override
  String get collectMethodRocket => 'Rocket';

  @override
  String get collectMethodBank => 'Bank';

  @override
  String get collectMethodOther => 'Other';

  @override
  String get collectTxnId => 'Transaction ID';

  @override
  String get collectTxnInvalid =>
      'Check the transaction ID: bKash 10, Nagad/Rocket 8–12, others 8–20 letters and numbers';

  @override
  String get collectPhysicalReceipt => 'Paper receipt no. (optional)';

  @override
  String get collectPayerName => 'Paid by (if not the customer)';

  @override
  String get collectNote => 'Note (optional)';

  @override
  String get collectReviewCustomer => 'Customer';

  @override
  String get collectReviewPlan => 'Plan';

  @override
  String get collectReviewAmount => 'Amount';

  @override
  String get collectReviewMethod => 'Method';

  @override
  String get collectReviewReceipt => 'Receipt no.';

  @override
  String collectGpsAccurate(String meters) {
    return 'Location $meters m accurate';
  }

  @override
  String get collectGpsSearching => 'Finding location…';

  @override
  String get collectGpsNone => 'No location. It will be saved and flagged.';

  @override
  String get collectGpsMock => 'Fake location detected. It will be flagged.';

  @override
  String get collectHoldToConfirm => 'Hold to confirm';

  @override
  String get collectHoldHint => 'Keep holding…';

  @override
  String get collectSuccessTitle => 'Collection saved';

  @override
  String get collectCashLimitBlocked =>
      'Cash on hand is over your limit. Deposit cash before collecting more.';

  @override
  String get collectNoReceipts =>
      'No receipt numbers left. Connect to the internet once.';

  @override
  String get collectOfflineReceipt =>
      'Offline receipt number used. It will be reviewed.';

  @override
  String get receiptTitle => 'Field receipt';

  @override
  String get receiptPendingErp => 'Waiting to post in ERP';

  @override
  String get receiptCollector => 'Collected by';

  @override
  String get receiptHotline => 'Hotline';

  @override
  String get receiptInvoice => 'Invoice';

  @override
  String get receiptInvoiceTotal => 'Total bill';

  @override
  String get receiptPaidToday => 'Paid today';

  @override
  String get receiptRemainingAfter => 'Due after this payment';

  @override
  String get receiptRemainingNote =>
      'Field estimate · final when the ERP updates';

  @override
  String get visitTitle => 'Visit check-in';

  @override
  String get visitOutcome => 'What happened?';

  @override
  String get visitOutcomePaid => 'Paid';

  @override
  String get visitOutcomePartial => 'Paid part';

  @override
  String get visitOutcomePromised => 'Promised';

  @override
  String get visitOutcomeNotHome => 'Not at home';

  @override
  String get visitOutcomeRefused => 'Refused';

  @override
  String get visitOutcomeShifted => 'Moved address';

  @override
  String get visitOutcomeDead => 'Customer died';

  @override
  String get visitOutcomeRunaway => 'Runaway';

  @override
  String get visitOutcomeReturn => 'Wants to return product';

  @override
  String get visitOutcomeOther => 'Other';

  @override
  String get visitTakePhoto => 'Take photo';

  @override
  String get visitRetake => 'Retake';

  @override
  String get visitPhotoAdded => 'Photo added';

  @override
  String get visitCameraOnly => 'Camera only. The gallery cannot be used.';

  @override
  String get visitSaved => 'Visit saved';

  @override
  String visitFar(String distance) {
    return 'You are $distance from the customer pin';
  }

  @override
  String get promiseTitle => 'Promise to pay';

  @override
  String get promiseDate => 'Date';

  @override
  String get promiseAmount => 'Amount';

  @override
  String get promiseToday => 'Today';

  @override
  String get promiseTomorrow => 'Tomorrow';

  @override
  String get promiseIn3 => 'In 3 days';

  @override
  String get promiseIn7 => 'In 7 days';

  @override
  String get promisePickDate => 'Pick date';

  @override
  String get promiseReminder => 'You will get a reminder at 9:00 AM that day.';

  @override
  String get promiseSaved => 'Promise saved';

  @override
  String get noteTitle => 'Add note';

  @override
  String get noteHint => 'Write what happened…';

  @override
  String get noteCategory => 'Type';

  @override
  String get noteCatGeneral => 'General';

  @override
  String get noteCatAddress => 'Address';

  @override
  String get noteCatFamily => 'Family';

  @override
  String get noteCatPayment => 'Payment';

  @override
  String get noteSaved => 'Note saved';

  @override
  String get tagTitle => 'Tag as bad customer';

  @override
  String get untagTitle => 'Remove tag';

  @override
  String get tagReason => 'Reason';

  @override
  String get tagReasonLongOverdue => 'Long overdue';

  @override
  String get tagReasonAbsconded => 'Absconded';

  @override
  String get tagReasonRefuses => 'Refuses to pay';

  @override
  String get tagReasonOther => 'Other';

  @override
  String get tagReasonHint => 'Explain (at least 10 characters)';

  @override
  String get tagSaved => 'Tag saved · manager will review';

  @override
  String get meTitle => 'Me';

  @override
  String get meAttendance => 'Attendance';

  @override
  String get meCash => 'Cash';

  @override
  String get meHandovers => 'Handovers';

  @override
  String get meSyncCentre => 'Sync centre';

  @override
  String get meSettings => 'Settings';

  @override
  String get meLogout => 'Sign out';

  @override
  String meInToday(String time) {
    return 'In $time';
  }

  @override
  String meBreakTotal(String duration) {
    return 'Break $duration';
  }

  @override
  String meLate(String minutes) {
    return 'Late $minutes';
  }

  @override
  String get cashOnHand => 'On hand';

  @override
  String cashLimit(String amount) {
    return 'Limit $amount';
  }

  @override
  String get cashDeposit => 'Deposit everything';

  @override
  String get cashDepositTitle => 'Deposit everything in hand';

  @override
  String get cashDepositTo => 'Deposited to';

  @override
  String get cashDestCashier => 'Branch cashier';

  @override
  String get cashDestBank => 'Bank';

  @override
  String get cashDestManager => 'Manager';

  @override
  String get cashReference => 'Reference / slip no.';

  @override
  String get cashDepositSaved => 'Deposited · it goes to the ERP';

  @override
  String get cashDeposits => 'Deposits';

  @override
  String get cashNoDeposits => 'No deposits yet';

  @override
  String get cashTodayCash => 'Cash today';

  @override
  String get cashTodayMobile => 'Mobile today';

  @override
  String get syncCentreTitle => 'Sync centre';

  @override
  String syncLastSuccess(String time) {
    return 'Last synced $time';
  }

  @override
  String get syncNever => 'Not synced yet';

  @override
  String syncOldest(String time) {
    return 'Oldest waiting item: $time';
  }

  @override
  String get syncWaitingTitle => 'Waiting to upload';

  @override
  String get syncNothingWaiting => 'Everything is uploaded';

  @override
  String get syncProblemsTitle => 'Problems';

  @override
  String get syncNoProblems => 'No problems';

  @override
  String get syncProblemManager => 'Your manager has been notified.';

  @override
  String get syncProblemMoneyHint =>
      'Money items are never deleted. Contact your manager.';

  @override
  String get syncEntityCollection => 'Collections';

  @override
  String get syncEntityVisit => 'Visits';

  @override
  String get syncEntityNote => 'Notes';

  @override
  String get syncEntityPromise => 'Promises';

  @override
  String get syncEntityDeposit => 'Deposits';

  @override
  String get syncEntityAttendance => 'Attendance';

  @override
  String get syncEntityTag => 'Tags';

  @override
  String get syncEntityOther => 'Other';

  @override
  String get syncDetails => 'Details';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsDigits => 'Numbers';

  @override
  String get settingsDigitsBn => 'বাংলা ১২৩';

  @override
  String get settingsDigitsEn => 'English 123';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsPrivacy => 'Privacy notice';

  @override
  String get settingsAbout => 'About';

  @override
  String get logoutTitle => 'Sign out?';

  @override
  String logoutBlocked(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': '1 item is not uploaded yet. Connect to the internet and sync first. Nothing will be deleted.',
      'other':
          '$count items are not uploaded yet. Connect to the internet and sync first. Nothing will be deleted.',
    });
    return '$_temp0';
  }

  @override
  String get logoutConfirm => 'All data on this phone will be removed.';

  @override
  String get handoverTitle => 'Handover';

  @override
  String handoverFrom(String name) {
    return 'From $name';
  }

  @override
  String get handoverCustomers => 'Customers';

  @override
  String get handoverOutstanding => 'Outstanding';

  @override
  String get handoverOverdue => 'Overdue';

  @override
  String get handoverOpenPromises => 'Open promises';

  @override
  String handoverExpires(String time) {
    return 'Respond by $time';
  }

  @override
  String get handoverNeedsInternet => 'Internet is needed to accept or reject';

  @override
  String get handoverAccepted => 'Handover accepted';

  @override
  String get handoverRejected => 'Handover rejected';

  @override
  String get handoverNone => 'No handovers';

  @override
  String get workInTitle => 'Start your day';

  @override
  String get workInBody =>
      'Your location is recorded from now until you end work.';

  @override
  String get workOutTitle => 'End of day';

  @override
  String workOutUnsynced(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': '1 item not uploaded yet. It is safe on your phone and will upload when online.',
      'other':
          '$count items not uploaded yet. They are safe on your phone and will upload when online.',
    });
    return '$_temp0';
  }

  @override
  String get workOutCollections => 'Collections';

  @override
  String get workOutCash => 'Cash';

  @override
  String get workOutMobile => 'Mobile';

  @override
  String get workOutVisits => 'Visits';

  @override
  String get workOutPromises => 'Promises made';

  @override
  String get attHubTitle => 'Attendance';

  @override
  String get attHubHistory => 'Attendance history';

  @override
  String get attHubWorkTime => 'Work time';

  @override
  String attHubLateWarning(String minutes) {
    return 'Late by $minutes';
  }

  @override
  String attHubOverBreak(String minutes) {
    return 'Break over by $minutes';
  }

  @override
  String attHubOvertime(String minutes) {
    return 'Overtime $minutes';
  }

  @override
  String attHubOffDayWork(String minutes) {
    return 'Worked on a day off: $minutes';
  }

  @override
  String get attHubNoHistory => 'No attendance history yet';

  @override
  String get attHubStatusOnDuty => 'On duty';

  @override
  String get attHubStatusOnBreak => 'On break';

  @override
  String get attHubStatusOffDuty => 'Clocked out';

  @override
  String get attHubStatusNotStarted => 'Not started';

  @override
  String attHubOut(String time) {
    return 'Out at $time';
  }

  @override
  String get todayWorkBtn => 'Today\'s work';

  @override
  String get performanceBtn => 'Performance';

  @override
  String get attendanceBtn => 'Attendance';

  @override
  String get updateTitle => 'Update required';

  @override
  String get updateBody =>
      'A newer version is needed. Your saved work stays on the phone and will upload after the update.';

  @override
  String get updateButton => 'Update';

  @override
  String get errorGeneric => 'Something went wrong';

  @override
  String get errorNeedsInternet => 'Internet required';

  @override
  String get offlineSaved => 'No internet — saved on phone';

  @override
  String get demoBanner => 'Demo mode · sample data';

  @override
  String get required => 'Required';

  @override
  String get actionTag => 'Tag';

  @override
  String get actionUntag => 'Remove tag';

  @override
  String get tagSeverity => 'Level';

  @override
  String get tagSeverityWatch => 'Watch';

  @override
  String get tagSeverityBad => 'Bad';

  @override
  String get tagSeverityLegal => 'Legal action';

  @override
  String get tagReasonBrokenPromise => 'Broke promises again and again';

  @override
  String get tagReasonFraud => 'Fraud suspected';

  @override
  String get tagReasonCleared => 'Has paid up';

  @override
  String get tagReasonMistake => 'Tagged by mistake';

  @override
  String get tagReasonTooShort => 'Write at least 10 characters';

  @override
  String get untagSaved => 'Tag removal sent · manager will review';

  @override
  String get tagPendingReview => 'Waiting for manager review';

  @override
  String get promiseCancel => 'Cancel promise';

  @override
  String get promiseCancelled => 'Promise cancelled';

  @override
  String get promiseNote => 'Note (optional)';

  @override
  String promiseReplaces(String amount, String date) {
    return 'This replaces the current promise of $amount on $date.';
  }

  @override
  String get promiseStatusOpen => 'Open';

  @override
  String get promiseStatusKept => 'Kept';

  @override
  String get promiseStatusPartial => 'Partly kept';

  @override
  String get promiseStatusBroken => 'Broken';

  @override
  String get promiseStatusCancelled => 'Cancelled';

  @override
  String get promiseStatusSuperseded => 'Replaced';

  @override
  String reminderTitle(String name) {
    return 'Promise today: $name';
  }

  @override
  String reminderBody(String amount) {
    return '$amount promised for today.';
  }

  @override
  String get handoverReasonHint =>
      'Why are you rejecting? (at least 10 characters)';

  @override
  String handoverReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get handoverStatusPending => 'Waiting for you';

  @override
  String get handoverStatusAccepted => 'Accepted';

  @override
  String get handoverStatusRejected => 'Rejected';

  @override
  String get handoverStatusOther => 'Closed';

  @override
  String get handoverOpenConflicts => 'Open problems';

  @override
  String syncProblemRejected(String reason) {
    return 'Not accepted: $reason';
  }

  @override
  String syncProblemConflict(String reason) {
    return 'Needs office check: $reason';
  }

  @override
  String syncWaitingSince(String count, String time) {
    return '$count items · since $time';
  }

  @override
  String get syncMediaTitle => 'Photos waiting';

  @override
  String syncMediaCount(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': '1 photo',
      'other': '$count photos',
    });
    return '$_temp0';
  }

  @override
  String get syncRetryAll => 'Retry problems';

  @override
  String get syncBlockedUpgrade => 'Update the app to continue syncing';

  @override
  String get settingsLanguageBn => 'বাংলা';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String meStaffCode(String code) {
    return 'Staff code $code';
  }

  @override
  String meBranch(String branch) {
    return '$branch branch';
  }

  @override
  String get logoutButton => 'Sign out and remove data';

  @override
  String get mapNoPins => 'No customers with a map pin';

  @override
  String get mapTilesOffline => 'Map needs internet · pins still shown';

  @override
  String get mapMyLocation => 'My location';

  @override
  String mapPinsCount(String count) {
    return '$count on map';
  }

  @override
  String get mapAttribution => 'Map data © OpenStreetMap contributors';

  @override
  String get todayNotifications => 'Notifications';

  @override
  String get todayProgressTitle => 'Today\'s progress';

  @override
  String get todayNoTarget => 'No target set';

  @override
  String todayMore(String count) {
    return '$count more';
  }

  @override
  String todayReceiptsLow(String count) {
    return 'Only $count receipt numbers left. Connect to get more.';
  }

  @override
  String get actionMore => 'More';

  @override
  String get callHowWasIt => 'How did the call go?';

  @override
  String get callConnected => 'Talked';

  @override
  String get callNoAnswer => 'No answer';

  @override
  String get callBusy => 'Busy';

  @override
  String get callSwitchedOff => 'Phone off';

  @override
  String get callWrongNumber => 'Wrong number';

  @override
  String get callUnknown => 'Called';

  @override
  String get callSaved => 'Call saved';

  @override
  String timelineCall(String outcome) {
    return 'Call · $outcome';
  }

  @override
  String get trackingNotificationTitle => 'On duty · location shared';

  @override
  String get trackingNotificationText => 'Stops when you end work.';

  @override
  String get trackingTitle => 'Location tracking';

  @override
  String trackingOn(String provider) {
    return 'On · $provider';
  }

  @override
  String get trackingOff => 'Off (only while on duty)';

  @override
  String get trackingProviderFree => 'standard';

  @override
  String get trackingProviderPaid => 'premium';

  @override
  String get trackingFallback =>
      'Premium tracking is not in this app version; using standard.';

  @override
  String trackingLastPoint(String time) {
    return 'Last point $time';
  }

  @override
  String trackingPending(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': '1 point waiting',
      'other': '$count points waiting',
    });
    return '$_temp0';
  }

  @override
  String get oemGuideTitle => 'Battery & Background Settings';

  @override
  String get oemGuideSubtitle =>
      'Some phones stop GPS when the screen turns off. Follow the steps for your phone brand to keep tracking on while on duty.';

  @override
  String get oemGuideDone => 'Got it';

  @override
  String get trackNotifReauth =>
      'Live location can\'t be sent. Please open the app once.';

  @override
  String get trackHealthOff =>
      'You are on duty, but live location is not running. Tap to fix.';

  @override
  String get trackHealthAuth =>
      'Live location was paused and is reconnecting. Keep the internet on.';

  @override
  String get trackHealthBattery =>
      'Battery saver may stop live location. Tap to allow.';

  @override
  String get trackSetupTitle => 'Background location';

  @override
  String get trackSetupEntry => 'Background setup';

  @override
  String get trackSetupWhy =>
      'On duty, the office sees your live location even when the app is closed. Many phones stop apps to save battery, so please allow the settings below. Location is never collected off duty.';

  @override
  String get trackSetupBatteryTitle => '1. Turn off battery optimisation';

  @override
  String get trackSetupBatteryBody =>
      'Let the app run in the background so the phone does not stop it. On the next screen tap “Allow”.';

  @override
  String get trackSetupAllow => 'Allow';

  @override
  String get trackSetupAllowed => 'Allowed';

  @override
  String get trackSetupNotAllowed => 'Not allowed';

  @override
  String get trackSetupUnknown => 'Unknown';

  @override
  String get trackSetupAutostartTitle =>
      '2. Allow autostart and background running';

  @override
  String trackSetupAutostartBody(String brand) {
    return 'Your phone: $brand. Follow the steps below; “Open settings” goes straight to that screen where possible.';
  }

  @override
  String get trackSetupOpenSettings => 'Open settings';

  @override
  String get trackSetupOpenFailed =>
      'Could not open the settings. Please follow the steps by hand.';

  @override
  String get trackSetupAllBrands => 'Steps for other phones';

  @override
  String get trackSetupStatusTitle => '3. Right now';

  @override
  String get trackSetupRunning => 'Live location is running';

  @override
  String get trackSetupNotRunning =>
      'On duty, but live location is not running';

  @override
  String get trackSetupOffDuty => 'Off duty — location is not collected';

  @override
  String get trackSetupAuthFailed =>
      'The server is not taking location; it fixes itself while the app is open';

  @override
  String get oemGuideXiaomiName => 'Xiaomi / Redmi / POCO (MIUI)';

  @override
  String get oemGuideXiaomiStep1 =>
      'Settings → Apps → Manage apps → [this app] → Battery saver → No restrictions';

  @override
  String get oemGuideXiaomiStep2 =>
      'Settings → Apps → Manage apps → [this app] → Autostart → turn ON';

  @override
  String get oemGuideXiaomiStep3 =>
      'Settings → Battery & performance → App battery saver → find this app → No restrictions';

  @override
  String get oemGuideSamsungName => 'Samsung (One UI)';

  @override
  String get oemGuideSamsungStep1 =>
      'Settings → Apps → [this app] → Battery → Unrestricted';

  @override
  String get oemGuideSamsungStep2 =>
      'Settings → Device care → Battery → App power management → Sleeping apps → remove this app';

  @override
  String get oemGuideSamsungStep3 =>
      'Settings → Apps → [this app] → Mobile data → Allow background data usage';

  @override
  String get oemGuideOppoName => 'Oppo / Realme (ColorOS)';

  @override
  String get oemGuideOppoStep1 =>
      'Settings → Battery → App power saving → find this app → turn OFF';

  @override
  String get oemGuideOppoStep2 =>
      'Settings → Apps → [this app] → Battery usage → Allow background activity';

  @override
  String get oemGuideOppoStep3 =>
      'Settings → Battery → More → App quick freeze → exclude this app';

  @override
  String get oemGuideVivoName => 'Vivo (Funtouch OS)';

  @override
  String get oemGuideVivoStep1 =>
      'Settings → Battery → Background app power management → turn OFF for this app';

  @override
  String get oemGuideVivoStep2 =>
      'iManager → App Management → [this app] → Background run → Allow';

  @override
  String get oemGuideVivoStep3 =>
      'Settings → Apps → [this app] → Battery → Unrestricted';

  @override
  String get oemGuideHuaweiName => 'Huawei / Honor (EMUI / MagicUI)';

  @override
  String get oemGuideHuaweiStep1 =>
      'Phone Manager → Launch manager → find this app → Manage manually';

  @override
  String get oemGuideHuaweiStep2 =>
      'Turn on Auto-launch, Secondary launch, and Run in background';

  @override
  String get oemGuideHuaweiStep3 =>
      'Settings → Battery → App launch → find this app → Manage manually → allow all three';

  @override
  String get oemGuideOneplusName => 'OnePlus / Nothing (OxygenOS)';

  @override
  String get oemGuideOneplusStep1 =>
      'Settings → Apps → [this app] → Battery → Allow background activity';

  @override
  String get oemGuideOneplusStep2 =>
      'Settings → Battery → Battery optimization → All apps → [this app] → Don\'t optimize';

  @override
  String get oemGuideOtherName => 'Other Android phones';

  @override
  String get oemGuideOtherStep1 =>
      'Settings → Apps → [this app] → Battery → Unrestricted (or Don\'t optimize)';

  @override
  String get oemGuideOtherStep2 =>
      'Settings → Battery → Battery optimization → find this app → Don\'t optimize';

  @override
  String visitSuggestTitle(String name) {
    return 'Near $name?';
  }

  @override
  String visitSuggestBody(String minutes) {
    return 'You have been here $minutes. Record a visit?';
  }

  @override
  String get visitSuggestNo => 'Not now';

  @override
  String get visitSuggestYes => 'Record visit';

  @override
  String get actionSetLocation => 'Set location';

  @override
  String get actionCorrectLocation => 'Correct location';

  @override
  String get pinIntro =>
      'Move the map until the pin sits on the customer\'s door. Tap a spot to bring it under the pin.';

  @override
  String get pinOutside => 'This position is outside Bangladesh.';

  @override
  String get pinNoteHint => 'Landmark, gate colour, floor…';

  @override
  String get pinSubmit => 'Send for approval';

  @override
  String get pinSent => 'Sent. The pin changes after a manager approves it.';

  @override
  String get pinPending => 'New location sent · waiting for manager approval';

  @override
  String get pinFailed =>
      'The server refused this location. Open the map and send it again.';

  @override
  String pinDistanceFromOld(String distance) {
    return '$distance from the current pin';
  }

  @override
  String get pinMapLabel =>
      'Map. Drag it to put the pin on the customer\'s door.';

  @override
  String get pinAt => 'Pin at';

  @override
  String pinPhoneDistance(String distance) {
    return 'You are $distance from the pin';
  }

  @override
  String pinPhoneFar(String distance) {
    return 'You are $distance from the pin. Check it is the right house: the manager sees this distance.';
  }

  @override
  String get pinPhoneUnknown => 'Your own location is not known yet.';

  @override
  String get pinPhoneMock =>
      'Your phone reports a fake location, so a manager checks this pin.';

  @override
  String get pinWillApply =>
      'This customer has no location yet: the pin is set as soon as it is sent.';

  @override
  String get pinWillApplyApprover =>
      'You can approve pins: the pin is set as soon as it is sent.';

  @override
  String get pinNeedsManager =>
      'A manager checks the new pin before it changes.';

  @override
  String get pinPhotoOptional => 'Photo of the house or shop (optional)';

  @override
  String get pinSubmitApply => 'Set pin';

  @override
  String get pinSentApplied => 'Saved. The pin is set as soon as it is sent.';

  @override
  String get pinApplyWhenSent =>
      'New location saved · it is set as soon as it is sent';

  @override
  String get pinTypeCoords => 'Type or paste coordinates';

  @override
  String get pinTypeCoordsHelp =>
      'For example 22.70123, 90.37011, or a map link';

  @override
  String get pinTypeCoordsError => 'Could not read these coordinates.';

  @override
  String get pinGo => 'Go';

  @override
  String mapNoPinCount(String count) {
    return '$count without location';
  }

  @override
  String get mapNoPinTitle => 'Customers without location';

  @override
  String pinRejected(String reason) {
    return 'Location not approved: $reason. Tap to send a new one.';
  }

  @override
  String get attendanceSelfieNeeded =>
      'Attendance needs a photo of you. Tap again and take the photo.';

  @override
  String get attendanceSelfieHint =>
      'The front camera opens to take your photo. Camera only.';

  @override
  String get mapViewMap => 'Map';

  @override
  String get mapViewList => 'List';

  @override
  String get mapFilterClear => 'Clear';

  @override
  String get mapListEmpty => 'No customers match these filters';

  @override
  String get mapListNoFix =>
      'No GPS yet · distances appear when the phone finds you';

  @override
  String get coworkTitle => 'Co-work';

  @override
  String coworkInviteFrom(String name) {
    return '$name wants to work with you today';
  }

  @override
  String coworkWith(String names) {
    return 'With: $names';
  }

  @override
  String get coworkActiveTitle => 'Working together today';

  @override
  String coworkYou(String name) {
    return '$name (you)';
  }

  @override
  String get coworkWaiting => 'Waiting';

  @override
  String get coworkNoPartnerYet =>
      'Visits count as co-work once someone accepts';

  @override
  String coworkVisitsToday(String n) {
    return '$n co-work visits';
  }

  @override
  String get coworkAdd => 'Ask more';

  @override
  String get coworkLeave => 'Leave group';

  @override
  String get coworkLeaveConfirm =>
      'After you leave, your next visits count as single visits. Earlier co-work visits stay as they are.';

  @override
  String get coworkLeaveEndsConfirm =>
      'Only two of you are in the group, so it ends when you leave. Earlier co-work visits stay as they are.';

  @override
  String get coworkCancelRequest => 'Cancel request';

  @override
  String get coworkCancelConfirm =>
      'Nobody has accepted yet. The request is withdrawn for everyone you asked.';

  @override
  String get coworkCancelled => 'Request cancelled';

  @override
  String get coworkStartTitle => 'Work with a colleague';

  @override
  String get coworkStartBody => 'Visits made together count for everyone';

  @override
  String get coworkNeedsInternet => 'Sending and answering need internet';

  @override
  String get coworkInviteSection => 'Whom to ask?';

  @override
  String coworkSeatsLeft(String n) {
    return 'You can ask $n more';
  }

  @override
  String get coworkFull => 'The group is full';

  @override
  String get coworkOnDuty => 'On duty';

  @override
  String get coworkOffDuty => 'Not on duty';

  @override
  String get coworkInOtherGroup => 'In another group';

  @override
  String get coworkInThisGroup => 'In this group';

  @override
  String get coworkNoteHint => 'e.g. which area you will cover';

  @override
  String coworkSend(String n) {
    return 'Send request ($n)';
  }

  @override
  String get coworkSent => 'Request sent';

  @override
  String get coworkJoined => 'You joined the group';

  @override
  String get coworkDeclined => 'You declined';

  @override
  String get coworkLeft => 'You left the group';

  @override
  String get coworkOffline => 'No internet. Try again when connected.';

  @override
  String get coworkErrAlreadyIn =>
      'You are already in another group today. Leave it first.';

  @override
  String get coworkErrEnded => 'This group has ended';

  @override
  String get coworkErrNotInvited => 'This invitation is no longer open';

  @override
  String get coworkErrTooMany => 'The group has reached its member limit';

  @override
  String get coworkErrInvitee => 'This colleague can\'t be asked';

  @override
  String get coworkNoColleagues => 'No colleagues in your branch to ask';

  @override
  String get coworkVisitToggle => 'Co-work visit';

  @override
  String coworkVisitWith(String names) {
    return 'With $names · counts for everyone';
  }

  @override
  String get coworkVisitSingle => 'Off: a single visit, yours only';

  @override
  String get coworkBadge => 'Co-work';

  @override
  String timelineCoworkWith(String names) {
    return 'with $names';
  }

  @override
  String timelineRecordedBy(String name) {
    return 'recorded by $name';
  }

  @override
  String todayVisitsJoint(String n) {
    return '$n co-work';
  }

  @override
  String get coworkAsked => 'Asked';

  @override
  String get todayTargetMet => 'Target met';

  @override
  String get todayTargetPersonal => 'My target';

  @override
  String get todayOffDay => 'Day off, no target today';

  @override
  String get todayVisitTarget => 'Visit target';

  @override
  String todayVisitTargetOf(String done, String target) {
    return '$done / $target';
  }

  @override
  String get perfTitle => 'My performance';

  @override
  String get perfMeSubtitle => 'This month\'s collections, visits, target';

  @override
  String get perfPrevMonth => 'Previous month';

  @override
  String get perfNextMonth => 'Next month';

  @override
  String perfCachedAt(String time) {
    return 'No internet. Showing figures from $time.';
  }

  @override
  String get perfCollected => 'Collected this month';

  @override
  String perfTargetToDate(String toDate, String month) {
    return 'Target to date $toDate · whole month $month';
  }

  @override
  String get perfPosted => 'Posted in ERP';

  @override
  String get perfPendingErp => 'Pending in ERP';

  @override
  String get perfVisitCredit => 'Visit credit (against target to date)';

  @override
  String get perfSoloVisits => 'Single visits';

  @override
  String get perfCoWorkVisits => 'Co-work visits';

  @override
  String get perfPromisesKept => 'Promises kept';

  @override
  String perfOf(String a, String b) {
    return '$a/$b';
  }

  @override
  String get perfPresentDays => 'Days present';

  @override
  String get perfLateDays => 'Late days';

  @override
  String perfRank(String rank, String of) {
    return 'Your place in the branch: $rank of $of';
  }

  @override
  String get perfRankBy => 'By collections · see leaderboard';

  @override
  String get perfDaily => 'Collections by day';

  @override
  String get perfLegendCollected => 'Collected';

  @override
  String get perfLegendMet => 'Target met';

  @override
  String get perfLegendTarget => 'Target';

  @override
  String perfDailySemantics(String total) {
    return 'Daily collections chart for this month, total $total';
  }

  @override
  String get reportOffline => 'Needs internet. Try again when connected.';

  @override
  String get leaderboardTitle => 'Leaderboard';

  @override
  String get leaderboardHidden => 'The leaderboard is off';

  @override
  String get leaderboardHiddenBody =>
      'It shows here when the office turns it on';

  @override
  String get leaderToday => 'Today';

  @override
  String get leaderMonth => 'This month';

  @override
  String get leaderMetricCollected => 'Collected';

  @override
  String get leaderMetricVisits => 'Visit credit';

  @override
  String get leaderMetricPromises => 'Promises kept';

  @override
  String get leaderMetricTarget => 'Target achieved';

  @override
  String get leaderNotRanked => 'Not ranked (too few days present)';

  @override
  String get leaderNotRankedMe =>
      'You have too few days present in this period to be ranked';

  @override
  String get leaderFootnote =>
      'Collected counts money taken in the field (posted and pending in ERP). Co-work visits add to everyone\'s credit.';

  @override
  String get noticesTitle => 'Notices';

  @override
  String get noticeTitle => 'Notice';

  @override
  String get noticesEmpty => 'No notices';

  @override
  String get noticesEmptyBody => 'Notices from the office show here';

  @override
  String get noticeRead => 'Read';

  @override
  String get noticeMustRead => 'Confirm reading';

  @override
  String get noticeUnread => 'New';

  @override
  String noticeFrom(String name) {
    return 'From $name';
  }

  @override
  String get noticeMarkRead => 'I have read it';

  @override
  String get noticeThanks => 'Thanks, the office will see it';

  @override
  String noticeReadAt(String time) {
    return 'Read at $time';
  }

  @override
  String noticeReadQueued(String time) {
    return 'Read at $time · reaches the office when online';
  }

  @override
  String get noticeReadFailed =>
      'Could not be sent to the office. See the sync centre.';

  @override
  String todayNoticeOne(String title) {
    return 'New notice: $title';
  }

  @override
  String todayNoticeMany(String n) {
    return '$n notices to read and confirm';
  }

  @override
  String noticesUnreadCount(String n) {
    return '$n new';
  }

  @override
  String get noticesAllRead => 'All read';

  @override
  String get leaveTitle => 'Leave';

  @override
  String get leaveMeSubtitle => 'Ask for leave and see the answer';

  @override
  String get leaveNew => 'Ask for leave';

  @override
  String get leaveTypeCasual => 'Casual';

  @override
  String get leaveTypeSick => 'Sick';

  @override
  String get leaveTypeOther => 'Other';

  @override
  String get leavePending => 'Pending';

  @override
  String get leaveApproved => 'Approved';

  @override
  String get leaveRejected => 'Not approved';

  @override
  String get leaveCancelled => 'Withdrawn';

  @override
  String get leaveCancelDone => 'Request withdrawn';

  @override
  String leaveDays(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '1': '1 day',
      'other': '$n days',
    });
    return '$_temp0';
  }

  @override
  String leaveTotalDays(String n) {
    return '$n days in total';
  }

  @override
  String leaveAskedAt(String time) {
    return 'Asked $time';
  }

  @override
  String leaveManagerSaid(String reason) {
    return 'Manager: $reason';
  }

  @override
  String get leaveCancelAction => 'Withdraw';

  @override
  String get leaveCancelTitle => 'Withdraw this request?';

  @override
  String leaveCancelBody(String from, String to) {
    return 'The request for $from – $to will be withdrawn. You can ask again if needed.';
  }

  @override
  String get leaveCancelConfirm => 'Yes, withdraw';

  @override
  String get leaveEmpty => 'No leave requests';

  @override
  String get leaveEmptyBody => 'Tap the button below to ask';

  @override
  String leaveCachedAt(String time) {
    return 'Offline · showing what the phone had at $time';
  }

  @override
  String get leaveNeedsInternet => 'Needs internet. Try again when connected.';

  @override
  String get leaveType => 'Type of leave';

  @override
  String get leaveFrom => 'From';

  @override
  String get leaveTo => 'To';

  @override
  String get leaveReason => 'Reason (optional)';

  @override
  String get leaveReasonHint => 'e.g. sister\'s wedding';

  @override
  String get leaveOnlineNote =>
      'Sending needs internet. The manager\'s answer shows here.';

  @override
  String get leaveSend => 'Send request';

  @override
  String get leaveSent => 'Request sent';

  @override
  String get leaveErrToBeforeFrom => 'The end date cannot be before the start';

  @override
  String get leaveErrTooLong => 'At most 31 days in one request';

  @override
  String get leaveErrOverlaps =>
      'You already have a request for some of these days';

  @override
  String get leaveErrDecided => 'The manager has already decided';

  @override
  String get calendarTitle => 'Holidays and shift';

  @override
  String get calendarMeSubtitle => 'Holidays, weekly off and duty hours';

  @override
  String get calendarMyShift => 'My shift';

  @override
  String get calendarDefaultShift => 'Branch default shift';

  @override
  String calendarShiftHours(String start, String end) {
    return '$start – $end';
  }

  @override
  String calendarWeeklyOff(String days) {
    return 'Weekly off: $days';
  }

  @override
  String get calendarNoWeeklyOff => 'No weekly off';

  @override
  String calendarLateGrace(String grace, String brk) {
    return 'Late after $grace · break $brk';
  }

  @override
  String get calendarMyLeave => 'My approved leave';

  @override
  String get calendarHolidays => 'Holidays';

  @override
  String get calendarNoHolidays => 'No holidays entered for this year';

  @override
  String get calendarNoHolidaysBody =>
      'They show here once the office adds them';

  @override
  String get calendarNational => 'National';

  @override
  String get calendarBranch => 'Branch';

  @override
  String get weekdaySun => 'Sunday';

  @override
  String get weekdayMon => 'Monday';

  @override
  String get weekdayTue => 'Tuesday';

  @override
  String get weekdayWed => 'Wednesday';

  @override
  String get weekdayThu => 'Thursday';

  @override
  String get weekdayFri => 'Friday';

  @override
  String get weekdaySat => 'Saturday';

  @override
  String timelineGuarantorCall(String outcome) {
    return 'Guarantor call · $outcome';
  }

  @override
  String get guarantorNoName => 'No name';

  @override
  String get guarantorCall => 'Call the guarantor';

  @override
  String get guarantorCallShort => 'Call';

  @override
  String get guarantorNoPhone => 'No phone number';

  @override
  String get planCreditSale => 'Credit sale';

  @override
  String planPayBy(String date) {
    return 'Pay by $date';
  }

  @override
  String get planReturned => 'Returned in the ERP · not collectable';

  @override
  String get planCancelled => 'Cancelled in the ERP · not collectable';

  @override
  String get planFreqMonthly => 'Monthly';

  @override
  String get planFreqWeekly => 'Weekly';

  @override
  String get planFreqDaily => 'Daily';

  @override
  String planFreqEveryNDays(String n) {
    return 'Every $n days';
  }

  @override
  String get planFreqCustom => 'Custom dates';

  @override
  String get planProducts => 'Products';

  @override
  String planSerials(String list) {
    return 'Serial: $list';
  }

  @override
  String get planGuarantor => 'Guarantor for this plan';

  @override
  String planWrittenOff(String amount) {
    return 'Written off $amount';
  }

  @override
  String scheduleLateFee(String amount) {
    return 'incl. late fee $amount';
  }

  @override
  String scheduleLinePaidOn(String date) {
    return 'Paid on $date';
  }

  @override
  String scheduleDaysLate(String days) {
    return '$days days late';
  }

  @override
  String get scheduleMissed => 'Missed';

  @override
  String scheduleLinePayments(String seq) {
    return 'Payments for installment $seq';
  }

  @override
  String scheduleReceiptNo(String no) {
    return 'Receipt $no';
  }

  @override
  String schedulePaidOf(String paid, String left) {
    return 'Paid $paid · left $left';
  }

  @override
  String get planTotal => 'Invoice total';

  @override
  String get planPaidSoFar => 'Paid so far';

  @override
  String get planLeft => 'Outstanding';

  @override
  String planRemainingInstallments(String n) {
    return '$n remaining';
  }

  @override
  String planInvoiceDate(String date) {
    return 'Invoice $date';
  }

  @override
  String planExpiry(String date) {
    return 'Expires $date';
  }

  @override
  String planNextInstallment(String date, String amount) {
    return 'Next installment $date · $amount';
  }

  @override
  String planMissed(String n, String amount) {
    return 'Missed $n · $amount';
  }

  @override
  String get phoneErpPrimary => 'ERP';

  @override
  String get phoneAdded => 'Added';

  @override
  String get phoneAddNumber => 'Add number';

  @override
  String get phoneAddTitle => 'Add phone numbers';

  @override
  String get phoneAddHint =>
      'You can add several numbers at once. The ERP number stays as it is.';

  @override
  String phoneNumberN(String n) {
    return 'Number $n';
  }

  @override
  String get phoneWhose => 'Whose number';

  @override
  String get phoneWhoseHint => 'wife, shop, son';

  @override
  String phoneDropRow(String n) {
    return 'Drop number $n';
  }

  @override
  String get phoneAnother => 'Another number';

  @override
  String get phoneErrInvalid =>
      'Enter a Bangladesh mobile number (01XXXXXXXXX)';

  @override
  String get phoneErrDuplicate => 'The customer already has this number';

  @override
  String get phoneErrRepeated => 'This number is typed twice';

  @override
  String get phoneErrEmpty => 'Type at least one number';

  @override
  String get phoneKeptHere =>
      'These numbers stay in the field system. They are not sent to the ERP.';

  @override
  String get phoneSave => 'Save numbers';

  @override
  String phoneSavedN(String n) {
    return 'Numbers added: $n';
  }

  @override
  String get phonePending => 'Waiting to be sent to the server';

  @override
  String get phoneRemove => 'Remove number';

  @override
  String get phoneRemoveTitle => 'Remove this number?';

  @override
  String phoneRemoveBody(String number) {
    return '$number will be removed from the customer. Only numbers added in the field can be removed; the office\'s numbers stay.';
  }

  @override
  String get phoneRemoved => 'Number removed';

  @override
  String get phoneRemoveOffline =>
      'Internet is needed to remove a number. Try again when online.';

  @override
  String get phoneRemoveNotAllowed => 'This number cannot be removed.';

  @override
  String get phoneRequestChange => 'Request change';

  @override
  String get phoneEdit => 'Edit number';

  @override
  String get phoneEditTitle => 'Edit this number';

  @override
  String get phoneNumber => 'Mobile number';

  @override
  String get phoneEditSave => 'Save';

  @override
  String get phoneEdited => 'Number changed';

  @override
  String get phoneErpReadOnly => 'ERP numbers cannot be changed from the app.';

  @override
  String get receiptView => 'Receipt';

  @override
  String get receiptOpenCustomer => 'Open customer';

  @override
  String get receiptNotOnPhone => 'This receipt is not on this phone';

  @override
  String get cashInHandOpen => 'Which collections is this cash from?';

  @override
  String get cashInHandTitle => 'Cash on hand, by collection';

  @override
  String cashInHandInvoice(String no) {
    return 'Invoice $no';
  }

  @override
  String cashInHandPartOf(String amount) {
    return 'left of $amount';
  }

  @override
  String cashInHandPendingDeposits(String amount) {
    return '$amount handed in by earlier deposits';
  }

  @override
  String get cashInHandUnsent =>
      'Some collections on this phone have not reached the server yet; they are counted in your cash on hand and will go when there is a network.';

  @override
  String get cashInHandEmpty => 'No cash on hand.';

  @override
  String cashInHandMore(String n) {
    return '$n older collections are not listed; the total above includes them.';
  }

  @override
  String get cashInHandHow =>
      'A deposit hands in all the cash and every mobile or bank collection you hold at once, and they then go to the ERP. Until you deposit, each line can be changed or deleted; after it, nothing can. Tap a line to open the customer.';

  @override
  String get cashActionEdit => 'Change';

  @override
  String get cashActionDelete => 'Delete';

  @override
  String get cashEditTitle => 'Change this collection';

  @override
  String get cashEditAmount => 'Amount (৳)';

  @override
  String get cashEditNote => 'Note';

  @override
  String get cashEditPayer => 'Paid by';

  @override
  String get cashEditSave => 'Save';

  @override
  String get cashDeleteTitle => 'Delete this collection?';

  @override
  String cashDeleteBody(String amount, String customer) {
    return '$amount from $customer will be removed from your cash in hand. The receipt number stays used and the line stays in the history as deleted.';
  }

  @override
  String get cashDeleteReason => 'Reason (optional)';

  @override
  String get cashDeleteConfirm => 'Delete';

  @override
  String get cashActionDone => 'Done';

  @override
  String get cashActionOffline =>
      'This needs internet. Try again when you are online.';

  @override
  String get cashActionCovered =>
      'This collection is already deposited, so it cannot be changed or deleted.';

  @override
  String get cashActionNotEditable =>
      'This collection is already with the ERP and cannot be changed here. Ask the office.';

  @override
  String get cashActionPosted =>
      'This collection is already posted to the ERP. Ask the office.';

  @override
  String get cashActionBusy =>
      'It is being sent to the ERP right now. Try again in a minute.';

  @override
  String get cashActionNotAllowed => 'You cannot change this collection.';

  @override
  String get cashActionFailed => 'Could not do it. Try again.';

  @override
  String collectionEditedWas(String amount) {
    return 'edited · was $amount';
  }

  @override
  String get collectionDeletedTag => 'deleted';

  @override
  String get cashInHandOffline =>
      'No internet — showing what this phone holds. A deposit needs the internet.';

  @override
  String get cashInHandServerFailed =>
      'Could not get the server\'s list — showing what this phone holds.';

  @override
  String get boardTabCollection => 'Collection board';

  @override
  String get boardTabBranch => 'Branch ranking';

  @override
  String get boardAllTime => 'All time';

  @override
  String boardMyRank(String rank, String of, String amount) {
    return 'You are $rank of $of · verified $amount';
  }

  @override
  String get boardNotRankedMe =>
      'Nothing of yours is verified in this period yet.';

  @override
  String boardCount(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '1': '1 collection',
      'other': '$n collections',
    });
    return '$_temp0';
  }

  @override
  String get boardRoleManager => 'Manager';

  @override
  String get boardRoleAdmin => 'Admin';

  @override
  String get boardRoleOffice => 'Office';

  @override
  String get boardNoPosted => 'Nothing verified yet';

  @override
  String get boardEmpty =>
      'Nobody has a verified collection in this period yet.';

  @override
  String get boardFootnoteAll =>
      'Only collections the ERP has accepted are counted; money still waiting for the ERP is not. Every branch is on this board.';

  @override
  String get boardFootnoteBranch =>
      'Only collections the ERP has accepted are counted; money still waiting for the ERP is not. This board shows your branch.';

  @override
  String get boardCrown => 'First place';

  @override
  String get alertsTitle => 'Notifications';

  @override
  String get alertsEmptyTitle => 'Nothing is waiting for you';

  @override
  String get alertsEmptyBody =>
      'Promises due today, new tasks, co-work requests and notices from the office show here.';

  @override
  String alertPromiseToday(String amount) {
    return 'Promised $amount for today';
  }

  @override
  String alertNewTask(String title) {
    return 'New task: $title';
  }

  @override
  String alertCoworkInvite(String name) {
    return '$name asks you to work together';
  }

  @override
  String get alertNoticeUnread => 'Notice from the office, not read yet';

  @override
  String get alertNoticeMustRead =>
      'Notice from the office: please confirm you read it';

  @override
  String get alertHandoverWaiting => 'Handover waiting for your answer';

  @override
  String get filterAllBranches => 'All branches';

  @override
  String get farTitle => 'Far from the customer\'s pin';

  @override
  String farBody(String distance) {
    return 'You are $distance from the customer\'s pin. You can still record it; the office will see the distance.';
  }

  @override
  String get farConfirm => 'Record anyway';

  @override
  String get attTilePending => 'Not given yet';

  @override
  String get attTileDone => 'Given';

  @override
  String get perfWorkHistory => 'Work of each day';

  @override
  String get workPosted => 'Posted in ERP';

  @override
  String get workPromises => 'Promises';

  @override
  String get workEmptyTitle => 'No work recorded on this day';

  @override
  String get workTabMine => 'My work';

  @override
  String get workTabTeam => 'Other staff';

  @override
  String get teamEmptyTitle => 'No work by other staff on this day';

  @override
  String get teamEmptyBody =>
      'Visits, promises, collections and pins of your branch colleagues show here with their names.';

  @override
  String get alertsTeamSection => 'Other staff today';

  @override
  String get alertsTeamMore => 'See all';

  @override
  String get workEmptyBody =>
      'Visits, collections, promises, notes, pins, calls and finished tasks show here.';

  @override
  String get workPrevDay => 'Previous day';

  @override
  String get workNextDay => 'Next day';

  @override
  String get workPin => 'Map pin sent';

  @override
  String workTaskDone(String title) {
    return 'Reported done: $title';
  }

  @override
  String get marksVisitToday => 'Visited today';

  @override
  String get marksVisitMonth => 'Visited this month';

  @override
  String get marksVisitNone => 'Not visited this month';

  @override
  String get marksPaid => 'Money in the ERP this month';

  @override
  String get marksPending => 'Collected, pending in ERP';

  @override
  String get marksPaidNone => 'Nothing paid this month';

  @override
  String get marksPromiseOpen => 'Has an open promise';

  @override
  String get marksPromiseNone => 'No open promise';

  @override
  String get marksPinSet => 'Map pin set';

  @override
  String get marksPinMissing => 'No map pin';

  @override
  String get monthTitle => 'This month';

  @override
  String monthLastVisit(String date) {
    return 'Last visit $date';
  }

  @override
  String monthPaid(String amount) {
    return 'In the ERP: $amount';
  }

  @override
  String monthPending(String amount) {
    return 'Pending in ERP: $amount';
  }

  @override
  String monthPromise(String date) {
    return 'Promise on $date';
  }

  @override
  String monthInvoices(String total, String open) {
    return 'Invoices: $total · with a balance: $open';
  }

  @override
  String planRolledHidden(String n) {
    return '$n unpaid installments were moved to a later one in the ERP and are hidden';
  }

  @override
  String get detailDirections => 'Directions';

  @override
  String get detailNoAddress => 'No address in the ERP';

  @override
  String erpRiskBadge(String grade) {
    return 'ERP grade $grade';
  }

  @override
  String get erpRiskLow => 'low risk';

  @override
  String get erpRiskMedium => 'medium risk';

  @override
  String get erpRiskHigh => 'high risk';

  @override
  String timelineCollector(String name) {
    return 'by $name';
  }

  @override
  String timelineVisitBy(String name) {
    return 'visited by $name';
  }

  @override
  String timelinePromiseBy(String name) {
    return 'promise taken by $name';
  }

  @override
  String timelinePinBy(String name) {
    return 'pin set by $name';
  }

  @override
  String get timelinePinSet => 'Customer pin set';

  @override
  String get timelinePinPending =>
      'Customer pin proposed · waiting for approval';

  @override
  String get timelinePinRejected => 'Customer pin not approved';

  @override
  String get timelineAdvance => 'advance';

  @override
  String get timelineRemoved => 'removed in the ERP';

  @override
  String get collectSameDayWarning =>
      'This invoice already has a payment today. The ERP takes one a day, so the office may need to decide on this one.';

  @override
  String get customerAssignedToMe => 'Your customer';

  @override
  String get customerUnassigned => 'Not assigned to anyone';

  @override
  String customerAssignedTo(String name) {
    return '$name\'s customer';
  }

  @override
  String customerBranch(String branch) {
    return '$branch branch';
  }

  @override
  String get tasksTitle => 'My tasks';

  @override
  String get taskTitle => 'Task';

  @override
  String get tasksEmpty => 'No tasks';

  @override
  String get tasksEmptyBody => 'Tasks the office gives you show here';

  @override
  String get tasksSectionActive => 'To do';

  @override
  String get tasksSectionWaiting => 'Waiting for the office';

  @override
  String get tasksSectionClosed => 'Finished';

  @override
  String get taskStatusOpen => 'To do';

  @override
  String get taskStatusQueued => 'Will be sent';

  @override
  String get taskStatusWaiting => 'Office is checking';

  @override
  String get taskStatusResolved => 'Done';

  @override
  String get taskStatusCancelled => 'Cancelled';

  @override
  String get taskStatusOverdue => 'Overdue';

  @override
  String get taskNew => 'New';

  @override
  String taskDue(String date) {
    return 'Due $date';
  }

  @override
  String get taskNoDue => 'No due date';

  @override
  String taskFrom(String name) {
    return 'From $name';
  }

  @override
  String get taskNoteNone => 'No note';

  @override
  String get taskMarkDone => 'The work is done';

  @override
  String get taskDoneTitle => 'Tell the office it is done';

  @override
  String get taskDoneBody => 'The office checks it and then marks it resolved.';

  @override
  String get taskDoneNoteHint => 'What did you do? (optional)';

  @override
  String get taskDoneSend => 'Send to the office';

  @override
  String get taskDoneSent => 'Saved. The office will check it';

  @override
  String taskQueuedBanner(String time) {
    return 'Saved on this phone at $time. It goes to the office when there is a network.';
  }

  @override
  String taskWaitingBanner(String time) {
    return 'Sent at $time. The office will check it.';
  }

  @override
  String taskResolvedBanner(String time) {
    return 'The office marked it done at $time';
  }

  @override
  String get taskCancelledBanner => 'The office cancelled this task';

  @override
  String taskRejectedBanner(String reason) {
    return 'The office sent it back: $reason';
  }

  @override
  String get taskFailedBanner =>
      'Your last request was not accepted. You can send it again.';

  @override
  String get taskMyNote => 'Your note';

  @override
  String get taskOfficeNote => 'Office note';

  @override
  String get taskDetails => 'Details';

  @override
  String get taskHistory => 'History';

  @override
  String get taskEventCreated => 'Task given';

  @override
  String get taskEventEdited => 'Changed';

  @override
  String get taskEventResolveRequested => 'Marked as done';

  @override
  String get taskEventVerified => 'Office verified';

  @override
  String get taskEventRejected => 'Sent back';

  @override
  String get taskEventCancelled => 'Cancelled';

  @override
  String todayTasksOverdue(String n) {
    return 'Overdue tasks: $n';
  }

  @override
  String todayNewAssigned(String n) {
    return 'New assignments in the last 7 days: $n';
  }

  @override
  String todayTasksNew(String n) {
    return 'New tasks from the office: $n';
  }

  @override
  String todayTasksOpen(String n) {
    return 'Tasks to do: $n';
  }

  @override
  String tasksOpenCount(String n) {
    return '$n to do';
  }

  @override
  String get tasksNothingOpen => 'Nothing to do';

  @override
  String get exitAppTitle => 'Close the app?';

  @override
  String get exitAppBody =>
      'Work that is not sent yet stays safe on this phone.';

  @override
  String get exitAppStay => 'Stay';

  @override
  String get exitAppConfirm => 'Close the app';

  @override
  String visitAlreadyToday(String time, String count) {
    return 'This customer was already visited $count time(s) today (last at $time). You can still record another visit.';
  }

  @override
  String get primerRequired => 'All permissions are needed to use this app';

  @override
  String get primerDeniedLocation =>
      'Location is required so your manager can track your field work. Tap to allow.';

  @override
  String get primerDeniedCamera =>
      'Camera is required for visit photos and selfies. Tap to allow.';

  @override
  String get primerDeniedNotifications =>
      'Notifications are needed for reminders and messages. Tap to allow.';

  @override
  String get primerDeniedBattery =>
      'Battery optimisation must be turned off so tracking keeps running. Tap to allow.';

  @override
  String get primerOpenSettings => 'Open settings';

  @override
  String get primerDeniedForever =>
      'You blocked this permission. Open phone settings to allow it.';

  @override
  String get locationGateTitle => 'Turn on location';

  @override
  String get locationGateBody =>
      'Location must be on to use this app. Your manager needs to see where you are during work hours.';

  @override
  String get locationGatePermission => 'Allow location permission';

  @override
  String get locationGateService => 'Turn on GPS / location';

  @override
  String get locationGateOpenSettings => 'Open location settings';

  @override
  String get locationGateRetry => 'Check again';

  @override
  String get attendanceNeedsLocation =>
      'Location is required to record attendance. Turn on GPS and try again.';

  @override
  String get locationGateBackground =>
      'Allow \"All the time\" location so tracking works even when the screen is off.';

  @override
  String get locationGateBackgroundSettings => 'Open permission settings';

  @override
  String get gpsStatusOn => 'GPS is on';

  @override
  String get gpsStatusOff => 'GPS is off';

  @override
  String get gpsStatusMock => 'Fake GPS detected!';

  @override
  String get gpsTurnOn => 'Turn on GPS';

  @override
  String get gpsMockWarning =>
      'Fake/mock location is not allowed. Disable mock locations to continue.';

  @override
  String get gpsRequiredForAttendance =>
      'GPS must be turned on to record attendance.';

  @override
  String get gpsRequiredForBreak =>
      'GPS must be turned on to start or end break.';

  @override
  String get gpsRequiredForWorkOut => 'GPS must be turned on to end work.';

  @override
  String get statusDeposited => 'Deposited';

  @override
  String get statusDepositFailed => 'Not deposited';

  @override
  String get cashDepositCash => 'Cash in hand';

  @override
  String get cashDepositAmountLabel => 'Amount to deposit';

  @override
  String cashDepositAmountInvalid(String max) {
    return 'Enter more than ৳0 and at most $max.';
  }

  @override
  String get cashDepositNonCash => 'Mobile / bank';

  @override
  String cashDepositNonCashCount(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': '1 collection',
      'other': '$count collections',
    });
    return '$_temp0';
  }

  @override
  String cashDepositTotalCount(String count) {
    return '$count collections in all';
  }

  @override
  String get cashDepositAllHint =>
      'Cash is deposited oldest collection first. A collection is sent to the ERP once its whole amount is deposited; one that is only partly covered stays in hand with the rest and cannot be changed or deleted. Every mobile or bank collection goes with any deposit.';

  @override
  String get cashDepositNothing => 'Nothing in hand to deposit.';

  @override
  String get cashDepositSubmit => 'Deposit';

  @override
  String get cashDepositConfirmTitle => 'Confirm the deposit';

  @override
  String cashDepositConfirmOnline(String cash, String nonCash, String count) {
    return 'Depositing $cash cash and $nonCash mobile/bank ($count collections) sends them to the ERP as payments right away when online. After the deposit they cannot be changed or deleted.';
  }

  @override
  String cashDepositConfirmOffline(String cash, String nonCash, String count) {
    return 'There is no internet now. Depositing $cash cash and $nonCash mobile/bank ($count collections) sends them to the ERP as payments as soon as the phone is online. After the deposit they cannot be changed or deleted.';
  }

  @override
  String get cashDepositChanged =>
      'The money in hand just changed. Check it and deposit again.';

  @override
  String cashDepositLine(String count, String amount) {
    return '$count collections · mobile/bank $amount';
  }

  @override
  String get cashDepositWaitingLock =>
      'A deposit is still waiting to be sent, so nothing in hand can be changed or deleted now.';

  @override
  String get cashSlipTitle => 'Bank deposit slip';

  @override
  String get cashSlipNeeded =>
      'A bank deposit needs a photo of the deposit slip. Camera only.';

  @override
  String get cashSlipTake => 'Take a photo of the slip';

  @override
  String get cashSlipRetake => 'Retake';

  @override
  String get cashSlipUploading =>
      'The deposit is sent once its slip photo is uploaded.';

  @override
  String get cashInHandNonCashTitle =>
      'Mobile / bank collections (go with the deposit)';

  @override
  String get cashInHandNotSent =>
      'Not sent yet; it can be changed once it is sent';

  @override
  String get depositFailedMustBeAll =>
      'Not deposited: the server says you hold more cash than this deposit (something changed meanwhile). A deposit must take all of it.';

  @override
  String get depositFailedExceeds =>
      'Not deposited: the server says you hold less cash than this deposit (a collection was left out or changed).';

  @override
  String get depositFailedNothing =>
      'Not deposited: there was nothing in hand to deposit.';

  @override
  String get depositFailedSlip =>
      'Not deposited: the server got no slip photo for this bank deposit. Deposit again and take a photo of the slip, or deposit to the branch cashier or the manager.';

  @override
  String get depositFailedChanged =>
      'Not deposited: a collection was changed or cancelled while it was being deposited.';

  @override
  String depositFailedOther(String code) {
    return 'Not deposited ($code).';
  }

  @override
  String get depositFailedBack =>
      'The collections are back in your hand and can be changed. Deposit again.';

  @override
  String get depositAgain => 'Deposit again';

  @override
  String get collectWhichInvoice => 'Which invoice';

  @override
  String collectInvoiceCount(String count) {
    return '$count open invoices for this customer — pick the right one';
  }

  @override
  String get customerRefresh => 'Reload from server';

  @override
  String get customerRefreshDone => 'Updated from the server';

  @override
  String get customerRefreshOffline =>
      'Needs internet. Showing the data saved on this phone.';

  @override
  String get customerRefreshBusy => 'The ERP is busy. Try again in a minute.';

  @override
  String get customerRefreshNotFound =>
      'The server no longer has this customer for you. The data on this phone is kept.';

  @override
  String get customerRefreshDenied =>
      'You don\'t have permission to reload this customer.';

  @override
  String customerRefreshFailed(String code) {
    return 'Couldn\'t reload. Showing the saved data. Code: $code';
  }

  @override
  String get placeIconShop => 'Shop';

  @override
  String get placeIconMarket => 'Market';

  @override
  String get placeIconMosque => 'Mosque';

  @override
  String get placeIconSchool => 'School';

  @override
  String get placeIconBank => 'Bank';

  @override
  String get placeIconHospital => 'Hospital';

  @override
  String get placeIconBusStop => 'Bus stop';

  @override
  String get placeIconOffice => 'Office';

  @override
  String get placeIconLandmark => 'Landmark';

  @override
  String get placeIconOther => 'Other';

  @override
  String get placeNewTitle => 'New place on the map';

  @override
  String get placeEditTitle => 'Change this place';

  @override
  String get placeNewHint =>
      'Everyone in your branch sees the name next to the marker.';

  @override
  String get placeName => 'Name';

  @override
  String get placeNameHint => 'e.g. Karim Store';

  @override
  String get placeNameRequired => 'Write a name';

  @override
  String get placeKind => 'Kind of place';

  @override
  String get placeNote => 'Note (optional)';

  @override
  String get placeNoteHint => 'e.g. Blue gate, next to the tea stall';

  @override
  String get placeAdd => 'Add to the map';

  @override
  String get placeSave => 'Save';

  @override
  String placeSavedNew(String name) {
    return '$name is on the map';
  }

  @override
  String get placeSaved => 'Saved';

  @override
  String get placeGone => 'This place is no longer on the map.';

  @override
  String get placeAddedByMe => 'You added this place';

  @override
  String placeAddedBy(String name) {
    return 'Added by $name';
  }

  @override
  String get placeWaitingToSend =>
      'Saved on the phone; it is sent when there is internet.';

  @override
  String get placeMoveQueued =>
      'Your move request is saved and is sent when there is internet. The marker stays until the office approves.';

  @override
  String placeMovePending(String name) {
    return '$name asked to move it; waiting for the office.';
  }

  @override
  String get placeMoveApproved => 'The office moved it as asked.';

  @override
  String placeMoveRejected(String reason) {
    return 'The office did not move it: $reason';
  }

  @override
  String get placeEdit => 'Edit';

  @override
  String get placeRequestMove => 'Ask to move';

  @override
  String placeUpdatedAt(String at) {
    return 'Last change $at';
  }

  @override
  String get placeErrMovePending => 'Someone else already asked to move it.';

  @override
  String get placeErrMoveTooShort =>
      'The new point is almost the same as the old one.';

  @override
  String get placeErrOutside => 'This point is outside Bangladesh.';

  @override
  String get placeErrNotOwner =>
      'Only the person who added it or the office can change it.';

  @override
  String get placeErrGeneric => 'The server did not accept this change.';

  @override
  String placeMoveTitle(String name) {
    return 'Move $name';
  }

  @override
  String get placeMoveHint =>
      'Move the map until the pin sits on the right spot.';

  @override
  String placeMoveDistance(String n) {
    return '$n m from where it is now';
  }

  @override
  String get placeMoveReason => 'Why? (optional)';

  @override
  String get placeMoveSent =>
      'Sent to the office. The marker moves when they approve.';

  @override
  String get placeMoveDragFirst => 'Move the map first';

  @override
  String get placeMoveSend => 'Send to the office';

  @override
  String get placeMoveNow => 'Move';

  @override
  String get placeMoveNowHint =>
      'Move the map until the pin sits on the right spot. The marker moves as soon as you save, even without internet.';

  @override
  String get placeMoveNowSave => 'Move here';

  @override
  String get placeMovedNow =>
      'Moved. It is sent to the server when there is internet.';

  @override
  String get syncEntityPlace => 'Map place';

  @override
  String placeProblem(String name, String reason) {
    return '$name: $reason';
  }

  @override
  String get placeProblemMoveBack =>
      'The move was refused, so the marker is back where the server has it.';

  @override
  String get placeErrMoveNeedsManage =>
      'Only the office can move a place directly.';

  @override
  String get filterInstallment => 'Installment';

  @override
  String get filterCredit => 'Credit sale';

  @override
  String get kindInstallment => 'Installment';

  @override
  String get kindCredit => 'Credit';

  @override
  String kindInstallmentCount(String n) {
    return '$n installment';
  }

  @override
  String kindCreditCount(String n) {
    return '$n credit';
  }

  @override
  String kindLabelA11y(String kinds) {
    return 'Open invoices: $kinds';
  }

  @override
  String monthVisitWho(String name) {
    return 'Visit: $name';
  }

  @override
  String get monthToday => 'today';

  @override
  String monthPaidAmount(String amount) {
    return 'Paid: $amount';
  }

  @override
  String monthPromiseAmount(String amount) {
    return 'Promise: $amount';
  }

  @override
  String promisedBy(String name) {
    return 'Promised by $name';
  }

  @override
  String get kindCash => 'Cash';

  @override
  String kindCashCount(String n) {
    return '$n cash';
  }

  @override
  String get planCashSale => 'Cash sale';

  @override
  String get monthOffice => 'office';

  @override
  String monthMore(String n) {
    return '+$n';
  }

  @override
  String get mediaQueueHint =>
      'Photos go to the server on their own, separately from the other work. Nothing is deleted from this phone until the server has the photo.';

  @override
  String get mediaStuckHint =>
      'These photos keep failing. The phone still tries them on its own; tap Retry to try now. Nothing is deleted from this phone until the server has the photo.';

  @override
  String get mediaKindSelfie => 'Attendance photo';

  @override
  String get mediaKindVisit => 'Visit photo';

  @override
  String get mediaKindSlip => 'Deposit slip';

  @override
  String get mediaKindPin => 'Map pin photo';

  @override
  String get mediaKindOther => 'Photo';

  @override
  String get mediaStateWaiting => 'Waiting to upload';

  @override
  String mediaStateFailed(String reason) {
    return 'Not uploaded yet: $reason';
  }

  @override
  String mediaNextTry(String tries, String time) {
    return 'Tried $tries times · tries again at $time';
  }

  @override
  String get mediaRetryAll => 'Upload all now';

  @override
  String get mediaReasonNetwork => 'no connection to the server';

  @override
  String get mediaReasonTimeout => 'the network was too slow';

  @override
  String get mediaReasonMissing => 'the photo file is no longer on this phone';

  @override
  String get mediaReasonDeleted =>
      'the office deleted this photo on the server';

  @override
  String get mediaReasonInvalid =>
      'the server did not accept the photo\'s details';

  @override
  String get mediaReasonSignature =>
      'the upload link was refused or had expired';

  @override
  String get mediaReasonNotUploaded => 'the server did not receive the photo';

  @override
  String get mediaReasonServer => 'the server is not answering right now';

  @override
  String mediaReasonCode(String code) {
    return 'the server answered $code';
  }

  @override
  String mediaStepPresign(String reason) {
    return '$reason (getting the upload link)';
  }

  @override
  String mediaStepUpload(String reason) {
    return '$reason (sending the photo)';
  }

  @override
  String mediaStepConfirm(String reason) {
    return '$reason (confirming)';
  }

  @override
  String get attNotRequired =>
      'Your account does not give attendance. There is nothing to do here.';

  @override
  String get leaderboardMeSubtitle => 'Who collected the most this month';

  @override
  String get promiseFollowUpAction => 'New promise (follow-up)';

  @override
  String promiseFollowUpOf(String amount, String date) {
    return 'Follow-up of the broken promise of $amount for $date';
  }

  @override
  String promiseAttempt(String n) {
    return 'Attempt $n';
  }

  @override
  String get todayBrokenTitle => 'Broken promises to follow up';

  @override
  String todayBrokenRow(String amount, String date) {
    return '$amount · was due $date';
  }

  @override
  String get prospectsTitle => 'Possible customers';

  @override
  String get prospectsMeSubtitle =>
      'People who may buy: note them, the office follows up';

  @override
  String get prospectAdd => 'Add';

  @override
  String get prospectsEmpty => 'No possible customers yet';

  @override
  String get prospectsEmptyBody =>
      'Met someone who may buy? Add them here, even without internet.';

  @override
  String get prospectStatusNew => 'New';

  @override
  String get prospectStatusContacted => 'Contacted';

  @override
  String get prospectStatusConverted => 'Became a customer';

  @override
  String get prospectStatusClosed => 'Dropped';

  @override
  String get prospectByMe => 'you';

  @override
  String prospectAddedBy(String name, String time) {
    return 'Added by $name · $time';
  }

  @override
  String get prospectHasLocation => 'Location saved';

  @override
  String get prospectWaiting => 'Waiting to be sent';

  @override
  String prospectRefused(String code) {
    return 'Not accepted by the server: $code';
  }

  @override
  String get prospectEdit => 'Change';

  @override
  String get prospectNewTitle => 'New possible customer';

  @override
  String get prospectEditTitle => 'Change possible customer';

  @override
  String get prospectName => 'Name';

  @override
  String get prospectPhone => 'Mobile number';

  @override
  String get prospectPhoneMore => 'Another mobile number (optional)';

  @override
  String get prospectAddPhone => 'Add a number';

  @override
  String get prospectAddress => 'Address (optional)';

  @override
  String get prospectNote => 'Note (optional)';

  @override
  String get prospectLocation => 'Save where I am now';

  @override
  String get prospectLocationHint => 'Only if you are with the person now';

  @override
  String get prospectLocationOffDuty =>
      'Location is used only while you are on duty';

  @override
  String get prospectSaved =>
      'Saved. It goes to the office when there is internet.';

  @override
  String get prospectOfflineHint =>
      'Works without internet. You can change it until it is sent.';

  @override
  String get prospectErrName => 'Write a name';

  @override
  String get prospectErrNameLong =>
      'The name is too long (at most 120 letters)';

  @override
  String get prospectErrPhone => 'Write at least one mobile number';

  @override
  String get prospectErrPhoneInvalid =>
      'A mobile number is not valid (01XXXXXXXXX)';

  @override
  String get prospectErrPhoneRepeated => 'The same number is written twice';

  @override
  String get prospectErrAddressLong =>
      'The address is too long (at most 500 letters)';

  @override
  String get prospectErrNoteLong =>
      'The note is too long (at most 1000 letters)';

  @override
  String get prospectErrNotEditable =>
      'It has been sent; only the office can change it now';

  @override
  String get prospectRefusedInvalid =>
      'The server did not accept the name or a number';

  @override
  String get prospectRefusedNotAllowed =>
      'Your account may not add possible customers';

  @override
  String get requestsTitle => 'My requests';

  @override
  String get requestsMeSubtitle => 'Report, inform or ask the office';

  @override
  String get requestNew => 'New request';

  @override
  String get requestNewTitle => 'New request or report';

  @override
  String get requestDetailTitle => 'Request';

  @override
  String get requestTypeLabel => 'What kind';

  @override
  String get requestTypeRequest => 'Request';

  @override
  String get requestTypeReport => 'Report';

  @override
  String get requestTypeInform => 'Information';

  @override
  String get requestTypeComplaint => 'Complaint';

  @override
  String get requestSendTo => 'Send to';

  @override
  String get requestToAreaManager => 'To the area manager';

  @override
  String get requestToAreaManagerHint => 'Regular matters';

  @override
  String get requestToSuperAdmin => 'To the super admin — very important';

  @override
  String get requestToSuperAdminHint => 'Only for very important matters';

  @override
  String get requestPriorityNormalShort => 'Area manager';

  @override
  String get requestPriorityImportantShort => 'Super admin · very important';

  @override
  String get requestTitleField => 'Subject';

  @override
  String get requestDetailsField => 'Details';

  @override
  String get requestCustomer => 'Customer';

  @override
  String get requestCustomerRemove => 'Remove the customer';

  @override
  String get requestCustomerAction => 'Tell the office';

  @override
  String requestPhotos(String max) {
    return 'Photos (optional, at most $max)';
  }

  @override
  String get requestPhotosShort => 'Photos';

  @override
  String get requestAddPhoto => 'Take a photo';

  @override
  String get requestRemovePhoto => 'Remove photo';

  @override
  String get requestSend => 'Send';

  @override
  String get requestSaved => 'Saved. It goes to the office when online.';

  @override
  String get requestOfflineHint =>
      'Works without internet: it is kept on the phone and goes by itself when online.';

  @override
  String get requestErrTitle => 'Write a subject';

  @override
  String get requestErrTitleLong =>
      'The subject is too long (at most 160 letters)';

  @override
  String get requestErrDetails => 'Write the details';

  @override
  String get requestErrDetailsLong =>
      'The details are too long (at most 4000 letters)';

  @override
  String get requestErrPhotos => 'At most 5 photos';

  @override
  String get requestErrComment => 'Write a comment';

  @override
  String get requestErrCommentLong =>
      'The comment is too long (at most 2000 letters)';

  @override
  String get requestErrNotOpen => 'This request takes no more comments';

  @override
  String requestRefused(String code) {
    return 'The server did not accept it: $code';
  }

  @override
  String get requestRefusedInvalid =>
      'The server did not accept the subject or details';

  @override
  String get requestRefusedNotAllowed => 'Your account may not send requests';

  @override
  String get requestFilterOpen => 'Open';

  @override
  String get requestFilterResolved => 'Resolved';

  @override
  String get requestsAssignedToMe => 'Assigned to me';

  @override
  String get requestsMine => 'Sent by me';

  @override
  String get requestsEmpty => 'No requests';

  @override
  String get requestsEmptyBody =>
      'Tap \"New request\" to tell or ask the office something';

  @override
  String get requestStatusOpen => 'Open';

  @override
  String get requestStatusForwarded => 'Forwarded';

  @override
  String get requestStatusAssigned => 'Assigned';

  @override
  String get requestStatusInProgress => 'In progress';

  @override
  String get requestStatusResolved => 'Resolved';

  @override
  String get requestStatusClosed => 'Closed';

  @override
  String get requestStatusReopened => 'Reopened';

  @override
  String get requestStatusQueued => 'Waiting to send';

  @override
  String get requestStatusRefused => 'Not accepted';

  @override
  String requestFrom(String name) {
    return 'From $name';
  }

  @override
  String get requestNewsMark => 'New update';

  @override
  String get requestHolder => 'Now with';

  @override
  String get requestSentBy => 'Sent by';

  @override
  String get requestCreatedAt => 'Sent at';

  @override
  String get requestPhotosWaiting =>
      'Waiting for the photos to upload; then it is sent';

  @override
  String get requestTimeline => 'History';

  @override
  String get requestByMe => 'Me';

  @override
  String get requestEventCreated => 'Sent';

  @override
  String requestEventForwarded(String name) {
    return 'Forwarded to $name';
  }

  @override
  String get requestEventForwardedNoName => 'Forwarded';

  @override
  String requestEventAssigned(String name) {
    return 'Assigned to $name';
  }

  @override
  String get requestEventAssignedNoName => 'Assigned';

  @override
  String get requestEventComment => 'Comment';

  @override
  String get requestEventResolved => 'Resolved';

  @override
  String get requestEventReopened => 'Reopened';

  @override
  String get requestCommentHint => 'Write a comment';

  @override
  String get requestCommentSend => 'Send comment';

  @override
  String get requestCommentSaved => 'Comment saved. It goes when online.';

  @override
  String get requestCommentPending => 'Waiting to send';

  @override
  String get requestCommentFailed => 'The server did not accept this comment';

  @override
  String get requestClosedNoComment => 'This is closed. Reopen it to comment.';

  @override
  String alertRequestChanged(String title) {
    return 'Update on your request: $title';
  }

  @override
  String alertRequestAssigned(String title) {
    return 'Assigned to you: $title';
  }

  @override
  String alertRequestResolved(String title) {
    return 'Resolved: $title';
  }

  @override
  String alertRequestComment(String title) {
    return 'New comment: $title';
  }

  @override
  String get requestQueueAreaManager => 'Area manager';

  @override
  String get requestQueueSuperAdmin => 'Super admin';

  @override
  String requestEventStatusChanged(String status) {
    return 'Status changed: $status';
  }

  @override
  String get requestEventClosed => 'Closed';

  @override
  String get requestResolution => 'Resolution';

  @override
  String get requestReopen => 'Reopen';

  @override
  String get requestReopenTitle => 'Reopen this request?';

  @override
  String get requestReopenBody =>
      'Say why you reopen it. This needs the internet.';

  @override
  String get requestReopenNoteHint => 'Reason';

  @override
  String get requestReopenDone => 'Reopened';

  @override
  String get requestReopenOffline => 'No internet. Try again when online.';

  @override
  String requestReopenFailed(String code) {
    return 'Could not reopen: $code';
  }

  @override
  String get requestErrNote => 'Write the reason';

  @override
  String get requestErrNoteLong =>
      'The reason is too long (at most 1000 letters)';

  @override
  String get tagKindAbsconded => 'Runaway';

  @override
  String get tagKindLegal => 'Legal action';

  @override
  String get tagKindRefused => 'Refuses to pay';

  @override
  String get tagKindOther => 'Bad tag';

  @override
  String get tagKindFraud => 'Fraud suspected';

  @override
  String get tagKindBrokenPromise => 'Broken promises';

  @override
  String get tagKindPlanEnded => 'Long overdue';

  @override
  String tagA11y(String kind) {
    return 'Bad tag: $kind';
  }

  @override
  String tagVisitA11y(String kind) {
    return 'Last visit: $kind';
  }

  @override
  String get tagRowPreview => 'How the customer\'s row will look';

  @override
  String get tagWatchPreview =>
      'Watch only: the list shows \"Tagged\", without a coloured frame.';

  @override
  String detailRunawayVisit(String when) {
    return 'The last visit says runaway · $when';
  }

  @override
  String get homeFilterBroken => 'Broken promise';

  @override
  String get homeFilterEmpty => 'Nobody in this list';

  @override
  String get homeFilterEmptyBody => 'Pick another list above.';

  @override
  String get homeFilterShowAll => 'Show all';

  @override
  String get homeFiltersA11y => 'Work list filters';

  @override
  String get quickCash => 'Cash in hand';

  @override
  String get quickActionsA11y => 'Shortcuts';

  @override
  String quickBadgeA11y(String label, String count) {
    return '$label: $count waiting';
  }

  @override
  String get settingsSectionAccount => 'Account';

  @override
  String get settingsSectionWork => 'Work';

  @override
  String get settingsSectionLocation => 'Location & battery';

  @override
  String get settingsSectionDisplay => 'Display & language';

  @override
  String get settingsSectionPrivacy => 'Privacy';

  @override
  String get settingsSectionAbout => 'Help & about';

  @override
  String get roleFieldStaff => 'Field staff';

  @override
  String get roleBranchManager => 'Branch manager';

  @override
  String get roleAreaManager => 'Area manager';

  @override
  String get roleSuperAdmin => 'Super admin';

  @override
  String get roleViewer => 'Viewer';

  @override
  String get settingsLogoutHint => 'Everything must be synced first';

  @override
  String get settingsSyncHint => 'Sending status';

  @override
  String get settingsTrackingHint => 'Only while on duty';

  @override
  String get settingsTrackingOn => 'On';

  @override
  String get settingsTrackingOff => 'Off';

  @override
  String get settingsTrackingProblem => 'Needs attention';

  @override
  String get settingsBatteryGuideHint => 'Steps for your phone brand';

  @override
  String get settingsLanguageHint => 'The language of the app';

  @override
  String get settingsDigitsHint => 'Digit style';

  @override
  String get settingsThemeHint => 'Light or dark screen';

  @override
  String get settingsHighContrastTitle => 'High contrast';

  @override
  String get settingsHighContrastHint => 'Easier to read in sunlight';

  @override
  String get settingsDeviceTitle => 'Device ID';

  @override
  String get settingsDeviceHint => 'For the office, if asked';

  @override
  String get settingsServerTitle => 'Server';

  @override
  String get settingsServerHint => 'Where the app sends its work';

  @override
  String get settingsServerLive => 'Live';

  @override
  String get settingsServerDemo => 'Demo';

  @override
  String get settingsMeHint => 'Language, theme, location, privacy';

  @override
  String get settingsCalendarHint => 'Holidays and duty hours';

  @override
  String get statusReturned => 'Returned';

  @override
  String get returnedCustomerMark => 'Returned product customer';

  @override
  String get returnedCustomerOnlyA11y =>
      'Returned product customer, every invoice returned, cannot be opened';

  @override
  String get returnedInvoicesTitle => 'Returned invoices';

  @override
  String get returnedInvoicesNote =>
      'Returned in the ERP. Counted in no total and nothing can be collected on them.';

  @override
  String get returnedInvoiceNoPayments => 'No payments on this invoice';

  @override
  String returnedPaymentsTitle(String count) {
    return 'Payments ($count)';
  }

  @override
  String get returnedPaymentMark =>
      'Payment to a returned invoice · not counted';

  @override
  String get lateSmall => 'Small late';

  @override
  String get lateBig => 'Big late';

  @override
  String get lateHalfDay => 'Half duty';

  @override
  String lateToday(String time) {
    return '$time late today';
  }

  @override
  String lateTodayHalf(String time) {
    return '$time late today · half duty';
  }

  @override
  String lateDay(String time) {
    return '$time late';
  }

  @override
  String lateDayHalf(String time) {
    return '$time late · half duty';
  }

  @override
  String get lateMakesAbsent => 'This late made 1 absent day';

  @override
  String get lateSummaryTitle => 'Late this month';

  @override
  String lateSmallProgress(String n, String per) {
    return 'Small late $n/$per';
  }

  @override
  String lateSmallCount(String n) {
    return 'Small late $n';
  }

  @override
  String lateBigProgress(String n, String per) {
    return 'Big late $n/$per';
  }

  @override
  String lateDeduct(String days) {
    return '$days days deducted';
  }

  @override
  String get lateNoneThisMonth => 'No late days this month';

  @override
  String lateTotals(String small, String big) {
    return 'In all: small late $small · big late $big';
  }

  @override
  String lateRuleGrace(String grace) {
    return 'Up to $grace is not late';
  }

  @override
  String lateRuleSmall(String big, String n) {
    return 'Late under $big: every $n = 1 absent day';
  }

  @override
  String lateRuleSmallOff(String big) {
    return 'Late under $big: no day deducted';
  }

  @override
  String lateRuleAll(String n) {
    return 'Late: every $n = 1 absent day';
  }

  @override
  String get lateRuleAllOff => 'Late days are not deducted';

  @override
  String lateRuleBig(String big) {
    return '$big or more late: half duty that day (½ day deducted)';
  }

  @override
  String get lateRuleReset => 'Counting starts again every month';

  @override
  String get attMonthTitle => 'My month';

  @override
  String get monthOpen => 'My month';

  @override
  String get monthPrev => 'Previous month';

  @override
  String get monthNext => 'Next month';

  @override
  String get monthNoDays => 'No days of this month on this phone';

  @override
  String get monthEstimate =>
      'Offline: worked out from the days on this phone. The server\'s count comes when online.';

  @override
  String monthSavedAt(String time) {
    return 'Saved count · $time';
  }

  @override
  String get marksPaidEarlier => 'paid earlier, not for the current promise';

  @override
  String get marksPromiseBroken => 'Latest promise broken';

  @override
  String get marksPromisePartial => 'Latest promise partly kept';

  @override
  String promiseMarkBroken(String days) {
    return 'Promise broken · $days';
  }

  @override
  String promiseMarkBrokenTimes(String n, String days) {
    return 'Promise broken ×$n · $days';
  }

  @override
  String promiseMarkPartial(String paid, String total, String days) {
    return 'Partly kept $paid of $total · $days';
  }

  @override
  String promiseMarkPaidOpen(String date) {
    return 'Paid · promise open $date';
  }

  @override
  String get promiseMarkPaidOpenNoDate => 'Paid · promise open';

  @override
  String promiseMarkAgain(String date) {
    return 'Promised again $date';
  }

  @override
  String get promiseMarkAgainNoDate => 'Promised again';

  @override
  String promiseMarkOpen(String date) {
    return 'Promise open $date';
  }

  @override
  String get promiseMarkOpenNoDate => 'Promise open';

  @override
  String get homeKpiBroken => 'Broken promise';

  @override
  String get quickPromises => 'Promise';

  @override
  String get promiseScreenTitle => 'Promises';

  @override
  String get promiseTabBroken => 'Broken';

  @override
  String get promiseTabToday => 'Today';

  @override
  String get promiseTabUpcoming => 'Upcoming';

  @override
  String get promiseTabAll => 'All';

  @override
  String promiseTabA11y(String tab, String count) {
    return '$tab: $count';
  }

  @override
  String get promiseTabEmpty => 'No promises here';

  @override
  String get promiseBrokenEmpty => 'No broken promises';

  @override
  String get promiseBrokenEmptyBody =>
      'Everyone kept their promise or has paid since.';

  @override
  String get promiseResolvedKept => 'Promise kept';

  @override
  String get promiseResolvedPaid => 'Paid after the promise broke';

  @override
  String promiseForDate(String date) {
    return 'for $date';
  }

  @override
  String get promiseHistoryTitle => 'Promise history';

  @override
  String get promiseHistorySeeAll => 'See all';

  @override
  String get promiseHistoryEmpty => 'No promises yet';

  @override
  String promiseHistoryRow(String amount, String date) {
    return '$amount for $date';
  }

  @override
  String promiseHistoryMadeOn(String date) {
    return 'made $date';
  }

  @override
  String promiseHistoryPaidTowards(String paid, String total) {
    return 'Paid towards it $paid of $total';
  }

  @override
  String get promiseHistoryOffline =>
      'No internet: these are the promises on this phone. Pull down to load the full history.';

  @override
  String get promiseHistoryNotFound =>
      'The server does not have this customer in your list. These are the promises on this phone.';

  @override
  String get promiseHistoryFailed =>
      'Could not load the full history. These are the promises on this phone.';

  @override
  String get promiseHistoryMore => 'Show more';

  @override
  String get promiseMonthNone => 'No promises this month';

  @override
  String promiseMonthMade(String n) {
    return 'Promises this month: $n';
  }

  @override
  String promiseMonthKept(String n) {
    return '$n kept';
  }

  @override
  String promiseMonthBroken(String n) {
    return '$n broken';
  }

  @override
  String promiseMonthPartial(String n) {
    return '$n partly kept';
  }

  @override
  String get erpAgeJustNow => 'just now';

  @override
  String erpAgeMinutes(String n) {
    return '$n min ago';
  }

  @override
  String erpAgeHours(String n) {
    return '$n h ago';
  }

  @override
  String erpAgeDays(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '1': '1 day ago',
      'other': '$n days ago',
    });
    return '$_temp0';
  }

  @override
  String freshPullUpdated(String age) {
    return 'Updated from the ERP · $age';
  }

  @override
  String get freshPullPartial =>
      'Partly updated from the ERP; the rest comes with the next sync';

  @override
  String freshPullRecent(String age) {
    return 'ERP data is up to date · updated $age';
  }

  @override
  String freshPullBusy(String age) {
    return 'The ERP update is running, last update $age';
  }

  @override
  String freshPullErpDown(String age) {
    return 'The ERP didn\'t answer, last update $age';
  }

  @override
  String get freshPullErpDownNoTime =>
      'The ERP didn\'t answer. Showing the office\'s latest data.';

  @override
  String get freshPullSynced => 'Synced with the server';

  @override
  String get freshPullOffline =>
      'No internet. Showing the data saved on this phone.';

  @override
  String freshPullFailed(String code) {
    return 'Couldn\'t sync. Showing the saved data. Code: $code';
  }

  @override
  String homeErpUpdated(String age) {
    return 'ERP update $age';
  }

  @override
  String homeErpUpdatedLabel(String age) {
    return 'Last update from the ERP: $age';
  }

  @override
  String customerFreshErp(String age) {
    return 'From the ERP · $age';
  }

  @override
  String customerFreshNotInErp(String age) {
    return 'Not found in the ERP, last update $age';
  }

  @override
  String get locationGateDutyTitle => 'Location is needed for duty';

  @override
  String get locationGateDutyBody =>
      'Your work is recorded with your location, also while the app is closed. Do the steps below; the app opens again by itself.';

  @override
  String get locationGateStepPermission => '1. Allow location';

  @override
  String get locationGateStepPermissionHint =>
      'Press the button and choose \"While using the app\".';

  @override
  String get locationGateStepAlways => '2. Choose \"Allow all the time\"';

  @override
  String get locationGateStepAlwaysHint =>
      'On the screen that opens: Permissions → Location → \"Allow all the time\". Then come back to the app.';

  @override
  String get locationGateStepGps => '3. Turn on GPS';

  @override
  String get locationGateStepGpsHint =>
      'Press the button, then \"OK\" in the box that appears.';

  @override
  String get locationGateAllowAlways => 'Allow all the time';

  @override
  String get locationGateStepDone => 'Done';

  @override
  String get locationGateStepTodo => 'Still to do';

  @override
  String get actionLocationTitle => 'Location needed';

  @override
  String get actionLocationOff => 'GPS is off. Turn it on, then save again.';

  @override
  String get actionLocationPermission =>
      'The app may not use your location. Allow it, then save again.';

  @override
  String get actionLocationNoFix =>
      'Your location is not found yet. Stand in the open for a moment and save again.';

  @override
  String get prospectLocationRequired =>
      'Your location is saved with it (office rule).';

  @override
  String get trackingAlertGpsOffTitle => 'GPS is off — turn it on now';

  @override
  String get trackingAlertGpsOffBody =>
      'You are on duty: location is needed. Tap to turn it on.';

  @override
  String get trackingAlertLostTitle =>
      'Your location is not arriving — open the app';

  @override
  String get trackingAlertLostBody =>
      'Open the app once so your location is sent again.';

  @override
  String get trackingAlertChannel => 'Location alerts';

  @override
  String get pushChannelPromises => 'Promise reminders';

  @override
  String get pushChannelGeneral => 'Messages and notices';

  @override
  String get hrAttendanceTitle => 'My attendance (ERP)';

  @override
  String get hrOffDayTitle => 'My weekly off';

  @override
  String get hrPayslipTitle => 'My salary';

  @override
  String get hrAdvanceTitle => 'My advance';

  @override
  String get hrTargetTitle => 'My target';

  @override
  String get hrSettingsTitle => 'The office\'s records (ERP)';

  @override
  String get hrMeSubtitle => 'Attendance, salary, advance, target';

  @override
  String get hrSourceErp => 'as the office counts it';

  @override
  String get hrSourceLocal => 'as the app counts it';

  @override
  String hrStale(String at) {
    return 'Last ERP data · $at';
  }

  @override
  String hrSavedAt(String at) {
    return 'Saved on the phone · $at';
  }

  @override
  String get hrLocked => 'payroll finalized';

  @override
  String get hrReasonSyncOff => 'ERP link off';

  @override
  String get hrReasonNotLinked => 'no ERP employee';

  @override
  String get hrReasonErpHrOff => 'HR off in the ERP';

  @override
  String get hrReasonErpDown => 'the ERP did not answer';

  @override
  String get hrReasonUnknown => 'reason not known';

  @override
  String get hrOffline => 'Offline — look again when there is network';

  @override
  String get hrOfflineShowingSaved =>
      'Offline: you are seeing what was saved on the phone.';

  @override
  String get hrFeatureOff =>
      'The office has not turned the ERP records on yet.';

  @override
  String get hrNotLinked =>
      'Your account is not linked to an ERP employee — tell the office';

  @override
  String get hrNotLinkedBody =>
      'Once the office links it, your attendance, salary and target will show here.';

  @override
  String get hrErpDown => 'The ERP is not answering right now.';

  @override
  String get hrMonthSummaryTitle => 'The month';

  @override
  String get hrNoSummary => 'The month\'s figures have not come yet.';

  @override
  String get hrNoDays => 'No days in this month';

  @override
  String hrDays(String days) {
    String _temp0 = intl.Intl.selectLogic(days, {
      '1': '1 day',
      'other': '$days days',
    });
    return '$_temp0';
  }

  @override
  String get hrPayableDays => 'Days payable';

  @override
  String get hrDeductionDays => 'Days deducted';

  @override
  String get hrPresentDays => 'Present';

  @override
  String get hrAbsentDays => 'Absent';

  @override
  String get hrHalfDays => 'Half days';

  @override
  String get hrLates => 'Late';

  @override
  String hrLateCounts(String small, String big) {
    return 'small $small · big $big';
  }

  @override
  String get hrOffDayDuties => 'Off-day duty';

  @override
  String hrOffDayDutyWithPay(String days, String money) {
    return '$days days · $money';
  }

  @override
  String get hrOvertime => 'Overtime';

  @override
  String hrOvertimeOf(String dur) {
    return 'overtime $dur';
  }

  @override
  String get hrOffDaysLabel => 'Off days';

  @override
  String hrOffsAndHolidays(String offs, String holidays) {
    return 'weekly off $offs · holidays $holidays';
  }

  @override
  String get hrPendingDays => 'Pending';

  @override
  String get hrHalfDay => 'Half duty';

  @override
  String get hrOffDayDutyBadge => 'off-day duty';

  @override
  String hrDayLate(String dur) {
    return '$dur late';
  }

  @override
  String get hrCorrected => 'The office corrected it';

  @override
  String hrCorrectedBy(String reason) {
    return 'The office corrected it: $reason';
  }

  @override
  String get hrStatusPresent => 'Present';

  @override
  String get hrStatusHalfDay => 'Half duty';

  @override
  String get hrStatusAbsent => 'Absent';

  @override
  String get hrStatusHoliday => 'Holiday';

  @override
  String get hrStatusWeeklyOff => 'Weekly off';

  @override
  String get hrStatusOffDayDuty => 'Off-day duty';

  @override
  String get hrStatusPending => 'Pending';

  @override
  String get hrStatusNotEmployed => 'Not employed';

  @override
  String get hrRulesTitle => 'The rules';

  @override
  String get hrRulePerDay => 'One day\'s pay = the month\'s gross ÷ 30';

  @override
  String get hrRuleAbsent => 'One absent day = one day\'s pay cut';

  @override
  String get hrRuleBigLate => 'A big late = half duty (half a day\'s pay cut)';

  @override
  String get hrRuleSmallLate => '3 small lates = one day\'s pay cut';

  @override
  String get hrRuleOffDayDuty =>
      'Attendance before 4 pm on a weekly off is off-day duty: 300 taka (or your own rate)';

  @override
  String hrRuleOffDayDutyPaid(String money) {
    return 'Attendance before 4 pm on a weekly off is off-day duty; $money this month';
  }

  @override
  String get hrRuleOvertime => 'On an off day, overtime counts after 9 pm';

  @override
  String get hrOffDayDutyHint =>
      'Give attendance before 4 pm and off-day duty pays 300 taka';

  @override
  String get hrOffDayChooseWork => 'I will work';

  @override
  String get hrOffDayChooseOff => 'I will stay off';

  @override
  String get hrOffDayWillWork => 'Working';

  @override
  String get hrOffDayWillRest => 'Off';

  @override
  String get hrOffDayWindowOpen => 'You can choose until 12 noon';

  @override
  String hrOffDayTimeLeft(String dur) {
    return '$dur left';
  }

  @override
  String hrOffDayOpensOn(String date) {
    return 'You can choose from $date';
  }

  @override
  String get hrOffDayWindowClosed =>
      'The time is over — it cannot be changed now';

  @override
  String get hrOffDaySavedWork => 'Saved: you will work';

  @override
  String get hrOffDaySavedOff => 'Saved: you will stay off';

  @override
  String get hrOffDayNeedsNet =>
      'This needs the internet. Try again when there is network.';

  @override
  String get hrOffDayWindowRefused => 'The time is over; it cannot be changed.';

  @override
  String get hrOffDayErpRefused =>
      'The office\'s records refused it. Tell the branch office.';

  @override
  String get hrOffDayOfflineBanner =>
      'Offline: the saved list. Choosing needs network.';

  @override
  String get hrNoOffDays => 'No weekly off is coming';

  @override
  String get hrNoOffDaysBody => 'No off day is left in this month.';

  @override
  String hrHolidayOn(String weekday) {
    return '$weekday · holiday';
  }

  @override
  String hrOffDayCardTitle(String date) {
    return 'Weekly off on $date — will you work?';
  }

  @override
  String get hrPayNet => 'Net pay';

  @override
  String get hrPayDraft => 'draft';

  @override
  String get hrPayFinalized => 'final';

  @override
  String get hrPayDraftHint =>
      'The office has not finalized it yet; it can still change.';

  @override
  String get hrPayPaid => 'Paid';

  @override
  String get hrPayUnpaid => 'Unpaid';

  @override
  String get hrPayComponents => 'What the salary is made of';

  @override
  String get hrPayGross => 'Gross';

  @override
  String hrPayPerDay(String money) {
    return 'One day is $money (gross ÷ 30)';
  }

  @override
  String get hrPayBasic => 'Basic salary';

  @override
  String get hrPayHouseRent => 'House rent';

  @override
  String get hrPayMedical => 'Medical';

  @override
  String get hrPayTransport => 'Transport';

  @override
  String get hrPayMobile => 'Mobile allowance';

  @override
  String get hrPayOther => 'Other allowance';

  @override
  String get hrPayDeductions => 'What was taken off';

  @override
  String get hrPayNoDeductions => 'Nothing was taken off this month';

  @override
  String get hrPayDeductAbsent => 'Absent';

  @override
  String get hrPayDeductHalfDay => 'Half days';

  @override
  String get hrPayDeductLate => 'Late';

  @override
  String get hrPayDeductNotEmployed => 'Not employed';

  @override
  String hrPayExplain(String money, String days) {
    return '$money × $days days';
  }

  @override
  String get hrPayDeductionTotal => 'Taken off in all';

  @override
  String hrPayCapped(String money) {
    return 'Capped: the full amount was $money';
  }

  @override
  String get hrPayAdditions => 'What was added';

  @override
  String get hrPayNoAdditions => 'Nothing was added this month';

  @override
  String get hrPayOffDayPay => 'Off-day duty pay';

  @override
  String hrPayOffDayPayExplain(String days) {
    return 'worked $days off days';
  }

  @override
  String get hrPayPerformanceBonus => 'Performance bonus';

  @override
  String get hrPayOvertimeBonus => 'Overtime bonus';

  @override
  String get hrPayAdditionTotal => 'Added in all';

  @override
  String get hrPayNone => 'This month\'s salary is not made yet';

  @override
  String get hrPayNoneBody => 'It will show here once the office has made it.';

  @override
  String get hrAdvanceOutstanding => 'Still owed';

  @override
  String get hrAdvanceTaken => 'Taken in all';

  @override
  String get hrAdvanceRecovered => 'Recovered';

  @override
  String get hrAdvanceNextDeduction => 'The next salary will take';

  @override
  String get hrAdvanceDeductedThisMonth => 'Taken off this month';

  @override
  String get hrAdvanceLeftAfter => 'Owed after this';

  @override
  String get hrAdvanceItems => 'The advances';

  @override
  String hrAdvanceMonthly(String money) {
    return '$money a month';
  }

  @override
  String get hrAdvanceNone => 'You have no advance';

  @override
  String get hrTargetCollection => 'Collection target';

  @override
  String get hrTargetSales => 'Sales target';

  @override
  String get hrTargetOf => 'Target';

  @override
  String get hrTargetLeft => 'Left';

  @override
  String get hrTargetMet => 'The target is met';

  @override
  String hrTargetPerDay(String money, String days) {
    return '$money a day needed ($days working days left)';
  }

  @override
  String get hrTargetMonthOver => 'The month is over';

  @override
  String get hrTargetNone => 'No target this month';

  @override
  String get hrTargetNoneBody => 'It will show here once the office sets one.';

  @override
  String get hrTargetBranches => 'By branch';

  @override
  String hrTargetBranchLine(String collection, String sales, String count) {
    return 'collected $collection · sales $sales ($count)';
  }

  @override
  String get hrTargetErpNote =>
      'This is the ERP\'s monthly target. The app\'s daily target is separate.';

  @override
  String get attOverrideBadge => 'Changed by admin';

  @override
  String attOverrideStatus(String status) {
    return 'Changed by admin: $status';
  }

  @override
  String attOverrideReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String attOverrideBy(String name, String at) {
    return '$name · $at';
  }

  @override
  String get attOverridePresent => 'Present';

  @override
  String get attOverrideHalfDay => 'Half day present';

  @override
  String get attOverrideAbsent => 'Absent';

  @override
  String get attOverrideLeave => 'On leave';

  @override
  String get attOverrideHoliday => 'Holiday';

  @override
  String get attOverrideWeeklyOff => 'Weekly off';

  @override
  String get attOverrideLate => 'Late';

  @override
  String attMonthPresent(String days) {
    return 'Present: $days days';
  }

  @override
  String get attMarkPresent => 'Present';

  @override
  String get attMarkLate => 'Late';

  @override
  String get attMarkHalfDay => 'Half day';

  @override
  String get attMarkAbsent => 'Absent';

  @override
  String get attMarkLeave => 'Leave';

  @override
  String get attMarkHoliday => 'Holiday';

  @override
  String get attMarkWeeklyOff => 'Weekly off';

  @override
  String get attMarkNoData => 'No data';

  @override
  String get attMarkUpcoming => 'Upcoming';

  @override
  String get attMonthToday => 'Today';

  @override
  String get attColIn => 'In';

  @override
  String get attColOut => 'Out';

  @override
  String get attColBreak => 'Break';

  @override
  String attBreakCount(String duration, String count) {
    return '$duration ($count)';
  }

  @override
  String attMonthStale(String time) {
    return 'Offline — last updated $time';
  }

  @override
  String get attMonthNotFetched =>
      'Offline — this month has not been fetched yet';

  @override
  String attDayFutureLabel(String date, String mark) {
    return '$date, upcoming day: $mark';
  }

  @override
  String get syncEntityCowork => 'Joint work';

  @override
  String get syncEntityCustomers => 'Customers';

  @override
  String get syncEntityPins => 'Location proposals';

  @override
  String get syncEntityPromises => 'Promises';

  @override
  String get syncEntityVisits => 'Visits';

  @override
  String get syncEntityTasks => 'Tasks';

  @override
  String get syncProgressStarting => 'Connecting…';

  @override
  String syncProgressLoading(String what, String count) {
    return 'Loading $what: $count';
  }

  @override
  String get syncProgressDone => 'Done';

  @override
  String get showPin => 'Show PIN';

  @override
  String get hidePin => 'Hide PIN';

  @override
  String get attendanceSaving => 'Giving attendance…';

  @override
  String get attendanceSavedTick => 'Saved on the phone';

  @override
  String get attendanceSavedIn =>
      'Work started. It goes to the office when online.';

  @override
  String get attendanceSavedOut =>
      'Work ended. It goes to the office when online.';

  @override
  String get attendanceUploadedAll => 'All work is uploaded';

  @override
  String attendanceUploadLeft(String count) {
    return '$count item(s) still waiting — they go by themselves when the network is back';
  }

  @override
  String get attendanceUploadRetry => 'Try again';

  @override
  String get loginWithPin => 'Sign in with PIN';

  @override
  String mapNoPinShort(String count) {
    return 'No location $count';
  }

  @override
  String get loginHeroTitle => 'Sign in';

  @override
  String get navAdmin => 'Admin';

  @override
  String get adminTitle => 'Admin';

  @override
  String get adminOfflineNoData =>
      'No internet. Connect and pull down to load.';

  @override
  String adminOfflineShowingLast(String time) {
    return 'No internet — showing what was loaded at $time.';
  }

  @override
  String get adminOfflineAction =>
      'No internet. Nothing was saved — try again when online.';

  @override
  String get adminForbidden => 'You do not have permission for this.';

  @override
  String get adminNotFound => 'Not found in your area.';

  @override
  String get adminFailed => 'Could not load. Try again.';

  @override
  String adminAsOf(String time) {
    return 'As of $time';
  }

  @override
  String get adminDashboardTitle => 'Dashboard';

  @override
  String get adminDashboardHint =>
      'Today\'s collection, attendance, visits and cash';

  @override
  String get adminLiveTitle => 'Live staff';

  @override
  String get adminLiveHint => 'Last locations and GPS status';

  @override
  String get adminBoardTitle => 'Attendance today';

  @override
  String get adminBoardHint =>
      'On duty, late, absent, on leave — and change a day';

  @override
  String get adminCollectedToday => 'Collected today';

  @override
  String adminReceipts(String count) {
    return '$count receipts';
  }

  @override
  String adminTargetOf(String value) {
    return 'Target $value';
  }

  @override
  String get adminErpPosted => 'In the ERP';

  @override
  String get adminPendingInErp => 'Pending in ERP';

  @override
  String adminPendingInErpAmount(String amount) {
    return 'Pending in ERP $amount';
  }

  @override
  String get adminPendingInErpNote =>
      'Field collections the ERP has not posted yet. Not an official balance.';

  @override
  String get adminThisMonth => 'This month';

  @override
  String get adminWorkToday => 'Work today';

  @override
  String get adminVisitsToday => 'Visits today';

  @override
  String get adminPromisesDue => 'Promises due today';

  @override
  String get adminOverdue => 'Overdue customers';

  @override
  String get adminPinApprovals => 'Pins to approve';

  @override
  String get adminCashTitle => 'Cash';

  @override
  String get adminCashInHand => 'Cash with staff';

  @override
  String adminStaffCount(String count) {
    return '$count staff';
  }

  @override
  String get adminPendingDeposits => 'Deposits to verify';

  @override
  String get adminOverLimit => 'Over cash limit';

  @override
  String adminErpLine(String time) {
    return 'ERP last synced $time';
  }

  @override
  String get adminErpNever => 'ERP has not synced yet';

  @override
  String adminErpFailed(String count) {
    return '$count failed to post';
  }

  @override
  String get adminPresent => 'Present';

  @override
  String get adminLate => 'Late';

  @override
  String get adminAbsent => 'Absent';

  @override
  String get adminOnLeave => 'On leave';

  @override
  String get adminOnDutyNow => 'On duty now';

  @override
  String adminHalfDayCount(String count) {
    return '$count half day';
  }

  @override
  String adminAbsentLate(String absent, String late) {
    return '$absent absent · $late late';
  }

  @override
  String get adminTrackingTitle => 'Tracking (on duty now)';

  @override
  String get adminTrackingAllOk => 'Everyone on duty is sending location.';

  @override
  String get adminNoOneOnDuty => 'No one is on duty now.';

  @override
  String get adminTrackOk => 'Sending location';

  @override
  String get adminTrackGpsOff => 'GPS off';

  @override
  String get adminTrackPermission => 'Location permission denied';

  @override
  String get adminTrackLost => 'No signal';

  @override
  String get adminTrackBattery => 'Battery saving blocks tracking';

  @override
  String get adminTrackOldApp => 'Old app version';

  @override
  String adminSince(String time) {
    return 'since $time';
  }

  @override
  String adminLastSignal(String time) {
    return 'last signal $time';
  }

  @override
  String get adminLocationsTitle => 'Last locations';

  @override
  String get adminLiveMapEmpty => 'No positions yet today.';

  @override
  String adminMapLabel(String count) {
    return 'Map of $count staff positions';
  }

  @override
  String get adminFresh => 'Live';

  @override
  String get adminStale => 'Old';

  @override
  String get adminLost => 'Lost';

  @override
  String adminBattery(String pct) {
    return 'battery $pct';
  }

  @override
  String get adminMock => 'Fake GPS';

  @override
  String get adminApprox => 'approximate';

  @override
  String get adminFromAttendance => 'from attendance';

  @override
  String adminTodayWork(String visits, String amount) {
    return '$visits visits · $amount';
  }

  @override
  String get adminPrevDay => 'Previous day';

  @override
  String get adminNextDay => 'Next day';

  @override
  String adminTodayDate(String date) {
    return 'Today, $date';
  }

  @override
  String get adminBoardEmpty => 'No attendance on this date.';

  @override
  String get adminGroupNotStarted => 'Not started';

  @override
  String get adminGroupOff => 'Weekly off / holiday';

  @override
  String get adminGroupDone => 'Day finished';

  @override
  String adminFirstIn(String time) {
    return 'in $time';
  }

  @override
  String adminLastOut(String time) {
    return 'out $time';
  }

  @override
  String adminLateBy(String duration) {
    return 'late $duration';
  }

  @override
  String get adminDayStatus => 'Status';

  @override
  String get adminFirstInLabel => 'Work in';

  @override
  String get adminLastOutLabel => 'Work out';

  @override
  String get adminDutyTime => 'On duty';

  @override
  String get adminBreakTime => 'Break';

  @override
  String get adminOvertime => 'Overtime';

  @override
  String get adminOverrideTitle => 'Change this day';

  @override
  String get adminOverrideHint =>
      'Choose the day\'s status and write why. The punches and photos stay as they are; the staff member is told.';

  @override
  String get adminOverrideReason => 'Reason (at least 5 letters)';

  @override
  String get adminOverrideReasonError =>
      'Write a reason of at least 5 letters.';

  @override
  String get adminOverrideRemove => 'Remove the change';

  @override
  String get adminOverrideSave => 'Save change';

  @override
  String adminOverrideConfirmTitle(String name, String date) {
    return 'Change $name\'s day, $date?';
  }

  @override
  String adminOverrideConfirmBody(String status, String reason) {
    return 'New status: $status\nReason: $reason\nIt is saved on the server at once and the staff member is told.';
  }

  @override
  String get adminOverrideSaved => 'Day changed.';

  @override
  String get adminOverrideRemoved =>
      'Change removed. The day follows its punches again.';

  @override
  String get adminOverrideHistory => 'Changes';

  @override
  String adminErpSyncState(String state) {
    return 'ERP: $state';
  }

  @override
  String get adminErpSynced => 'accepted';

  @override
  String get adminErpRefused => 'refused';

  @override
  String get adminRuleFutureDate => 'A day after today cannot be changed.';

  @override
  String get adminRuleOwnDay => 'You cannot change your own attendance.';

  @override
  String get adminRuleLocked =>
      'The ERP has finalised payroll for this day; it cannot be changed.';

  @override
  String get adminInboxTitle => 'Needs attention';

  @override
  String get adminInboxHint => 'Conflicts, tracking and other problems';

  @override
  String get adminInboxEmpty => 'Nothing needs attention.';

  @override
  String get adminInboxResolve => 'Mark handled';

  @override
  String get adminInboxResolved => 'Marked handled.';

  @override
  String get adminCollectionsTitle => 'Collections';

  @override
  String get adminCollectionsHint =>
      'Today\'s receipts, pending in ERP, conflicts';

  @override
  String get adminCashHint => 'Cash with each staff member and deposits';

  @override
  String get adminPromisesTitle => 'Promises';

  @override
  String get adminPromisesHint => 'Due today and broken without follow-up';

  @override
  String get adminLookupTitle => 'Find';

  @override
  String get adminLookupHint => 'Customer, staff, phone or code';

  @override
  String get adminLookupHelp => 'Type at least 2 letters and search.';

  @override
  String get adminOnlyReturned => 'returned invoice only';

  @override
  String get adminApprovalsTitle => 'Approvals';

  @override
  String get adminApprovalsHint => 'Leave, pins, tags and new phones';

  @override
  String get adminStaffTitle => 'Staff';

  @override
  String get adminStaffHint => 'Everyone in your area, with their phone';

  @override
  String get adminTargetsTitle => 'Targets';

  @override
  String get adminTargetsHint => 'Today\'s daily target of each staff member';

  @override
  String get adminFilterToday => 'Today';

  @override
  String get adminNothingHere => 'Nothing to show.';

  @override
  String get adminNothingWaiting => 'Nothing waiting.';

  @override
  String adminRowsTotal(String count, String amount) {
    return '$count · $amount';
  }

  @override
  String get adminStatusConflict => 'Conflict';

  @override
  String get adminStatusPostFailed => 'ERP posting failed';

  @override
  String get adminStatusVoided => 'Voided';

  @override
  String get adminStatusRefunded => 'Refunded';

  @override
  String get adminMethodCash => 'Cash';

  @override
  String get adminMethodBank => 'Bank';

  @override
  String get adminReceiptNo => 'Receipt';

  @override
  String get adminCollector => 'Collected by';

  @override
  String get adminMethod => 'Method';

  @override
  String get adminRecordedAt => 'Recorded';

  @override
  String get adminVoidTitle => 'Void this collection';

  @override
  String get adminVoidConfirm => 'Void';

  @override
  String get adminVoidDone => 'Collection voided.';

  @override
  String adminMoneyLine(String amount, String customer) {
    return '$amount from $customer';
  }

  @override
  String adminReceiptLine(String receipt, String collector) {
    return 'Receipt $receipt · $collector';
  }

  @override
  String get adminResolveRetry => 'Send to the ERP again';

  @override
  String get adminResolveAdvance => 'Post as advance';

  @override
  String get adminResolveRefund => 'Refund to the customer';

  @override
  String get adminResolveDone => 'Decision saved.';

  @override
  String adminCashLimit(String amount) {
    return 'limit $amount';
  }

  @override
  String get adminDepositsTitle => 'Latest deposits';

  @override
  String adminNonCash(String amount) {
    return 'non-cash $amount';
  }

  @override
  String get adminBrokenNoFollowUp => 'Broken, not followed up';

  @override
  String adminPaidTowards(String amount) {
    return 'paid $amount';
  }

  @override
  String adminAttempt(String n) {
    return 'attempt $n';
  }

  @override
  String get adminApprove => 'Approve';

  @override
  String get adminApproved => 'Approved.';

  @override
  String get adminRejected => 'Rejected.';

  @override
  String get adminLeaveTitle => 'Leave requests';

  @override
  String adminLeaveDates(String from, String to, String days) {
    return '$from – $to ($days days)';
  }

  @override
  String get adminLeaveCasual => 'Casual';

  @override
  String get adminLeaveSick => 'Sick';

  @override
  String get adminLeaveOther => 'Other';

  @override
  String adminPinDistance(String distance) {
    return 'picked $distance away';
  }

  @override
  String get adminPinFirst => 'first pin';

  @override
  String get adminTagsTitle => 'Customer tags';

  @override
  String get adminTagCleared => 'Balance cleared — remove the tag?';

  @override
  String adminTagAsked(String name) {
    return 'tagged by $name';
  }

  @override
  String adminOutstanding(String amount) {
    return 'owes $amount';
  }

  @override
  String get adminDevicesTitle => 'Phones';

  @override
  String get adminDeviceReinstall => 'likely a reinstall';

  @override
  String get adminDeviceUnsafe => 'rooted or emulator';

  @override
  String get adminDeviceApproveNote =>
      'An older phone of this person may be signed out.';

  @override
  String get adminDevicePending => 'Waiting for approval';

  @override
  String get adminDeviceUnbound => 'Unbound';

  @override
  String get adminStaffFilterHint => 'Filter by name, phone or code';

  @override
  String get adminInactive => 'inactive';

  @override
  String get adminActive => 'Active';

  @override
  String get adminRole => 'Role';

  @override
  String get adminRoleSuperAdmin => 'Super admin';

  @override
  String get adminRoleAreaManager => 'Area manager';

  @override
  String get adminRoleBranchManager => 'Branch manager';

  @override
  String get adminRoleFieldStaff => 'Field staff';

  @override
  String get adminRoleViewer => 'Viewer';

  @override
  String get adminEmployeeCode => 'Employee code';

  @override
  String get adminPhone => 'Phone';

  @override
  String get adminCashLimitLabel => 'Cash limit';

  @override
  String get adminLastLogin => 'Last login';

  @override
  String get adminPhoneHealth => 'Their phone';

  @override
  String get adminAppVersion => 'App version';

  @override
  String get adminLastSync => 'Last sync';

  @override
  String get adminWaitingOnPhone => 'Waiting on the phone';

  @override
  String adminWaitingCounts(String items, String photos) {
    return '$items items · $photos photos';
  }

  @override
  String get adminPhotosFailed => 'Photos failed';

  @override
  String get adminOn => 'On';

  @override
  String get adminLocationPermission => 'Location permission';

  @override
  String get adminTargetsNote =>
      'The app\'s daily targets for today; working days only.';

  @override
  String get adminDayOff => 'Day off';

  @override
  String adminVisitsTarget(String visits) {
    return '$visits visits';
  }

  @override
  String get adminTargetPersonal => 'personal';

  @override
  String get adminTargetBranch => 'branch default';

  @override
  String get adminRuleAlreadyDecided => 'Someone already decided this.';

  @override
  String get adminRuleOwnLeave => 'You cannot decide your own leave.';

  @override
  String adminRuleRefused(String reason) {
    return 'The server refused: $reason';
  }

  @override
  String get adminSectionOffice => 'Office';

  @override
  String get adminHrTitle => 'HR and salary';

  @override
  String get adminHrErpNote =>
      'These are the ERP\'s own figures for the month.';

  @override
  String get adminHrAttendance => 'Attendance (ERP)';

  @override
  String get adminHrPayable => 'Days paid';

  @override
  String get adminHrDeducted => 'Days deducted';

  @override
  String get adminHrLocal =>
      'The ERP has not answered; these are the app\'s own counts.';

  @override
  String get adminHrPayslip => 'Payslip';

  @override
  String get adminHrNoPayslip => 'No payslip for this month yet.';

  @override
  String get adminHrGross => 'Gross';

  @override
  String get adminHrDeductions => 'Deductions';

  @override
  String get adminHrNet => 'Net';

  @override
  String get adminHrPaid => 'Paid';

  @override
  String get adminHrUnpaid => 'Unpaid';

  @override
  String get adminHrFinal => 'Final';

  @override
  String get adminHrDraft => 'Draft — may change';

  @override
  String get adminHrAdvance => 'Advance still owed';

  @override
  String get adminHrTarget => 'ERP target';

  @override
  String get adminHrCollectionTarget => 'Collection target';

  @override
  String get adminHrCollected => 'Collected';

  @override
  String get adminHrSalesTarget => 'Sales target';

  @override
  String get adminHrSales => 'Sales';

  @override
  String get adminPrevMonth => 'Previous month';

  @override
  String get adminNextMonth => 'Next month';

  @override
  String get adminHrQualityTitle => 'HR data problems';

  @override
  String get adminHrQualityHint =>
      'Staff without an ERP employee, refused attendance';

  @override
  String get adminHrSyncOff =>
      'The ERP HR link is off; nothing is sent to the ERP.';

  @override
  String get adminHrUnlinked => 'No ERP employee';

  @override
  String adminHrWaiting(String count) {
    return '$count waiting';
  }

  @override
  String get adminHrProblems => 'Refused by the ERP';

  @override
  String get adminNoticesTitle => 'Notices';

  @override
  String get adminNoticesHint => 'Send a notice and see who read it';

  @override
  String get adminNoticeNew => 'New notice';

  @override
  String adminNoticeRead(String read, String total) {
    return '$read of $total read';
  }

  @override
  String adminNoticeReadAt(String time) {
    return 'read $time';
  }

  @override
  String get adminNoticeNotRead => 'not read yet';

  @override
  String get adminNoticeTitleBn => 'Title (Bangla)';

  @override
  String get adminNoticeBodyBn => 'Message (Bangla)';

  @override
  String get adminNoticeTitleEn => 'Title (English, optional)';

  @override
  String get adminNoticeBodyEn => 'Message (English, optional)';

  @override
  String get adminNoticeRequired => 'Required';

  @override
  String get adminNoticeAck => 'Ask everyone to confirm they read it';

  @override
  String get adminNoticeEveryone => 'It goes to everyone in your area.';

  @override
  String get adminNoticeSend => 'Send';

  @override
  String get adminNoticeSendTitle => 'Send this notice?';

  @override
  String get adminNoticeSent => 'Notice sent.';

  @override
  String get adminAuditTitle => 'Audit log';

  @override
  String get adminAuditHint => 'Who changed what, day by day';

  @override
  String get adminSaved => 'Saved.';

  @override
  String get adminSettingsTitle => 'Settings';

  @override
  String get adminSettingsHint => 'Duty hours, rules and limits (view)';

  @override
  String get adminSettingsReadOnly =>
      'Read only here. Change settings in admin-web, where each has its own form.';

  @override
  String get adminSystemTitle => 'ERP and sync';

  @override
  String get adminSystemHint => 'ERP link, sync from ERP, phones\' sync';

  @override
  String get adminErpOk => 'ERP link is working';

  @override
  String get adminErpTrouble => 'ERP link has problems';

  @override
  String get adminErpMode => 'Mode';

  @override
  String get adminErpWaiting => 'Waiting to post';

  @override
  String get adminErpFailedLabel => 'Failed to post';

  @override
  String get adminErpFailures => 'Failures in a row';

  @override
  String get adminErpSyncNow => 'Sync from ERP now';

  @override
  String get adminErpSyncNote =>
      'Customers changed in the ERP are pulled in the background. Money is never changed.';

  @override
  String get adminErpSyncQueued => 'ERP sync started.';

  @override
  String get adminPhonesSync => 'Phones';

  @override
  String adminPendingItems(String count) {
    return '$count waiting';
  }

  @override
  String get adminAccountTitle => 'Account';

  @override
  String get adminResetPassword => 'Reset password';

  @override
  String get adminResetNote =>
      'A temporary password is made; they must change it at the next login.';

  @override
  String get adminTempPassword => 'Temporary password';

  @override
  String get adminCopy => 'Copy';

  @override
  String get adminDeactivate => 'Deactivate';

  @override
  String get adminDeactivateNote =>
      'They are signed out and cannot log in. Their saved work stays.';

  @override
  String get adminActivate => 'Activate';

  @override
  String get adminUnbind => 'Unbind phone';

  @override
  String get adminUnbindNote =>
      'The phone is signed out; it needs approval to be used again.';

  @override
  String get adminSectionToday => 'Today';

  @override
  String get adminSectionMoney => 'Money';

  @override
  String get adminSectionTechnical => 'Office · technical';

  @override
  String get adminNoInternet => 'No internet';

  @override
  String get adminNoInternetBanner =>
      'No internet. Admin screens show the last loaded data until the phone is online again.';

  @override
  String get adminServerTitle => 'Server problem';

  @override
  String get adminServerProblem =>
      'The server or the ERP did not answer. Your internet is fine — try again in a moment.';

  @override
  String adminServerShowingLast(String time) {
    return 'Server or ERP problem — showing what was loaded at $time. Pull down to try again.';
  }

  @override
  String get adminServerAction =>
      'The server or the ERP did not answer. Nothing was saved — try again in a moment.';

  @override
  String adminAsOfUpdating(String time) {
    return 'As of $time · updating…';
  }

  @override
  String adminAsOfUpdatingProgress(
    String time,
    String done,
    String total,
    String pct,
  ) {
    return 'As of $time · updating $done/$total · $pct';
  }

  @override
  String adminLoadingProgress(String done, String total, String pct) {
    return 'Loading $done/$total · $pct';
  }

  @override
  String get adminPinReviewTitle => 'Pin correction';

  @override
  String get adminPinCurrent => 'Current pin';

  @override
  String get adminPinProposed => 'Proposed';

  @override
  String adminPinMove(String distance) {
    return 'Moves $distance';
  }

  @override
  String get adminPinMoveLabel => 'Pin moves';

  @override
  String adminPinAccuracy(String distance) {
    return 'accuracy ±$distance';
  }

  @override
  String get adminPinAccuracyLabel => 'GPS accuracy';

  @override
  String get adminPinPhoneAway => 'Phone was away';

  @override
  String get adminPinMethodGps => 'GPS at the door';

  @override
  String get adminPinMethodMap => 'Picked on the map';

  @override
  String get adminPinHasPhoto => 'photo';

  @override
  String get adminPinPhoto => 'Photo';

  @override
  String get adminPinPhotoFailed => 'The photo could not be loaded.';

  @override
  String get adminPinMockWarn =>
      'The phone reported a fake location when this pin was picked. Check before approving.';

  @override
  String get adminPinAutoApplied => 'Already applied: the customer had no pin.';

  @override
  String get adminPinOpenCustomer => 'Open customer';

  @override
  String get adminPinNoPoint => 'No position was sent with this correction.';

  @override
  String get adminPinBy => 'Proposed by';

  @override
  String get adminPinDecided => 'This correction has been decided.';

  @override
  String get adminLiveAutoRefresh =>
      'Updates every minute while this screen is open.';

  @override
  String get adminLiveShowAll => 'Show everyone';

  @override
  String adminLiveCluster(String count) {
    return '$count staff here — tap to zoom in';
  }

  @override
  String adminLastSeen(String time) {
    return 'seen $time';
  }

  @override
  String get adminBatteryLabel => 'Battery';

  @override
  String get adminLiveMockWarn => 'This phone reports a fake location.';

  @override
  String get adminCall => 'Call';

  @override
  String get adminRouteToday => 'Today\'s route';

  @override
  String get adminRouteEmpty => 'No route on this day.';

  @override
  String get adminRouteStops => 'Stops';

  @override
  String get adminRouteStopUnknown => 'No customer nearby';

  @override
  String adminRouteFromPin(String distance) {
    return '$distance from the pin';
  }

  @override
  String get adminRouteVisited => 'visit recorded';

  @override
  String get adminMonthTitle => 'Attendance by month';

  @override
  String get adminWdSat => 'Sat';

  @override
  String get adminWdSun => 'Sun';

  @override
  String get adminWdMon => 'Mon';

  @override
  String get adminWdTue => 'Tue';

  @override
  String get adminWdWed => 'Wed';

  @override
  String get adminWdThu => 'Thu';

  @override
  String get adminWdFri => 'Fri';

  @override
  String get adminCalPresent => 'Present';

  @override
  String get adminCalLate => 'Late';

  @override
  String get adminCalHalfDay => 'Half day';

  @override
  String get adminCalAbsent => 'Absent';

  @override
  String get adminCalLeave => 'Leave';

  @override
  String get adminCalOff => 'Off / holiday';

  @override
  String get adminCalOpen => 'Today, still open';

  @override
  String get adminCalNoRecord => 'No record';

  @override
  String get adminCalOverridden => 'Changed by admin';

  @override
  String adminCalDay(String date, String status) {
    return '$date: $status';
  }

  @override
  String get adminCalTapHint => 'Tap a day to see it or change it.';

  @override
  String get adminMonthLog => 'Admin changes this month';

  @override
  String get adminMonthLogEmpty => 'No admin changes this month.';

  @override
  String adminMonthLogLine(String date, String from, String to) {
    return '$date: $from → $to';
  }

  @override
  String get adminOverrideMissing =>
      'You can see this day, but changing it needs the \"attendance.override\" permission. Ask the owner to add it to your role on admin-web.';

  @override
  String get adminOverrideAnyDay =>
      'Any earlier day can be changed with the arrows above; a later day cannot.';

  @override
  String attOverrideSentence(
    String date,
    String status,
    String admin,
    String reason,
  ) {
    return 'Your attendance on $date was marked \"$status\" by $admin: $reason';
  }

  @override
  String get attOverrideAnAdmin => 'an admin';

  @override
  String get adminOverrideAsRecorded => 'As recorded';

  @override
  String get actionClear => 'Clear';

  @override
  String get adminYes => 'Yes';

  @override
  String get adminNo => 'No';

  @override
  String get adminReasonLabel => 'Reason';

  @override
  String get adminSettingsSearch => 'Search settings';

  @override
  String get adminSettingsChangedOnly => 'Changed from default only';

  @override
  String get adminSettingDefault => 'Default';

  @override
  String get adminSettingGlobal => 'All branches';

  @override
  String get adminSettingBranch => 'This branch';

  @override
  String get adminSettingDeprecated => 'Not used any more';

  @override
  String get adminSettingDeprecatedNote =>
      'The server no longer reads this setting; it is kept for older apps.';

  @override
  String adminSettingBetween(String min, String max) {
    return '$min to $max';
  }

  @override
  String adminSettingAtLeast(String min) {
    return 'At least $min';
  }

  @override
  String adminSettingAtMost(String max) {
    return 'At most $max';
  }

  @override
  String get adminSettingNow => 'Now';

  @override
  String get adminSettingFrom => 'Set for';

  @override
  String get adminSettingDefaultValue => 'Default value';

  @override
  String get adminSettingAllowed => 'Allowed';

  @override
  String get adminSettingOptions => 'Options';

  @override
  String get adminSettingPerBranch => 'Can differ by branch';

  @override
  String get adminSettingUpdated => 'Last changed';

  @override
  String get adminAuditAll => 'All';

  @override
  String adminAuditWhoTarget(String actor, String target) {
    return '$actor → $target';
  }

  @override
  String get adminAuditBy => 'By';

  @override
  String get adminAuditAbout => 'About';

  @override
  String get adminAuditWhen => 'When';

  @override
  String get adminAuditChanges => 'What changed';

  @override
  String adminAuditDiffLine(String field, String before, String after) {
    return '$field: $before to $after';
  }

  @override
  String get bootstrapFailedOffline =>
      'No internet connection. Connect and try again; it continues from what is already downloaded.';

  @override
  String get bootstrapFailedSlow =>
      'The server is answering slowly. Try again; it continues from where it stopped.';

  @override
  String get bootstrapFailedServer =>
      'The server had a problem. Try again in a moment.';

  @override
  String bootstrapFailedOther(String code) {
    return 'Could not download ($code). Try again.';
  }

  @override
  String bootstrapResumeNote(String count) {
    return '$count records are already saved on the phone.';
  }

  @override
  String snapshotRunning(String count) {
    return 'Downloading · $count so far';
  }

  @override
  String snapshotStopped(String count) {
    return 'Download paused · $count so far';
  }

  @override
  String get adminInboxOpen => 'Open';

  @override
  String get adminInboxSnoozed => 'Snoozed';

  @override
  String get adminInboxNoneSnoozed => 'Nothing is snoozed.';

  @override
  String adminInboxDue(String amount, String date) {
    return '$amount due $date';
  }

  @override
  String adminBrokeTimes(String n) {
    return 'broke $n times';
  }

  @override
  String get adminSeverity => 'Priority';

  @override
  String get adminSeverityCritical => 'Critical';

  @override
  String get adminSeverityHigh => 'High';

  @override
  String get adminSeverityMedium => 'Medium';

  @override
  String get adminSeverityLow => 'Low';

  @override
  String get adminCustomer => 'Customer';

  @override
  String get adminPromisedAmount => 'Promised';

  @override
  String get adminPromisedDate => 'Promised for';

  @override
  String get adminBreakCount => 'Broken promises';

  @override
  String get adminRaisedAt => 'Raised';

  @override
  String get adminOpenCustomer => 'Open customer';

  @override
  String get adminOpenStaff => 'Open staff';

  @override
  String get adminOpenItem => 'Open';

  @override
  String get adminSnooze => 'Snooze';

  @override
  String get adminSnoozeHour => '1 hour';

  @override
  String get adminSnoozeTomorrow => 'Tomorrow 9 AM';

  @override
  String get adminSnoozeThreeDays => '3 days';

  @override
  String adminInboxSnoozedUntil(String time) {
    return 'Snoozed until $time.';
  }

  @override
  String get adminPromisesToday => 'Today';

  @override
  String get adminPromisesByCustomer => 'By customer';

  @override
  String adminBrokenPeriod(String from, String to) {
    return 'Broken promises, $from – $to';
  }

  @override
  String adminBrokenTotals(String customers, String broken, String partial) {
    return '$customers customers · $broken broken · $partial partly kept';
  }

  @override
  String get adminBrokenNotBalance =>
      'Amounts are what the promises said, not a balance.';

  @override
  String adminBrokenCounts(String broken, String partial) {
    return '$broken broken, $partial partly';
  }

  @override
  String adminBrokenAllTime(String n) {
    return '$n in all';
  }

  @override
  String adminLastPromise(String date) {
    return 'last $date';
  }

  @override
  String get adminBrokenTruncated => 'Only the 500 largest are shown.';

  @override
  String get promiseByMe => 'Me';

  @override
  String get detailInvoices => 'Invoice';

  @override
  String detailInvoiceNo(String no) {
    return 'Invoice $no';
  }

  @override
  String promiseOwnerIs(String name) {
    return 'customer of $name';
  }

  @override
  String promisePaidByCollection(String amount, String date, String name) {
    return 'Paid $amount on $date, collected by $name';
  }

  @override
  String promisePaidByErp(String amount, String date) {
    return 'ERP payment $amount on $date';
  }

  @override
  String promiseCollectedBy(String name) {
    return 'collected by $name';
  }

  @override
  String get promisePaidAtOffice => 'paid at the office';

  @override
  String promiseRegisteredBy(String name) {
    return 'in the ERP by $name';
  }

  @override
  String get promisePendingInErp => 'pending in ERP';

  @override
  String get adminTargetsMonthly => 'Monthly (ERP)';

  @override
  String get adminTargetsDaily => 'Daily (field)';

  @override
  String get adminPaceAhead => 'Ahead';

  @override
  String get adminPaceOn => 'On pace';

  @override
  String get adminPaceBehind => 'Behind';

  @override
  String get adminPaceNoTarget => 'No target';

  @override
  String adminTargetProgress(String done, String target, String pct) {
    return '$done of $target · $pct';
  }

  @override
  String adminTargetNone(String done) {
    return '$done, no target set';
  }

  @override
  String adminTargetsExpected(String pct) {
    return 'By today about $pct% of the month is gone (the line on each bar).';
  }

  @override
  String adminTargetsCounts(String linked, String all, String behind) {
    return '$linked of $all linked to the ERP · $behind behind on collection';
  }

  @override
  String get adminTargetsErpNote =>
      'ERP figures, as the ERP sent them. Field collections are shown on the Daily tab, never added to these.';

  @override
  String adminTargetsStale(String time) {
    return 'The ERP could not be reached. Showing its answer from $time.';
  }

  @override
  String get adminTargetsHrOff =>
      'ERP HR sync is off, so monthly ERP targets cannot be shown here. Daily field targets still work.';

  @override
  String get adminTargetNotLinked =>
      'Not linked to an ERP employee: no ERP target.';

  @override
  String get adminTargetEdit => 'Set target';

  @override
  String adminTargetFor(String month) {
    return 'Monthly ERP target for $month';
  }

  @override
  String get adminTargetNotes => 'Note (optional)';

  @override
  String get adminTargetAmountError => 'Enter at least one amount in taka.';

  @override
  String get adminTargetSetTitle => 'Set this target?';

  @override
  String get adminTargetRemoveTitle => 'Remove this target?';

  @override
  String get adminTargetRemove => 'Remove target';

  @override
  String get adminTargetErpNote => 'Saved in the ERP at once.';

  @override
  String get adminTargetSaved => 'Target saved in the ERP.';

  @override
  String get adminTargetRemoved => 'Target removed.';

  @override
  String adminTargetErpRejected(String message) {
    return 'The ERP refused it: $message';
  }

  @override
  String get adminFieldMonthToDate => 'Field, month to date';

  @override
  String adminErpAsOf(String time) {
    return 'ERP as of $time';
  }

  @override
  String adminErpSource(String name) {
    return 'ERP: $name';
  }

  @override
  String get adminErpCorrectionTitle => 'Corrected in the ERP';

  @override
  String attOverrideStatusErp(String status) {
    return 'Corrected in the ERP: $status';
  }

  @override
  String get adminStatsTitle => 'Work and ranking';

  @override
  String get adminStatsDay => 'Day';

  @override
  String get adminStatsMonth => 'Month';

  @override
  String get adminStatsNone =>
      'No work recorded for this person in this period.';

  @override
  String adminStatsPlace(String what, String place, String count) {
    return '$what: $place of $count';
  }

  @override
  String get adminStatsVisits => 'Visits';

  @override
  String get adminStatsVisitsCount => 'Visits';

  @override
  String get adminStatsUnique => 'Customers visited';

  @override
  String get adminStatsCowork => 'Joint visits';

  @override
  String get adminStatsDistance => 'Distance';

  @override
  String adminStatsKm(String km) {
    return '$km km';
  }

  @override
  String get adminStatsCollections => 'Collections';

  @override
  String adminStatsCollected(String count) {
    return 'Collected ($count)';
  }

  @override
  String get adminStatsInErp => 'In the ERP';

  @override
  String get adminStatsErpTitle => 'The ERP\'s own figure';

  @override
  String get adminStatsErpCollected => 'Collected';

  @override
  String get adminStatsErpField => 'From the field app';

  @override
  String get adminStatsErpOffice => 'At the office';

  @override
  String adminStatsErpSales(String count) {
    return 'Sales ($count)';
  }

  @override
  String get adminStatsErpNote => 'Not added to field money';

  @override
  String get adminStatsNotLinked =>
      'Not linked to an ERP employee: no ERP figure.';

  @override
  String get adminStatsErpNone =>
      'The ERP did not answer; its figure is not shown.';

  @override
  String get adminStatsPromises => 'Promises';

  @override
  String get adminStatsMade => 'Made';

  @override
  String get adminStatsKept => 'Kept';

  @override
  String get adminStatsBroken => 'Broken';

  @override
  String get adminStatsPartial => 'Partly kept';

  @override
  String adminStatsRepeat(String count) {
    return 'Promised again and again: $count customers';
  }

  @override
  String adminStatsRepeatLine(String count, String broken) {
    return '$count promises · $broken broken';
  }

  @override
  String get adminStatsRepeatTitle => 'Promised again and again';

  @override
  String get adminStatsSeeAll => 'See all';

  @override
  String get adminStatsFieldWork => 'Field work';

  @override
  String get adminStatsPins => 'Pins';

  @override
  String adminStatsPinsLine(
    String approved,
    String rejected,
    String pending,
    String set,
  ) {
    return '$approved approved · $rejected rejected · $pending waiting · $set set directly';
  }

  @override
  String get adminStatsPlaces => 'Places created';

  @override
  String get adminStatsPhones => 'Phone numbers';

  @override
  String adminStatsPhonesLine(String added, String removed) {
    return '$added added · $removed removed';
  }

  @override
  String get adminStatsTags => 'Tag requests';

  @override
  String get adminStatsNotes => 'Notes';

  @override
  String get adminStatsAttendance => 'Attendance';

  @override
  String get adminStatsPresent => 'Present days';

  @override
  String get adminStatsLate => 'Late days';

  @override
  String get adminStatsRanking => 'Ranking';

  @override
  String get adminStatsPinPending => 'Waiting';

  @override
  String get adminStatsPinApproved => 'Approved';

  @override
  String get adminStatsPinRejected => 'Rejected';

  @override
  String get adminStatsPinAuto => 'Applied automatically';

  @override
  String get adminStatsPinSet => 'Set directly';

  @override
  String get addrErpLabel => 'ERP';

  @override
  String get addrErpLabelLong => 'ERP address';

  @override
  String get addrSecondaryLabel => 'Second address';

  @override
  String addrAddedBy(String who) {
    return 'Added by $who';
  }

  @override
  String addrChangedBy(String who) {
    return 'Changed by $who';
  }

  @override
  String get addrOffice => 'Office';

  @override
  String get addrWaitingSend => 'Waiting to send';

  @override
  String get addrPendingChip => 'Waiting for approval';

  @override
  String get addrRequestWaitingSend => 'Request waiting to send';

  @override
  String addrPendingEdit(String text) {
    return 'Asked to change it to: $text';
  }

  @override
  String get addrPendingRemove => 'Asked to remove it';

  @override
  String addrReasonIs(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get addrOfflineConflict =>
      'Someone else added an address first, so yours was sent for approval. Nothing to retry.';

  @override
  String get addrOfflineConflictShort =>
      'Added offline while another address existed';

  @override
  String get addrAdd => 'Add address';

  @override
  String get addrRequestEdit => 'Ask to change';

  @override
  String get addrRequestRemove => 'Ask to remove';

  @override
  String get addrEditDirect => 'Edit';

  @override
  String get addrRemoveDirect => 'Remove';

  @override
  String get addrHistory => 'Address history';

  @override
  String get addrReasonLabel => 'Reason';

  @override
  String get addrErrEmpty => 'Write the address';

  @override
  String get addrErrSame => 'This is the address already saved';

  @override
  String addrErrTooLong(String max) {
    return 'Keep the address within $max characters';
  }

  @override
  String addrErrReasonShort(String min) {
    return 'Write a reason of at least $min characters';
  }

  @override
  String addrErrReasonLong(String max) {
    return 'Keep the reason within $max characters';
  }

  @override
  String get addrSendRequest => 'Send request';

  @override
  String get addrAddTitle => 'Add a second address';

  @override
  String get addrAddNote =>
      'The ERP address stays as it is. Once added, changing or removing this address needs approval.';

  @override
  String get addrRequestEditTitle => 'Ask to change the second address';

  @override
  String get addrRequestRemoveTitle => 'Ask to remove the second address';

  @override
  String get addrRequestNote =>
      'The current address stays until a manager decides. Works without internet; it is sent when you are online.';

  @override
  String get addrEditDirectTitle => 'Change the second address';

  @override
  String get addrRemoveDirectTitle => 'Remove the second address';

  @override
  String get addrDirectNote =>
      'Applied at once for everyone, no approval needed. Works without internet; it is sent when you are online.';

  @override
  String get addrSaved => 'Address added';

  @override
  String get addrRequested => 'Request sent for approval';

  @override
  String get addrChanged => 'Address changed';

  @override
  String get addrRemoved => 'Address removed';

  @override
  String get addrHistoryEmpty => 'No changes yet';

  @override
  String get addrHistoryOffline =>
      'No internet. Address history needs internet.';

  @override
  String get addrStatusApplied => 'Applied';

  @override
  String get addrStatusPending => 'Waiting';

  @override
  String get addrStatusApproved => 'Approved';

  @override
  String get addrStatusRejected => 'Rejected';

  @override
  String get addrStatusSuperseded => 'Replaced';

  @override
  String get addrKindAdded => 'Added';

  @override
  String get addrKindSetByOffice => 'Set by the office';

  @override
  String get addrKindRemovedByOffice => 'Removed by the office';

  @override
  String get addrKindEditRequest => 'Request to change';

  @override
  String get addrKindConflictRequest => 'Added offline, sent for approval';

  @override
  String get addrKindRemoveRequest => 'Request to remove';

  @override
  String addrDecidedBy(String who) {
    return 'Decided by $who';
  }

  @override
  String addrPrevious(String text) {
    return 'Before: $text';
  }

  @override
  String get adminAddressTitle => 'Address requests';

  @override
  String adminAddressNow(String text) {
    return 'Now: $text';
  }

  @override
  String adminAddressErp(String text) {
    return 'ERP: $text';
  }

  @override
  String get syncEntityAddress => 'Second address';

  @override
  String get addrDecidedNotice => 'Your address request was decided';

  @override
  String get adminVisitsTitle => 'Visits';

  @override
  String get adminVisitsHint =>
      'Who visited whom, from where, how far from the pin';

  @override
  String adminVisitsOf(String name) {
    return 'Visits of $name';
  }

  @override
  String adminVisitDistance(String distance) {
    return '$distance from the pin';
  }

  @override
  String get adminVisitNoPin => 'The customer has no pin';

  @override
  String get adminVisitNoPoint => 'No location';

  @override
  String get adminVisitOffDuty => 'Off duty, location not kept';

  @override
  String get adminVisitMock => 'Fake GPS';

  @override
  String adminVisitAccuracy(String distance) {
    return 'Accuracy $distance';
  }

  @override
  String adminVisitFixAt(String time) {
    return 'Location taken at $time';
  }

  @override
  String get adminVisitOpenCustomer => 'Customer';

  @override
  String get adminVisitOpenMap => 'Open on the route map';

  @override
  String get adminVisitMapLabel =>
      'Map of the visit point and the customer pin';

  @override
  String get adminVisitPin => 'Customer pin';

  @override
  String get adminVisitPoint => 'Visit point';

  @override
  String get adminStaffVisitsToday => 'Today\'s visits';

  @override
  String get visitOffDutyNoGps =>
      'Not on duty: no location is taken; the visit is still saved';

  @override
  String get quickDeposit => 'Deposit';

  @override
  String get depositScreenTitle => 'Deposit';

  @override
  String get depositNow => 'Make a deposit';

  @override
  String get depositPendingTitle => 'Deposits · pending in ERP';

  @override
  String get depositPostedTitle => 'Deposits · posted in ERP';

  @override
  String get todayDepositedShort => 'Deposited today';

  @override
  String get homeViewDetails => 'View details';

  @override
  String get homeOpenDeposit => 'Open Deposit';

  @override
  String get homeOpenAttendance => 'Open Attendance';

  @override
  String get dutyGlanceEnded => 'Work ended';

  @override
  String get dutyGlanceNotStarted => 'Not started';

  @override
  String get promiseNewAction => 'New promise';

  @override
  String get promisePickCustomer => 'Promise for whom? Pick a customer';

  @override
  String get syncDetailTitle => 'Details';

  @override
  String get syncTapForDetail => 'Tap an item to see everything about it';

  @override
  String get syncStateHeld =>
      'Waiting for something it needs first (e.g. a photo)';

  @override
  String get syncStatePending => 'Waiting to send';

  @override
  String get syncStateSending => 'Sending now';

  @override
  String get syncStateFailed => 'Not accepted by the server';

  @override
  String get syncStateDone => 'Already sent';

  @override
  String get syncDetailState => 'Status';

  @override
  String get syncDetailSaved => 'Saved on this phone';

  @override
  String get syncDetailAttempts => 'Tries';

  @override
  String get syncDetailNextTry => 'Next try';

  @override
  String get syncDetailNextTryNow => 'As soon as there is internet';

  @override
  String get syncDetailError => 'Last problem';

  @override
  String get syncDetailNone => 'None';

  @override
  String get syncDetailCustomer => 'Customer';

  @override
  String get syncDetailWaitsFor => 'Waits for';

  @override
  String get syncDetailOp => 'Kind of change';

  @override
  String get syncDetailId => 'Work ID';

  @override
  String get syncDetailData => 'Everything saved in this work';

  @override
  String get syncDiscardAction => 'Delete';

  @override
  String get syncDiscardTitle => 'Delete this work?';

  @override
  String syncDiscardBody(String what) {
    return 'The server did not accept this $what. If you delete it, it will never be sent and cannot be brought back.';
  }

  @override
  String get syncDiscardConfirm => 'Delete it';

  @override
  String get syncDiscardDone => 'Deleted';

  @override
  String get syncDiscardMoneyLocked =>
      'Money records cannot be deleted from the phone. Talk to your manager.';

  @override
  String get syncDetailCopy => 'Copy all details';

  @override
  String get syncEntityVisitPhoto => 'Visit photo';

  @override
  String get syncVisitPhotoNote =>
      'The visit itself is on the server. Only the photo link was not accepted; the photo is safe. Deleting this item does not change the visit.';

  @override
  String get visitSavedNoPhoto =>
      'Visit saved, but the photo could not be kept';

  @override
  String get actionUnderstood => 'OK';

  @override
  String get adminActionFailed =>
      'Could not be done. Nothing was changed; try again.';

  @override
  String get navigateFailed =>
      'Could not open a map. No maps app or browser was found on this phone.';

  @override
  String get statusRefunded => 'Refunded';

  @override
  String get statusReversedInErp => 'Removed in the ERP';

  @override
  String get collectionNotCountedNote =>
      'This payment no longer counts anywhere (collected today, cash in hand, deposits). The record is kept.';

  @override
  String depositNotCountedLine(String amount, String count) {
    return 'of which $amount ($count collections) no longer counts';
  }

  @override
  String get customerNotOnPhoneTitle => 'This customer is not on this phone';

  @override
  String get customerNotOnPhoneBody =>
      'It comes with the next sync, or fetch it now (needs internet).';

  @override
  String get customerNotOnPhoneLoad => 'Fetch now';

  @override
  String get customerNotOnPhoneOffline => 'No internet. Try again when online.';

  @override
  String get customerNotOnPhoneGone =>
      'This customer is no longer in your list.';

  @override
  String get newAssignmentsTitle => 'New assignments';

  @override
  String get newAssignmentsEmpty =>
      'No customers were assigned to you in the last 7 days';

  @override
  String newAssignmentsSince(String at) {
    return 'Assigned $at';
  }

  @override
  String get adminSending => 'Sending…';

  @override
  String adminRowsTotalOfAll(String count, String amount) {
    return 'First $count shown · total $amount';
  }

  @override
  String adminFirstPageOnly(String count) {
    return 'The phone shows the first $count. See the full list in admin-web.';
  }

  @override
  String get promiseStatusRejected => 'Not accepted';

  @override
  String get photoNotSaved =>
      'The photo could not be stored on the phone, so nothing was saved. Free some space and try again.';

  @override
  String get noticesAllOffice => 'All office notices';

  @override
  String get noticesAllOfficeBody =>
      'Every notice sent in your area, with who has read it';

  @override
  String dutyNoticeSince(String time) {
    return 'On duty since $time';
  }

  @override
  String dutyNoticeGpsOn(String m) {
    return 'GPS on (±$m m)';
  }

  @override
  String get dutyNoticeGpsWeak => 'GPS weak';

  @override
  String get dutyNoticeGpsOff => 'GPS off';

  @override
  String dutyNoticeLastSent(String time) {
    return 'Last sent $time';
  }

  @override
  String get dutyNoticeNotSent => 'Nothing sent yet';

  @override
  String dutyNoticeWaiting(String n) {
    return '$n waiting to sync';
  }

  @override
  String get trackHealthNotifications =>
      'Duty notifications are off, so your duty status is hidden. Tap to turn them on.';

  @override
  String get meSectionWork => 'Work & attendance';

  @override
  String get meSectionWorkHint =>
      'Attendance, leave, tasks, requests and your month';

  @override
  String get meSectionMoney => 'Money';

  @override
  String get meSectionMoneyHint => 'Cash in hand and handovers';

  @override
  String get meSectionNotices => 'Notices';

  @override
  String get meSectionNoticesHint => 'Notices from the office';

  @override
  String get meSectionData => 'Sync & data';

  @override
  String get meSectionDataHint => 'What is waiting to send, and any problems';

  @override
  String get meSectionTracking => 'Location & battery';

  @override
  String get meSectionTrackingHint =>
      'Whether live location works while on duty';

  @override
  String get meSectionApp => 'App';

  @override
  String get meSectionAppHint => 'Language, display and about the app';

  @override
  String get meSectionOffice => 'Office tools';

  @override
  String get meSectionOfficeHint =>
      'Staff, attendance, money and approvals — in the Admin tab';

  @override
  String get meAllSettings => 'All settings';

  @override
  String get meOpenAdmin => 'Open Admin';

  @override
  String get adminGapsTitle => 'GPS off and silent times';

  @override
  String get adminGapGpsOff => 'GPS off';

  @override
  String get adminGapPermission => 'Location permission off';

  @override
  String get adminGapSilent => 'No signal from the phone';

  @override
  String get adminGapStill => 'still going';

  @override
  String get adminGapsNone => 'No gaps while on duty';

  @override
  String adminGapsTotal(String off, String silent) {
    return 'GPS off $off · silent $silent';
  }

  @override
  String get adminTasksTitle => 'Tasks';

  @override
  String get adminTasksHint => 'Give staff tasks and check them when done';

  @override
  String get adminTaskTabWaiting => 'Waiting for your check';

  @override
  String get adminTaskTabOpen => 'Open';

  @override
  String get adminTaskTabDone => 'Done';

  @override
  String get adminTaskTabCancelled => 'Cancelled';

  @override
  String adminTaskTabCount(String label, String n) {
    return '$label $n';
  }

  @override
  String adminTaskOverdueCount(String n) {
    return '$n past the due date';
  }

  @override
  String get adminTaskWaitingHelp =>
      'The staff member says the work is done. Verify it or send it back.';

  @override
  String get adminTaskNew => 'New task';

  @override
  String get adminTaskAssignee => 'Given to';

  @override
  String get adminTaskNote => 'Note';

  @override
  String get adminTaskResolveNote => 'Staff member\'s note';

  @override
  String adminTaskResolveAt(String time) {
    return 'Marked done $time';
  }

  @override
  String adminTaskGivenBy(String name, String time) {
    return 'Given by $name $time';
  }

  @override
  String get adminTaskVerify => 'Verify as done';

  @override
  String get adminTaskVerifyTitle => 'Accept the task as done?';

  @override
  String get adminTaskVerified => 'Task verified as done';

  @override
  String get adminTaskReject => 'Send back';

  @override
  String get adminTaskRejectTitle => 'Send the task back?';

  @override
  String get adminTaskRejectHelp =>
      'The staff member sees the reason and the task opens again.';

  @override
  String get adminTaskRejected => 'Task sent back';

  @override
  String get adminTaskCancel => 'Cancel task';

  @override
  String get adminTaskCancelTitle => 'Cancel this task?';

  @override
  String get adminTaskCancelHelp =>
      'The staff member is told. A cancelled task cannot be opened again.';

  @override
  String get adminTaskCancelled => 'Task cancelled';

  @override
  String get adminTaskPickStaff => 'Choose a staff member';

  @override
  String get adminTaskStaffRequired => 'Choose a staff member';

  @override
  String get adminTaskNoStaff => 'No field staff to give a task to';

  @override
  String get adminTaskTitleLabel => 'What to do';

  @override
  String get adminTaskTitleRequired => 'Write the task';

  @override
  String get adminTaskNoteHint => 'Note (optional)';

  @override
  String get adminTaskDueLabel => 'Due date';

  @override
  String get adminTaskDuePick => 'Pick a date';

  @override
  String get adminTaskDueClear => 'Remove the date';

  @override
  String get adminTaskDuePast => 'Pick today or a later date';

  @override
  String get adminTaskGive => 'Give the task';

  @override
  String adminTaskGiveTitle(String name) {
    return 'Give this task to $name?';
  }

  @override
  String get adminTaskGiven => 'Task given';

  @override
  String get adminRuleTaskOpen =>
      'The staff member has not marked it done yet.';

  @override
  String get adminRuleTaskResolved => 'The task was already verified as done.';

  @override
  String get adminRuleTaskCancelled => 'The task was already cancelled.';

  @override
  String get adminRuleTaskChanged =>
      'The task changed meanwhile. Look at it again.';

  @override
  String get adminRuleTaskAssignee =>
      'This person cannot get tasks: inactive, not field staff, or outside your branches.';

  @override
  String get adminRuleTaskDuePast =>
      'That date has passed. Pick today or a later date.';

  @override
  String get adminRuleReasonRequired =>
      'Write a reason of at least 5 characters.';

  @override
  String get adminRequestsTitle => 'Staff requests';

  @override
  String get adminRequestsHint =>
      'See and settle what staff ask, report or complain about';

  @override
  String get adminRequestTabAction => 'Needs action';

  @override
  String get adminRequestTabMine => 'Assigned to me';

  @override
  String adminRequestAge(String age) {
    return '$age ago';
  }

  @override
  String get adminRequestFromLabel => 'From';

  @override
  String get adminRequestBranchLabel => 'Branch';

  @override
  String get adminRequestWithLabel => 'With now';

  @override
  String get adminRequestSentLabel => 'Sent';

  @override
  String get adminRequestResolution => 'Resolution note';

  @override
  String get adminRequestViewOnly => 'You can see it and comment only.';

  @override
  String get adminRequestSuperAdminLevel =>
      'This is at super admin level; only they can act on it.';

  @override
  String get adminRequestAssign => 'Assign';

  @override
  String adminRequestAssignTitle(String name) {
    return 'Give this request to $name?';
  }

  @override
  String get adminRequestAssigned => 'Request assigned';

  @override
  String get adminRequestForward => 'Forward';

  @override
  String get adminRequestForwardTo => 'Forward to';

  @override
  String get adminRequestForwardPerson => 'A person';

  @override
  String adminRequestForwardTitle(String to) {
    return 'Forward to $to?';
  }

  @override
  String get adminRequestForwarded => 'Request forwarded';

  @override
  String get adminRequestResolve => 'Resolve';

  @override
  String get adminRequestResolveTitle => 'Mark this request resolved?';

  @override
  String get adminRequestResolveHelp =>
      'Write what was done. The sender sees it.';

  @override
  String get adminRequestResolved => 'Request resolved';

  @override
  String get adminRequestClose => 'Close';

  @override
  String get adminRequestCloseTitle => 'Close this request?';

  @override
  String get adminRequestCloseHelp =>
      'A closed request takes no comments. It can be reopened if needed.';

  @override
  String get adminRequestClosed => 'Request closed';

  @override
  String get adminRequestReopenHelp =>
      'Say why you reopen it. It goes back to where it was.';

  @override
  String get adminRequestNote => 'Note';

  @override
  String get adminRequestNoteRequired => 'Write a note (up to 1000 characters)';

  @override
  String get adminRequestCommented => 'Comment sent';

  @override
  String get adminRequestPickPerson => 'Choose a person';

  @override
  String get adminRequestNoPeople => 'Nobody found';

  @override
  String get adminRuleRequestClosed => 'The request is closed.';

  @override
  String get adminRuleRequestResolved => 'The request was already resolved.';

  @override
  String get adminRuleRequestOpen =>
      'The request is still open; it need not be reopened.';

  @override
  String get adminRuleRequestTarget =>
      'This person cannot take requests: inactive, or does not work with requests.';

  @override
  String get adminAttSumTitle => 'Attendance month summary';

  @override
  String get adminAttSumOpen => 'Month summary';

  @override
  String get adminAttSumSortAbsent => 'Most absent first';

  @override
  String get adminAttSumSortLate => 'Most late first';

  @override
  String get adminAttSumSortName => 'By name';

  @override
  String adminAttSumTotals(
    String people,
    String absent,
    String late,
    String leave,
  ) {
    return '$people people · absent $absent days in all · late $late days · leave $leave days';
  }

  @override
  String adminAttSumSoFar(String date) {
    return 'Counted up to $date';
  }

  @override
  String get adminAttSumNote =>
      'The server\'s count. Days cut for late coming are not part of absent.';

  @override
  String adminAttSumLine(String present, String late, String leave) {
    return 'Present $present days · late $late days · leave $leave days';
  }

  @override
  String adminAttSumHalfDays(String n) {
    return 'Half days $n';
  }

  @override
  String adminAttSumLateCut(String n) {
    return 'Cut for late $n days';
  }

  @override
  String adminAttSumLateTime(String time) {
    return 'Late in all $time';
  }

  @override
  String adminAttSumOvertime(String time) {
    return 'Overtime $time';
  }

  @override
  String adminAttSumOffWorked(String n) {
    return 'Worked on $n off days';
  }

  @override
  String adminAttSumAbsent(String n) {
    return 'Absent $n days';
  }

  @override
  String get adminAttSumNoAbsent => 'No absent day';

  @override
  String get adminMoveTitle => 'Move customers';

  @override
  String get adminMoveOpen => 'Move customers to another staff member';

  @override
  String adminMoveFrom(String name, String n) {
    return '$name\'s customers: $n';
  }

  @override
  String get adminMoveReceiver => 'Who gets them';

  @override
  String get adminMovePickReceiver => 'Pick who gets them';

  @override
  String get adminMoveSamePerson =>
      'They cannot go to the same person. Pick someone else.';

  @override
  String get adminMovePickCustomers => 'Pick at least one customer';

  @override
  String adminMoveTooMany(String n) {
    return 'At most $n customers can be moved at a time';
  }

  @override
  String get adminMoveReason => 'Reason';

  @override
  String get adminMoveReasonError => 'Write a reason of at least 3 characters.';

  @override
  String get adminMoveNoCustomers => 'This staff member has no customers';

  @override
  String get adminMoveFilterHint => 'Filter by name or code';

  @override
  String adminMoveSelectAll(String n) {
    return 'Select all ($n)';
  }

  @override
  String adminMoveDue(String amount) {
    return 'Due $amount';
  }

  @override
  String adminMovePicked(String n) {
    return '$n customers picked';
  }

  @override
  String get adminMoveSend => 'Move customers';

  @override
  String get adminMoveConfirmTitle => 'Move the customers?';

  @override
  String adminMoveConfirmLine(String n, String from, String to) {
    return '$n customers will move from $from to $to';
  }

  @override
  String adminMoveReasonLine(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get adminMoveSent => 'Customers moved';

  @override
  String adminMoveResultAll(String n) {
    return '$n customers moved.';
  }

  @override
  String adminMoveResult(String n, String skipped) {
    return '$n customers moved. $skipped were not moved: they were already with that person, or outside your scope.';
  }

  @override
  String get adminMoveNoReceiver => 'No other field staff to give them to';

  @override
  String get adminRuleAssignmentChanged =>
      'These customers\' assignments changed meanwhile. Check the list again.';

  @override
  String get adminUTargetTitle => 'Daily target';

  @override
  String adminUTargetLine(String amount, String visits) {
    return '$amount · $visits visits';
  }

  @override
  String get adminUTargetToday => 'Today\'s target';

  @override
  String get adminUTargetSource => 'Which target';

  @override
  String adminUTargetBranchDefault(String line) {
    return 'Branch default: $line';
  }

  @override
  String adminUTargetAheadSet(String date, String line) {
    return 'New target from $date: $line';
  }

  @override
  String adminUTargetAheadCleared(String date) {
    return 'Back to the branch default from $date';
  }

  @override
  String get adminUTargetSet => 'Set target';

  @override
  String get adminUTargetClear => 'Use the branch default';

  @override
  String get adminUTargetClearTitle => 'Use the branch default?';

  @override
  String get adminUTargetCleared => 'Back to the branch default';

  @override
  String get adminUTargetHistory => 'Target changes';

  @override
  String get adminUTargetNoHistory => 'No personal target has been set yet';

  @override
  String get adminUTargetHistCleared => 'Back to the branch default';

  @override
  String adminUTargetFromDate(String date) {
    return 'From $date';
  }

  @override
  String get adminUTargetLater => 'Starts later';

  @override
  String adminUTargetSetTitle(String name) {
    return 'Set $name\'s daily target?';
  }

  @override
  String adminUTargetConfirmLine(String amount, String visits) {
    return '$amount collected and $visits visits a day';
  }

  @override
  String get adminUTargetSaved => 'Target saved';

  @override
  String get adminUTargetAmount => 'Daily collection target';

  @override
  String get adminUTargetAmountError => 'Write the amount in taka (0 or more)';

  @override
  String get adminUTargetVisits => 'Visits a day';

  @override
  String adminUTargetVisitsError(String max) {
    return 'Write visits from 0 to $max';
  }

  @override
  String get adminUTargetFromLabel => 'Starts on';

  @override
  String adminUTargetFromToday(String date) {
    return 'Today, $date';
  }

  @override
  String get adminUTargetFromPast => 'It cannot start before today';

  @override
  String get adminUTargetReason => 'Reason';

  @override
  String get adminUTargetReasonError =>
      'Write a reason of 3 to 300 characters.';

  @override
  String get adminRuleTargetPast =>
      'A past day\'s target cannot change. Start it today or later.';

  @override
  String get adminRuleTargetNoStaff =>
      'This person is not active field staff in your scope.';

  @override
  String get syncEntityHandover => 'Handover';

  @override
  String get syncEntityCashClosing => 'Day cash closing';

  @override
  String get syncEntityContact => 'Contact attempt';

  @override
  String get syncEntityNoticeRead => 'Notice read';

  @override
  String get syncEntityTaskDone => 'Task done';

  @override
  String get syncEntitySelfie => 'Attendance photo';

  @override
  String get syncEntityPhone => 'Phone number';

  @override
  String get syncEntityProspect => 'Prospect';

  @override
  String get syncEntityRequest => 'Request';

  @override
  String get syncEntityRequestComment => 'Request comment';

  @override
  String get errorLocalReadBody =>
      'The data on the phone could not be read. Try again; nothing was deleted.';

  @override
  String get trackingPausedBreak =>
      'On break — location off. It starts again when the break ends.';

  @override
  String trackBufWaiting(String n) {
    return '$n locations are waiting on the phone to be sent';
  }

  @override
  String trackBufSetAside(String n) {
    return 'Today the server refused $n locations — they are kept aside on the phone';
  }

  @override
  String trackBufDropped(String n) {
    return 'Today $n of the oldest locations were removed: too many were waiting unsent';
  }

  @override
  String get oemGuideTranssionName => 'Tecno / Infinix / itel (HiOS, XOS)';

  @override
  String get oemGuideTranssionStep1 =>
      'Phone Master app → Auto-start management → turn this app on';

  @override
  String get oemGuideTranssionStep2 =>
      'Settings → Apps → [this app] → Battery → No restrictions (or Allow background activity)';

  @override
  String get oemGuideTranssionStep3 =>
      'Open Recent apps → pull this app\'s card down to lock it (padlock)';

  @override
  String get mapFallbackNotice =>
      'Map service not available, showing the backup map';

  @override
  String mapClusterA11y(String n) {
    return '$n customers here; tap to zoom in';
  }

  @override
  String get offlineMapTitle => 'Offline map';

  @override
  String get offlineMapHint =>
      'Map pictures kept on this phone; they show without a network';

  @override
  String offlineMapUsed(String size) {
    return '$size MB used';
  }

  @override
  String offlineMapCap(String size) {
    return 'At most $size MB; the oldest pictures go by themselves';
  }

  @override
  String get offlineMapClear => 'Clear map cache';

  @override
  String get offlineMapClearHint =>
      'Deletes only map pictures, none of your work';

  @override
  String get offlineMapCleared => 'Map cache cleared';

  @override
  String get offlineMapDownload => 'Download my area';

  @override
  String get offlineMapDownloadHint =>
      'Your customers\' area, to see it without a network';

  @override
  String offlineMapEstimate(String tiles, String size, String area) {
    return '$tiles pictures, about $size MB, $area km²';
  }

  @override
  String offlineMapProgress(String done, String total) {
    return '$done of $total pictures';
  }

  @override
  String get offlineMapDone => 'Area downloaded';

  @override
  String get offlineMapCancelled => 'Download cancelled';

  @override
  String get offlineMapFailed =>
      'Download stopped; check the network and try again';

  @override
  String offlineMapTooBig(String area, String max) {
    return 'The area is $area km²; at most $max km² can be saved';
  }

  @override
  String get offlineMapTooMany =>
      'That many pictures would not fit in the map cache';

  @override
  String get offlineMapNoPins =>
      'No customer has a location yet, so there is no area to save';

  @override
  String get offlineMapNotAllowed =>
      'This map service does not allow saving areas; only what you have viewed is kept';

  @override
  String fixGood(String accuracy) {
    return 'Location accurate ±$accuracy';
  }

  @override
  String fixWeak(String accuracy) {
    return 'Location rough ±$accuracy';
  }

  @override
  String fixPoor(String accuracy) {
    return 'Location poor ±$accuracy';
  }

  @override
  String get fixAccuracyUnknown => 'Accuracy unknown';

  @override
  String get fixStillSaves => 'You can still save';

  @override
  String get pinCheckNear => 'At the customer\'s pin';

  @override
  String get pinCheckFar => 'Far from the pin';

  @override
  String get pinCheckUncertain => 'Can\'t tell if at the pin';

  @override
  String get pinCheckNoPin => 'The customer has no pin';

  @override
  String get pinCheckNoLocation => 'No location';

  @override
  String pinUncertainNear(String distance) {
    return 'Can\'t tell if at the pin (about $distance from it)';
  }

  @override
  String farBodyRough(String distance, String accuracy) {
    return 'You are about $distance from the customer\'s pin (location ±$accuracy). You can still record it; the office will see the distance.';
  }

  @override
  String farBodyUnknown(String distance) {
    return 'You are about $distance from the customer\'s pin (accuracy unknown). You can still record it; the office will see the distance.';
  }

  @override
  String adminVisitUncertain(String distance, String accuracy) {
    return '$distance from the pin, location ±$accuracy: not sure';
  }

  @override
  String get distanceOffDutyHint => 'Distances show once you start duty';

  @override
  String get locationGateStepPrecise => 'Turn on precise location';

  @override
  String get locationGateStepPreciseHint =>
      'The phone now gives only an approximate location, which can be off by a few kilometres. Press the button and choose \"Precise\". If settings open: Permissions → Location → turn on \"Use precise location\", then come back to the app.';

  @override
  String get locationGateAllowPrecise => 'Turn on precise location';

  @override
  String todayDoneSection(String n) {
    return 'Done today ($n)';
  }

  @override
  String get todayDoneShow => 'Tap to show';

  @override
  String get todayDoneHide => 'Tap to hide';

  @override
  String homeDayProgress(String done, String total) {
    return 'Today $done of $total customers done';
  }

  @override
  String get homeNextCustomer => 'Next customer (nearest)';

  @override
  String trackBufStatesSetAside(String n) {
    return 'Today the server refused $n status reports (GPS, permission) — they are kept aside on the phone';
  }

  @override
  String get syncConflictHintManagerReview =>
      'Your manager will decide after checking with the customer.';

  @override
  String get syncConflictHintOfficeFix =>
      'There is a problem on the ERP side; the office will fix it.';

  @override
  String get syncConflictHintSentForApproval =>
      'Your change is waiting for a manager to approve it.';

  @override
  String get syncConflictKeepReceipt =>
      'Keep the receipt. Do not collect this money again.';

  @override
  String syncConflictNotifiedAt(String time) {
    return 'Office alerted: $time';
  }

  @override
  String syncOnPhone(String count) {
    return '$count on this phone';
  }

  @override
  String syncConflictCallManager(String name) {
    return 'Call your manager ($name)';
  }

  @override
  String syncConflictAskManager(String name) {
    return 'Ask your manager ($name)';
  }

  @override
  String adminStageFigure(String label, String money, String count) {
    return '$label: $money ($count)';
  }

  @override
  String adminStageFigureShort(String label, String money) {
    return '$label $money';
  }

  @override
  String adminGroupProblems(String n) {
    return '$n problems';
  }

  @override
  String adminWaitingFor(String time) {
    return 'waiting $time';
  }

  @override
  String adminLeaveTakenThisYear(String n) {
    return 'Took $n days of leave earlier this year';
  }

  @override
  String adminLeaveOverlap(String name, String from, String to, String state) {
    return 'Also on leave then: $name ($from–$to, $state)';
  }

  @override
  String get adminLeaveOverlapApproved => 'approved';

  @override
  String get adminLeaveOverlapPending => 'waiting';

  @override
  String get invoicePaymentsTitle => 'Money on this invoice';

  @override
  String get invoicePaymentsErp => 'Posted in ERP';

  @override
  String get invoicePaymentsPending => 'Pending in ERP (taken in the field)';

  @override
  String get invoicePaymentReversed => 'reversed in ERP';

  @override
  String get invoicePaymentNoAllocation =>
      'The ERP did not say which installments';

  @override
  String invoicePaymentWentTo(String lines) {
    return 'Went to installments: $lines';
  }

  @override
  String invoiceInstallmentShare(String seq, String money) {
    return 'no. $seq ($money)';
  }

  @override
  String get invoicePendingAllocation =>
      'Which installments: known once posted in ERP';

  @override
  String get scheduleNextDue => 'Next installment';

  @override
  String get adminNowTitle => 'Look at now';

  @override
  String adminNowChip(String name, String n) {
    return '$name · $n';
  }

  @override
  String get teamTodayTitle => 'Team today';

  @override
  String get teamTodayAll => 'Everyone';

  @override
  String teamTodayVisits(String n) {
    return '$n visits';
  }

  @override
  String teamTodayPosted(String money) {
    return 'Posted $money';
  }

  @override
  String teamTodayPending(String money) {
    return 'Pending $money';
  }

  @override
  String pinAddressSuggestion(String line) {
    return 'Address here (suggested): $line';
  }

  @override
  String adminPromiseMadeBy(String name) {
    return 'Promised by $name';
  }

  @override
  String adminPromiseFollowUpBy(String name) {
    return 'Follow-up: $name';
  }

  @override
  String get adminPromiseMakerLabel => 'Promised by';

  @override
  String get adminPromiseFollowUpLabel => 'Follows up';
}
