import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Howlader Electronics'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Field collection & visits'**
  String get appTagline;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get navCustomers;

  /// No description provided for @navMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get navMap;

  /// No description provided for @navMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get navMe;

  /// No description provided for @actionCollect.
  ///
  /// In en, this message translates to:
  /// **'Collect'**
  String get actionCollect;

  /// No description provided for @actionVisit.
  ///
  /// In en, this message translates to:
  /// **'Visit'**
  String get actionVisit;

  /// No description provided for @actionPromise.
  ///
  /// In en, this message translates to:
  /// **'Promise'**
  String get actionPromise;

  /// No description provided for @actionNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get actionNote;

  /// No description provided for @actionCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get actionCall;

  /// No description provided for @actionNavigate.
  ///
  /// In en, this message translates to:
  /// **'Navigate'**
  String get actionNavigate;

  /// No description provided for @actionDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get actionDetails;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @actionBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get actionBack;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionRetry;

  /// No description provided for @actionSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get actionSyncNow;

  /// No description provided for @actionAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get actionAccept;

  /// No description provided for @actionReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get actionReject;

  /// No description provided for @actionUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get actionUndo;

  /// No description provided for @actionChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get actionChange;

  /// No description provided for @actionSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get actionSeeAll;

  /// No description provided for @actionReceiptPdf.
  ///
  /// In en, this message translates to:
  /// **'Receipt as PDF (print or save)'**
  String get actionReceiptPdf;

  /// No description provided for @actionShareReceipt.
  ///
  /// In en, this message translates to:
  /// **'Share receipt'**
  String get actionShareReceipt;

  /// No description provided for @actionNewPromise.
  ///
  /// In en, this message translates to:
  /// **'New promise'**
  String get actionNewPromise;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use the phone number and password from your branch manager'**
  String get loginSubtitle;

  /// No description provided for @loginPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get loginPhone;

  /// No description provided for @loginPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get loginPassword;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginButton;

  /// No description provided for @loginErrorInvalid.
  ///
  /// In en, this message translates to:
  /// **'Phone number or password is wrong'**
  String get loginErrorInvalid;

  /// No description provided for @loginErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet. The first sign-in needs internet.'**
  String get loginErrorNetwork;

  /// No description provided for @loginErrorLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong passwords. Try again after {time}.'**
  String loginErrorLocked(String time);

  /// No description provided for @loginErrorLockedNoTime.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong passwords. Try again a little later.'**
  String get loginErrorLockedNoTime;

  /// No description provided for @loginErrorLockedIp.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong attempts from this network. Try again after {time}.'**
  String loginErrorLockedIp(String time);

  /// No description provided for @loginErrorLockedIpNoTime.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong attempts from this network. Try again a little later.'**
  String get loginErrorLockedIpNoTime;

  /// No description provided for @loginDeviceRequestId.
  ///
  /// In en, this message translates to:
  /// **'Request number: {id}'**
  String loginDeviceRequestId(String id);

  /// No description provided for @loginDeviceNotApproved.
  ///
  /// In en, this message translates to:
  /// **'This phone is new. An approval request has been sent to the office. Sign in again once your manager approves it.'**
  String get loginDeviceNotApproved;

  /// No description provided for @loginAccountDisabled.
  ///
  /// In en, this message translates to:
  /// **'Your account has been turned off by the office. You can\'t collect money or do other work in the app. Work not yet sent stays safely on this phone and will be sent when the office turns the account back on. Talk to your branch manager.'**
  String get loginAccountDisabled;

  /// No description provided for @loginDeviceRevoked.
  ///
  /// In en, this message translates to:
  /// **'The office has removed this phone from your account. You can\'t collect money or do other work on it. Work not yet sent stays safely on this phone. Ask your branch manager to approve the phone again, then sign in.'**
  String get loginDeviceRevoked;

  /// No description provided for @loginRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get loginRetry;

  /// No description provided for @loginErrorOtherUserUnsynced.
  ///
  /// In en, this message translates to:
  /// **'This phone still has data from the previous user that hasn\'t been sent to the office. Ask that user to sign in on this phone and send everything, then sign in again.'**
  String get loginErrorOtherUserUnsynced;

  /// No description provided for @loginErrorForbidden.
  ///
  /// In en, this message translates to:
  /// **'Can\'t sign in (code: {code}). Tell your branch manager this code.'**
  String loginErrorForbidden(String code);

  /// No description provided for @loginDemoHint.
  ///
  /// In en, this message translates to:
  /// **'Demo: 01712345678 / demo1234'**
  String get loginDemoHint;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @changePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordBody.
  ///
  /// In en, this message translates to:
  /// **'For your security, choose a new password before you start.'**
  String get changePasswordBody;

  /// No description provided for @changePasswordCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get changePasswordCurrent;

  /// No description provided for @changePasswordNew.
  ///
  /// In en, this message translates to:
  /// **'New password (at least 8 characters)'**
  String get changePasswordNew;

  /// No description provided for @changePasswordConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get changePasswordConfirm;

  /// No description provided for @changePasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two passwords do not match'**
  String get changePasswordMismatch;

  /// No description provided for @changePasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters'**
  String get changePasswordTooShort;

  /// No description provided for @changePasswordWrong.
  ///
  /// In en, this message translates to:
  /// **'Current password is wrong'**
  String get changePasswordWrong;

  /// No description provided for @changePasswordOnline.
  ///
  /// In en, this message translates to:
  /// **'Changing the password needs internet'**
  String get changePasswordOnline;

  /// No description provided for @pinSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a 4-digit PIN'**
  String get pinSetupTitle;

  /// No description provided for @pinSetupBody.
  ///
  /// In en, this message translates to:
  /// **'You will use this PIN to open the app quickly. It stays on this phone.'**
  String get pinSetupBody;

  /// No description provided for @pinConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN again'**
  String get pinConfirmTitle;

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'PINs did not match. Try again.'**
  String get pinMismatch;

  /// No description provided for @pinWeak.
  ///
  /// In en, this message translates to:
  /// **'Too easy to guess. Avoid 1234 or 1111.'**
  String get pinWeak;

  /// No description provided for @pinUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get pinUnlockTitle;

  /// No description provided for @pinChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your PIN and signing you in…'**
  String get pinChecking;

  /// No description provided for @pinUnlockGreeting.
  ///
  /// In en, this message translates to:
  /// **'Welcome back, {name}'**
  String pinUnlockGreeting(String name);

  /// No description provided for @pinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. {left} tries left.'**
  String pinWrong(int left);

  /// No description provided for @pinLockedOut.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong PINs. Sign in with your password. Your saved work is safe.'**
  String get pinLockedOut;

  /// No description provided for @pinForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN? Sign in with password'**
  String get pinForgot;

  /// No description provided for @keypadBackspace.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get keypadBackspace;

  /// No description provided for @keypadClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get keypadClear;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'What this app records'**
  String get consentTitle;

  /// No description provided for @consentIntro.
  ///
  /// In en, this message translates to:
  /// **'Please read this before you start work.'**
  String get consentIntro;

  /// No description provided for @consentDutyOnly.
  ///
  /// In en, this message translates to:
  /// **'Location is recorded only while you are on duty (from work-in to work-out). Never outside duty hours.'**
  String get consentDutyOnly;

  /// No description provided for @consentWhy.
  ///
  /// In en, this message translates to:
  /// **'It is used to show visits on the map, confirm collections and plan routes.'**
  String get consentWhy;

  /// No description provided for @consentVisible.
  ///
  /// In en, this message translates to:
  /// **'When tracking is on you will always see a notification and a status chip.'**
  String get consentVisible;

  /// No description provided for @consentPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos are taken only with the camera, with date, time and place.'**
  String get consentPhotos;

  /// No description provided for @consentRetention.
  ///
  /// In en, this message translates to:
  /// **'Location points are deleted after 90 days.'**
  String get consentRetention;

  /// No description provided for @consentAgree.
  ///
  /// In en, this message translates to:
  /// **'I understand and agree'**
  String get consentAgree;

  /// No description provided for @consentVersion.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice {version}'**
  String consentVersion(String version);

  /// No description provided for @primerTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow these on your phone'**
  String get primerTitle;

  /// No description provided for @primerBody.
  ///
  /// In en, this message translates to:
  /// **'The app needs a few permissions to work in the field.'**
  String get primerBody;

  /// No description provided for @primerLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get primerLocation;

  /// No description provided for @primerLocationBody.
  ///
  /// In en, this message translates to:
  /// **'To attach your position to collections and visits, and to share it while you are on duty. \"While using the app\" is enough: a visible notification keeps tracking on with the screen off.'**
  String get primerLocationBody;

  /// No description provided for @primerCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get primerCamera;

  /// No description provided for @primerCameraBody.
  ///
  /// In en, this message translates to:
  /// **'For visit and deposit-slip photos. The gallery is never used.'**
  String get primerCameraBody;

  /// No description provided for @primerNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get primerNotifications;

  /// No description provided for @primerNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'For promise reminders and messages from your manager.'**
  String get primerNotificationsBody;

  /// No description provided for @primerBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery optimisation'**
  String get primerBattery;

  /// No description provided for @primerBatteryBody.
  ///
  /// In en, this message translates to:
  /// **'Some phones stop apps in the background. We will show you how to keep this app running during duty.'**
  String get primerBatteryBody;

  /// No description provided for @primerAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get primerAllow;

  /// No description provided for @primerAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get primerAllowed;

  /// No description provided for @primerLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get primerLater;

  /// No description provided for @bootstrapTitle.
  ///
  /// In en, this message translates to:
  /// **'Getting your customers'**
  String get bootstrapTitle;

  /// No description provided for @bootstrapBody.
  ///
  /// In en, this message translates to:
  /// **'Downloading your assigned customers so you can work offline.'**
  String get bootstrapBody;

  /// No description provided for @bootstrapFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not download. Check internet and try again.'**
  String get bootstrapFailed;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}'**
  String greetingMorning(String name);

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon, {name}'**
  String greetingAfternoon(String name);

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening, {name}'**
  String greetingEvening(String name);

  /// No description provided for @syncSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncSynced;

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncSyncing;

  /// No description provided for @syncQueued.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String syncQueued(String count);

  /// No description provided for @syncProblems.
  ///
  /// In en, this message translates to:
  /// **'{count, select, 1{1 problem} other{{count} problems}}'**
  String syncProblems(String count);

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get syncOffline;

  /// No description provided for @networkOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get networkOnline;

  /// No description provided for @savedOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Saved on phone · will sync'**
  String get savedOnPhone;

  /// No description provided for @reachedServer.
  ///
  /// In en, this message translates to:
  /// **'Reached the server'**
  String get reachedServer;

  /// No description provided for @dutyOff.
  ///
  /// In en, this message translates to:
  /// **'Off duty'**
  String get dutyOff;

  /// No description provided for @dutyOn.
  ///
  /// In en, this message translates to:
  /// **'On duty'**
  String get dutyOn;

  /// No description provided for @dutyOnSince.
  ///
  /// In en, this message translates to:
  /// **'On duty · since {time}'**
  String dutyOnSince(String time);

  /// No description provided for @dutyOnBreak.
  ///
  /// In en, this message translates to:
  /// **'On break'**
  String get dutyOnBreak;

  /// No description provided for @dutyBreakSince.
  ///
  /// In en, this message translates to:
  /// **'On break · {duration}'**
  String dutyBreakSince(String duration);

  /// No description provided for @dutyTracking.
  ///
  /// In en, this message translates to:
  /// **'Tracking on'**
  String get dutyTracking;

  /// No description provided for @dutyStartWork.
  ///
  /// In en, this message translates to:
  /// **'Start work'**
  String get dutyStartWork;

  /// No description provided for @dutyEndWork.
  ///
  /// In en, this message translates to:
  /// **'End work'**
  String get dutyEndWork;

  /// No description provided for @dutyStartBreak.
  ///
  /// In en, this message translates to:
  /// **'Start break'**
  String get dutyStartBreak;

  /// No description provided for @dutyEndBreak.
  ///
  /// In en, this message translates to:
  /// **'End break'**
  String get dutyEndBreak;

  /// No description provided for @dutyDetails.
  ///
  /// In en, this message translates to:
  /// **'Today\'s duty details'**
  String get dutyDetails;

  /// No description provided for @expandShow.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get expandShow;

  /// No description provided for @expandHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get expandHide;

  /// No description provided for @todayCollectedDetails.
  ///
  /// In en, this message translates to:
  /// **'Today\'s collection details'**
  String get todayCollectedDetails;

  /// No description provided for @dutyRowShift.
  ///
  /// In en, this message translates to:
  /// **'Office time'**
  String get dutyRowShift;

  /// No description provided for @dutyRowIn.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get dutyRowIn;

  /// No description provided for @dutyRowBreak.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get dutyRowBreak;

  /// No description provided for @dutyRowOut.
  ///
  /// In en, this message translates to:
  /// **'Work end'**
  String get dutyRowOut;

  /// No description provided for @dutyRowOvertime.
  ///
  /// In en, this message translates to:
  /// **'Overtime'**
  String get dutyRowOvertime;

  /// No description provided for @dutyOnTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get dutyOnTime;

  /// No description provided for @dutyNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get dutyNotYet;

  /// No description provided for @dutyBreakOf.
  ///
  /// In en, this message translates to:
  /// **'{taken} of {limit}'**
  String dutyBreakOf(String taken, String limit);

  /// No description provided for @dutyOfficeOver.
  ///
  /// In en, this message translates to:
  /// **'Office time is over. You can end work now.'**
  String get dutyOfficeOver;

  /// No description provided for @dutyEndBreakFirst.
  ///
  /// In en, this message translates to:
  /// **'End your break first, then you can end work.'**
  String get dutyEndBreakFirst;

  /// No description provided for @dutyNotStarted.
  ///
  /// In en, this message translates to:
  /// **'You have not started work today'**
  String get dutyNotStarted;

  /// No description provided for @dutyEnded.
  ///
  /// In en, this message translates to:
  /// **'Work ended at {time}'**
  String dutyEnded(String time);

  /// No description provided for @todayDeposited.
  ///
  /// In en, this message translates to:
  /// **'Deposited today'**
  String get todayDeposited;

  /// No description provided for @todayCashInHand.
  ///
  /// In en, this message translates to:
  /// **'Cash in hand'**
  String get todayCashInHand;

  /// No description provided for @todayCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected today'**
  String get todayCollected;

  /// No description provided for @todayOfTarget.
  ///
  /// In en, this message translates to:
  /// **'of {target}'**
  String todayOfTarget(String target);

  /// No description provided for @todayVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get todayVisits;

  /// No description provided for @todayCashOnHand.
  ///
  /// In en, this message translates to:
  /// **'Cash on hand'**
  String get todayCashOnHand;

  /// No description provided for @todayProblemsBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, select, 1{1 problem needs your attention} other{{count} problems need your attention}}'**
  String todayProblemsBanner(String count);

  /// No description provided for @todayHandoverBanner.
  ///
  /// In en, this message translates to:
  /// **'{name} is handing customers to you'**
  String todayHandoverBanner(String name);

  /// No description provided for @todayPromisedSection.
  ///
  /// In en, this message translates to:
  /// **'Promised today'**
  String get todayPromisedSection;

  /// No description provided for @todayDueSection.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get todayDueSection;

  /// No description provided for @todayOverdueSection.
  ///
  /// In en, this message translates to:
  /// **'Overdue · nearest first'**
  String get todayOverdueSection;

  /// No description provided for @todayAllDone.
  ///
  /// In en, this message translates to:
  /// **'All caught up'**
  String get todayAllDone;

  /// No description provided for @todayAllDoneBody.
  ///
  /// In en, this message translates to:
  /// **'No promises or dues left for today.'**
  String get todayAllDoneBody;

  /// No description provided for @homeKpiPromised.
  ///
  /// In en, this message translates to:
  /// **'Promised'**
  String get homeKpiPromised;

  /// No description provided for @homeKpiDue.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get homeKpiDue;

  /// No description provided for @homeKpiOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get homeKpiOverdue;

  /// No description provided for @homeKpiLabel.
  ///
  /// In en, this message translates to:
  /// **'{label}: {count} customers'**
  String homeKpiLabel(String label, String count);

  /// No description provided for @homeWorkListTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s work list'**
  String get homeWorkListTitle;

  /// No description provided for @homeWorkListBody.
  ///
  /// In en, this message translates to:
  /// **'Promised, due today, then nearest overdue'**
  String get homeWorkListBody;

  /// No description provided for @homeLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get homeLoading;

  /// No description provided for @homeTargetPct.
  ///
  /// In en, this message translates to:
  /// **'{pct}% done'**
  String homeTargetPct(String pct);

  /// No description provided for @todayCashWarning.
  ///
  /// In en, this message translates to:
  /// **'Cash on hand is {pct}% of your limit. Please deposit soon.'**
  String todayCashWarning(String pct);

  /// No description provided for @customersTitle.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customersTitle;

  /// No description provided for @customersSearch.
  ///
  /// In en, this message translates to:
  /// **'Name, code, mobile or invoice no.'**
  String get customersSearch;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get filterDueToday;

  /// No description provided for @filterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get filterOverdue;

  /// No description provided for @filterPromisedToday.
  ///
  /// In en, this message translates to:
  /// **'Promised today'**
  String get filterPromisedToday;

  /// No description provided for @filterMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get filterMine;

  /// No description provided for @filterBadSuggested.
  ///
  /// In en, this message translates to:
  /// **'Possibly bad'**
  String get filterBadSuggested;

  /// No description provided for @filterTagged.
  ///
  /// In en, this message translates to:
  /// **'Tagged'**
  String get filterTagged;

  /// No description provided for @filterNoPin.
  ///
  /// In en, this message translates to:
  /// **'No pin'**
  String get filterNoPin;

  /// No description provided for @filterPaidThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Paid this month'**
  String get filterPaidThisMonth;

  /// No description provided for @filterNotPaidThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Not paid this month'**
  String get filterNotPaidThisMonth;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortBy;

  /// No description provided for @sortDistance.
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get sortDistance;

  /// No description provided for @sortDaysOverdue.
  ///
  /// In en, this message translates to:
  /// **'Most overdue'**
  String get sortDaysOverdue;

  /// No description provided for @sortAmount.
  ///
  /// In en, this message translates to:
  /// **'Highest balance'**
  String get sortAmount;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// No description provided for @customersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No customers match'**
  String get customersEmpty;

  /// No description provided for @customersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try another filter or search.'**
  String get customersEmptyBody;

  /// No description provided for @customersReload.
  ///
  /// In en, this message translates to:
  /// **'Reload customers'**
  String get customersReload;

  /// No description provided for @customersLoadingCount.
  ///
  /// In en, this message translates to:
  /// **'Loading customers… ({count} so far)'**
  String customersLoadingCount(String count);

  /// No description provided for @customersLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your branch\'s customers…'**
  String get customersLoading;

  /// No description provided for @customersLoadingBody.
  ///
  /// In en, this message translates to:
  /// **'The first load can take a minute. Keep the internet on.'**
  String get customersLoadingBody;

  /// No description provided for @customersNone.
  ///
  /// In en, this message translates to:
  /// **'No customers on this phone yet'**
  String get customersNone;

  /// No description provided for @customersNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Pull down or tap Reload to load your branch\'s customers.'**
  String get customersNoneBody;

  /// No description provided for @customersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load customers'**
  String get customersLoadFailed;

  /// No description provided for @customersLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Check the internet, then pull down or tap Reload. Code: {code}'**
  String customersLoadFailedBody(String code);

  /// No description provided for @customersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, select, 1{1 customer} other{{count} customers}}'**
  String customersCount(String count);

  /// No description provided for @statusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get statusOverdue;

  /// No description provided for @statusOverdueDays.
  ///
  /// In en, this message translates to:
  /// **'{days} overdue'**
  String statusOverdueDays(String days);

  /// No description provided for @statusDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get statusDueToday;

  /// No description provided for @statusPromised.
  ///
  /// In en, this message translates to:
  /// **'Promised'**
  String get statusPromised;

  /// No description provided for @statusCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get statusCurrent;

  /// No description provided for @statusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid up'**
  String get statusPaid;

  /// No description provided for @statusBadSuggested.
  ///
  /// In en, this message translates to:
  /// **'Possibly bad'**
  String get statusBadSuggested;

  /// No description provided for @statusTagged.
  ///
  /// In en, this message translates to:
  /// **'Tagged'**
  String get statusTagged;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusMock.
  ///
  /// In en, this message translates to:
  /// **'Fake GPS'**
  String get statusMock;

  /// No description provided for @statusQueued.
  ///
  /// In en, this message translates to:
  /// **'On phone'**
  String get statusQueued;

  /// No description provided for @statusSent.
  ///
  /// In en, this message translates to:
  /// **'Waiting for ERP'**
  String get statusSent;

  /// No description provided for @statusPosted.
  ///
  /// In en, this message translates to:
  /// **'Posted'**
  String get statusPosted;

  /// No description provided for @statusConflict.
  ///
  /// In en, this message translates to:
  /// **'Manager is reviewing'**
  String get statusConflict;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Not accepted'**
  String get statusRejected;

  /// No description provided for @statusDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted by office'**
  String get statusDeleted;

  /// No description provided for @statusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get statusResolved;

  /// No description provided for @statusVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get statusVoided;

  /// No description provided for @statusVoidedByOffice.
  ///
  /// In en, this message translates to:
  /// **'Voided by office'**
  String get statusVoidedByOffice;

  /// No description provided for @statusDeletedByYou.
  ///
  /// In en, this message translates to:
  /// **'Deleted by you'**
  String get statusDeletedByYou;

  /// No description provided for @collectionVoidedBy.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String collectionVoidedBy(String name);

  /// No description provided for @detailOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Total outstanding'**
  String get detailOutstanding;

  /// No description provided for @detailAsOfErp.
  ///
  /// In en, this message translates to:
  /// **'As per ERP · {time}'**
  String detailAsOfErp(String time);

  /// No description provided for @detailPendingField.
  ///
  /// In en, this message translates to:
  /// **'Your {amount} is waiting to post in ERP'**
  String detailPendingField(String amount);

  /// No description provided for @detailPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get detailPlans;

  /// No description provided for @detailInstallment.
  ///
  /// In en, this message translates to:
  /// **'Installment'**
  String get detailInstallment;

  /// No description provided for @detailInstallments.
  ///
  /// In en, this message translates to:
  /// **'{paid} of {total} paid'**
  String detailInstallments(String paid, String total);

  /// No description provided for @detailFinalDue.
  ///
  /// In en, this message translates to:
  /// **'Final due {date}'**
  String detailFinalDue(String date);

  /// No description provided for @detailSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get detailSchedule;

  /// No description provided for @detailTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get detailTimeline;

  /// No description provided for @detailNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get detailNotes;

  /// No description provided for @detailVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get detailVisits;

  /// No description provided for @detailPromises.
  ///
  /// In en, this message translates to:
  /// **'Promises'**
  String get detailPromises;

  /// No description provided for @detailGuarantor.
  ///
  /// In en, this message translates to:
  /// **'Guarantor'**
  String get detailGuarantor;

  /// No description provided for @detailNoPin.
  ///
  /// In en, this message translates to:
  /// **'No map pin for this customer'**
  String get detailNoPin;

  /// No description provided for @detailBadSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Possibly bad customer'**
  String get detailBadSuggestion;

  /// No description provided for @detailBadSuggestionBody.
  ///
  /// In en, this message translates to:
  /// **'Final due date passed on {date} with {amount} outstanding. This is only a suggestion.'**
  String detailBadSuggestionBody(String date, String amount);

  /// No description provided for @detailTaggedBy.
  ///
  /// In en, this message translates to:
  /// **'Tagged by {name}: {reason}'**
  String detailTaggedBy(String name, String reason);

  /// No description provided for @detailOpenPromise.
  ///
  /// In en, this message translates to:
  /// **'Promised {amount} on {date}'**
  String detailOpenPromise(String amount, String date);

  /// No description provided for @detailNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get detailNothingYet;

  /// No description provided for @scheduleDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get scheduleDue;

  /// No description provided for @schedulePaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get schedulePaid;

  /// No description provided for @scheduleOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get scheduleOverdue;

  /// No description provided for @scheduleUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get scheduleUpcoming;

  /// No description provided for @schedulePartial.
  ///
  /// In en, this message translates to:
  /// **'Partly paid'**
  String get schedulePartial;

  /// No description provided for @timelineErpPayment.
  ///
  /// In en, this message translates to:
  /// **'Paid {amount} at {source}'**
  String timelineErpPayment(String amount, String source);

  /// No description provided for @timelineOffice.
  ///
  /// In en, this message translates to:
  /// **'office'**
  String get timelineOffice;

  /// No description provided for @timelineField.
  ///
  /// In en, this message translates to:
  /// **'field'**
  String get timelineField;

  /// No description provided for @timelineCollection.
  ///
  /// In en, this message translates to:
  /// **'Collected {amount}'**
  String timelineCollection(String amount);

  /// No description provided for @timelineVisit.
  ///
  /// In en, this message translates to:
  /// **'Visit · {outcome}'**
  String timelineVisit(String outcome);

  /// No description provided for @timelinePromise.
  ///
  /// In en, this message translates to:
  /// **'Promise {amount} for {date}'**
  String timelinePromise(String amount, String date);

  /// No description provided for @collectTitle.
  ///
  /// In en, this message translates to:
  /// **'Collect payment'**
  String get collectTitle;

  /// No description provided for @collectStepAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get collectStepAmount;

  /// No description provided for @collectStepMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get collectStepMethod;

  /// No description provided for @collectStepReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get collectStepReview;

  /// No description provided for @collectChipInstallment.
  ///
  /// In en, this message translates to:
  /// **'Installment {amount}'**
  String collectChipInstallment(String amount);

  /// No description provided for @collectChipOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue {amount}'**
  String collectChipOverdue(String amount);

  /// No description provided for @collectChipPromise.
  ///
  /// In en, this message translates to:
  /// **'Promise {amount}'**
  String collectChipPromise(String amount);

  /// No description provided for @collectOverOutstanding.
  ///
  /// In en, this message translates to:
  /// **'More than the outstanding balance. It will be flagged for review.'**
  String get collectOverOutstanding;

  /// No description provided for @collectEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter amount'**
  String get collectEnterAmount;

  /// No description provided for @collectMethodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get collectMethodCash;

  /// No description provided for @collectMethodBkash.
  ///
  /// In en, this message translates to:
  /// **'bKash'**
  String get collectMethodBkash;

  /// No description provided for @collectMethodNagad.
  ///
  /// In en, this message translates to:
  /// **'Nagad'**
  String get collectMethodNagad;

  /// No description provided for @collectMethodRocket.
  ///
  /// In en, this message translates to:
  /// **'Rocket'**
  String get collectMethodRocket;

  /// No description provided for @collectMethodBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get collectMethodBank;

  /// No description provided for @collectMethodOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get collectMethodOther;

  /// No description provided for @collectTxnId.
  ///
  /// In en, this message translates to:
  /// **'Transaction ID'**
  String get collectTxnId;

  /// No description provided for @collectTxnInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the transaction ID: bKash 10, Nagad/Rocket 8–12, others 8–20 letters and numbers'**
  String get collectTxnInvalid;

  /// No description provided for @collectPhysicalReceipt.
  ///
  /// In en, this message translates to:
  /// **'Paper receipt no. (optional)'**
  String get collectPhysicalReceipt;

  /// No description provided for @collectPayerName.
  ///
  /// In en, this message translates to:
  /// **'Paid by (if not the customer)'**
  String get collectPayerName;

  /// No description provided for @collectNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get collectNote;

  /// No description provided for @collectReviewCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get collectReviewCustomer;

  /// No description provided for @collectReviewPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get collectReviewPlan;

  /// No description provided for @collectReviewAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get collectReviewAmount;

  /// No description provided for @collectReviewMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get collectReviewMethod;

  /// No description provided for @collectReviewReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt no.'**
  String get collectReviewReceipt;

  /// No description provided for @collectGpsAccurate.
  ///
  /// In en, this message translates to:
  /// **'Location {meters} m accurate'**
  String collectGpsAccurate(String meters);

  /// No description provided for @collectGpsSearching.
  ///
  /// In en, this message translates to:
  /// **'Finding location…'**
  String get collectGpsSearching;

  /// No description provided for @collectGpsNone.
  ///
  /// In en, this message translates to:
  /// **'No location. It will be saved and flagged.'**
  String get collectGpsNone;

  /// No description provided for @collectGpsMock.
  ///
  /// In en, this message translates to:
  /// **'Fake location detected. It will be flagged.'**
  String get collectGpsMock;

  /// No description provided for @collectHoldToConfirm.
  ///
  /// In en, this message translates to:
  /// **'Hold to confirm'**
  String get collectHoldToConfirm;

  /// No description provided for @collectHoldHint.
  ///
  /// In en, this message translates to:
  /// **'Keep holding…'**
  String get collectHoldHint;

  /// No description provided for @collectSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Collection saved'**
  String get collectSuccessTitle;

  /// No description provided for @collectCashLimitBlocked.
  ///
  /// In en, this message translates to:
  /// **'Cash on hand is over your limit. Deposit cash before collecting more.'**
  String get collectCashLimitBlocked;

  /// No description provided for @collectNoReceipts.
  ///
  /// In en, this message translates to:
  /// **'No receipt numbers left. Connect to the internet once.'**
  String get collectNoReceipts;

  /// No description provided for @collectOfflineReceipt.
  ///
  /// In en, this message translates to:
  /// **'Offline receipt number used. It will be reviewed.'**
  String get collectOfflineReceipt;

  /// No description provided for @receiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Field receipt'**
  String get receiptTitle;

  /// No description provided for @receiptPendingErp.
  ///
  /// In en, this message translates to:
  /// **'Waiting to post in ERP'**
  String get receiptPendingErp;

  /// No description provided for @receiptCollector.
  ///
  /// In en, this message translates to:
  /// **'Collected by'**
  String get receiptCollector;

  /// No description provided for @receiptHotline.
  ///
  /// In en, this message translates to:
  /// **'Hotline'**
  String get receiptHotline;

  /// No description provided for @receiptInvoice.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get receiptInvoice;

  /// No description provided for @receiptInvoiceTotal.
  ///
  /// In en, this message translates to:
  /// **'Total bill'**
  String get receiptInvoiceTotal;

  /// No description provided for @receiptPaidToday.
  ///
  /// In en, this message translates to:
  /// **'Paid today'**
  String get receiptPaidToday;

  /// No description provided for @receiptRemainingAfter.
  ///
  /// In en, this message translates to:
  /// **'Due after this payment'**
  String get receiptRemainingAfter;

  /// No description provided for @receiptRemainingNote.
  ///
  /// In en, this message translates to:
  /// **'Field estimate · final when the ERP updates'**
  String get receiptRemainingNote;

  /// No description provided for @visitTitle.
  ///
  /// In en, this message translates to:
  /// **'Visit check-in'**
  String get visitTitle;

  /// No description provided for @visitOutcome.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get visitOutcome;

  /// No description provided for @visitOutcomePaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get visitOutcomePaid;

  /// No description provided for @visitOutcomePartial.
  ///
  /// In en, this message translates to:
  /// **'Paid part'**
  String get visitOutcomePartial;

  /// No description provided for @visitOutcomePromised.
  ///
  /// In en, this message translates to:
  /// **'Promised'**
  String get visitOutcomePromised;

  /// No description provided for @visitOutcomeNotHome.
  ///
  /// In en, this message translates to:
  /// **'Not at home'**
  String get visitOutcomeNotHome;

  /// No description provided for @visitOutcomeRefused.
  ///
  /// In en, this message translates to:
  /// **'Refused'**
  String get visitOutcomeRefused;

  /// No description provided for @visitOutcomeShifted.
  ///
  /// In en, this message translates to:
  /// **'Moved address'**
  String get visitOutcomeShifted;

  /// No description provided for @visitOutcomeDead.
  ///
  /// In en, this message translates to:
  /// **'Customer died'**
  String get visitOutcomeDead;

  /// No description provided for @visitOutcomeRunaway.
  ///
  /// In en, this message translates to:
  /// **'Runaway'**
  String get visitOutcomeRunaway;

  /// No description provided for @visitOutcomeReturn.
  ///
  /// In en, this message translates to:
  /// **'Wants to return product'**
  String get visitOutcomeReturn;

  /// No description provided for @visitOutcomeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get visitOutcomeOther;

  /// No description provided for @visitTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get visitTakePhoto;

  /// No description provided for @visitRetake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get visitRetake;

  /// No description provided for @visitPhotoAdded.
  ///
  /// In en, this message translates to:
  /// **'Photo added'**
  String get visitPhotoAdded;

  /// No description provided for @visitCameraOnly.
  ///
  /// In en, this message translates to:
  /// **'Camera only. The gallery cannot be used.'**
  String get visitCameraOnly;

  /// No description provided for @visitSaved.
  ///
  /// In en, this message translates to:
  /// **'Visit saved'**
  String get visitSaved;

  /// No description provided for @visitFar.
  ///
  /// In en, this message translates to:
  /// **'You are {distance} from the customer pin'**
  String visitFar(String distance);

  /// No description provided for @promiseTitle.
  ///
  /// In en, this message translates to:
  /// **'Promise to pay'**
  String get promiseTitle;

  /// No description provided for @promiseDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get promiseDate;

  /// No description provided for @promiseAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get promiseAmount;

  /// No description provided for @promiseToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get promiseToday;

  /// No description provided for @promiseTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get promiseTomorrow;

  /// No description provided for @promiseIn3.
  ///
  /// In en, this message translates to:
  /// **'In 3 days'**
  String get promiseIn3;

  /// No description provided for @promiseIn7.
  ///
  /// In en, this message translates to:
  /// **'In 7 days'**
  String get promiseIn7;

  /// No description provided for @promisePickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get promisePickDate;

  /// No description provided for @promiseReminder.
  ///
  /// In en, this message translates to:
  /// **'You will get a reminder at 9:00 AM that day.'**
  String get promiseReminder;

  /// No description provided for @promiseSaved.
  ///
  /// In en, this message translates to:
  /// **'Promise saved'**
  String get promiseSaved;

  /// No description provided for @noteTitle.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get noteTitle;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Write what happened…'**
  String get noteHint;

  /// No description provided for @noteCategory.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get noteCategory;

  /// No description provided for @noteCatGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get noteCatGeneral;

  /// No description provided for @noteCatAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get noteCatAddress;

  /// No description provided for @noteCatFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get noteCatFamily;

  /// No description provided for @noteCatPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get noteCatPayment;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get noteSaved;

  /// No description provided for @tagTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag as bad customer'**
  String get tagTitle;

  /// No description provided for @untagTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove tag'**
  String get untagTitle;

  /// No description provided for @tagReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get tagReason;

  /// No description provided for @tagReasonLongOverdue.
  ///
  /// In en, this message translates to:
  /// **'Long overdue'**
  String get tagReasonLongOverdue;

  /// No description provided for @tagReasonAbsconded.
  ///
  /// In en, this message translates to:
  /// **'Absconded'**
  String get tagReasonAbsconded;

  /// No description provided for @tagReasonRefuses.
  ///
  /// In en, this message translates to:
  /// **'Refuses to pay'**
  String get tagReasonRefuses;

  /// No description provided for @tagReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get tagReasonOther;

  /// No description provided for @tagReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Explain (at least 10 characters)'**
  String get tagReasonHint;

  /// No description provided for @tagSaved.
  ///
  /// In en, this message translates to:
  /// **'Tag saved · manager will review'**
  String get tagSaved;

  /// No description provided for @meTitle.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get meTitle;

  /// No description provided for @meAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get meAttendance;

  /// No description provided for @meCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get meCash;

  /// No description provided for @meHandovers.
  ///
  /// In en, this message translates to:
  /// **'Handovers'**
  String get meHandovers;

  /// No description provided for @meSyncCentre.
  ///
  /// In en, this message translates to:
  /// **'Sync centre'**
  String get meSyncCentre;

  /// No description provided for @meSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get meSettings;

  /// No description provided for @meLogout.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get meLogout;

  /// No description provided for @meInToday.
  ///
  /// In en, this message translates to:
  /// **'In {time}'**
  String meInToday(String time);

  /// No description provided for @meBreakTotal.
  ///
  /// In en, this message translates to:
  /// **'Break {duration}'**
  String meBreakTotal(String duration);

  /// No description provided for @meLate.
  ///
  /// In en, this message translates to:
  /// **'Late {minutes}'**
  String meLate(String minutes);

  /// No description provided for @cashOnHand.
  ///
  /// In en, this message translates to:
  /// **'On hand'**
  String get cashOnHand;

  /// No description provided for @cashLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit {amount}'**
  String cashLimit(String amount);

  /// No description provided for @cashDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit everything'**
  String get cashDeposit;

  /// No description provided for @cashDepositTitle.
  ///
  /// In en, this message translates to:
  /// **'Deposit everything in hand'**
  String get cashDepositTitle;

  /// No description provided for @cashDepositTo.
  ///
  /// In en, this message translates to:
  /// **'Deposited to'**
  String get cashDepositTo;

  /// No description provided for @cashDestCashier.
  ///
  /// In en, this message translates to:
  /// **'Branch cashier'**
  String get cashDestCashier;

  /// No description provided for @cashDestBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get cashDestBank;

  /// No description provided for @cashDestManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get cashDestManager;

  /// No description provided for @cashReference.
  ///
  /// In en, this message translates to:
  /// **'Reference / slip no.'**
  String get cashReference;

  /// No description provided for @cashDepositSaved.
  ///
  /// In en, this message translates to:
  /// **'Deposited · it goes to the ERP'**
  String get cashDepositSaved;

  /// No description provided for @cashDeposits.
  ///
  /// In en, this message translates to:
  /// **'Deposits'**
  String get cashDeposits;

  /// No description provided for @cashNoDeposits.
  ///
  /// In en, this message translates to:
  /// **'No deposits yet'**
  String get cashNoDeposits;

  /// No description provided for @cashTodayCash.
  ///
  /// In en, this message translates to:
  /// **'Cash today'**
  String get cashTodayCash;

  /// No description provided for @cashTodayMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile today'**
  String get cashTodayMobile;

  /// No description provided for @syncCentreTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync centre'**
  String get syncCentreTitle;

  /// No description provided for @syncLastSuccess.
  ///
  /// In en, this message translates to:
  /// **'Last synced {time}'**
  String syncLastSuccess(String time);

  /// No description provided for @syncNever.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncNever;

  /// No description provided for @syncOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest waiting item: {time}'**
  String syncOldest(String time);

  /// No description provided for @syncWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting to upload'**
  String get syncWaitingTitle;

  /// No description provided for @syncNothingWaiting.
  ///
  /// In en, this message translates to:
  /// **'Everything is uploaded'**
  String get syncNothingWaiting;

  /// No description provided for @syncProblemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get syncProblemsTitle;

  /// No description provided for @syncNoProblems.
  ///
  /// In en, this message translates to:
  /// **'No problems'**
  String get syncNoProblems;

  /// No description provided for @syncProblemManager.
  ///
  /// In en, this message translates to:
  /// **'Your manager has been notified.'**
  String get syncProblemManager;

  /// No description provided for @syncProblemMoneyHint.
  ///
  /// In en, this message translates to:
  /// **'Money items are never deleted. Contact your manager.'**
  String get syncProblemMoneyHint;

  /// No description provided for @syncEntityCollection.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get syncEntityCollection;

  /// No description provided for @syncEntityVisit.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get syncEntityVisit;

  /// No description provided for @syncEntityNote.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get syncEntityNote;

  /// No description provided for @syncEntityPromise.
  ///
  /// In en, this message translates to:
  /// **'Promises'**
  String get syncEntityPromise;

  /// No description provided for @syncEntityDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposits'**
  String get syncEntityDeposit;

  /// No description provided for @syncEntityAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get syncEntityAttendance;

  /// No description provided for @syncEntityTag.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get syncEntityTag;

  /// No description provided for @syncEntityOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get syncEntityOther;

  /// No description provided for @syncDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get syncDetails;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsDigits.
  ///
  /// In en, this message translates to:
  /// **'Numbers'**
  String get settingsDigits;

  /// No description provided for @settingsDigitsBn.
  ///
  /// In en, this message translates to:
  /// **'বাংলা ১২৩'**
  String get settingsDigitsBn;

  /// No description provided for @settingsDigitsEn.
  ///
  /// In en, this message translates to:
  /// **'English 123'**
  String get settingsDigitsEn;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice'**
  String get settingsPrivacy;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @logoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get logoutTitle;

  /// No description provided for @logoutBlocked.
  ///
  /// In en, this message translates to:
  /// **'{count, select, 1{1 item is not uploaded yet. Connect to the internet and sync first. Nothing will be deleted.} other{{count} items are not uploaded yet. Connect to the internet and sync first. Nothing will be deleted.}}'**
  String logoutBlocked(String count);

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'All data on this phone will be removed.'**
  String get logoutConfirm;

  /// No description provided for @handoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Handover'**
  String get handoverTitle;

  /// No description provided for @handoverFrom.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String handoverFrom(String name);

  /// No description provided for @handoverCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get handoverCustomers;

  /// No description provided for @handoverOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get handoverOutstanding;

  /// No description provided for @handoverOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get handoverOverdue;

  /// No description provided for @handoverOpenPromises.
  ///
  /// In en, this message translates to:
  /// **'Open promises'**
  String get handoverOpenPromises;

  /// No description provided for @handoverExpires.
  ///
  /// In en, this message translates to:
  /// **'Respond by {time}'**
  String handoverExpires(String time);

  /// No description provided for @handoverNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet is needed to accept or reject'**
  String get handoverNeedsInternet;

  /// No description provided for @handoverAccepted.
  ///
  /// In en, this message translates to:
  /// **'Handover accepted'**
  String get handoverAccepted;

  /// No description provided for @handoverRejected.
  ///
  /// In en, this message translates to:
  /// **'Handover rejected'**
  String get handoverRejected;

  /// No description provided for @handoverNone.
  ///
  /// In en, this message translates to:
  /// **'No handovers'**
  String get handoverNone;

  /// No description provided for @workInTitle.
  ///
  /// In en, this message translates to:
  /// **'Start your day'**
  String get workInTitle;

  /// No description provided for @workInBody.
  ///
  /// In en, this message translates to:
  /// **'Your location is recorded from now until you end work.'**
  String get workInBody;

  /// No description provided for @workOutTitle.
  ///
  /// In en, this message translates to:
  /// **'End of day'**
  String get workOutTitle;

  /// No description provided for @workOutUnsynced.
  ///
  /// In en, this message translates to:
  /// **'{count, select, 1{1 item not uploaded yet. It is safe on your phone and will upload when online.} other{{count} items not uploaded yet. They are safe on your phone and will upload when online.}}'**
  String workOutUnsynced(String count);

  /// No description provided for @workOutCollections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get workOutCollections;

  /// No description provided for @workOutCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get workOutCash;

  /// No description provided for @workOutMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get workOutMobile;

  /// No description provided for @workOutVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get workOutVisits;

  /// No description provided for @workOutPromises.
  ///
  /// In en, this message translates to:
  /// **'Promises made'**
  String get workOutPromises;

  /// No description provided for @attHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attHubTitle;

  /// No description provided for @attHubHistory.
  ///
  /// In en, this message translates to:
  /// **'Attendance history'**
  String get attHubHistory;

  /// No description provided for @attHubWorkTime.
  ///
  /// In en, this message translates to:
  /// **'Work time'**
  String get attHubWorkTime;

  /// No description provided for @attHubLateWarning.
  ///
  /// In en, this message translates to:
  /// **'Late by {minutes}'**
  String attHubLateWarning(String minutes);

  /// No description provided for @attHubOverBreak.
  ///
  /// In en, this message translates to:
  /// **'Break over by {minutes}'**
  String attHubOverBreak(String minutes);

  /// No description provided for @attHubOvertime.
  ///
  /// In en, this message translates to:
  /// **'Overtime {minutes}'**
  String attHubOvertime(String minutes);

  /// No description provided for @attHubOffDayWork.
  ///
  /// In en, this message translates to:
  /// **'Worked on a day off: {minutes}'**
  String attHubOffDayWork(String minutes);

  /// No description provided for @attHubNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No attendance history yet'**
  String get attHubNoHistory;

  /// No description provided for @attHubStatusOnDuty.
  ///
  /// In en, this message translates to:
  /// **'On duty'**
  String get attHubStatusOnDuty;

  /// No description provided for @attHubStatusOnBreak.
  ///
  /// In en, this message translates to:
  /// **'On break'**
  String get attHubStatusOnBreak;

  /// No description provided for @attHubStatusOffDuty.
  ///
  /// In en, this message translates to:
  /// **'Clocked out'**
  String get attHubStatusOffDuty;

  /// No description provided for @attHubStatusNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get attHubStatusNotStarted;

  /// No description provided for @attHubOut.
  ///
  /// In en, this message translates to:
  /// **'Out at {time}'**
  String attHubOut(String time);

  /// No description provided for @todayWorkBtn.
  ///
  /// In en, this message translates to:
  /// **'Today\'s work'**
  String get todayWorkBtn;

  /// No description provided for @performanceBtn.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get performanceBtn;

  /// No description provided for @attendanceBtn.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendanceBtn;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateTitle;

  /// No description provided for @updateBody.
  ///
  /// In en, this message translates to:
  /// **'A newer version is needed. Your saved work stays on the phone and will upload after the update.'**
  String get updateBody;

  /// No description provided for @updateButton.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateButton;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorGeneric;

  /// No description provided for @errorNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet required'**
  String get errorNeedsInternet;

  /// No description provided for @offlineSaved.
  ///
  /// In en, this message translates to:
  /// **'No internet — saved on phone'**
  String get offlineSaved;

  /// No description provided for @demoBanner.
  ///
  /// In en, this message translates to:
  /// **'Demo mode · sample data'**
  String get demoBanner;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @actionTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get actionTag;

  /// No description provided for @actionUntag.
  ///
  /// In en, this message translates to:
  /// **'Remove tag'**
  String get actionUntag;

  /// No description provided for @tagSeverity.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get tagSeverity;

  /// No description provided for @tagSeverityWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get tagSeverityWatch;

  /// No description provided for @tagSeverityBad.
  ///
  /// In en, this message translates to:
  /// **'Bad'**
  String get tagSeverityBad;

  /// No description provided for @tagSeverityLegal.
  ///
  /// In en, this message translates to:
  /// **'Legal action'**
  String get tagSeverityLegal;

  /// No description provided for @tagReasonBrokenPromise.
  ///
  /// In en, this message translates to:
  /// **'Broke promises again and again'**
  String get tagReasonBrokenPromise;

  /// No description provided for @tagReasonFraud.
  ///
  /// In en, this message translates to:
  /// **'Fraud suspected'**
  String get tagReasonFraud;

  /// No description provided for @tagReasonCleared.
  ///
  /// In en, this message translates to:
  /// **'Has paid up'**
  String get tagReasonCleared;

  /// No description provided for @tagReasonMistake.
  ///
  /// In en, this message translates to:
  /// **'Tagged by mistake'**
  String get tagReasonMistake;

  /// No description provided for @tagReasonTooShort.
  ///
  /// In en, this message translates to:
  /// **'Write at least 10 characters'**
  String get tagReasonTooShort;

  /// No description provided for @untagSaved.
  ///
  /// In en, this message translates to:
  /// **'Tag removal sent · manager will review'**
  String get untagSaved;

  /// No description provided for @tagPendingReview.
  ///
  /// In en, this message translates to:
  /// **'Waiting for manager review'**
  String get tagPendingReview;

  /// No description provided for @promiseCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel promise'**
  String get promiseCancel;

  /// No description provided for @promiseCancelled.
  ///
  /// In en, this message translates to:
  /// **'Promise cancelled'**
  String get promiseCancelled;

  /// No description provided for @promiseNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get promiseNote;

  /// No description provided for @promiseReplaces.
  ///
  /// In en, this message translates to:
  /// **'This replaces the current promise of {amount} on {date}.'**
  String promiseReplaces(String amount, String date);

  /// No description provided for @promiseStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get promiseStatusOpen;

  /// No description provided for @promiseStatusKept.
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get promiseStatusKept;

  /// No description provided for @promiseStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly kept'**
  String get promiseStatusPartial;

  /// No description provided for @promiseStatusBroken.
  ///
  /// In en, this message translates to:
  /// **'Broken'**
  String get promiseStatusBroken;

  /// No description provided for @promiseStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get promiseStatusCancelled;

  /// No description provided for @promiseStatusSuperseded.
  ///
  /// In en, this message translates to:
  /// **'Replaced'**
  String get promiseStatusSuperseded;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Promise today: {name}'**
  String reminderTitle(String name);

  /// No description provided for @reminderBody.
  ///
  /// In en, this message translates to:
  /// **'{amount} promised for today.'**
  String reminderBody(String amount);

  /// No description provided for @handoverReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Why are you rejecting? (at least 10 characters)'**
  String get handoverReasonHint;

  /// No description provided for @handoverReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String handoverReason(String reason);

  /// No description provided for @handoverStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you'**
  String get handoverStatusPending;

  /// No description provided for @handoverStatusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get handoverStatusAccepted;

  /// No description provided for @handoverStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get handoverStatusRejected;

  /// No description provided for @handoverStatusOther.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get handoverStatusOther;

  /// No description provided for @handoverOpenConflicts.
  ///
  /// In en, this message translates to:
  /// **'Open problems'**
  String get handoverOpenConflicts;

  /// No description provided for @syncProblemRejected.
  ///
  /// In en, this message translates to:
  /// **'Not accepted: {reason}'**
  String syncProblemRejected(String reason);

  /// No description provided for @syncProblemConflict.
  ///
  /// In en, this message translates to:
  /// **'Needs office check: {reason}'**
  String syncProblemConflict(String reason);

  /// No description provided for @syncWaitingSince.
  ///
  /// In en, this message translates to:
  /// **'{count} items · since {time}'**
  String syncWaitingSince(String count, String time);

  /// No description provided for @syncMediaTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos waiting'**
  String get syncMediaTitle;

  /// No description provided for @syncMediaCount.
  ///
  /// In en, this message translates to:
  /// **'{count, select, 1{1 photo} other{{count} photos}}'**
  String syncMediaCount(String count);

  /// No description provided for @syncRetryAll.
  ///
  /// In en, this message translates to:
  /// **'Retry problems'**
  String get syncRetryAll;

  /// No description provided for @syncBlockedUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Update the app to continue syncing'**
  String get syncBlockedUpgrade;

  /// No description provided for @settingsLanguageBn.
  ///
  /// In en, this message translates to:
  /// **'বাংলা'**
  String get settingsLanguageBn;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @meStaffCode.
  ///
  /// In en, this message translates to:
  /// **'Staff code {code}'**
  String meStaffCode(String code);

  /// No description provided for @meBranch.
  ///
  /// In en, this message translates to:
  /// **'{branch} branch'**
  String meBranch(String branch);

  /// No description provided for @logoutButton.
  ///
  /// In en, this message translates to:
  /// **'Sign out and remove data'**
  String get logoutButton;

  /// No description provided for @mapNoPins.
  ///
  /// In en, this message translates to:
  /// **'No customers with a map pin'**
  String get mapNoPins;

  /// No description provided for @mapTilesOffline.
  ///
  /// In en, this message translates to:
  /// **'Map needs internet · pins still shown'**
  String get mapTilesOffline;

  /// No description provided for @mapMyLocation.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get mapMyLocation;

  /// No description provided for @mapPinsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} on map'**
  String mapPinsCount(String count);

  /// No description provided for @mapAttribution.
  ///
  /// In en, this message translates to:
  /// **'Map data © OpenStreetMap contributors'**
  String get mapAttribution;

  /// No description provided for @todayNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get todayNotifications;

  /// No description provided for @todayProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s progress'**
  String get todayProgressTitle;

  /// No description provided for @todayNoTarget.
  ///
  /// In en, this message translates to:
  /// **'No target set'**
  String get todayNoTarget;

  /// No description provided for @todayMore.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String todayMore(String count);

  /// No description provided for @todayReceiptsLow.
  ///
  /// In en, this message translates to:
  /// **'Only {count} receipt numbers left. Connect to get more.'**
  String todayReceiptsLow(String count);

  /// No description provided for @actionMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get actionMore;

  /// No description provided for @callHowWasIt.
  ///
  /// In en, this message translates to:
  /// **'How did the call go?'**
  String get callHowWasIt;

  /// No description provided for @callConnected.
  ///
  /// In en, this message translates to:
  /// **'Talked'**
  String get callConnected;

  /// No description provided for @callNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get callNoAnswer;

  /// No description provided for @callBusy.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get callBusy;

  /// No description provided for @callSwitchedOff.
  ///
  /// In en, this message translates to:
  /// **'Phone off'**
  String get callSwitchedOff;

  /// No description provided for @callWrongNumber.
  ///
  /// In en, this message translates to:
  /// **'Wrong number'**
  String get callWrongNumber;

  /// No description provided for @callUnknown.
  ///
  /// In en, this message translates to:
  /// **'Called'**
  String get callUnknown;

  /// No description provided for @callSaved.
  ///
  /// In en, this message translates to:
  /// **'Call saved'**
  String get callSaved;

  /// No description provided for @timelineCall.
  ///
  /// In en, this message translates to:
  /// **'Call · {outcome}'**
  String timelineCall(String outcome);

  /// No description provided for @trackingNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'On duty · location shared'**
  String get trackingNotificationTitle;

  /// No description provided for @trackingNotificationText.
  ///
  /// In en, this message translates to:
  /// **'Stops when you end work.'**
  String get trackingNotificationText;

  /// No description provided for @trackingTitle.
  ///
  /// In en, this message translates to:
  /// **'Location tracking'**
  String get trackingTitle;

  /// No description provided for @trackingOn.
  ///
  /// In en, this message translates to:
  /// **'On · {provider}'**
  String trackingOn(String provider);

  /// No description provided for @trackingOff.
  ///
  /// In en, this message translates to:
  /// **'Off (only while on duty)'**
  String get trackingOff;

  /// No description provided for @trackingProviderFree.
  ///
  /// In en, this message translates to:
  /// **'standard'**
  String get trackingProviderFree;

  /// No description provided for @trackingProviderPaid.
  ///
  /// In en, this message translates to:
  /// **'premium'**
  String get trackingProviderPaid;

  /// No description provided for @trackingFallback.
  ///
  /// In en, this message translates to:
  /// **'Premium tracking is not in this app version; using standard.'**
  String get trackingFallback;

  /// No description provided for @trackingLastPoint.
  ///
  /// In en, this message translates to:
  /// **'Last point {time}'**
  String trackingLastPoint(String time);

  /// No description provided for @trackingPending.
  ///
  /// In en, this message translates to:
  /// **'{count, select, 1{1 point waiting} other{{count} points waiting}}'**
  String trackingPending(String count);

  /// No description provided for @oemGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery & Background Settings'**
  String get oemGuideTitle;

  /// No description provided for @oemGuideSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Some phones stop GPS when the screen turns off. Follow the steps for your phone brand to keep tracking on while on duty.'**
  String get oemGuideSubtitle;

  /// No description provided for @oemGuideDone.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get oemGuideDone;

  /// No description provided for @trackNotifReauth.
  ///
  /// In en, this message translates to:
  /// **'Live location can\'t be sent. Please open the app once.'**
  String get trackNotifReauth;

  /// No description provided for @trackHealthOff.
  ///
  /// In en, this message translates to:
  /// **'You are on duty, but live location is not running. Tap to fix.'**
  String get trackHealthOff;

  /// No description provided for @trackHealthAuth.
  ///
  /// In en, this message translates to:
  /// **'Live location was paused and is reconnecting. Keep the internet on.'**
  String get trackHealthAuth;

  /// No description provided for @trackHealthBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery saver may stop live location. Tap to allow.'**
  String get trackHealthBattery;

  /// No description provided for @trackSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Background location'**
  String get trackSetupTitle;

  /// No description provided for @trackSetupEntry.
  ///
  /// In en, this message translates to:
  /// **'Background setup'**
  String get trackSetupEntry;

  /// No description provided for @trackSetupWhy.
  ///
  /// In en, this message translates to:
  /// **'On duty, the office sees your live location even when the app is closed. Many phones stop apps to save battery, so please allow the settings below. Location is never collected off duty.'**
  String get trackSetupWhy;

  /// No description provided for @trackSetupBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'1. Turn off battery optimisation'**
  String get trackSetupBatteryTitle;

  /// No description provided for @trackSetupBatteryBody.
  ///
  /// In en, this message translates to:
  /// **'Let the app run in the background so the phone does not stop it. On the next screen tap “Allow”.'**
  String get trackSetupBatteryBody;

  /// No description provided for @trackSetupAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get trackSetupAllow;

  /// No description provided for @trackSetupAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get trackSetupAllowed;

  /// No description provided for @trackSetupNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Not allowed'**
  String get trackSetupNotAllowed;

  /// No description provided for @trackSetupUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get trackSetupUnknown;

  /// No description provided for @trackSetupAutostartTitle.
  ///
  /// In en, this message translates to:
  /// **'2. Allow autostart and background running'**
  String get trackSetupAutostartTitle;

  /// No description provided for @trackSetupAutostartBody.
  ///
  /// In en, this message translates to:
  /// **'Your phone: {brand}. Follow the steps below; “Open settings” goes straight to that screen where possible.'**
  String trackSetupAutostartBody(String brand);

  /// No description provided for @trackSetupOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get trackSetupOpenSettings;

  /// No description provided for @trackSetupOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the settings. Please follow the steps by hand.'**
  String get trackSetupOpenFailed;

  /// No description provided for @trackSetupAllBrands.
  ///
  /// In en, this message translates to:
  /// **'Steps for other phones'**
  String get trackSetupAllBrands;

  /// No description provided for @trackSetupStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'3. Right now'**
  String get trackSetupStatusTitle;

  /// No description provided for @trackSetupRunning.
  ///
  /// In en, this message translates to:
  /// **'Live location is running'**
  String get trackSetupRunning;

  /// No description provided for @trackSetupNotRunning.
  ///
  /// In en, this message translates to:
  /// **'On duty, but live location is not running'**
  String get trackSetupNotRunning;

  /// No description provided for @trackSetupOffDuty.
  ///
  /// In en, this message translates to:
  /// **'Off duty — location is not collected'**
  String get trackSetupOffDuty;

  /// No description provided for @trackSetupAuthFailed.
  ///
  /// In en, this message translates to:
  /// **'The server is not taking location; it fixes itself while the app is open'**
  String get trackSetupAuthFailed;

  /// No description provided for @oemGuideXiaomiName.
  ///
  /// In en, this message translates to:
  /// **'Xiaomi / Redmi / POCO (MIUI)'**
  String get oemGuideXiaomiName;

  /// No description provided for @oemGuideXiaomiStep1.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → Manage apps → [this app] → Battery saver → No restrictions'**
  String get oemGuideXiaomiStep1;

  /// No description provided for @oemGuideXiaomiStep2.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → Manage apps → [this app] → Autostart → turn ON'**
  String get oemGuideXiaomiStep2;

  /// No description provided for @oemGuideXiaomiStep3.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery & performance → App battery saver → find this app → No restrictions'**
  String get oemGuideXiaomiStep3;

  /// No description provided for @oemGuideSamsungName.
  ///
  /// In en, this message translates to:
  /// **'Samsung (One UI)'**
  String get oemGuideSamsungName;

  /// No description provided for @oemGuideSamsungStep1.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → [this app] → Battery → Unrestricted'**
  String get oemGuideSamsungStep1;

  /// No description provided for @oemGuideSamsungStep2.
  ///
  /// In en, this message translates to:
  /// **'Settings → Device care → Battery → App power management → Sleeping apps → remove this app'**
  String get oemGuideSamsungStep2;

  /// No description provided for @oemGuideSamsungStep3.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → [this app] → Mobile data → Allow background data usage'**
  String get oemGuideSamsungStep3;

  /// No description provided for @oemGuideOppoName.
  ///
  /// In en, this message translates to:
  /// **'Oppo / Realme (ColorOS)'**
  String get oemGuideOppoName;

  /// No description provided for @oemGuideOppoStep1.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → App power saving → find this app → turn OFF'**
  String get oemGuideOppoStep1;

  /// No description provided for @oemGuideOppoStep2.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → [this app] → Battery usage → Allow background activity'**
  String get oemGuideOppoStep2;

  /// No description provided for @oemGuideOppoStep3.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → More → App quick freeze → exclude this app'**
  String get oemGuideOppoStep3;

  /// No description provided for @oemGuideVivoName.
  ///
  /// In en, this message translates to:
  /// **'Vivo (Funtouch OS)'**
  String get oemGuideVivoName;

  /// No description provided for @oemGuideVivoStep1.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → Background app power management → turn OFF for this app'**
  String get oemGuideVivoStep1;

  /// No description provided for @oemGuideVivoStep2.
  ///
  /// In en, this message translates to:
  /// **'iManager → App Management → [this app] → Background run → Allow'**
  String get oemGuideVivoStep2;

  /// No description provided for @oemGuideVivoStep3.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → [this app] → Battery → Unrestricted'**
  String get oemGuideVivoStep3;

  /// No description provided for @oemGuideHuaweiName.
  ///
  /// In en, this message translates to:
  /// **'Huawei / Honor (EMUI / MagicUI)'**
  String get oemGuideHuaweiName;

  /// No description provided for @oemGuideHuaweiStep1.
  ///
  /// In en, this message translates to:
  /// **'Phone Manager → Launch manager → find this app → Manage manually'**
  String get oemGuideHuaweiStep1;

  /// No description provided for @oemGuideHuaweiStep2.
  ///
  /// In en, this message translates to:
  /// **'Turn on Auto-launch, Secondary launch, and Run in background'**
  String get oemGuideHuaweiStep2;

  /// No description provided for @oemGuideHuaweiStep3.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → App launch → find this app → Manage manually → allow all three'**
  String get oemGuideHuaweiStep3;

  /// No description provided for @oemGuideOneplusName.
  ///
  /// In en, this message translates to:
  /// **'OnePlus / Nothing (OxygenOS)'**
  String get oemGuideOneplusName;

  /// No description provided for @oemGuideOneplusStep1.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → [this app] → Battery → Allow background activity'**
  String get oemGuideOneplusStep1;

  /// No description provided for @oemGuideOneplusStep2.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → Battery optimization → All apps → [this app] → Don\'t optimize'**
  String get oemGuideOneplusStep2;

  /// No description provided for @oemGuideOtherName.
  ///
  /// In en, this message translates to:
  /// **'Other Android phones'**
  String get oemGuideOtherName;

  /// No description provided for @oemGuideOtherStep1.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → [this app] → Battery → Unrestricted (or Don\'t optimize)'**
  String get oemGuideOtherStep1;

  /// No description provided for @oemGuideOtherStep2.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → Battery optimization → find this app → Don\'t optimize'**
  String get oemGuideOtherStep2;

  /// No description provided for @visitSuggestTitle.
  ///
  /// In en, this message translates to:
  /// **'Near {name}?'**
  String visitSuggestTitle(String name);

  /// No description provided for @visitSuggestBody.
  ///
  /// In en, this message translates to:
  /// **'You have been here {minutes}. Record a visit?'**
  String visitSuggestBody(String minutes);

  /// No description provided for @visitSuggestNo.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get visitSuggestNo;

  /// No description provided for @visitSuggestYes.
  ///
  /// In en, this message translates to:
  /// **'Record visit'**
  String get visitSuggestYes;

  /// No description provided for @actionSetLocation.
  ///
  /// In en, this message translates to:
  /// **'Set location'**
  String get actionSetLocation;

  /// No description provided for @actionCorrectLocation.
  ///
  /// In en, this message translates to:
  /// **'Correct location'**
  String get actionCorrectLocation;

  /// No description provided for @pinIntro.
  ///
  /// In en, this message translates to:
  /// **'Move the map until the pin sits on the customer\'s door. Tap a spot to bring it under the pin.'**
  String get pinIntro;

  /// No description provided for @pinOutside.
  ///
  /// In en, this message translates to:
  /// **'This position is outside Bangladesh.'**
  String get pinOutside;

  /// No description provided for @pinNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Landmark, gate colour, floor…'**
  String get pinNoteHint;

  /// No description provided for @pinSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send for approval'**
  String get pinSubmit;

  /// No description provided for @pinSent.
  ///
  /// In en, this message translates to:
  /// **'Sent. The pin changes after a manager approves it.'**
  String get pinSent;

  /// No description provided for @pinPending.
  ///
  /// In en, this message translates to:
  /// **'New location sent · waiting for manager approval'**
  String get pinPending;

  /// No description provided for @pinFailed.
  ///
  /// In en, this message translates to:
  /// **'The server refused this location. Open the map and send it again.'**
  String get pinFailed;

  /// No description provided for @pinDistanceFromOld.
  ///
  /// In en, this message translates to:
  /// **'{distance} from the current pin'**
  String pinDistanceFromOld(String distance);

  /// No description provided for @pinMapLabel.
  ///
  /// In en, this message translates to:
  /// **'Map. Drag it to put the pin on the customer\'s door.'**
  String get pinMapLabel;

  /// No description provided for @pinAt.
  ///
  /// In en, this message translates to:
  /// **'Pin at'**
  String get pinAt;

  /// No description provided for @pinPhoneDistance.
  ///
  /// In en, this message translates to:
  /// **'You are {distance} from the pin'**
  String pinPhoneDistance(String distance);

  /// No description provided for @pinPhoneFar.
  ///
  /// In en, this message translates to:
  /// **'You are {distance} from the pin. Check it is the right house: the manager sees this distance.'**
  String pinPhoneFar(String distance);

  /// No description provided for @pinPhoneUnknown.
  ///
  /// In en, this message translates to:
  /// **'Your own location is not known yet.'**
  String get pinPhoneUnknown;

  /// No description provided for @pinPhoneMock.
  ///
  /// In en, this message translates to:
  /// **'Your phone reports a fake location, so a manager checks this pin.'**
  String get pinPhoneMock;

  /// No description provided for @pinWillApply.
  ///
  /// In en, this message translates to:
  /// **'This customer has no location yet: the pin is set as soon as it is sent.'**
  String get pinWillApply;

  /// No description provided for @pinWillApplyApprover.
  ///
  /// In en, this message translates to:
  /// **'You can approve pins: the pin is set as soon as it is sent.'**
  String get pinWillApplyApprover;

  /// No description provided for @pinNeedsManager.
  ///
  /// In en, this message translates to:
  /// **'A manager checks the new pin before it changes.'**
  String get pinNeedsManager;

  /// No description provided for @pinPhotoOptional.
  ///
  /// In en, this message translates to:
  /// **'Photo of the house or shop (optional)'**
  String get pinPhotoOptional;

  /// No description provided for @pinSubmitApply.
  ///
  /// In en, this message translates to:
  /// **'Set pin'**
  String get pinSubmitApply;

  /// No description provided for @pinSentApplied.
  ///
  /// In en, this message translates to:
  /// **'Saved. The pin is set as soon as it is sent.'**
  String get pinSentApplied;

  /// No description provided for @pinApplyWhenSent.
  ///
  /// In en, this message translates to:
  /// **'New location saved · it is set as soon as it is sent'**
  String get pinApplyWhenSent;

  /// No description provided for @pinTypeCoords.
  ///
  /// In en, this message translates to:
  /// **'Type or paste coordinates'**
  String get pinTypeCoords;

  /// No description provided for @pinTypeCoordsHelp.
  ///
  /// In en, this message translates to:
  /// **'For example 22.70123, 90.37011, or a map link'**
  String get pinTypeCoordsHelp;

  /// No description provided for @pinTypeCoordsError.
  ///
  /// In en, this message translates to:
  /// **'Could not read these coordinates.'**
  String get pinTypeCoordsError;

  /// No description provided for @pinGo.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get pinGo;

  /// No description provided for @mapNoPinCount.
  ///
  /// In en, this message translates to:
  /// **'{count} without location'**
  String mapNoPinCount(String count);

  /// No description provided for @mapNoPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Customers without location'**
  String get mapNoPinTitle;

  /// No description provided for @pinRejected.
  ///
  /// In en, this message translates to:
  /// **'Location not approved: {reason}. Tap to send a new one.'**
  String pinRejected(String reason);

  /// No description provided for @attendanceSelfieNeeded.
  ///
  /// In en, this message translates to:
  /// **'Attendance needs a photo of you. Tap again and take the photo.'**
  String get attendanceSelfieNeeded;

  /// No description provided for @attendanceSelfieHint.
  ///
  /// In en, this message translates to:
  /// **'The front camera opens to take your photo. Camera only.'**
  String get attendanceSelfieHint;

  /// No description provided for @mapViewMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get mapViewMap;

  /// No description provided for @mapViewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get mapViewList;

  /// No description provided for @mapFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get mapFilterClear;

  /// No description provided for @mapListEmpty.
  ///
  /// In en, this message translates to:
  /// **'No customers match these filters'**
  String get mapListEmpty;

  /// No description provided for @mapListNoFix.
  ///
  /// In en, this message translates to:
  /// **'No GPS yet · distances appear when the phone finds you'**
  String get mapListNoFix;

  /// No description provided for @coworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Co-work'**
  String get coworkTitle;

  /// No description provided for @coworkInviteFrom.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to work with you today'**
  String coworkInviteFrom(String name);

  /// No description provided for @coworkWith.
  ///
  /// In en, this message translates to:
  /// **'With: {names}'**
  String coworkWith(String names);

  /// No description provided for @coworkActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Working together today'**
  String get coworkActiveTitle;

  /// No description provided for @coworkYou.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String coworkYou(String name);

  /// No description provided for @coworkWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get coworkWaiting;

  /// No description provided for @coworkNoPartnerYet.
  ///
  /// In en, this message translates to:
  /// **'Visits count as co-work once someone accepts'**
  String get coworkNoPartnerYet;

  /// No description provided for @coworkVisitsToday.
  ///
  /// In en, this message translates to:
  /// **'{n} co-work visits'**
  String coworkVisitsToday(String n);

  /// No description provided for @coworkAdd.
  ///
  /// In en, this message translates to:
  /// **'Ask more'**
  String get coworkAdd;

  /// No description provided for @coworkLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get coworkLeave;

  /// No description provided for @coworkLeaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'After you leave, your next visits count as single visits. Earlier co-work visits stay as they are.'**
  String get coworkLeaveConfirm;

  /// No description provided for @coworkLeaveEndsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Only two of you are in the group, so it ends when you leave. Earlier co-work visits stay as they are.'**
  String get coworkLeaveEndsConfirm;

  /// No description provided for @coworkCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get coworkCancelRequest;

  /// No description provided for @coworkCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Nobody has accepted yet. The request is withdrawn for everyone you asked.'**
  String get coworkCancelConfirm;

  /// No description provided for @coworkCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled'**
  String get coworkCancelled;

  /// No description provided for @coworkStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Work with a colleague'**
  String get coworkStartTitle;

  /// No description provided for @coworkStartBody.
  ///
  /// In en, this message translates to:
  /// **'Visits made together count for everyone'**
  String get coworkStartBody;

  /// No description provided for @coworkNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Sending and answering need internet'**
  String get coworkNeedsInternet;

  /// No description provided for @coworkInviteSection.
  ///
  /// In en, this message translates to:
  /// **'Whom to ask?'**
  String get coworkInviteSection;

  /// No description provided for @coworkSeatsLeft.
  ///
  /// In en, this message translates to:
  /// **'You can ask {n} more'**
  String coworkSeatsLeft(String n);

  /// No description provided for @coworkFull.
  ///
  /// In en, this message translates to:
  /// **'The group is full'**
  String get coworkFull;

  /// No description provided for @coworkOnDuty.
  ///
  /// In en, this message translates to:
  /// **'On duty'**
  String get coworkOnDuty;

  /// No description provided for @coworkOffDuty.
  ///
  /// In en, this message translates to:
  /// **'Not on duty'**
  String get coworkOffDuty;

  /// No description provided for @coworkInOtherGroup.
  ///
  /// In en, this message translates to:
  /// **'In another group'**
  String get coworkInOtherGroup;

  /// No description provided for @coworkInThisGroup.
  ///
  /// In en, this message translates to:
  /// **'In this group'**
  String get coworkInThisGroup;

  /// No description provided for @coworkNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. which area you will cover'**
  String get coworkNoteHint;

  /// No description provided for @coworkSend.
  ///
  /// In en, this message translates to:
  /// **'Send request ({n})'**
  String coworkSend(String n);

  /// No description provided for @coworkSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get coworkSent;

  /// No description provided for @coworkJoined.
  ///
  /// In en, this message translates to:
  /// **'You joined the group'**
  String get coworkJoined;

  /// No description provided for @coworkDeclined.
  ///
  /// In en, this message translates to:
  /// **'You declined'**
  String get coworkDeclined;

  /// No description provided for @coworkLeft.
  ///
  /// In en, this message translates to:
  /// **'You left the group'**
  String get coworkLeft;

  /// No description provided for @coworkOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet. Try again when connected.'**
  String get coworkOffline;

  /// No description provided for @coworkErrAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'You are already in another group today. Leave it first.'**
  String get coworkErrAlreadyIn;

  /// No description provided for @coworkErrEnded.
  ///
  /// In en, this message translates to:
  /// **'This group has ended'**
  String get coworkErrEnded;

  /// No description provided for @coworkErrNotInvited.
  ///
  /// In en, this message translates to:
  /// **'This invitation is no longer open'**
  String get coworkErrNotInvited;

  /// No description provided for @coworkErrTooMany.
  ///
  /// In en, this message translates to:
  /// **'The group has reached its member limit'**
  String get coworkErrTooMany;

  /// No description provided for @coworkErrInvitee.
  ///
  /// In en, this message translates to:
  /// **'This colleague can\'t be asked'**
  String get coworkErrInvitee;

  /// No description provided for @coworkNoColleagues.
  ///
  /// In en, this message translates to:
  /// **'No colleagues in your branch to ask'**
  String get coworkNoColleagues;

  /// No description provided for @coworkVisitToggle.
  ///
  /// In en, this message translates to:
  /// **'Co-work visit'**
  String get coworkVisitToggle;

  /// No description provided for @coworkVisitWith.
  ///
  /// In en, this message translates to:
  /// **'With {names} · counts for everyone'**
  String coworkVisitWith(String names);

  /// No description provided for @coworkVisitSingle.
  ///
  /// In en, this message translates to:
  /// **'Off: a single visit, yours only'**
  String get coworkVisitSingle;

  /// No description provided for @coworkBadge.
  ///
  /// In en, this message translates to:
  /// **'Co-work'**
  String get coworkBadge;

  /// No description provided for @timelineCoworkWith.
  ///
  /// In en, this message translates to:
  /// **'with {names}'**
  String timelineCoworkWith(String names);

  /// No description provided for @timelineRecordedBy.
  ///
  /// In en, this message translates to:
  /// **'recorded by {name}'**
  String timelineRecordedBy(String name);

  /// No description provided for @todayVisitsJoint.
  ///
  /// In en, this message translates to:
  /// **'{n} co-work'**
  String todayVisitsJoint(String n);

  /// No description provided for @coworkAsked.
  ///
  /// In en, this message translates to:
  /// **'Asked'**
  String get coworkAsked;

  /// No description provided for @todayTargetMet.
  ///
  /// In en, this message translates to:
  /// **'Target met'**
  String get todayTargetMet;

  /// No description provided for @todayTargetPersonal.
  ///
  /// In en, this message translates to:
  /// **'My target'**
  String get todayTargetPersonal;

  /// No description provided for @todayOffDay.
  ///
  /// In en, this message translates to:
  /// **'Day off, no target today'**
  String get todayOffDay;

  /// No description provided for @todayVisitTarget.
  ///
  /// In en, this message translates to:
  /// **'Visit target'**
  String get todayVisitTarget;

  /// No description provided for @todayVisitTargetOf.
  ///
  /// In en, this message translates to:
  /// **'{done} / {target}'**
  String todayVisitTargetOf(String done, String target);

  /// No description provided for @perfTitle.
  ///
  /// In en, this message translates to:
  /// **'My performance'**
  String get perfTitle;

  /// No description provided for @perfMeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This month\'s collections, visits, target'**
  String get perfMeSubtitle;

  /// No description provided for @perfPrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get perfPrevMonth;

  /// No description provided for @perfNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get perfNextMonth;

  /// No description provided for @perfCachedAt.
  ///
  /// In en, this message translates to:
  /// **'No internet. Showing figures from {time}.'**
  String perfCachedAt(String time);

  /// No description provided for @perfCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected this month'**
  String get perfCollected;

  /// No description provided for @perfTargetToDate.
  ///
  /// In en, this message translates to:
  /// **'Target to date {toDate} · whole month {month}'**
  String perfTargetToDate(String toDate, String month);

  /// No description provided for @perfPosted.
  ///
  /// In en, this message translates to:
  /// **'Posted in ERP'**
  String get perfPosted;

  /// No description provided for @perfPendingErp.
  ///
  /// In en, this message translates to:
  /// **'Pending in ERP'**
  String get perfPendingErp;

  /// No description provided for @perfVisitCredit.
  ///
  /// In en, this message translates to:
  /// **'Visit credit (against target to date)'**
  String get perfVisitCredit;

  /// No description provided for @perfSoloVisits.
  ///
  /// In en, this message translates to:
  /// **'Single visits'**
  String get perfSoloVisits;

  /// No description provided for @perfCoWorkVisits.
  ///
  /// In en, this message translates to:
  /// **'Co-work visits'**
  String get perfCoWorkVisits;

  /// No description provided for @perfPromisesKept.
  ///
  /// In en, this message translates to:
  /// **'Promises kept'**
  String get perfPromisesKept;

  /// No description provided for @perfOf.
  ///
  /// In en, this message translates to:
  /// **'{a}/{b}'**
  String perfOf(String a, String b);

  /// No description provided for @perfPresentDays.
  ///
  /// In en, this message translates to:
  /// **'Days present'**
  String get perfPresentDays;

  /// No description provided for @perfLateDays.
  ///
  /// In en, this message translates to:
  /// **'Late days'**
  String get perfLateDays;

  /// No description provided for @perfRank.
  ///
  /// In en, this message translates to:
  /// **'Your place in the branch: {rank} of {of}'**
  String perfRank(String rank, String of);

  /// No description provided for @perfRankBy.
  ///
  /// In en, this message translates to:
  /// **'By collections · see leaderboard'**
  String get perfRankBy;

  /// No description provided for @perfDaily.
  ///
  /// In en, this message translates to:
  /// **'Collections by day'**
  String get perfDaily;

  /// No description provided for @perfLegendCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get perfLegendCollected;

  /// No description provided for @perfLegendMet.
  ///
  /// In en, this message translates to:
  /// **'Target met'**
  String get perfLegendMet;

  /// No description provided for @perfLegendTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get perfLegendTarget;

  /// No description provided for @perfDailySemantics.
  ///
  /// In en, this message translates to:
  /// **'Daily collections chart for this month, total {total}'**
  String perfDailySemantics(String total);

  /// No description provided for @reportOffline.
  ///
  /// In en, this message translates to:
  /// **'Needs internet. Try again when connected.'**
  String get reportOffline;

  /// No description provided for @leaderboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboardTitle;

  /// No description provided for @leaderboardHidden.
  ///
  /// In en, this message translates to:
  /// **'The leaderboard is off'**
  String get leaderboardHidden;

  /// No description provided for @leaderboardHiddenBody.
  ///
  /// In en, this message translates to:
  /// **'It shows here when the office turns it on'**
  String get leaderboardHiddenBody;

  /// No description provided for @leaderToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get leaderToday;

  /// No description provided for @leaderMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get leaderMonth;

  /// No description provided for @leaderMetricCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get leaderMetricCollected;

  /// No description provided for @leaderMetricVisits.
  ///
  /// In en, this message translates to:
  /// **'Visit credit'**
  String get leaderMetricVisits;

  /// No description provided for @leaderMetricPromises.
  ///
  /// In en, this message translates to:
  /// **'Promises kept'**
  String get leaderMetricPromises;

  /// No description provided for @leaderMetricTarget.
  ///
  /// In en, this message translates to:
  /// **'Target achieved'**
  String get leaderMetricTarget;

  /// No description provided for @leaderNotRanked.
  ///
  /// In en, this message translates to:
  /// **'Not ranked (too few days present)'**
  String get leaderNotRanked;

  /// No description provided for @leaderNotRankedMe.
  ///
  /// In en, this message translates to:
  /// **'You have too few days present in this period to be ranked'**
  String get leaderNotRankedMe;

  /// No description provided for @leaderFootnote.
  ///
  /// In en, this message translates to:
  /// **'Collected counts money taken in the field (posted and pending in ERP). Co-work visits add to everyone\'s credit.'**
  String get leaderFootnote;

  /// No description provided for @noticesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notices'**
  String get noticesTitle;

  /// No description provided for @noticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Notice'**
  String get noticeTitle;

  /// No description provided for @noticesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notices'**
  String get noticesEmpty;

  /// No description provided for @noticesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Notices from the office show here'**
  String get noticesEmptyBody;

  /// No description provided for @noticeRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get noticeRead;

  /// No description provided for @noticeMustRead.
  ///
  /// In en, this message translates to:
  /// **'Confirm reading'**
  String get noticeMustRead;

  /// No description provided for @noticeUnread.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get noticeUnread;

  /// No description provided for @noticeFrom.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String noticeFrom(String name);

  /// No description provided for @noticeMarkRead.
  ///
  /// In en, this message translates to:
  /// **'I have read it'**
  String get noticeMarkRead;

  /// No description provided for @noticeThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks, the office will see it'**
  String get noticeThanks;

  /// No description provided for @noticeReadAt.
  ///
  /// In en, this message translates to:
  /// **'Read at {time}'**
  String noticeReadAt(String time);

  /// No description provided for @noticeReadQueued.
  ///
  /// In en, this message translates to:
  /// **'Read at {time} · reaches the office when online'**
  String noticeReadQueued(String time);

  /// No description provided for @noticeReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not be sent to the office. See the sync centre.'**
  String get noticeReadFailed;

  /// No description provided for @todayNoticeOne.
  ///
  /// In en, this message translates to:
  /// **'New notice: {title}'**
  String todayNoticeOne(String title);

  /// No description provided for @todayNoticeMany.
  ///
  /// In en, this message translates to:
  /// **'{n} notices to read and confirm'**
  String todayNoticeMany(String n);

  /// No description provided for @noticesUnreadCount.
  ///
  /// In en, this message translates to:
  /// **'{n} new'**
  String noticesUnreadCount(String n);

  /// No description provided for @noticesAllRead.
  ///
  /// In en, this message translates to:
  /// **'All read'**
  String get noticesAllRead;

  /// No description provided for @leaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveTitle;

  /// No description provided for @leaveMeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask for leave and see the answer'**
  String get leaveMeSubtitle;

  /// No description provided for @leaveNew.
  ///
  /// In en, this message translates to:
  /// **'Ask for leave'**
  String get leaveNew;

  /// No description provided for @leaveTypeCasual.
  ///
  /// In en, this message translates to:
  /// **'Casual'**
  String get leaveTypeCasual;

  /// No description provided for @leaveTypeSick.
  ///
  /// In en, this message translates to:
  /// **'Sick'**
  String get leaveTypeSick;

  /// No description provided for @leaveTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get leaveTypeOther;

  /// No description provided for @leavePending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get leavePending;

  /// No description provided for @leaveApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get leaveApproved;

  /// No description provided for @leaveRejected.
  ///
  /// In en, this message translates to:
  /// **'Not approved'**
  String get leaveRejected;

  /// No description provided for @leaveCancelled.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get leaveCancelled;

  /// No description provided for @leaveCancelDone.
  ///
  /// In en, this message translates to:
  /// **'Request withdrawn'**
  String get leaveCancelDone;

  /// No description provided for @leaveDays.
  ///
  /// In en, this message translates to:
  /// **'{n, select, 1{1 day} other{{n} days}}'**
  String leaveDays(String n);

  /// No description provided for @leaveTotalDays.
  ///
  /// In en, this message translates to:
  /// **'{n} days in total'**
  String leaveTotalDays(String n);

  /// No description provided for @leaveAskedAt.
  ///
  /// In en, this message translates to:
  /// **'Asked {time}'**
  String leaveAskedAt(String time);

  /// No description provided for @leaveManagerSaid.
  ///
  /// In en, this message translates to:
  /// **'Manager: {reason}'**
  String leaveManagerSaid(String reason);

  /// No description provided for @leaveCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get leaveCancelAction;

  /// No description provided for @leaveCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw this request?'**
  String get leaveCancelTitle;

  /// No description provided for @leaveCancelBody.
  ///
  /// In en, this message translates to:
  /// **'The request for {from} – {to} will be withdrawn. You can ask again if needed.'**
  String leaveCancelBody(String from, String to);

  /// No description provided for @leaveCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Yes, withdraw'**
  String get leaveCancelConfirm;

  /// No description provided for @leaveEmpty.
  ///
  /// In en, this message translates to:
  /// **'No leave requests'**
  String get leaveEmpty;

  /// No description provided for @leaveEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the button below to ask'**
  String get leaveEmptyBody;

  /// No description provided for @leaveCachedAt.
  ///
  /// In en, this message translates to:
  /// **'Offline · showing what the phone had at {time}'**
  String leaveCachedAt(String time);

  /// No description provided for @leaveNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Needs internet. Try again when connected.'**
  String get leaveNeedsInternet;

  /// No description provided for @leaveType.
  ///
  /// In en, this message translates to:
  /// **'Type of leave'**
  String get leaveType;

  /// No description provided for @leaveFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get leaveFrom;

  /// No description provided for @leaveTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get leaveTo;

  /// No description provided for @leaveReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get leaveReason;

  /// No description provided for @leaveReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. sister\'s wedding'**
  String get leaveReasonHint;

  /// No description provided for @leaveOnlineNote.
  ///
  /// In en, this message translates to:
  /// **'Sending needs internet. The manager\'s answer shows here.'**
  String get leaveOnlineNote;

  /// No description provided for @leaveSend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get leaveSend;

  /// No description provided for @leaveSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get leaveSent;

  /// No description provided for @leaveErrToBeforeFrom.
  ///
  /// In en, this message translates to:
  /// **'The end date cannot be before the start'**
  String get leaveErrToBeforeFrom;

  /// No description provided for @leaveErrTooLong.
  ///
  /// In en, this message translates to:
  /// **'At most 31 days in one request'**
  String get leaveErrTooLong;

  /// No description provided for @leaveErrOverlaps.
  ///
  /// In en, this message translates to:
  /// **'You already have a request for some of these days'**
  String get leaveErrOverlaps;

  /// No description provided for @leaveErrDecided.
  ///
  /// In en, this message translates to:
  /// **'The manager has already decided'**
  String get leaveErrDecided;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Holidays and shift'**
  String get calendarTitle;

  /// No description provided for @calendarMeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Holidays, weekly off and duty hours'**
  String get calendarMeSubtitle;

  /// No description provided for @calendarMyShift.
  ///
  /// In en, this message translates to:
  /// **'My shift'**
  String get calendarMyShift;

  /// No description provided for @calendarDefaultShift.
  ///
  /// In en, this message translates to:
  /// **'Branch default shift'**
  String get calendarDefaultShift;

  /// No description provided for @calendarShiftHours.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String calendarShiftHours(String start, String end);

  /// No description provided for @calendarWeeklyOff.
  ///
  /// In en, this message translates to:
  /// **'Weekly off: {days}'**
  String calendarWeeklyOff(String days);

  /// No description provided for @calendarNoWeeklyOff.
  ///
  /// In en, this message translates to:
  /// **'No weekly off'**
  String get calendarNoWeeklyOff;

  /// No description provided for @calendarLateGrace.
  ///
  /// In en, this message translates to:
  /// **'Late after {grace} · break {brk}'**
  String calendarLateGrace(String grace, String brk);

  /// No description provided for @calendarMyLeave.
  ///
  /// In en, this message translates to:
  /// **'My approved leave'**
  String get calendarMyLeave;

  /// No description provided for @calendarHolidays.
  ///
  /// In en, this message translates to:
  /// **'Holidays'**
  String get calendarHolidays;

  /// No description provided for @calendarNoHolidays.
  ///
  /// In en, this message translates to:
  /// **'No holidays entered for this year'**
  String get calendarNoHolidays;

  /// No description provided for @calendarNoHolidaysBody.
  ///
  /// In en, this message translates to:
  /// **'They show here once the office adds them'**
  String get calendarNoHolidaysBody;

  /// No description provided for @calendarNational.
  ///
  /// In en, this message translates to:
  /// **'National'**
  String get calendarNational;

  /// No description provided for @calendarBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get calendarBranch;

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get weekdaySun;

  /// No description provided for @weekdayMon.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get weekdaySat;

  /// No description provided for @timelineGuarantorCall.
  ///
  /// In en, this message translates to:
  /// **'Guarantor call · {outcome}'**
  String timelineGuarantorCall(String outcome);

  /// No description provided for @guarantorNoName.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get guarantorNoName;

  /// No description provided for @guarantorCall.
  ///
  /// In en, this message translates to:
  /// **'Call the guarantor'**
  String get guarantorCall;

  /// No description provided for @guarantorCallShort.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get guarantorCallShort;

  /// No description provided for @guarantorNoPhone.
  ///
  /// In en, this message translates to:
  /// **'No phone number'**
  String get guarantorNoPhone;

  /// No description provided for @planCreditSale.
  ///
  /// In en, this message translates to:
  /// **'Credit sale'**
  String get planCreditSale;

  /// No description provided for @planPayBy.
  ///
  /// In en, this message translates to:
  /// **'Pay by {date}'**
  String planPayBy(String date);

  /// No description provided for @planReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned in the ERP · not collectable'**
  String get planReturned;

  /// No description provided for @planCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled in the ERP · not collectable'**
  String get planCancelled;

  /// No description provided for @planFreqMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get planFreqMonthly;

  /// No description provided for @planFreqWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get planFreqWeekly;

  /// No description provided for @planFreqDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get planFreqDaily;

  /// No description provided for @planFreqEveryNDays.
  ///
  /// In en, this message translates to:
  /// **'Every {n} days'**
  String planFreqEveryNDays(String n);

  /// No description provided for @planFreqCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom dates'**
  String get planFreqCustom;

  /// No description provided for @planProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get planProducts;

  /// No description provided for @planSerials.
  ///
  /// In en, this message translates to:
  /// **'Serial: {list}'**
  String planSerials(String list);

  /// No description provided for @planGuarantor.
  ///
  /// In en, this message translates to:
  /// **'Guarantor for this plan'**
  String get planGuarantor;

  /// No description provided for @planWrittenOff.
  ///
  /// In en, this message translates to:
  /// **'Written off {amount}'**
  String planWrittenOff(String amount);

  /// No description provided for @scheduleLateFee.
  ///
  /// In en, this message translates to:
  /// **'incl. late fee {amount}'**
  String scheduleLateFee(String amount);

  /// No description provided for @scheduleLinePaidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid on {date}'**
  String scheduleLinePaidOn(String date);

  /// No description provided for @scheduleDaysLate.
  ///
  /// In en, this message translates to:
  /// **'{days} days late'**
  String scheduleDaysLate(String days);

  /// No description provided for @scheduleMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get scheduleMissed;

  /// No description provided for @scheduleLinePayments.
  ///
  /// In en, this message translates to:
  /// **'Payments for installment {seq}'**
  String scheduleLinePayments(String seq);

  /// No description provided for @scheduleReceiptNo.
  ///
  /// In en, this message translates to:
  /// **'Receipt {no}'**
  String scheduleReceiptNo(String no);

  /// No description provided for @schedulePaidOf.
  ///
  /// In en, this message translates to:
  /// **'Paid {paid} · left {left}'**
  String schedulePaidOf(String paid, String left);

  /// No description provided for @planTotal.
  ///
  /// In en, this message translates to:
  /// **'Invoice total'**
  String get planTotal;

  /// No description provided for @planPaidSoFar.
  ///
  /// In en, this message translates to:
  /// **'Paid so far'**
  String get planPaidSoFar;

  /// No description provided for @planLeft.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get planLeft;

  /// No description provided for @planRemainingInstallments.
  ///
  /// In en, this message translates to:
  /// **'{n} remaining'**
  String planRemainingInstallments(String n);

  /// No description provided for @planInvoiceDate.
  ///
  /// In en, this message translates to:
  /// **'Invoice {date}'**
  String planInvoiceDate(String date);

  /// No description provided for @planExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String planExpiry(String date);

  /// No description provided for @planNextInstallment.
  ///
  /// In en, this message translates to:
  /// **'Next installment {date} · {amount}'**
  String planNextInstallment(String date, String amount);

  /// No description provided for @planMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed {n} · {amount}'**
  String planMissed(String n, String amount);

  /// No description provided for @phoneErpPrimary.
  ///
  /// In en, this message translates to:
  /// **'ERP'**
  String get phoneErpPrimary;

  /// No description provided for @phoneAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get phoneAdded;

  /// No description provided for @phoneAddNumber.
  ///
  /// In en, this message translates to:
  /// **'Add number'**
  String get phoneAddNumber;

  /// No description provided for @phoneAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add phone numbers'**
  String get phoneAddTitle;

  /// No description provided for @phoneAddHint.
  ///
  /// In en, this message translates to:
  /// **'You can add several numbers at once. The ERP number stays as it is.'**
  String get phoneAddHint;

  /// No description provided for @phoneNumberN.
  ///
  /// In en, this message translates to:
  /// **'Number {n}'**
  String phoneNumberN(String n);

  /// No description provided for @phoneWhose.
  ///
  /// In en, this message translates to:
  /// **'Whose number'**
  String get phoneWhose;

  /// No description provided for @phoneWhoseHint.
  ///
  /// In en, this message translates to:
  /// **'wife, shop, son'**
  String get phoneWhoseHint;

  /// No description provided for @phoneDropRow.
  ///
  /// In en, this message translates to:
  /// **'Drop number {n}'**
  String phoneDropRow(String n);

  /// No description provided for @phoneAnother.
  ///
  /// In en, this message translates to:
  /// **'Another number'**
  String get phoneAnother;

  /// No description provided for @phoneErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a Bangladesh mobile number (01XXXXXXXXX)'**
  String get phoneErrInvalid;

  /// No description provided for @phoneErrDuplicate.
  ///
  /// In en, this message translates to:
  /// **'The customer already has this number'**
  String get phoneErrDuplicate;

  /// No description provided for @phoneErrRepeated.
  ///
  /// In en, this message translates to:
  /// **'This number is typed twice'**
  String get phoneErrRepeated;

  /// No description provided for @phoneErrEmpty.
  ///
  /// In en, this message translates to:
  /// **'Type at least one number'**
  String get phoneErrEmpty;

  /// No description provided for @phoneKeptHere.
  ///
  /// In en, this message translates to:
  /// **'These numbers stay in the field system. They are not sent to the ERP.'**
  String get phoneKeptHere;

  /// No description provided for @phoneSave.
  ///
  /// In en, this message translates to:
  /// **'Save numbers'**
  String get phoneSave;

  /// No description provided for @phoneSavedN.
  ///
  /// In en, this message translates to:
  /// **'Numbers added: {n}'**
  String phoneSavedN(String n);

  /// No description provided for @phonePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be sent to the server'**
  String get phonePending;

  /// No description provided for @phoneRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove number'**
  String get phoneRemove;

  /// No description provided for @phoneRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this number?'**
  String get phoneRemoveTitle;

  /// No description provided for @phoneRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'{number} will be removed from the customer. Only numbers added in the field can be removed; the office\'s numbers stay.'**
  String phoneRemoveBody(String number);

  /// No description provided for @phoneRemoved.
  ///
  /// In en, this message translates to:
  /// **'Number removed'**
  String get phoneRemoved;

  /// No description provided for @phoneRemoveOffline.
  ///
  /// In en, this message translates to:
  /// **'Internet is needed to remove a number. Try again when online.'**
  String get phoneRemoveOffline;

  /// No description provided for @phoneRemoveNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This number cannot be removed.'**
  String get phoneRemoveNotAllowed;

  /// No description provided for @phoneRequestChange.
  ///
  /// In en, this message translates to:
  /// **'Request change'**
  String get phoneRequestChange;

  /// No description provided for @phoneEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit number'**
  String get phoneEdit;

  /// No description provided for @phoneEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit this number'**
  String get phoneEditTitle;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phoneNumber;

  /// No description provided for @phoneEditSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get phoneEditSave;

  /// No description provided for @phoneEdited.
  ///
  /// In en, this message translates to:
  /// **'Number changed'**
  String get phoneEdited;

  /// No description provided for @phoneErpReadOnly.
  ///
  /// In en, this message translates to:
  /// **'ERP numbers cannot be changed from the app.'**
  String get phoneErpReadOnly;

  /// No description provided for @receiptView.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receiptView;

  /// No description provided for @receiptOpenCustomer.
  ///
  /// In en, this message translates to:
  /// **'Open customer'**
  String get receiptOpenCustomer;

  /// No description provided for @receiptNotOnPhone.
  ///
  /// In en, this message translates to:
  /// **'This receipt is not on this phone'**
  String get receiptNotOnPhone;

  /// No description provided for @cashInHandOpen.
  ///
  /// In en, this message translates to:
  /// **'Which collections is this cash from?'**
  String get cashInHandOpen;

  /// No description provided for @cashInHandTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash on hand, by collection'**
  String get cashInHandTitle;

  /// No description provided for @cashInHandInvoice.
  ///
  /// In en, this message translates to:
  /// **'Invoice {no}'**
  String cashInHandInvoice(String no);

  /// No description provided for @cashInHandPartOf.
  ///
  /// In en, this message translates to:
  /// **'left of {amount}'**
  String cashInHandPartOf(String amount);

  /// No description provided for @cashInHandPendingDeposits.
  ///
  /// In en, this message translates to:
  /// **'{amount} handed in by earlier deposits'**
  String cashInHandPendingDeposits(String amount);

  /// No description provided for @cashInHandUnsent.
  ///
  /// In en, this message translates to:
  /// **'Some collections on this phone have not reached the server yet; they are counted in your cash on hand and will go when there is a network.'**
  String get cashInHandUnsent;

  /// No description provided for @cashInHandEmpty.
  ///
  /// In en, this message translates to:
  /// **'No cash on hand.'**
  String get cashInHandEmpty;

  /// No description provided for @cashInHandMore.
  ///
  /// In en, this message translates to:
  /// **'{n} older collections are not listed; the total above includes them.'**
  String cashInHandMore(String n);

  /// No description provided for @cashInHandHow.
  ///
  /// In en, this message translates to:
  /// **'A deposit hands in all the cash and every mobile or bank collection you hold at once, and they then go to the ERP. Until you deposit, each line can be changed or deleted; after it, nothing can. Tap a line to open the customer.'**
  String get cashInHandHow;

  /// No description provided for @cashActionEdit.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get cashActionEdit;

  /// No description provided for @cashActionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cashActionDelete;

  /// No description provided for @cashEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Change this collection'**
  String get cashEditTitle;

  /// No description provided for @cashEditAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (৳)'**
  String get cashEditAmount;

  /// No description provided for @cashEditNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get cashEditNote;

  /// No description provided for @cashEditPayer.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get cashEditPayer;

  /// No description provided for @cashEditSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get cashEditSave;

  /// No description provided for @cashDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this collection?'**
  String get cashDeleteTitle;

  /// No description provided for @cashDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'{amount} from {customer} will be removed from your cash in hand. The receipt number stays used and the line stays in the history as deleted.'**
  String cashDeleteBody(String amount, String customer);

  /// No description provided for @cashDeleteReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get cashDeleteReason;

  /// No description provided for @cashDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cashDeleteConfirm;

  /// No description provided for @cashActionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get cashActionDone;

  /// No description provided for @cashActionOffline.
  ///
  /// In en, this message translates to:
  /// **'This needs internet. Try again when you are online.'**
  String get cashActionOffline;

  /// No description provided for @cashActionCovered.
  ///
  /// In en, this message translates to:
  /// **'This collection is already deposited, so it cannot be changed or deleted.'**
  String get cashActionCovered;

  /// No description provided for @cashActionNotEditable.
  ///
  /// In en, this message translates to:
  /// **'This collection is already with the ERP and cannot be changed here. Ask the office.'**
  String get cashActionNotEditable;

  /// No description provided for @cashActionPosted.
  ///
  /// In en, this message translates to:
  /// **'This collection is already posted to the ERP. Ask the office.'**
  String get cashActionPosted;

  /// No description provided for @cashActionBusy.
  ///
  /// In en, this message translates to:
  /// **'It is being sent to the ERP right now. Try again in a minute.'**
  String get cashActionBusy;

  /// No description provided for @cashActionNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'You cannot change this collection.'**
  String get cashActionNotAllowed;

  /// No description provided for @cashActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not do it. Try again.'**
  String get cashActionFailed;

  /// No description provided for @collectionEditedWas.
  ///
  /// In en, this message translates to:
  /// **'edited · was {amount}'**
  String collectionEditedWas(String amount);

  /// No description provided for @collectionDeletedTag.
  ///
  /// In en, this message translates to:
  /// **'deleted'**
  String get collectionDeletedTag;

  /// No description provided for @cashInHandOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet — showing what this phone holds. A deposit needs the internet.'**
  String get cashInHandOffline;

  /// No description provided for @cashInHandServerFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not get the server\'s list — showing what this phone holds.'**
  String get cashInHandServerFailed;

  /// No description provided for @boardTabCollection.
  ///
  /// In en, this message translates to:
  /// **'Collection board'**
  String get boardTabCollection;

  /// No description provided for @boardTabBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch ranking'**
  String get boardTabBranch;

  /// No description provided for @boardAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get boardAllTime;

  /// No description provided for @boardMyRank.
  ///
  /// In en, this message translates to:
  /// **'You are {rank} of {of} · verified {amount}'**
  String boardMyRank(String rank, String of, String amount);

  /// No description provided for @boardNotRankedMe.
  ///
  /// In en, this message translates to:
  /// **'Nothing of yours is verified in this period yet.'**
  String get boardNotRankedMe;

  /// No description provided for @boardCount.
  ///
  /// In en, this message translates to:
  /// **'{n, select, 1{1 collection} other{{n} collections}}'**
  String boardCount(String n);

  /// No description provided for @boardRoleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get boardRoleManager;

  /// No description provided for @boardRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get boardRoleAdmin;

  /// No description provided for @boardRoleOffice.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get boardRoleOffice;

  /// No description provided for @boardNoPosted.
  ///
  /// In en, this message translates to:
  /// **'Nothing verified yet'**
  String get boardNoPosted;

  /// No description provided for @boardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nobody has a verified collection in this period yet.'**
  String get boardEmpty;

  /// No description provided for @boardFootnoteAll.
  ///
  /// In en, this message translates to:
  /// **'Only collections the ERP has accepted are counted; money still waiting for the ERP is not. Every branch is on this board.'**
  String get boardFootnoteAll;

  /// No description provided for @boardFootnoteBranch.
  ///
  /// In en, this message translates to:
  /// **'Only collections the ERP has accepted are counted; money still waiting for the ERP is not. This board shows your branch.'**
  String get boardFootnoteBranch;

  /// No description provided for @boardCrown.
  ///
  /// In en, this message translates to:
  /// **'First place'**
  String get boardCrown;

  /// No description provided for @alertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get alertsTitle;

  /// No description provided for @alertsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting for you'**
  String get alertsEmptyTitle;

  /// No description provided for @alertsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Promises due today, new tasks, co-work requests and notices from the office show here.'**
  String get alertsEmptyBody;

  /// No description provided for @alertPromiseToday.
  ///
  /// In en, this message translates to:
  /// **'Promised {amount} for today'**
  String alertPromiseToday(String amount);

  /// No description provided for @alertNewTask.
  ///
  /// In en, this message translates to:
  /// **'New task: {title}'**
  String alertNewTask(String title);

  /// No description provided for @alertCoworkInvite.
  ///
  /// In en, this message translates to:
  /// **'{name} asks you to work together'**
  String alertCoworkInvite(String name);

  /// No description provided for @alertNoticeUnread.
  ///
  /// In en, this message translates to:
  /// **'Notice from the office, not read yet'**
  String get alertNoticeUnread;

  /// No description provided for @alertNoticeMustRead.
  ///
  /// In en, this message translates to:
  /// **'Notice from the office: please confirm you read it'**
  String get alertNoticeMustRead;

  /// No description provided for @alertHandoverWaiting.
  ///
  /// In en, this message translates to:
  /// **'Handover waiting for your answer'**
  String get alertHandoverWaiting;

  /// No description provided for @filterAllBranches.
  ///
  /// In en, this message translates to:
  /// **'All branches'**
  String get filterAllBranches;

  /// No description provided for @farTitle.
  ///
  /// In en, this message translates to:
  /// **'Far from the customer\'s pin'**
  String get farTitle;

  /// No description provided for @farBody.
  ///
  /// In en, this message translates to:
  /// **'You are {distance} from the customer\'s pin. You can still record it; the office will see the distance.'**
  String farBody(String distance);

  /// No description provided for @farConfirm.
  ///
  /// In en, this message translates to:
  /// **'Record anyway'**
  String get farConfirm;

  /// No description provided for @attTilePending.
  ///
  /// In en, this message translates to:
  /// **'Not given yet'**
  String get attTilePending;

  /// No description provided for @attTileDone.
  ///
  /// In en, this message translates to:
  /// **'Given'**
  String get attTileDone;

  /// No description provided for @perfWorkHistory.
  ///
  /// In en, this message translates to:
  /// **'Work of each day'**
  String get perfWorkHistory;

  /// No description provided for @workPosted.
  ///
  /// In en, this message translates to:
  /// **'Posted in ERP'**
  String get workPosted;

  /// No description provided for @workPromises.
  ///
  /// In en, this message translates to:
  /// **'Promises'**
  String get workPromises;

  /// No description provided for @workEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No work recorded on this day'**
  String get workEmptyTitle;

  /// No description provided for @workTabMine.
  ///
  /// In en, this message translates to:
  /// **'My work'**
  String get workTabMine;

  /// No description provided for @workTabTeam.
  ///
  /// In en, this message translates to:
  /// **'Other staff'**
  String get workTabTeam;

  /// No description provided for @teamEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No work by other staff on this day'**
  String get teamEmptyTitle;

  /// No description provided for @teamEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Visits, promises, collections and pins of your branch colleagues show here with their names.'**
  String get teamEmptyBody;

  /// No description provided for @alertsTeamSection.
  ///
  /// In en, this message translates to:
  /// **'Other staff today'**
  String get alertsTeamSection;

  /// No description provided for @alertsTeamMore.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get alertsTeamMore;

  /// No description provided for @workEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Visits, collections, promises, notes, pins, calls and finished tasks show here.'**
  String get workEmptyBody;

  /// No description provided for @workPrevDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get workPrevDay;

  /// No description provided for @workNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get workNextDay;

  /// No description provided for @workPin.
  ///
  /// In en, this message translates to:
  /// **'Map pin sent'**
  String get workPin;

  /// No description provided for @workTaskDone.
  ///
  /// In en, this message translates to:
  /// **'Reported done: {title}'**
  String workTaskDone(String title);

  /// No description provided for @marksVisitToday.
  ///
  /// In en, this message translates to:
  /// **'Visited today'**
  String get marksVisitToday;

  /// No description provided for @marksVisitMonth.
  ///
  /// In en, this message translates to:
  /// **'Visited this month'**
  String get marksVisitMonth;

  /// No description provided for @marksVisitNone.
  ///
  /// In en, this message translates to:
  /// **'Not visited this month'**
  String get marksVisitNone;

  /// No description provided for @marksPaid.
  ///
  /// In en, this message translates to:
  /// **'Money in the ERP this month'**
  String get marksPaid;

  /// No description provided for @marksPending.
  ///
  /// In en, this message translates to:
  /// **'Collected, pending in ERP'**
  String get marksPending;

  /// No description provided for @marksPaidNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing paid this month'**
  String get marksPaidNone;

  /// No description provided for @marksPromiseOpen.
  ///
  /// In en, this message translates to:
  /// **'Has an open promise'**
  String get marksPromiseOpen;

  /// No description provided for @marksPromiseNone.
  ///
  /// In en, this message translates to:
  /// **'No open promise'**
  String get marksPromiseNone;

  /// No description provided for @marksPinSet.
  ///
  /// In en, this message translates to:
  /// **'Map pin set'**
  String get marksPinSet;

  /// No description provided for @marksPinMissing.
  ///
  /// In en, this message translates to:
  /// **'No map pin'**
  String get marksPinMissing;

  /// No description provided for @monthTitle.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get monthTitle;

  /// No description provided for @monthLastVisit.
  ///
  /// In en, this message translates to:
  /// **'Last visit {date}'**
  String monthLastVisit(String date);

  /// No description provided for @monthPaid.
  ///
  /// In en, this message translates to:
  /// **'In the ERP: {amount}'**
  String monthPaid(String amount);

  /// No description provided for @monthPending.
  ///
  /// In en, this message translates to:
  /// **'Pending in ERP: {amount}'**
  String monthPending(String amount);

  /// No description provided for @monthPromise.
  ///
  /// In en, this message translates to:
  /// **'Promise on {date}'**
  String monthPromise(String date);

  /// No description provided for @monthInvoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices: {total} · with a balance: {open}'**
  String monthInvoices(String total, String open);

  /// No description provided for @planRolledHidden.
  ///
  /// In en, this message translates to:
  /// **'{n} unpaid installments were moved to a later one in the ERP and are hidden'**
  String planRolledHidden(String n);

  /// No description provided for @detailDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get detailDirections;

  /// No description provided for @detailNoAddress.
  ///
  /// In en, this message translates to:
  /// **'No address in the ERP'**
  String get detailNoAddress;

  /// No description provided for @erpRiskBadge.
  ///
  /// In en, this message translates to:
  /// **'ERP grade {grade}'**
  String erpRiskBadge(String grade);

  /// No description provided for @erpRiskLow.
  ///
  /// In en, this message translates to:
  /// **'low risk'**
  String get erpRiskLow;

  /// No description provided for @erpRiskMedium.
  ///
  /// In en, this message translates to:
  /// **'medium risk'**
  String get erpRiskMedium;

  /// No description provided for @erpRiskHigh.
  ///
  /// In en, this message translates to:
  /// **'high risk'**
  String get erpRiskHigh;

  /// No description provided for @timelineCollector.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String timelineCollector(String name);

  /// No description provided for @timelineVisitBy.
  ///
  /// In en, this message translates to:
  /// **'visited by {name}'**
  String timelineVisitBy(String name);

  /// No description provided for @timelinePromiseBy.
  ///
  /// In en, this message translates to:
  /// **'promise taken by {name}'**
  String timelinePromiseBy(String name);

  /// No description provided for @timelinePinBy.
  ///
  /// In en, this message translates to:
  /// **'pin set by {name}'**
  String timelinePinBy(String name);

  /// No description provided for @timelinePinSet.
  ///
  /// In en, this message translates to:
  /// **'Customer pin set'**
  String get timelinePinSet;

  /// No description provided for @timelinePinPending.
  ///
  /// In en, this message translates to:
  /// **'Customer pin proposed · waiting for approval'**
  String get timelinePinPending;

  /// No description provided for @timelinePinRejected.
  ///
  /// In en, this message translates to:
  /// **'Customer pin not approved'**
  String get timelinePinRejected;

  /// No description provided for @timelineAdvance.
  ///
  /// In en, this message translates to:
  /// **'advance'**
  String get timelineAdvance;

  /// No description provided for @timelineRemoved.
  ///
  /// In en, this message translates to:
  /// **'removed in the ERP'**
  String get timelineRemoved;

  /// No description provided for @collectSameDayWarning.
  ///
  /// In en, this message translates to:
  /// **'This invoice already has a payment today. The ERP takes one a day, so the office may need to decide on this one.'**
  String get collectSameDayWarning;

  /// No description provided for @customerAssignedToMe.
  ///
  /// In en, this message translates to:
  /// **'Your customer'**
  String get customerAssignedToMe;

  /// No description provided for @customerUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Not assigned to anyone'**
  String get customerUnassigned;

  /// No description provided for @customerAssignedTo.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s customer'**
  String customerAssignedTo(String name);

  /// No description provided for @customerBranch.
  ///
  /// In en, this message translates to:
  /// **'{branch} branch'**
  String customerBranch(String branch);

  /// No description provided for @tasksTitle.
  ///
  /// In en, this message translates to:
  /// **'My tasks'**
  String get tasksTitle;

  /// No description provided for @taskTitle.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get taskTitle;

  /// No description provided for @tasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tasks'**
  String get tasksEmpty;

  /// No description provided for @tasksEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tasks the office gives you show here'**
  String get tasksEmptyBody;

  /// No description provided for @tasksSectionActive.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get tasksSectionActive;

  /// No description provided for @tasksSectionWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the office'**
  String get tasksSectionWaiting;

  /// No description provided for @tasksSectionClosed.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get tasksSectionClosed;

  /// No description provided for @taskStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get taskStatusOpen;

  /// No description provided for @taskStatusQueued.
  ///
  /// In en, this message translates to:
  /// **'Will be sent'**
  String get taskStatusQueued;

  /// No description provided for @taskStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Office is checking'**
  String get taskStatusWaiting;

  /// No description provided for @taskStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get taskStatusResolved;

  /// No description provided for @taskStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get taskStatusCancelled;

  /// No description provided for @taskStatusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get taskStatusOverdue;

  /// No description provided for @taskNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get taskNew;

  /// No description provided for @taskDue.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String taskDue(String date);

  /// No description provided for @taskNoDue.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get taskNoDue;

  /// No description provided for @taskFrom.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String taskFrom(String name);

  /// No description provided for @taskNoteNone.
  ///
  /// In en, this message translates to:
  /// **'No note'**
  String get taskNoteNone;

  /// No description provided for @taskMarkDone.
  ///
  /// In en, this message translates to:
  /// **'The work is done'**
  String get taskMarkDone;

  /// No description provided for @taskDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Tell the office it is done'**
  String get taskDoneTitle;

  /// No description provided for @taskDoneBody.
  ///
  /// In en, this message translates to:
  /// **'The office checks it and then marks it resolved.'**
  String get taskDoneBody;

  /// No description provided for @taskDoneNoteHint.
  ///
  /// In en, this message translates to:
  /// **'What did you do? (optional)'**
  String get taskDoneNoteHint;

  /// No description provided for @taskDoneSend.
  ///
  /// In en, this message translates to:
  /// **'Send to the office'**
  String get taskDoneSend;

  /// No description provided for @taskDoneSent.
  ///
  /// In en, this message translates to:
  /// **'Saved. The office will check it'**
  String get taskDoneSent;

  /// No description provided for @taskQueuedBanner.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone at {time}. It goes to the office when there is a network.'**
  String taskQueuedBanner(String time);

  /// No description provided for @taskWaitingBanner.
  ///
  /// In en, this message translates to:
  /// **'Sent at {time}. The office will check it.'**
  String taskWaitingBanner(String time);

  /// No description provided for @taskResolvedBanner.
  ///
  /// In en, this message translates to:
  /// **'The office marked it done at {time}'**
  String taskResolvedBanner(String time);

  /// No description provided for @taskCancelledBanner.
  ///
  /// In en, this message translates to:
  /// **'The office cancelled this task'**
  String get taskCancelledBanner;

  /// No description provided for @taskRejectedBanner.
  ///
  /// In en, this message translates to:
  /// **'The office sent it back: {reason}'**
  String taskRejectedBanner(String reason);

  /// No description provided for @taskFailedBanner.
  ///
  /// In en, this message translates to:
  /// **'Your last request was not accepted. You can send it again.'**
  String get taskFailedBanner;

  /// No description provided for @taskMyNote.
  ///
  /// In en, this message translates to:
  /// **'Your note'**
  String get taskMyNote;

  /// No description provided for @taskOfficeNote.
  ///
  /// In en, this message translates to:
  /// **'Office note'**
  String get taskOfficeNote;

  /// No description provided for @taskDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get taskDetails;

  /// No description provided for @taskHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get taskHistory;

  /// No description provided for @taskEventCreated.
  ///
  /// In en, this message translates to:
  /// **'Task given'**
  String get taskEventCreated;

  /// No description provided for @taskEventEdited.
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get taskEventEdited;

  /// No description provided for @taskEventResolveRequested.
  ///
  /// In en, this message translates to:
  /// **'Marked as done'**
  String get taskEventResolveRequested;

  /// No description provided for @taskEventVerified.
  ///
  /// In en, this message translates to:
  /// **'Office verified'**
  String get taskEventVerified;

  /// No description provided for @taskEventRejected.
  ///
  /// In en, this message translates to:
  /// **'Sent back'**
  String get taskEventRejected;

  /// No description provided for @taskEventCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get taskEventCancelled;

  /// No description provided for @todayTasksOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue tasks: {n}'**
  String todayTasksOverdue(String n);

  /// No description provided for @todayNewAssigned.
  ///
  /// In en, this message translates to:
  /// **'New assignments in the last 7 days: {n}'**
  String todayNewAssigned(String n);

  /// No description provided for @todayTasksNew.
  ///
  /// In en, this message translates to:
  /// **'New tasks from the office: {n}'**
  String todayTasksNew(String n);

  /// No description provided for @todayTasksOpen.
  ///
  /// In en, this message translates to:
  /// **'Tasks to do: {n}'**
  String todayTasksOpen(String n);

  /// No description provided for @tasksOpenCount.
  ///
  /// In en, this message translates to:
  /// **'{n} to do'**
  String tasksOpenCount(String n);

  /// No description provided for @tasksNothingOpen.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do'**
  String get tasksNothingOpen;

  /// No description provided for @exitAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Close the app?'**
  String get exitAppTitle;

  /// No description provided for @exitAppBody.
  ///
  /// In en, this message translates to:
  /// **'Work that is not sent yet stays safe on this phone.'**
  String get exitAppBody;

  /// No description provided for @exitAppStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get exitAppStay;

  /// No description provided for @exitAppConfirm.
  ///
  /// In en, this message translates to:
  /// **'Close the app'**
  String get exitAppConfirm;

  /// No description provided for @visitAlreadyToday.
  ///
  /// In en, this message translates to:
  /// **'This customer was already visited {count} time(s) today (last at {time}). You can still record another visit.'**
  String visitAlreadyToday(String time, String count);

  /// No description provided for @primerRequired.
  ///
  /// In en, this message translates to:
  /// **'All permissions are needed to use this app'**
  String get primerRequired;

  /// No description provided for @primerDeniedLocation.
  ///
  /// In en, this message translates to:
  /// **'Location is required so your manager can track your field work. Tap to allow.'**
  String get primerDeniedLocation;

  /// No description provided for @primerDeniedCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera is required for visit photos and selfies. Tap to allow.'**
  String get primerDeniedCamera;

  /// No description provided for @primerDeniedNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications are needed for reminders and messages. Tap to allow.'**
  String get primerDeniedNotifications;

  /// No description provided for @primerDeniedBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery optimisation must be turned off so tracking keeps running. Tap to allow.'**
  String get primerDeniedBattery;

  /// No description provided for @primerOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get primerOpenSettings;

  /// No description provided for @primerDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'You blocked this permission. Open phone settings to allow it.'**
  String get primerDeniedForever;

  /// No description provided for @locationGateTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on location'**
  String get locationGateTitle;

  /// No description provided for @locationGateBody.
  ///
  /// In en, this message translates to:
  /// **'Location must be on to use this app. Your manager needs to see where you are during work hours.'**
  String get locationGateBody;

  /// No description provided for @locationGatePermission.
  ///
  /// In en, this message translates to:
  /// **'Allow location permission'**
  String get locationGatePermission;

  /// No description provided for @locationGateService.
  ///
  /// In en, this message translates to:
  /// **'Turn on GPS / location'**
  String get locationGateService;

  /// No description provided for @locationGateOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open location settings'**
  String get locationGateOpenSettings;

  /// No description provided for @locationGateRetry.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get locationGateRetry;

  /// No description provided for @attendanceNeedsLocation.
  ///
  /// In en, this message translates to:
  /// **'Location is required to record attendance. Turn on GPS and try again.'**
  String get attendanceNeedsLocation;

  /// No description provided for @locationGateBackground.
  ///
  /// In en, this message translates to:
  /// **'Allow \"All the time\" location so tracking works even when the screen is off.'**
  String get locationGateBackground;

  /// No description provided for @locationGateBackgroundSettings.
  ///
  /// In en, this message translates to:
  /// **'Open permission settings'**
  String get locationGateBackgroundSettings;

  /// No description provided for @gpsStatusOn.
  ///
  /// In en, this message translates to:
  /// **'GPS is on'**
  String get gpsStatusOn;

  /// No description provided for @gpsStatusOff.
  ///
  /// In en, this message translates to:
  /// **'GPS is off'**
  String get gpsStatusOff;

  /// No description provided for @gpsStatusMock.
  ///
  /// In en, this message translates to:
  /// **'Fake GPS detected!'**
  String get gpsStatusMock;

  /// No description provided for @gpsTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on GPS'**
  String get gpsTurnOn;

  /// No description provided for @gpsMockWarning.
  ///
  /// In en, this message translates to:
  /// **'Fake/mock location is not allowed. Disable mock locations to continue.'**
  String get gpsMockWarning;

  /// No description provided for @gpsRequiredForAttendance.
  ///
  /// In en, this message translates to:
  /// **'GPS must be turned on to record attendance.'**
  String get gpsRequiredForAttendance;

  /// No description provided for @gpsRequiredForBreak.
  ///
  /// In en, this message translates to:
  /// **'GPS must be turned on to start or end break.'**
  String get gpsRequiredForBreak;

  /// No description provided for @gpsRequiredForWorkOut.
  ///
  /// In en, this message translates to:
  /// **'GPS must be turned on to end work.'**
  String get gpsRequiredForWorkOut;

  /// No description provided for @statusDeposited.
  ///
  /// In en, this message translates to:
  /// **'Deposited'**
  String get statusDeposited;

  /// No description provided for @statusDepositFailed.
  ///
  /// In en, this message translates to:
  /// **'Not deposited'**
  String get statusDepositFailed;

  /// No description provided for @cashDepositCash.
  ///
  /// In en, this message translates to:
  /// **'Cash in hand'**
  String get cashDepositCash;

  /// No description provided for @cashDepositAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount to deposit'**
  String get cashDepositAmountLabel;

  /// No description provided for @cashDepositAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter more than ৳0 and at most {max}.'**
  String cashDepositAmountInvalid(String max);

  /// No description provided for @cashDepositNonCash.
  ///
  /// In en, this message translates to:
  /// **'Mobile / bank'**
  String get cashDepositNonCash;

  /// No description provided for @cashDepositNonCashCount.
  ///
  /// In en, this message translates to:
  /// **'{count, select, 1{1 collection} other{{count} collections}}'**
  String cashDepositNonCashCount(String count);

  /// No description provided for @cashDepositTotalCount.
  ///
  /// In en, this message translates to:
  /// **'{count} collections in all'**
  String cashDepositTotalCount(String count);

  /// No description provided for @cashDepositAllHint.
  ///
  /// In en, this message translates to:
  /// **'Cash is deposited oldest collection first. A collection is sent to the ERP once its whole amount is deposited; one that is only partly covered stays in hand with the rest and cannot be changed or deleted. Every mobile or bank collection goes with any deposit.'**
  String get cashDepositAllHint;

  /// No description provided for @cashDepositNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing in hand to deposit.'**
  String get cashDepositNothing;

  /// No description provided for @cashDepositSubmit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get cashDepositSubmit;

  /// No description provided for @cashDepositConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm the deposit'**
  String get cashDepositConfirmTitle;

  /// No description provided for @cashDepositConfirmOnline.
  ///
  /// In en, this message translates to:
  /// **'Depositing {cash} cash and {nonCash} mobile/bank ({count} collections) sends them to the ERP as payments right away when online. After the deposit they cannot be changed or deleted.'**
  String cashDepositConfirmOnline(String cash, String nonCash, String count);

  /// No description provided for @cashDepositConfirmOffline.
  ///
  /// In en, this message translates to:
  /// **'There is no internet now. Depositing {cash} cash and {nonCash} mobile/bank ({count} collections) sends them to the ERP as payments as soon as the phone is online. After the deposit they cannot be changed or deleted.'**
  String cashDepositConfirmOffline(String cash, String nonCash, String count);

  /// No description provided for @cashDepositChanged.
  ///
  /// In en, this message translates to:
  /// **'The money in hand just changed. Check it and deposit again.'**
  String get cashDepositChanged;

  /// No description provided for @cashDepositLine.
  ///
  /// In en, this message translates to:
  /// **'{count} collections · mobile/bank {amount}'**
  String cashDepositLine(String count, String amount);

  /// No description provided for @cashDepositWaitingLock.
  ///
  /// In en, this message translates to:
  /// **'A deposit is still waiting to be sent, so nothing in hand can be changed or deleted now.'**
  String get cashDepositWaitingLock;

  /// No description provided for @cashSlipTitle.
  ///
  /// In en, this message translates to:
  /// **'Bank deposit slip'**
  String get cashSlipTitle;

  /// No description provided for @cashSlipNeeded.
  ///
  /// In en, this message translates to:
  /// **'A bank deposit needs a photo of the deposit slip. Camera only.'**
  String get cashSlipNeeded;

  /// No description provided for @cashSlipTake.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of the slip'**
  String get cashSlipTake;

  /// No description provided for @cashSlipRetake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get cashSlipRetake;

  /// No description provided for @cashSlipUploading.
  ///
  /// In en, this message translates to:
  /// **'The deposit is sent once its slip photo is uploaded.'**
  String get cashSlipUploading;

  /// No description provided for @cashInHandNonCashTitle.
  ///
  /// In en, this message translates to:
  /// **'Mobile / bank collections (go with the deposit)'**
  String get cashInHandNonCashTitle;

  /// No description provided for @cashInHandNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent yet; it can be changed once it is sent'**
  String get cashInHandNotSent;

  /// No description provided for @depositFailedMustBeAll.
  ///
  /// In en, this message translates to:
  /// **'Not deposited: the server says you hold more cash than this deposit (something changed meanwhile). A deposit must take all of it.'**
  String get depositFailedMustBeAll;

  /// No description provided for @depositFailedExceeds.
  ///
  /// In en, this message translates to:
  /// **'Not deposited: the server says you hold less cash than this deposit (a collection was left out or changed).'**
  String get depositFailedExceeds;

  /// No description provided for @depositFailedNothing.
  ///
  /// In en, this message translates to:
  /// **'Not deposited: there was nothing in hand to deposit.'**
  String get depositFailedNothing;

  /// No description provided for @depositFailedSlip.
  ///
  /// In en, this message translates to:
  /// **'Not deposited: the server got no slip photo for this bank deposit. Deposit again and take a photo of the slip, or deposit to the branch cashier or the manager.'**
  String get depositFailedSlip;

  /// No description provided for @depositFailedChanged.
  ///
  /// In en, this message translates to:
  /// **'Not deposited: a collection was changed or cancelled while it was being deposited.'**
  String get depositFailedChanged;

  /// No description provided for @depositFailedOther.
  ///
  /// In en, this message translates to:
  /// **'Not deposited ({code}).'**
  String depositFailedOther(String code);

  /// No description provided for @depositFailedBack.
  ///
  /// In en, this message translates to:
  /// **'The collections are back in your hand and can be changed. Deposit again.'**
  String get depositFailedBack;

  /// No description provided for @depositAgain.
  ///
  /// In en, this message translates to:
  /// **'Deposit again'**
  String get depositAgain;

  /// No description provided for @collectWhichInvoice.
  ///
  /// In en, this message translates to:
  /// **'Which invoice'**
  String get collectWhichInvoice;

  /// No description provided for @collectInvoiceCount.
  ///
  /// In en, this message translates to:
  /// **'{count} open invoices for this customer — pick the right one'**
  String collectInvoiceCount(String count);

  /// No description provided for @customerRefresh.
  ///
  /// In en, this message translates to:
  /// **'Reload from server'**
  String get customerRefresh;

  /// No description provided for @customerRefreshDone.
  ///
  /// In en, this message translates to:
  /// **'Updated from the server'**
  String get customerRefreshDone;

  /// No description provided for @customerRefreshOffline.
  ///
  /// In en, this message translates to:
  /// **'Needs internet. Showing the data saved on this phone.'**
  String get customerRefreshOffline;

  /// No description provided for @customerRefreshBusy.
  ///
  /// In en, this message translates to:
  /// **'The ERP is busy. Try again in a minute.'**
  String get customerRefreshBusy;

  /// No description provided for @customerRefreshNotFound.
  ///
  /// In en, this message translates to:
  /// **'The server no longer has this customer for you. The data on this phone is kept.'**
  String get customerRefreshNotFound;

  /// No description provided for @customerRefreshDenied.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to reload this customer.'**
  String get customerRefreshDenied;

  /// No description provided for @customerRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reload. Showing the saved data. Code: {code}'**
  String customerRefreshFailed(String code);

  /// No description provided for @placeIconShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get placeIconShop;

  /// No description provided for @placeIconMarket.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get placeIconMarket;

  /// No description provided for @placeIconMosque.
  ///
  /// In en, this message translates to:
  /// **'Mosque'**
  String get placeIconMosque;

  /// No description provided for @placeIconSchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get placeIconSchool;

  /// No description provided for @placeIconBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get placeIconBank;

  /// No description provided for @placeIconHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital'**
  String get placeIconHospital;

  /// No description provided for @placeIconBusStop.
  ///
  /// In en, this message translates to:
  /// **'Bus stop'**
  String get placeIconBusStop;

  /// No description provided for @placeIconOffice.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get placeIconOffice;

  /// No description provided for @placeIconLandmark.
  ///
  /// In en, this message translates to:
  /// **'Landmark'**
  String get placeIconLandmark;

  /// No description provided for @placeIconOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get placeIconOther;

  /// No description provided for @placeNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New place on the map'**
  String get placeNewTitle;

  /// No description provided for @placeEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Change this place'**
  String get placeEditTitle;

  /// No description provided for @placeNewHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone in your branch sees the name next to the marker.'**
  String get placeNewHint;

  /// No description provided for @placeName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get placeName;

  /// No description provided for @placeNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Karim Store'**
  String get placeNameHint;

  /// No description provided for @placeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Write a name'**
  String get placeNameRequired;

  /// No description provided for @placeKind.
  ///
  /// In en, this message translates to:
  /// **'Kind of place'**
  String get placeKind;

  /// No description provided for @placeNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get placeNote;

  /// No description provided for @placeNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Blue gate, next to the tea stall'**
  String get placeNoteHint;

  /// No description provided for @placeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to the map'**
  String get placeAdd;

  /// No description provided for @placeSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get placeSave;

  /// No description provided for @placeSavedNew.
  ///
  /// In en, this message translates to:
  /// **'{name} is on the map'**
  String placeSavedNew(String name);

  /// No description provided for @placeSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get placeSaved;

  /// No description provided for @placeGone.
  ///
  /// In en, this message translates to:
  /// **'This place is no longer on the map.'**
  String get placeGone;

  /// No description provided for @placeAddedByMe.
  ///
  /// In en, this message translates to:
  /// **'You added this place'**
  String get placeAddedByMe;

  /// No description provided for @placeAddedBy.
  ///
  /// In en, this message translates to:
  /// **'Added by {name}'**
  String placeAddedBy(String name);

  /// No description provided for @placeWaitingToSend.
  ///
  /// In en, this message translates to:
  /// **'Saved on the phone; it is sent when there is internet.'**
  String get placeWaitingToSend;

  /// No description provided for @placeMoveQueued.
  ///
  /// In en, this message translates to:
  /// **'Your move request is saved and is sent when there is internet. The marker stays until the office approves.'**
  String get placeMoveQueued;

  /// No description provided for @placeMovePending.
  ///
  /// In en, this message translates to:
  /// **'{name} asked to move it; waiting for the office.'**
  String placeMovePending(String name);

  /// No description provided for @placeMoveApproved.
  ///
  /// In en, this message translates to:
  /// **'The office moved it as asked.'**
  String get placeMoveApproved;

  /// No description provided for @placeMoveRejected.
  ///
  /// In en, this message translates to:
  /// **'The office did not move it: {reason}'**
  String placeMoveRejected(String reason);

  /// No description provided for @placeEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get placeEdit;

  /// No description provided for @placeRequestMove.
  ///
  /// In en, this message translates to:
  /// **'Ask to move'**
  String get placeRequestMove;

  /// No description provided for @placeUpdatedAt.
  ///
  /// In en, this message translates to:
  /// **'Last change {at}'**
  String placeUpdatedAt(String at);

  /// No description provided for @placeErrMovePending.
  ///
  /// In en, this message translates to:
  /// **'Someone else already asked to move it.'**
  String get placeErrMovePending;

  /// No description provided for @placeErrMoveTooShort.
  ///
  /// In en, this message translates to:
  /// **'The new point is almost the same as the old one.'**
  String get placeErrMoveTooShort;

  /// No description provided for @placeErrOutside.
  ///
  /// In en, this message translates to:
  /// **'This point is outside Bangladesh.'**
  String get placeErrOutside;

  /// No description provided for @placeErrNotOwner.
  ///
  /// In en, this message translates to:
  /// **'Only the person who added it or the office can change it.'**
  String get placeErrNotOwner;

  /// No description provided for @placeErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this change.'**
  String get placeErrGeneric;

  /// No description provided for @placeMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move {name}'**
  String placeMoveTitle(String name);

  /// No description provided for @placeMoveHint.
  ///
  /// In en, this message translates to:
  /// **'Move the map until the pin sits on the right spot.'**
  String get placeMoveHint;

  /// No description provided for @placeMoveDistance.
  ///
  /// In en, this message translates to:
  /// **'{n} m from where it is now'**
  String placeMoveDistance(String n);

  /// No description provided for @placeMoveReason.
  ///
  /// In en, this message translates to:
  /// **'Why? (optional)'**
  String get placeMoveReason;

  /// No description provided for @placeMoveSent.
  ///
  /// In en, this message translates to:
  /// **'Sent to the office. The marker moves when they approve.'**
  String get placeMoveSent;

  /// No description provided for @placeMoveDragFirst.
  ///
  /// In en, this message translates to:
  /// **'Move the map first'**
  String get placeMoveDragFirst;

  /// No description provided for @placeMoveSend.
  ///
  /// In en, this message translates to:
  /// **'Send to the office'**
  String get placeMoveSend;

  /// No description provided for @placeMoveNow.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get placeMoveNow;

  /// No description provided for @placeMoveNowHint.
  ///
  /// In en, this message translates to:
  /// **'Move the map until the pin sits on the right spot. The marker moves as soon as you save, even without internet.'**
  String get placeMoveNowHint;

  /// No description provided for @placeMoveNowSave.
  ///
  /// In en, this message translates to:
  /// **'Move here'**
  String get placeMoveNowSave;

  /// No description provided for @placeMovedNow.
  ///
  /// In en, this message translates to:
  /// **'Moved. It is sent to the server when there is internet.'**
  String get placeMovedNow;

  /// No description provided for @syncEntityPlace.
  ///
  /// In en, this message translates to:
  /// **'Map place'**
  String get syncEntityPlace;

  /// No description provided for @placeProblem.
  ///
  /// In en, this message translates to:
  /// **'{name}: {reason}'**
  String placeProblem(String name, String reason);

  /// No description provided for @placeProblemMoveBack.
  ///
  /// In en, this message translates to:
  /// **'The move was refused, so the marker is back where the server has it.'**
  String get placeProblemMoveBack;

  /// No description provided for @placeErrMoveNeedsManage.
  ///
  /// In en, this message translates to:
  /// **'Only the office can move a place directly.'**
  String get placeErrMoveNeedsManage;

  /// No description provided for @filterInstallment.
  ///
  /// In en, this message translates to:
  /// **'Installment'**
  String get filterInstallment;

  /// No description provided for @filterCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit sale'**
  String get filterCredit;

  /// No description provided for @kindInstallment.
  ///
  /// In en, this message translates to:
  /// **'Installment'**
  String get kindInstallment;

  /// No description provided for @kindCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get kindCredit;

  /// No description provided for @kindInstallmentCount.
  ///
  /// In en, this message translates to:
  /// **'{n} installment'**
  String kindInstallmentCount(String n);

  /// No description provided for @kindCreditCount.
  ///
  /// In en, this message translates to:
  /// **'{n} credit'**
  String kindCreditCount(String n);

  /// No description provided for @kindLabelA11y.
  ///
  /// In en, this message translates to:
  /// **'Open invoices: {kinds}'**
  String kindLabelA11y(String kinds);

  /// No description provided for @monthVisitWho.
  ///
  /// In en, this message translates to:
  /// **'Visit: {name}'**
  String monthVisitWho(String name);

  /// No description provided for @monthToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get monthToday;

  /// No description provided for @monthPaidAmount.
  ///
  /// In en, this message translates to:
  /// **'Paid: {amount}'**
  String monthPaidAmount(String amount);

  /// No description provided for @monthPromiseAmount.
  ///
  /// In en, this message translates to:
  /// **'Promise: {amount}'**
  String monthPromiseAmount(String amount);

  /// No description provided for @promisedBy.
  ///
  /// In en, this message translates to:
  /// **'Promised by {name}'**
  String promisedBy(String name);

  /// No description provided for @kindCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get kindCash;

  /// No description provided for @kindCashCount.
  ///
  /// In en, this message translates to:
  /// **'{n} cash'**
  String kindCashCount(String n);

  /// No description provided for @planCashSale.
  ///
  /// In en, this message translates to:
  /// **'Cash sale'**
  String get planCashSale;

  /// No description provided for @monthOffice.
  ///
  /// In en, this message translates to:
  /// **'office'**
  String get monthOffice;

  /// No description provided for @monthMore.
  ///
  /// In en, this message translates to:
  /// **'+{n}'**
  String monthMore(String n);

  /// No description provided for @mediaQueueHint.
  ///
  /// In en, this message translates to:
  /// **'Photos go to the server on their own, separately from the other work. Nothing is deleted from this phone until the server has the photo.'**
  String get mediaQueueHint;

  /// No description provided for @mediaStuckHint.
  ///
  /// In en, this message translates to:
  /// **'These photos keep failing. The phone still tries them on its own; tap Retry to try now. Nothing is deleted from this phone until the server has the photo.'**
  String get mediaStuckHint;

  /// No description provided for @mediaKindSelfie.
  ///
  /// In en, this message translates to:
  /// **'Attendance photo'**
  String get mediaKindSelfie;

  /// No description provided for @mediaKindVisit.
  ///
  /// In en, this message translates to:
  /// **'Visit photo'**
  String get mediaKindVisit;

  /// No description provided for @mediaKindSlip.
  ///
  /// In en, this message translates to:
  /// **'Deposit slip'**
  String get mediaKindSlip;

  /// No description provided for @mediaKindPin.
  ///
  /// In en, this message translates to:
  /// **'Map pin photo'**
  String get mediaKindPin;

  /// No description provided for @mediaKindOther.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get mediaKindOther;

  /// No description provided for @mediaStateWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to upload'**
  String get mediaStateWaiting;

  /// No description provided for @mediaStateFailed.
  ///
  /// In en, this message translates to:
  /// **'Not uploaded yet: {reason}'**
  String mediaStateFailed(String reason);

  /// No description provided for @mediaNextTry.
  ///
  /// In en, this message translates to:
  /// **'Tried {tries} times · tries again at {time}'**
  String mediaNextTry(String tries, String time);

  /// No description provided for @mediaRetryAll.
  ///
  /// In en, this message translates to:
  /// **'Upload all now'**
  String get mediaRetryAll;

  /// No description provided for @mediaReasonNetwork.
  ///
  /// In en, this message translates to:
  /// **'no connection to the server'**
  String get mediaReasonNetwork;

  /// No description provided for @mediaReasonTimeout.
  ///
  /// In en, this message translates to:
  /// **'the network was too slow'**
  String get mediaReasonTimeout;

  /// No description provided for @mediaReasonMissing.
  ///
  /// In en, this message translates to:
  /// **'the photo file is no longer on this phone'**
  String get mediaReasonMissing;

  /// No description provided for @mediaReasonDeleted.
  ///
  /// In en, this message translates to:
  /// **'the office deleted this photo on the server'**
  String get mediaReasonDeleted;

  /// No description provided for @mediaReasonInvalid.
  ///
  /// In en, this message translates to:
  /// **'the server did not accept the photo\'s details'**
  String get mediaReasonInvalid;

  /// No description provided for @mediaReasonSignature.
  ///
  /// In en, this message translates to:
  /// **'the upload link was refused or had expired'**
  String get mediaReasonSignature;

  /// No description provided for @mediaReasonNotUploaded.
  ///
  /// In en, this message translates to:
  /// **'the server did not receive the photo'**
  String get mediaReasonNotUploaded;

  /// No description provided for @mediaReasonServer.
  ///
  /// In en, this message translates to:
  /// **'the server is not answering right now'**
  String get mediaReasonServer;

  /// No description provided for @mediaReasonCode.
  ///
  /// In en, this message translates to:
  /// **'the server answered {code}'**
  String mediaReasonCode(String code);

  /// No description provided for @mediaStepPresign.
  ///
  /// In en, this message translates to:
  /// **'{reason} (getting the upload link)'**
  String mediaStepPresign(String reason);

  /// No description provided for @mediaStepUpload.
  ///
  /// In en, this message translates to:
  /// **'{reason} (sending the photo)'**
  String mediaStepUpload(String reason);

  /// No description provided for @mediaStepConfirm.
  ///
  /// In en, this message translates to:
  /// **'{reason} (confirming)'**
  String mediaStepConfirm(String reason);

  /// No description provided for @attNotRequired.
  ///
  /// In en, this message translates to:
  /// **'Your account does not give attendance. There is nothing to do here.'**
  String get attNotRequired;

  /// No description provided for @leaderboardMeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Who collected the most this month'**
  String get leaderboardMeSubtitle;

  /// No description provided for @promiseFollowUpAction.
  ///
  /// In en, this message translates to:
  /// **'New promise (follow-up)'**
  String get promiseFollowUpAction;

  /// No description provided for @promiseFollowUpOf.
  ///
  /// In en, this message translates to:
  /// **'Follow-up of the broken promise of {amount} for {date}'**
  String promiseFollowUpOf(String amount, String date);

  /// No description provided for @promiseAttempt.
  ///
  /// In en, this message translates to:
  /// **'Attempt {n}'**
  String promiseAttempt(String n);

  /// No description provided for @todayBrokenTitle.
  ///
  /// In en, this message translates to:
  /// **'Broken promises to follow up'**
  String get todayBrokenTitle;

  /// No description provided for @todayBrokenRow.
  ///
  /// In en, this message translates to:
  /// **'{amount} · was due {date}'**
  String todayBrokenRow(String amount, String date);

  /// No description provided for @prospectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Possible customers'**
  String get prospectsTitle;

  /// No description provided for @prospectsMeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'People who may buy: note them, the office follows up'**
  String get prospectsMeSubtitle;

  /// No description provided for @prospectAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get prospectAdd;

  /// No description provided for @prospectsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No possible customers yet'**
  String get prospectsEmpty;

  /// No description provided for @prospectsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Met someone who may buy? Add them here, even without internet.'**
  String get prospectsEmptyBody;

  /// No description provided for @prospectStatusNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get prospectStatusNew;

  /// No description provided for @prospectStatusContacted.
  ///
  /// In en, this message translates to:
  /// **'Contacted'**
  String get prospectStatusContacted;

  /// No description provided for @prospectStatusConverted.
  ///
  /// In en, this message translates to:
  /// **'Became a customer'**
  String get prospectStatusConverted;

  /// No description provided for @prospectStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get prospectStatusClosed;

  /// No description provided for @prospectByMe.
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get prospectByMe;

  /// No description provided for @prospectAddedBy.
  ///
  /// In en, this message translates to:
  /// **'Added by {name} · {time}'**
  String prospectAddedBy(String name, String time);

  /// No description provided for @prospectHasLocation.
  ///
  /// In en, this message translates to:
  /// **'Location saved'**
  String get prospectHasLocation;

  /// No description provided for @prospectWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be sent'**
  String get prospectWaiting;

  /// No description provided for @prospectRefused.
  ///
  /// In en, this message translates to:
  /// **'Not accepted by the server: {code}'**
  String prospectRefused(String code);

  /// No description provided for @prospectEdit.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get prospectEdit;

  /// No description provided for @prospectNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New possible customer'**
  String get prospectNewTitle;

  /// No description provided for @prospectEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Change possible customer'**
  String get prospectEditTitle;

  /// No description provided for @prospectName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get prospectName;

  /// No description provided for @prospectPhone.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get prospectPhone;

  /// No description provided for @prospectPhoneMore.
  ///
  /// In en, this message translates to:
  /// **'Another mobile number (optional)'**
  String get prospectPhoneMore;

  /// No description provided for @prospectAddPhone.
  ///
  /// In en, this message translates to:
  /// **'Add a number'**
  String get prospectAddPhone;

  /// No description provided for @prospectAddress.
  ///
  /// In en, this message translates to:
  /// **'Address (optional)'**
  String get prospectAddress;

  /// No description provided for @prospectNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get prospectNote;

  /// No description provided for @prospectLocation.
  ///
  /// In en, this message translates to:
  /// **'Save where I am now'**
  String get prospectLocation;

  /// No description provided for @prospectLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Only if you are with the person now'**
  String get prospectLocationHint;

  /// No description provided for @prospectLocationOffDuty.
  ///
  /// In en, this message translates to:
  /// **'Location is used only while you are on duty'**
  String get prospectLocationOffDuty;

  /// No description provided for @prospectSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. It goes to the office when there is internet.'**
  String get prospectSaved;

  /// No description provided for @prospectOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'Works without internet. You can change it until it is sent.'**
  String get prospectOfflineHint;

  /// No description provided for @prospectErrName.
  ///
  /// In en, this message translates to:
  /// **'Write a name'**
  String get prospectErrName;

  /// No description provided for @prospectErrNameLong.
  ///
  /// In en, this message translates to:
  /// **'The name is too long (at most 120 letters)'**
  String get prospectErrNameLong;

  /// No description provided for @prospectErrPhone.
  ///
  /// In en, this message translates to:
  /// **'Write at least one mobile number'**
  String get prospectErrPhone;

  /// No description provided for @prospectErrPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'A mobile number is not valid (01XXXXXXXXX)'**
  String get prospectErrPhoneInvalid;

  /// No description provided for @prospectErrPhoneRepeated.
  ///
  /// In en, this message translates to:
  /// **'The same number is written twice'**
  String get prospectErrPhoneRepeated;

  /// No description provided for @prospectErrAddressLong.
  ///
  /// In en, this message translates to:
  /// **'The address is too long (at most 500 letters)'**
  String get prospectErrAddressLong;

  /// No description provided for @prospectErrNoteLong.
  ///
  /// In en, this message translates to:
  /// **'The note is too long (at most 1000 letters)'**
  String get prospectErrNoteLong;

  /// No description provided for @prospectErrNotEditable.
  ///
  /// In en, this message translates to:
  /// **'It has been sent; only the office can change it now'**
  String get prospectErrNotEditable;

  /// No description provided for @prospectRefusedInvalid.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept the name or a number'**
  String get prospectRefusedInvalid;

  /// No description provided for @prospectRefusedNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Your account may not add possible customers'**
  String get prospectRefusedNotAllowed;

  /// No description provided for @requestsTitle.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get requestsTitle;

  /// No description provided for @requestsMeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Report, inform or ask the office'**
  String get requestsMeSubtitle;

  /// No description provided for @requestNew.
  ///
  /// In en, this message translates to:
  /// **'New request'**
  String get requestNew;

  /// No description provided for @requestNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New request or report'**
  String get requestNewTitle;

  /// No description provided for @requestDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get requestDetailTitle;

  /// No description provided for @requestTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'What kind'**
  String get requestTypeLabel;

  /// No description provided for @requestTypeRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get requestTypeRequest;

  /// No description provided for @requestTypeReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get requestTypeReport;

  /// No description provided for @requestTypeInform.
  ///
  /// In en, this message translates to:
  /// **'Information'**
  String get requestTypeInform;

  /// No description provided for @requestTypeComplaint.
  ///
  /// In en, this message translates to:
  /// **'Complaint'**
  String get requestTypeComplaint;

  /// No description provided for @requestSendTo.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get requestSendTo;

  /// No description provided for @requestToAreaManager.
  ///
  /// In en, this message translates to:
  /// **'To the area manager'**
  String get requestToAreaManager;

  /// No description provided for @requestToAreaManagerHint.
  ///
  /// In en, this message translates to:
  /// **'Regular matters'**
  String get requestToAreaManagerHint;

  /// No description provided for @requestToSuperAdmin.
  ///
  /// In en, this message translates to:
  /// **'To the super admin — very important'**
  String get requestToSuperAdmin;

  /// No description provided for @requestToSuperAdminHint.
  ///
  /// In en, this message translates to:
  /// **'Only for very important matters'**
  String get requestToSuperAdminHint;

  /// No description provided for @requestPriorityNormalShort.
  ///
  /// In en, this message translates to:
  /// **'Area manager'**
  String get requestPriorityNormalShort;

  /// No description provided for @requestPriorityImportantShort.
  ///
  /// In en, this message translates to:
  /// **'Super admin · very important'**
  String get requestPriorityImportantShort;

  /// No description provided for @requestTitleField.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get requestTitleField;

  /// No description provided for @requestDetailsField.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get requestDetailsField;

  /// No description provided for @requestCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get requestCustomer;

  /// No description provided for @requestCustomerRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the customer'**
  String get requestCustomerRemove;

  /// No description provided for @requestCustomerAction.
  ///
  /// In en, this message translates to:
  /// **'Tell the office'**
  String get requestCustomerAction;

  /// No description provided for @requestPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos (optional, at most {max})'**
  String requestPhotos(String max);

  /// No description provided for @requestPhotosShort.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get requestPhotosShort;

  /// No description provided for @requestAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get requestAddPhoto;

  /// No description provided for @requestRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get requestRemovePhoto;

  /// No description provided for @requestSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get requestSend;

  /// No description provided for @requestSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. It goes to the office when online.'**
  String get requestSaved;

  /// No description provided for @requestOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'Works without internet: it is kept on the phone and goes by itself when online.'**
  String get requestOfflineHint;

  /// No description provided for @requestErrTitle.
  ///
  /// In en, this message translates to:
  /// **'Write a subject'**
  String get requestErrTitle;

  /// No description provided for @requestErrTitleLong.
  ///
  /// In en, this message translates to:
  /// **'The subject is too long (at most 160 letters)'**
  String get requestErrTitleLong;

  /// No description provided for @requestErrDetails.
  ///
  /// In en, this message translates to:
  /// **'Write the details'**
  String get requestErrDetails;

  /// No description provided for @requestErrDetailsLong.
  ///
  /// In en, this message translates to:
  /// **'The details are too long (at most 4000 letters)'**
  String get requestErrDetailsLong;

  /// No description provided for @requestErrPhotos.
  ///
  /// In en, this message translates to:
  /// **'At most 5 photos'**
  String get requestErrPhotos;

  /// No description provided for @requestErrComment.
  ///
  /// In en, this message translates to:
  /// **'Write a comment'**
  String get requestErrComment;

  /// No description provided for @requestErrCommentLong.
  ///
  /// In en, this message translates to:
  /// **'The comment is too long (at most 2000 letters)'**
  String get requestErrCommentLong;

  /// No description provided for @requestErrNotOpen.
  ///
  /// In en, this message translates to:
  /// **'This request takes no more comments'**
  String get requestErrNotOpen;

  /// No description provided for @requestRefused.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept it: {code}'**
  String requestRefused(String code);

  /// No description provided for @requestRefusedInvalid.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept the subject or details'**
  String get requestRefusedInvalid;

  /// No description provided for @requestRefusedNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Your account may not send requests'**
  String get requestRefusedNotAllowed;

  /// No description provided for @requestFilterOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get requestFilterOpen;

  /// No description provided for @requestFilterResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get requestFilterResolved;

  /// No description provided for @requestsAssignedToMe.
  ///
  /// In en, this message translates to:
  /// **'Assigned to me'**
  String get requestsAssignedToMe;

  /// No description provided for @requestsMine.
  ///
  /// In en, this message translates to:
  /// **'Sent by me'**
  String get requestsMine;

  /// No description provided for @requestsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No requests'**
  String get requestsEmpty;

  /// No description provided for @requestsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap \"New request\" to tell or ask the office something'**
  String get requestsEmptyBody;

  /// No description provided for @requestStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get requestStatusOpen;

  /// No description provided for @requestStatusForwarded.
  ///
  /// In en, this message translates to:
  /// **'Forwarded'**
  String get requestStatusForwarded;

  /// No description provided for @requestStatusAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned'**
  String get requestStatusAssigned;

  /// No description provided for @requestStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get requestStatusInProgress;

  /// No description provided for @requestStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get requestStatusResolved;

  /// No description provided for @requestStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get requestStatusClosed;

  /// No description provided for @requestStatusReopened.
  ///
  /// In en, this message translates to:
  /// **'Reopened'**
  String get requestStatusReopened;

  /// No description provided for @requestStatusQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get requestStatusQueued;

  /// No description provided for @requestStatusRefused.
  ///
  /// In en, this message translates to:
  /// **'Not accepted'**
  String get requestStatusRefused;

  /// No description provided for @requestFrom.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String requestFrom(String name);

  /// No description provided for @requestNewsMark.
  ///
  /// In en, this message translates to:
  /// **'New update'**
  String get requestNewsMark;

  /// No description provided for @requestHolder.
  ///
  /// In en, this message translates to:
  /// **'Now with'**
  String get requestHolder;

  /// No description provided for @requestSentBy.
  ///
  /// In en, this message translates to:
  /// **'Sent by'**
  String get requestSentBy;

  /// No description provided for @requestCreatedAt.
  ///
  /// In en, this message translates to:
  /// **'Sent at'**
  String get requestCreatedAt;

  /// No description provided for @requestPhotosWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the photos to upload; then it is sent'**
  String get requestPhotosWaiting;

  /// No description provided for @requestTimeline.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get requestTimeline;

  /// No description provided for @requestByMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get requestByMe;

  /// No description provided for @requestEventCreated.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get requestEventCreated;

  /// No description provided for @requestEventForwarded.
  ///
  /// In en, this message translates to:
  /// **'Forwarded to {name}'**
  String requestEventForwarded(String name);

  /// No description provided for @requestEventForwardedNoName.
  ///
  /// In en, this message translates to:
  /// **'Forwarded'**
  String get requestEventForwardedNoName;

  /// No description provided for @requestEventAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {name}'**
  String requestEventAssigned(String name);

  /// No description provided for @requestEventAssignedNoName.
  ///
  /// In en, this message translates to:
  /// **'Assigned'**
  String get requestEventAssignedNoName;

  /// No description provided for @requestEventComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get requestEventComment;

  /// No description provided for @requestEventResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get requestEventResolved;

  /// No description provided for @requestEventReopened.
  ///
  /// In en, this message translates to:
  /// **'Reopened'**
  String get requestEventReopened;

  /// No description provided for @requestCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Write a comment'**
  String get requestCommentHint;

  /// No description provided for @requestCommentSend.
  ///
  /// In en, this message translates to:
  /// **'Send comment'**
  String get requestCommentSend;

  /// No description provided for @requestCommentSaved.
  ///
  /// In en, this message translates to:
  /// **'Comment saved. It goes when online.'**
  String get requestCommentSaved;

  /// No description provided for @requestCommentPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get requestCommentPending;

  /// No description provided for @requestCommentFailed.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this comment'**
  String get requestCommentFailed;

  /// No description provided for @requestClosedNoComment.
  ///
  /// In en, this message translates to:
  /// **'This is closed. Reopen it to comment.'**
  String get requestClosedNoComment;

  /// No description provided for @alertRequestChanged.
  ///
  /// In en, this message translates to:
  /// **'Update on your request: {title}'**
  String alertRequestChanged(String title);

  /// No description provided for @alertRequestAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned to you: {title}'**
  String alertRequestAssigned(String title);

  /// No description provided for @alertRequestResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved: {title}'**
  String alertRequestResolved(String title);

  /// No description provided for @alertRequestComment.
  ///
  /// In en, this message translates to:
  /// **'New comment: {title}'**
  String alertRequestComment(String title);

  /// No description provided for @requestQueueAreaManager.
  ///
  /// In en, this message translates to:
  /// **'Area manager'**
  String get requestQueueAreaManager;

  /// No description provided for @requestQueueSuperAdmin.
  ///
  /// In en, this message translates to:
  /// **'Super admin'**
  String get requestQueueSuperAdmin;

  /// No description provided for @requestEventStatusChanged.
  ///
  /// In en, this message translates to:
  /// **'Status changed: {status}'**
  String requestEventStatusChanged(String status);

  /// No description provided for @requestEventClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get requestEventClosed;

  /// No description provided for @requestResolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get requestResolution;

  /// No description provided for @requestReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get requestReopen;

  /// No description provided for @requestReopenTitle.
  ///
  /// In en, this message translates to:
  /// **'Reopen this request?'**
  String get requestReopenTitle;

  /// No description provided for @requestReopenBody.
  ///
  /// In en, this message translates to:
  /// **'Say why you reopen it. This needs the internet.'**
  String get requestReopenBody;

  /// No description provided for @requestReopenNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get requestReopenNoteHint;

  /// No description provided for @requestReopenDone.
  ///
  /// In en, this message translates to:
  /// **'Reopened'**
  String get requestReopenDone;

  /// No description provided for @requestReopenOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet. Try again when online.'**
  String get requestReopenOffline;

  /// No description provided for @requestReopenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reopen: {code}'**
  String requestReopenFailed(String code);

  /// No description provided for @requestErrNote.
  ///
  /// In en, this message translates to:
  /// **'Write the reason'**
  String get requestErrNote;

  /// No description provided for @requestErrNoteLong.
  ///
  /// In en, this message translates to:
  /// **'The reason is too long (at most 1000 letters)'**
  String get requestErrNoteLong;

  /// No description provided for @tagKindAbsconded.
  ///
  /// In en, this message translates to:
  /// **'Runaway'**
  String get tagKindAbsconded;

  /// No description provided for @tagKindLegal.
  ///
  /// In en, this message translates to:
  /// **'Legal action'**
  String get tagKindLegal;

  /// No description provided for @tagKindRefused.
  ///
  /// In en, this message translates to:
  /// **'Refuses to pay'**
  String get tagKindRefused;

  /// No description provided for @tagKindOther.
  ///
  /// In en, this message translates to:
  /// **'Bad tag'**
  String get tagKindOther;

  /// No description provided for @tagKindFraud.
  ///
  /// In en, this message translates to:
  /// **'Fraud suspected'**
  String get tagKindFraud;

  /// No description provided for @tagKindBrokenPromise.
  ///
  /// In en, this message translates to:
  /// **'Broken promises'**
  String get tagKindBrokenPromise;

  /// No description provided for @tagKindPlanEnded.
  ///
  /// In en, this message translates to:
  /// **'Long overdue'**
  String get tagKindPlanEnded;

  /// No description provided for @tagA11y.
  ///
  /// In en, this message translates to:
  /// **'Bad tag: {kind}'**
  String tagA11y(String kind);

  /// No description provided for @tagVisitA11y.
  ///
  /// In en, this message translates to:
  /// **'Last visit: {kind}'**
  String tagVisitA11y(String kind);

  /// No description provided for @tagRowPreview.
  ///
  /// In en, this message translates to:
  /// **'How the customer\'s row will look'**
  String get tagRowPreview;

  /// No description provided for @tagWatchPreview.
  ///
  /// In en, this message translates to:
  /// **'Watch only: the list shows \"Tagged\", without a coloured frame.'**
  String get tagWatchPreview;

  /// No description provided for @detailRunawayVisit.
  ///
  /// In en, this message translates to:
  /// **'The last visit says runaway · {when}'**
  String detailRunawayVisit(String when);

  /// No description provided for @homeFilterBroken.
  ///
  /// In en, this message translates to:
  /// **'Broken promise'**
  String get homeFilterBroken;

  /// No description provided for @homeFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nobody in this list'**
  String get homeFilterEmpty;

  /// No description provided for @homeFilterEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick another list above.'**
  String get homeFilterEmptyBody;

  /// No description provided for @homeFilterShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get homeFilterShowAll;

  /// No description provided for @homeFiltersA11y.
  ///
  /// In en, this message translates to:
  /// **'Work list filters'**
  String get homeFiltersA11y;

  /// No description provided for @quickCash.
  ///
  /// In en, this message translates to:
  /// **'Cash in hand'**
  String get quickCash;

  /// No description provided for @quickActionsA11y.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get quickActionsA11y;

  /// No description provided for @quickBadgeA11y.
  ///
  /// In en, this message translates to:
  /// **'{label}: {count} waiting'**
  String quickBadgeA11y(String label, String count);

  /// No description provided for @settingsSectionAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsSectionAccount;

  /// No description provided for @settingsSectionWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get settingsSectionWork;

  /// No description provided for @settingsSectionLocation.
  ///
  /// In en, this message translates to:
  /// **'Location & battery'**
  String get settingsSectionLocation;

  /// No description provided for @settingsSectionDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display & language'**
  String get settingsSectionDisplay;

  /// No description provided for @settingsSectionPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsSectionPrivacy;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'Help & about'**
  String get settingsSectionAbout;

  /// No description provided for @roleFieldStaff.
  ///
  /// In en, this message translates to:
  /// **'Field staff'**
  String get roleFieldStaff;

  /// No description provided for @roleBranchManager.
  ///
  /// In en, this message translates to:
  /// **'Branch manager'**
  String get roleBranchManager;

  /// No description provided for @roleAreaManager.
  ///
  /// In en, this message translates to:
  /// **'Area manager'**
  String get roleAreaManager;

  /// No description provided for @roleSuperAdmin.
  ///
  /// In en, this message translates to:
  /// **'Super admin'**
  String get roleSuperAdmin;

  /// No description provided for @roleViewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get roleViewer;

  /// No description provided for @settingsLogoutHint.
  ///
  /// In en, this message translates to:
  /// **'Everything must be synced first'**
  String get settingsLogoutHint;

  /// No description provided for @settingsSyncHint.
  ///
  /// In en, this message translates to:
  /// **'Sending status'**
  String get settingsSyncHint;

  /// No description provided for @settingsTrackingHint.
  ///
  /// In en, this message translates to:
  /// **'Only while on duty'**
  String get settingsTrackingHint;

  /// No description provided for @settingsTrackingOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsTrackingOn;

  /// No description provided for @settingsTrackingOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsTrackingOff;

  /// No description provided for @settingsTrackingProblem.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get settingsTrackingProblem;

  /// No description provided for @settingsBatteryGuideHint.
  ///
  /// In en, this message translates to:
  /// **'Steps for your phone brand'**
  String get settingsBatteryGuideHint;

  /// No description provided for @settingsLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'The language of the app'**
  String get settingsLanguageHint;

  /// No description provided for @settingsDigitsHint.
  ///
  /// In en, this message translates to:
  /// **'Digit style'**
  String get settingsDigitsHint;

  /// No description provided for @settingsThemeHint.
  ///
  /// In en, this message translates to:
  /// **'Light or dark screen'**
  String get settingsThemeHint;

  /// No description provided for @settingsHighContrastTitle.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get settingsHighContrastTitle;

  /// No description provided for @settingsHighContrastHint.
  ///
  /// In en, this message translates to:
  /// **'Easier to read in sunlight'**
  String get settingsHighContrastHint;

  /// No description provided for @settingsDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get settingsDeviceTitle;

  /// No description provided for @settingsDeviceHint.
  ///
  /// In en, this message translates to:
  /// **'For the office, if asked'**
  String get settingsDeviceHint;

  /// No description provided for @settingsServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsServerTitle;

  /// No description provided for @settingsServerHint.
  ///
  /// In en, this message translates to:
  /// **'Where the app sends its work'**
  String get settingsServerHint;

  /// No description provided for @settingsServerLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get settingsServerLive;

  /// No description provided for @settingsServerDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get settingsServerDemo;

  /// No description provided for @settingsMeHint.
  ///
  /// In en, this message translates to:
  /// **'Language, theme, location, privacy'**
  String get settingsMeHint;

  /// No description provided for @settingsCalendarHint.
  ///
  /// In en, this message translates to:
  /// **'Holidays and duty hours'**
  String get settingsCalendarHint;

  /// No description provided for @statusReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get statusReturned;

  /// No description provided for @returnedCustomerMark.
  ///
  /// In en, this message translates to:
  /// **'Returned product customer'**
  String get returnedCustomerMark;

  /// No description provided for @returnedCustomerOnlyA11y.
  ///
  /// In en, this message translates to:
  /// **'Returned product customer, every invoice returned, cannot be opened'**
  String get returnedCustomerOnlyA11y;

  /// No description provided for @returnedInvoicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Returned invoices'**
  String get returnedInvoicesTitle;

  /// No description provided for @returnedInvoicesNote.
  ///
  /// In en, this message translates to:
  /// **'Returned in the ERP. Counted in no total and nothing can be collected on them.'**
  String get returnedInvoicesNote;

  /// No description provided for @returnedInvoiceNoPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments on this invoice'**
  String get returnedInvoiceNoPayments;

  /// No description provided for @returnedPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payments ({count})'**
  String returnedPaymentsTitle(String count);

  /// No description provided for @returnedPaymentMark.
  ///
  /// In en, this message translates to:
  /// **'Payment to a returned invoice · not counted'**
  String get returnedPaymentMark;

  /// No description provided for @lateSmall.
  ///
  /// In en, this message translates to:
  /// **'Small late'**
  String get lateSmall;

  /// No description provided for @lateBig.
  ///
  /// In en, this message translates to:
  /// **'Big late'**
  String get lateBig;

  /// No description provided for @lateHalfDay.
  ///
  /// In en, this message translates to:
  /// **'Half duty'**
  String get lateHalfDay;

  /// No description provided for @lateToday.
  ///
  /// In en, this message translates to:
  /// **'{time} late today'**
  String lateToday(String time);

  /// No description provided for @lateTodayHalf.
  ///
  /// In en, this message translates to:
  /// **'{time} late today · half duty'**
  String lateTodayHalf(String time);

  /// No description provided for @lateDay.
  ///
  /// In en, this message translates to:
  /// **'{time} late'**
  String lateDay(String time);

  /// No description provided for @lateDayHalf.
  ///
  /// In en, this message translates to:
  /// **'{time} late · half duty'**
  String lateDayHalf(String time);

  /// No description provided for @lateMakesAbsent.
  ///
  /// In en, this message translates to:
  /// **'This late made 1 absent day'**
  String get lateMakesAbsent;

  /// No description provided for @lateSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Late this month'**
  String get lateSummaryTitle;

  /// No description provided for @lateSmallProgress.
  ///
  /// In en, this message translates to:
  /// **'Small late {n}/{per}'**
  String lateSmallProgress(String n, String per);

  /// No description provided for @lateSmallCount.
  ///
  /// In en, this message translates to:
  /// **'Small late {n}'**
  String lateSmallCount(String n);

  /// No description provided for @lateBigProgress.
  ///
  /// In en, this message translates to:
  /// **'Big late {n}/{per}'**
  String lateBigProgress(String n, String per);

  /// No description provided for @lateDeduct.
  ///
  /// In en, this message translates to:
  /// **'{days} days deducted'**
  String lateDeduct(String days);

  /// No description provided for @lateNoneThisMonth.
  ///
  /// In en, this message translates to:
  /// **'No late days this month'**
  String get lateNoneThisMonth;

  /// No description provided for @lateTotals.
  ///
  /// In en, this message translates to:
  /// **'In all: small late {small} · big late {big}'**
  String lateTotals(String small, String big);

  /// No description provided for @lateRuleGrace.
  ///
  /// In en, this message translates to:
  /// **'Up to {grace} is not late'**
  String lateRuleGrace(String grace);

  /// No description provided for @lateRuleSmall.
  ///
  /// In en, this message translates to:
  /// **'Late under {big}: every {n} = 1 absent day'**
  String lateRuleSmall(String big, String n);

  /// No description provided for @lateRuleSmallOff.
  ///
  /// In en, this message translates to:
  /// **'Late under {big}: no day deducted'**
  String lateRuleSmallOff(String big);

  /// No description provided for @lateRuleAll.
  ///
  /// In en, this message translates to:
  /// **'Late: every {n} = 1 absent day'**
  String lateRuleAll(String n);

  /// No description provided for @lateRuleAllOff.
  ///
  /// In en, this message translates to:
  /// **'Late days are not deducted'**
  String get lateRuleAllOff;

  /// No description provided for @lateRuleBig.
  ///
  /// In en, this message translates to:
  /// **'{big} or more late: half duty that day (½ day deducted)'**
  String lateRuleBig(String big);

  /// No description provided for @lateRuleReset.
  ///
  /// In en, this message translates to:
  /// **'Counting starts again every month'**
  String get lateRuleReset;

  /// No description provided for @attMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'My month'**
  String get attMonthTitle;

  /// No description provided for @monthOpen.
  ///
  /// In en, this message translates to:
  /// **'My month'**
  String get monthOpen;

  /// No description provided for @monthPrev.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get monthPrev;

  /// No description provided for @monthNext.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get monthNext;

  /// No description provided for @monthNoDays.
  ///
  /// In en, this message translates to:
  /// **'No days of this month on this phone'**
  String get monthNoDays;

  /// No description provided for @monthEstimate.
  ///
  /// In en, this message translates to:
  /// **'Offline: worked out from the days on this phone. The server\'s count comes when online.'**
  String get monthEstimate;

  /// No description provided for @monthSavedAt.
  ///
  /// In en, this message translates to:
  /// **'Saved count · {time}'**
  String monthSavedAt(String time);

  /// No description provided for @marksPaidEarlier.
  ///
  /// In en, this message translates to:
  /// **'paid earlier, not for the current promise'**
  String get marksPaidEarlier;

  /// No description provided for @marksPromiseBroken.
  ///
  /// In en, this message translates to:
  /// **'Latest promise broken'**
  String get marksPromiseBroken;

  /// No description provided for @marksPromisePartial.
  ///
  /// In en, this message translates to:
  /// **'Latest promise partly kept'**
  String get marksPromisePartial;

  /// No description provided for @promiseMarkBroken.
  ///
  /// In en, this message translates to:
  /// **'Promise broken · {days}'**
  String promiseMarkBroken(String days);

  /// No description provided for @promiseMarkBrokenTimes.
  ///
  /// In en, this message translates to:
  /// **'Promise broken ×{n} · {days}'**
  String promiseMarkBrokenTimes(String n, String days);

  /// No description provided for @promiseMarkPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly kept {paid} of {total} · {days}'**
  String promiseMarkPartial(String paid, String total, String days);

  /// No description provided for @promiseMarkPaidOpen.
  ///
  /// In en, this message translates to:
  /// **'Paid · promise open {date}'**
  String promiseMarkPaidOpen(String date);

  /// No description provided for @promiseMarkPaidOpenNoDate.
  ///
  /// In en, this message translates to:
  /// **'Paid · promise open'**
  String get promiseMarkPaidOpenNoDate;

  /// No description provided for @promiseMarkAgain.
  ///
  /// In en, this message translates to:
  /// **'Promised again {date}'**
  String promiseMarkAgain(String date);

  /// No description provided for @promiseMarkAgainNoDate.
  ///
  /// In en, this message translates to:
  /// **'Promised again'**
  String get promiseMarkAgainNoDate;

  /// No description provided for @promiseMarkOpen.
  ///
  /// In en, this message translates to:
  /// **'Promise open {date}'**
  String promiseMarkOpen(String date);

  /// No description provided for @promiseMarkOpenNoDate.
  ///
  /// In en, this message translates to:
  /// **'Promise open'**
  String get promiseMarkOpenNoDate;

  /// No description provided for @homeKpiBroken.
  ///
  /// In en, this message translates to:
  /// **'Broken promise'**
  String get homeKpiBroken;

  /// No description provided for @quickPromises.
  ///
  /// In en, this message translates to:
  /// **'Promise'**
  String get quickPromises;

  /// No description provided for @promiseScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Promises'**
  String get promiseScreenTitle;

  /// No description provided for @promiseTabBroken.
  ///
  /// In en, this message translates to:
  /// **'Broken'**
  String get promiseTabBroken;

  /// No description provided for @promiseTabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get promiseTabToday;

  /// No description provided for @promiseTabUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get promiseTabUpcoming;

  /// No description provided for @promiseTabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get promiseTabAll;

  /// No description provided for @promiseTabA11y.
  ///
  /// In en, this message translates to:
  /// **'{tab}: {count}'**
  String promiseTabA11y(String tab, String count);

  /// No description provided for @promiseTabEmpty.
  ///
  /// In en, this message translates to:
  /// **'No promises here'**
  String get promiseTabEmpty;

  /// No description provided for @promiseBrokenEmpty.
  ///
  /// In en, this message translates to:
  /// **'No broken promises'**
  String get promiseBrokenEmpty;

  /// No description provided for @promiseBrokenEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Everyone kept their promise or has paid since.'**
  String get promiseBrokenEmptyBody;

  /// No description provided for @promiseResolvedKept.
  ///
  /// In en, this message translates to:
  /// **'Promise kept'**
  String get promiseResolvedKept;

  /// No description provided for @promiseResolvedPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid after the promise broke'**
  String get promiseResolvedPaid;

  /// No description provided for @promiseForDate.
  ///
  /// In en, this message translates to:
  /// **'for {date}'**
  String promiseForDate(String date);

  /// No description provided for @promiseHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Promise history'**
  String get promiseHistoryTitle;

  /// No description provided for @promiseHistorySeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get promiseHistorySeeAll;

  /// No description provided for @promiseHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No promises yet'**
  String get promiseHistoryEmpty;

  /// No description provided for @promiseHistoryRow.
  ///
  /// In en, this message translates to:
  /// **'{amount} for {date}'**
  String promiseHistoryRow(String amount, String date);

  /// No description provided for @promiseHistoryMadeOn.
  ///
  /// In en, this message translates to:
  /// **'made {date}'**
  String promiseHistoryMadeOn(String date);

  /// No description provided for @promiseHistoryPaidTowards.
  ///
  /// In en, this message translates to:
  /// **'Paid towards it {paid} of {total}'**
  String promiseHistoryPaidTowards(String paid, String total);

  /// No description provided for @promiseHistoryOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet: these are the promises on this phone. Pull down to load the full history.'**
  String get promiseHistoryOffline;

  /// No description provided for @promiseHistoryNotFound.
  ///
  /// In en, this message translates to:
  /// **'The server does not have this customer in your list. These are the promises on this phone.'**
  String get promiseHistoryNotFound;

  /// No description provided for @promiseHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the full history. These are the promises on this phone.'**
  String get promiseHistoryFailed;

  /// No description provided for @promiseHistoryMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get promiseHistoryMore;

  /// No description provided for @promiseMonthNone.
  ///
  /// In en, this message translates to:
  /// **'No promises this month'**
  String get promiseMonthNone;

  /// No description provided for @promiseMonthMade.
  ///
  /// In en, this message translates to:
  /// **'Promises this month: {n}'**
  String promiseMonthMade(String n);

  /// No description provided for @promiseMonthKept.
  ///
  /// In en, this message translates to:
  /// **'{n} kept'**
  String promiseMonthKept(String n);

  /// No description provided for @promiseMonthBroken.
  ///
  /// In en, this message translates to:
  /// **'{n} broken'**
  String promiseMonthBroken(String n);

  /// No description provided for @promiseMonthPartial.
  ///
  /// In en, this message translates to:
  /// **'{n} partly kept'**
  String promiseMonthPartial(String n);

  /// No description provided for @erpAgeJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get erpAgeJustNow;

  /// No description provided for @erpAgeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String erpAgeMinutes(String n);

  /// No description provided for @erpAgeHours.
  ///
  /// In en, this message translates to:
  /// **'{n} h ago'**
  String erpAgeHours(String n);

  /// No description provided for @erpAgeDays.
  ///
  /// In en, this message translates to:
  /// **'{n, select, 1{1 day ago} other{{n} days ago}}'**
  String erpAgeDays(String n);

  /// No description provided for @freshPullUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated from the ERP · {age}'**
  String freshPullUpdated(String age);

  /// No description provided for @freshPullPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly updated from the ERP; the rest comes with the next sync'**
  String get freshPullPartial;

  /// No description provided for @freshPullRecent.
  ///
  /// In en, this message translates to:
  /// **'ERP data is up to date · updated {age}'**
  String freshPullRecent(String age);

  /// No description provided for @freshPullBusy.
  ///
  /// In en, this message translates to:
  /// **'The ERP update is running, last update {age}'**
  String freshPullBusy(String age);

  /// No description provided for @freshPullErpDown.
  ///
  /// In en, this message translates to:
  /// **'The ERP didn\'t answer, last update {age}'**
  String freshPullErpDown(String age);

  /// No description provided for @freshPullErpDownNoTime.
  ///
  /// In en, this message translates to:
  /// **'The ERP didn\'t answer. Showing the office\'s latest data.'**
  String get freshPullErpDownNoTime;

  /// No description provided for @freshPullSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced with the server'**
  String get freshPullSynced;

  /// No description provided for @freshPullOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet. Showing the data saved on this phone.'**
  String get freshPullOffline;

  /// No description provided for @freshPullFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sync. Showing the saved data. Code: {code}'**
  String freshPullFailed(String code);

  /// No description provided for @homeErpUpdated.
  ///
  /// In en, this message translates to:
  /// **'ERP update {age}'**
  String homeErpUpdated(String age);

  /// No description provided for @homeErpUpdatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Last update from the ERP: {age}'**
  String homeErpUpdatedLabel(String age);

  /// No description provided for @customerFreshErp.
  ///
  /// In en, this message translates to:
  /// **'From the ERP · {age}'**
  String customerFreshErp(String age);

  /// No description provided for @customerFreshNotInErp.
  ///
  /// In en, this message translates to:
  /// **'Not found in the ERP, last update {age}'**
  String customerFreshNotInErp(String age);

  /// No description provided for @locationGateDutyTitle.
  ///
  /// In en, this message translates to:
  /// **'Location is needed for duty'**
  String get locationGateDutyTitle;

  /// No description provided for @locationGateDutyBody.
  ///
  /// In en, this message translates to:
  /// **'Your work is recorded with your location, also while the app is closed. Do the steps below; the app opens again by itself.'**
  String get locationGateDutyBody;

  /// No description provided for @locationGateStepPermission.
  ///
  /// In en, this message translates to:
  /// **'1. Allow location'**
  String get locationGateStepPermission;

  /// No description provided for @locationGateStepPermissionHint.
  ///
  /// In en, this message translates to:
  /// **'Press the button and choose \"While using the app\".'**
  String get locationGateStepPermissionHint;

  /// No description provided for @locationGateStepAlways.
  ///
  /// In en, this message translates to:
  /// **'2. Choose \"Allow all the time\"'**
  String get locationGateStepAlways;

  /// No description provided for @locationGateStepAlwaysHint.
  ///
  /// In en, this message translates to:
  /// **'On the screen that opens: Permissions → Location → \"Allow all the time\". Then come back to the app.'**
  String get locationGateStepAlwaysHint;

  /// No description provided for @locationGateStepGps.
  ///
  /// In en, this message translates to:
  /// **'3. Turn on GPS'**
  String get locationGateStepGps;

  /// No description provided for @locationGateStepGpsHint.
  ///
  /// In en, this message translates to:
  /// **'Press the button, then \"OK\" in the box that appears.'**
  String get locationGateStepGpsHint;

  /// No description provided for @locationGateAllowAlways.
  ///
  /// In en, this message translates to:
  /// **'Allow all the time'**
  String get locationGateAllowAlways;

  /// No description provided for @locationGateStepDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get locationGateStepDone;

  /// No description provided for @locationGateStepTodo.
  ///
  /// In en, this message translates to:
  /// **'Still to do'**
  String get locationGateStepTodo;

  /// No description provided for @actionLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Location needed'**
  String get actionLocationTitle;

  /// No description provided for @actionLocationOff.
  ///
  /// In en, this message translates to:
  /// **'GPS is off. Turn it on, then save again.'**
  String get actionLocationOff;

  /// No description provided for @actionLocationPermission.
  ///
  /// In en, this message translates to:
  /// **'The app may not use your location. Allow it, then save again.'**
  String get actionLocationPermission;

  /// No description provided for @actionLocationNoFix.
  ///
  /// In en, this message translates to:
  /// **'Your location is not found yet. Stand in the open for a moment and save again.'**
  String get actionLocationNoFix;

  /// No description provided for @prospectLocationRequired.
  ///
  /// In en, this message translates to:
  /// **'Your location is saved with it (office rule).'**
  String get prospectLocationRequired;

  /// No description provided for @trackingAlertGpsOffTitle.
  ///
  /// In en, this message translates to:
  /// **'GPS is off — turn it on now'**
  String get trackingAlertGpsOffTitle;

  /// No description provided for @trackingAlertGpsOffBody.
  ///
  /// In en, this message translates to:
  /// **'You are on duty: location is needed. Tap to turn it on.'**
  String get trackingAlertGpsOffBody;

  /// No description provided for @trackingAlertLostTitle.
  ///
  /// In en, this message translates to:
  /// **'Your location is not arriving — open the app'**
  String get trackingAlertLostTitle;

  /// No description provided for @trackingAlertLostBody.
  ///
  /// In en, this message translates to:
  /// **'Open the app once so your location is sent again.'**
  String get trackingAlertLostBody;

  /// No description provided for @trackingAlertChannel.
  ///
  /// In en, this message translates to:
  /// **'Location alerts'**
  String get trackingAlertChannel;

  /// No description provided for @pushChannelPromises.
  ///
  /// In en, this message translates to:
  /// **'Promise reminders'**
  String get pushChannelPromises;

  /// No description provided for @pushChannelGeneral.
  ///
  /// In en, this message translates to:
  /// **'Messages and notices'**
  String get pushChannelGeneral;

  /// No description provided for @hrAttendanceTitle.
  ///
  /// In en, this message translates to:
  /// **'My attendance (ERP)'**
  String get hrAttendanceTitle;

  /// No description provided for @hrOffDayTitle.
  ///
  /// In en, this message translates to:
  /// **'My weekly off'**
  String get hrOffDayTitle;

  /// No description provided for @hrPayslipTitle.
  ///
  /// In en, this message translates to:
  /// **'My salary'**
  String get hrPayslipTitle;

  /// No description provided for @hrAdvanceTitle.
  ///
  /// In en, this message translates to:
  /// **'My advance'**
  String get hrAdvanceTitle;

  /// No description provided for @hrTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'My target'**
  String get hrTargetTitle;

  /// No description provided for @hrSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'The office\'s records (ERP)'**
  String get hrSettingsTitle;

  /// No description provided for @hrMeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance, salary, advance, target'**
  String get hrMeSubtitle;

  /// No description provided for @hrSourceErp.
  ///
  /// In en, this message translates to:
  /// **'as the office counts it'**
  String get hrSourceErp;

  /// No description provided for @hrSourceLocal.
  ///
  /// In en, this message translates to:
  /// **'as the app counts it'**
  String get hrSourceLocal;

  /// No description provided for @hrStale.
  ///
  /// In en, this message translates to:
  /// **'Last ERP data · {at}'**
  String hrStale(String at);

  /// No description provided for @hrSavedAt.
  ///
  /// In en, this message translates to:
  /// **'Saved on the phone · {at}'**
  String hrSavedAt(String at);

  /// No description provided for @hrLocked.
  ///
  /// In en, this message translates to:
  /// **'payroll finalized'**
  String get hrLocked;

  /// No description provided for @hrReasonSyncOff.
  ///
  /// In en, this message translates to:
  /// **'ERP link off'**
  String get hrReasonSyncOff;

  /// No description provided for @hrReasonNotLinked.
  ///
  /// In en, this message translates to:
  /// **'no ERP employee'**
  String get hrReasonNotLinked;

  /// No description provided for @hrReasonErpHrOff.
  ///
  /// In en, this message translates to:
  /// **'HR off in the ERP'**
  String get hrReasonErpHrOff;

  /// No description provided for @hrReasonErpDown.
  ///
  /// In en, this message translates to:
  /// **'the ERP did not answer'**
  String get hrReasonErpDown;

  /// No description provided for @hrReasonUnknown.
  ///
  /// In en, this message translates to:
  /// **'reason not known'**
  String get hrReasonUnknown;

  /// No description provided for @hrOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline — look again when there is network'**
  String get hrOffline;

  /// No description provided for @hrOfflineShowingSaved.
  ///
  /// In en, this message translates to:
  /// **'Offline: you are seeing what was saved on the phone.'**
  String get hrOfflineShowingSaved;

  /// No description provided for @hrFeatureOff.
  ///
  /// In en, this message translates to:
  /// **'The office has not turned the ERP records on yet.'**
  String get hrFeatureOff;

  /// No description provided for @hrNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Your account is not linked to an ERP employee — tell the office'**
  String get hrNotLinked;

  /// No description provided for @hrNotLinkedBody.
  ///
  /// In en, this message translates to:
  /// **'Once the office links it, your attendance, salary and target will show here.'**
  String get hrNotLinkedBody;

  /// No description provided for @hrErpDown.
  ///
  /// In en, this message translates to:
  /// **'The ERP is not answering right now.'**
  String get hrErpDown;

  /// No description provided for @hrMonthSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'The month'**
  String get hrMonthSummaryTitle;

  /// No description provided for @hrNoSummary.
  ///
  /// In en, this message translates to:
  /// **'The month\'s figures have not come yet.'**
  String get hrNoSummary;

  /// No description provided for @hrNoDays.
  ///
  /// In en, this message translates to:
  /// **'No days in this month'**
  String get hrNoDays;

  /// No description provided for @hrDays.
  ///
  /// In en, this message translates to:
  /// **'{days, select, 1{1 day} other{{days} days}}'**
  String hrDays(String days);

  /// No description provided for @hrPayableDays.
  ///
  /// In en, this message translates to:
  /// **'Days payable'**
  String get hrPayableDays;

  /// No description provided for @hrDeductionDays.
  ///
  /// In en, this message translates to:
  /// **'Days deducted'**
  String get hrDeductionDays;

  /// No description provided for @hrPresentDays.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get hrPresentDays;

  /// No description provided for @hrAbsentDays.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get hrAbsentDays;

  /// No description provided for @hrHalfDays.
  ///
  /// In en, this message translates to:
  /// **'Half days'**
  String get hrHalfDays;

  /// No description provided for @hrLates.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get hrLates;

  /// No description provided for @hrLateCounts.
  ///
  /// In en, this message translates to:
  /// **'small {small} · big {big}'**
  String hrLateCounts(String small, String big);

  /// No description provided for @hrOffDayDuties.
  ///
  /// In en, this message translates to:
  /// **'Off-day duty'**
  String get hrOffDayDuties;

  /// No description provided for @hrOffDayDutyWithPay.
  ///
  /// In en, this message translates to:
  /// **'{days} days · {money}'**
  String hrOffDayDutyWithPay(String days, String money);

  /// No description provided for @hrOvertime.
  ///
  /// In en, this message translates to:
  /// **'Overtime'**
  String get hrOvertime;

  /// No description provided for @hrOvertimeOf.
  ///
  /// In en, this message translates to:
  /// **'overtime {dur}'**
  String hrOvertimeOf(String dur);

  /// No description provided for @hrOffDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Off days'**
  String get hrOffDaysLabel;

  /// No description provided for @hrOffsAndHolidays.
  ///
  /// In en, this message translates to:
  /// **'weekly off {offs} · holidays {holidays}'**
  String hrOffsAndHolidays(String offs, String holidays);

  /// No description provided for @hrPendingDays.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get hrPendingDays;

  /// No description provided for @hrHalfDay.
  ///
  /// In en, this message translates to:
  /// **'Half duty'**
  String get hrHalfDay;

  /// No description provided for @hrOffDayDutyBadge.
  ///
  /// In en, this message translates to:
  /// **'off-day duty'**
  String get hrOffDayDutyBadge;

  /// No description provided for @hrDayLate.
  ///
  /// In en, this message translates to:
  /// **'{dur} late'**
  String hrDayLate(String dur);

  /// No description provided for @hrCorrected.
  ///
  /// In en, this message translates to:
  /// **'The office corrected it'**
  String get hrCorrected;

  /// No description provided for @hrCorrectedBy.
  ///
  /// In en, this message translates to:
  /// **'The office corrected it: {reason}'**
  String hrCorrectedBy(String reason);

  /// No description provided for @hrStatusPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get hrStatusPresent;

  /// No description provided for @hrStatusHalfDay.
  ///
  /// In en, this message translates to:
  /// **'Half duty'**
  String get hrStatusHalfDay;

  /// No description provided for @hrStatusAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get hrStatusAbsent;

  /// No description provided for @hrStatusHoliday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get hrStatusHoliday;

  /// No description provided for @hrStatusWeeklyOff.
  ///
  /// In en, this message translates to:
  /// **'Weekly off'**
  String get hrStatusWeeklyOff;

  /// No description provided for @hrStatusOffDayDuty.
  ///
  /// In en, this message translates to:
  /// **'Off-day duty'**
  String get hrStatusOffDayDuty;

  /// No description provided for @hrStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get hrStatusPending;

  /// No description provided for @hrStatusNotEmployed.
  ///
  /// In en, this message translates to:
  /// **'Not employed'**
  String get hrStatusNotEmployed;

  /// No description provided for @hrRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'The rules'**
  String get hrRulesTitle;

  /// No description provided for @hrRulePerDay.
  ///
  /// In en, this message translates to:
  /// **'One day\'s pay = the month\'s gross ÷ 30'**
  String get hrRulePerDay;

  /// No description provided for @hrRuleAbsent.
  ///
  /// In en, this message translates to:
  /// **'One absent day = one day\'s pay cut'**
  String get hrRuleAbsent;

  /// No description provided for @hrRuleBigLate.
  ///
  /// In en, this message translates to:
  /// **'A big late = half duty (half a day\'s pay cut)'**
  String get hrRuleBigLate;

  /// No description provided for @hrRuleSmallLate.
  ///
  /// In en, this message translates to:
  /// **'3 small lates = one day\'s pay cut'**
  String get hrRuleSmallLate;

  /// No description provided for @hrRuleOffDayDuty.
  ///
  /// In en, this message translates to:
  /// **'Attendance before 4 pm on a weekly off is off-day duty: 300 taka (or your own rate)'**
  String get hrRuleOffDayDuty;

  /// No description provided for @hrRuleOffDayDutyPaid.
  ///
  /// In en, this message translates to:
  /// **'Attendance before 4 pm on a weekly off is off-day duty; {money} this month'**
  String hrRuleOffDayDutyPaid(String money);

  /// No description provided for @hrRuleOvertime.
  ///
  /// In en, this message translates to:
  /// **'On an off day, overtime counts after 9 pm'**
  String get hrRuleOvertime;

  /// No description provided for @hrOffDayDutyHint.
  ///
  /// In en, this message translates to:
  /// **'Give attendance before 4 pm and off-day duty pays 300 taka'**
  String get hrOffDayDutyHint;

  /// No description provided for @hrOffDayChooseWork.
  ///
  /// In en, this message translates to:
  /// **'I will work'**
  String get hrOffDayChooseWork;

  /// No description provided for @hrOffDayChooseOff.
  ///
  /// In en, this message translates to:
  /// **'I will stay off'**
  String get hrOffDayChooseOff;

  /// No description provided for @hrOffDayWillWork.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get hrOffDayWillWork;

  /// No description provided for @hrOffDayWillRest.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get hrOffDayWillRest;

  /// No description provided for @hrOffDayWindowOpen.
  ///
  /// In en, this message translates to:
  /// **'You can choose until 12 noon'**
  String get hrOffDayWindowOpen;

  /// No description provided for @hrOffDayTimeLeft.
  ///
  /// In en, this message translates to:
  /// **'{dur} left'**
  String hrOffDayTimeLeft(String dur);

  /// No description provided for @hrOffDayOpensOn.
  ///
  /// In en, this message translates to:
  /// **'You can choose from {date}'**
  String hrOffDayOpensOn(String date);

  /// No description provided for @hrOffDayWindowClosed.
  ///
  /// In en, this message translates to:
  /// **'The time is over — it cannot be changed now'**
  String get hrOffDayWindowClosed;

  /// No description provided for @hrOffDaySavedWork.
  ///
  /// In en, this message translates to:
  /// **'Saved: you will work'**
  String get hrOffDaySavedWork;

  /// No description provided for @hrOffDaySavedOff.
  ///
  /// In en, this message translates to:
  /// **'Saved: you will stay off'**
  String get hrOffDaySavedOff;

  /// No description provided for @hrOffDayNeedsNet.
  ///
  /// In en, this message translates to:
  /// **'This needs the internet. Try again when there is network.'**
  String get hrOffDayNeedsNet;

  /// No description provided for @hrOffDayWindowRefused.
  ///
  /// In en, this message translates to:
  /// **'The time is over; it cannot be changed.'**
  String get hrOffDayWindowRefused;

  /// No description provided for @hrOffDayErpRefused.
  ///
  /// In en, this message translates to:
  /// **'The office\'s records refused it. Tell the branch office.'**
  String get hrOffDayErpRefused;

  /// No description provided for @hrOffDayOfflineBanner.
  ///
  /// In en, this message translates to:
  /// **'Offline: the saved list. Choosing needs network.'**
  String get hrOffDayOfflineBanner;

  /// No description provided for @hrNoOffDays.
  ///
  /// In en, this message translates to:
  /// **'No weekly off is coming'**
  String get hrNoOffDays;

  /// No description provided for @hrNoOffDaysBody.
  ///
  /// In en, this message translates to:
  /// **'No off day is left in this month.'**
  String get hrNoOffDaysBody;

  /// No description provided for @hrHolidayOn.
  ///
  /// In en, this message translates to:
  /// **'{weekday} · holiday'**
  String hrHolidayOn(String weekday);

  /// No description provided for @hrOffDayCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly off on {date} — will you work?'**
  String hrOffDayCardTitle(String date);

  /// No description provided for @hrPayNet.
  ///
  /// In en, this message translates to:
  /// **'Net pay'**
  String get hrPayNet;

  /// No description provided for @hrPayDraft.
  ///
  /// In en, this message translates to:
  /// **'draft'**
  String get hrPayDraft;

  /// No description provided for @hrPayFinalized.
  ///
  /// In en, this message translates to:
  /// **'final'**
  String get hrPayFinalized;

  /// No description provided for @hrPayDraftHint.
  ///
  /// In en, this message translates to:
  /// **'The office has not finalized it yet; it can still change.'**
  String get hrPayDraftHint;

  /// No description provided for @hrPayPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get hrPayPaid;

  /// No description provided for @hrPayUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get hrPayUnpaid;

  /// No description provided for @hrPayComponents.
  ///
  /// In en, this message translates to:
  /// **'What the salary is made of'**
  String get hrPayComponents;

  /// No description provided for @hrPayGross.
  ///
  /// In en, this message translates to:
  /// **'Gross'**
  String get hrPayGross;

  /// No description provided for @hrPayPerDay.
  ///
  /// In en, this message translates to:
  /// **'One day is {money} (gross ÷ 30)'**
  String hrPayPerDay(String money);

  /// No description provided for @hrPayBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic salary'**
  String get hrPayBasic;

  /// No description provided for @hrPayHouseRent.
  ///
  /// In en, this message translates to:
  /// **'House rent'**
  String get hrPayHouseRent;

  /// No description provided for @hrPayMedical.
  ///
  /// In en, this message translates to:
  /// **'Medical'**
  String get hrPayMedical;

  /// No description provided for @hrPayTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get hrPayTransport;

  /// No description provided for @hrPayMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile allowance'**
  String get hrPayMobile;

  /// No description provided for @hrPayOther.
  ///
  /// In en, this message translates to:
  /// **'Other allowance'**
  String get hrPayOther;

  /// No description provided for @hrPayDeductions.
  ///
  /// In en, this message translates to:
  /// **'What was taken off'**
  String get hrPayDeductions;

  /// No description provided for @hrPayNoDeductions.
  ///
  /// In en, this message translates to:
  /// **'Nothing was taken off this month'**
  String get hrPayNoDeductions;

  /// No description provided for @hrPayDeductAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get hrPayDeductAbsent;

  /// No description provided for @hrPayDeductHalfDay.
  ///
  /// In en, this message translates to:
  /// **'Half days'**
  String get hrPayDeductHalfDay;

  /// No description provided for @hrPayDeductLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get hrPayDeductLate;

  /// No description provided for @hrPayDeductNotEmployed.
  ///
  /// In en, this message translates to:
  /// **'Not employed'**
  String get hrPayDeductNotEmployed;

  /// No description provided for @hrPayExplain.
  ///
  /// In en, this message translates to:
  /// **'{money} × {days} days'**
  String hrPayExplain(String money, String days);

  /// No description provided for @hrPayDeductionTotal.
  ///
  /// In en, this message translates to:
  /// **'Taken off in all'**
  String get hrPayDeductionTotal;

  /// No description provided for @hrPayCapped.
  ///
  /// In en, this message translates to:
  /// **'Capped: the full amount was {money}'**
  String hrPayCapped(String money);

  /// No description provided for @hrPayAdditions.
  ///
  /// In en, this message translates to:
  /// **'What was added'**
  String get hrPayAdditions;

  /// No description provided for @hrPayNoAdditions.
  ///
  /// In en, this message translates to:
  /// **'Nothing was added this month'**
  String get hrPayNoAdditions;

  /// No description provided for @hrPayOffDayPay.
  ///
  /// In en, this message translates to:
  /// **'Off-day duty pay'**
  String get hrPayOffDayPay;

  /// No description provided for @hrPayOffDayPayExplain.
  ///
  /// In en, this message translates to:
  /// **'worked {days} off days'**
  String hrPayOffDayPayExplain(String days);

  /// No description provided for @hrPayPerformanceBonus.
  ///
  /// In en, this message translates to:
  /// **'Performance bonus'**
  String get hrPayPerformanceBonus;

  /// No description provided for @hrPayOvertimeBonus.
  ///
  /// In en, this message translates to:
  /// **'Overtime bonus'**
  String get hrPayOvertimeBonus;

  /// No description provided for @hrPayAdditionTotal.
  ///
  /// In en, this message translates to:
  /// **'Added in all'**
  String get hrPayAdditionTotal;

  /// No description provided for @hrPayNone.
  ///
  /// In en, this message translates to:
  /// **'This month\'s salary is not made yet'**
  String get hrPayNone;

  /// No description provided for @hrPayNoneBody.
  ///
  /// In en, this message translates to:
  /// **'It will show here once the office has made it.'**
  String get hrPayNoneBody;

  /// No description provided for @hrAdvanceOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Still owed'**
  String get hrAdvanceOutstanding;

  /// No description provided for @hrAdvanceTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken in all'**
  String get hrAdvanceTaken;

  /// No description provided for @hrAdvanceRecovered.
  ///
  /// In en, this message translates to:
  /// **'Recovered'**
  String get hrAdvanceRecovered;

  /// No description provided for @hrAdvanceNextDeduction.
  ///
  /// In en, this message translates to:
  /// **'The next salary will take'**
  String get hrAdvanceNextDeduction;

  /// No description provided for @hrAdvanceDeductedThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Taken off this month'**
  String get hrAdvanceDeductedThisMonth;

  /// No description provided for @hrAdvanceLeftAfter.
  ///
  /// In en, this message translates to:
  /// **'Owed after this'**
  String get hrAdvanceLeftAfter;

  /// No description provided for @hrAdvanceItems.
  ///
  /// In en, this message translates to:
  /// **'The advances'**
  String get hrAdvanceItems;

  /// No description provided for @hrAdvanceMonthly.
  ///
  /// In en, this message translates to:
  /// **'{money} a month'**
  String hrAdvanceMonthly(String money);

  /// No description provided for @hrAdvanceNone.
  ///
  /// In en, this message translates to:
  /// **'You have no advance'**
  String get hrAdvanceNone;

  /// No description provided for @hrTargetCollection.
  ///
  /// In en, this message translates to:
  /// **'Collection target'**
  String get hrTargetCollection;

  /// No description provided for @hrTargetSales.
  ///
  /// In en, this message translates to:
  /// **'Sales target'**
  String get hrTargetSales;

  /// No description provided for @hrTargetOf.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get hrTargetOf;

  /// No description provided for @hrTargetLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get hrTargetLeft;

  /// No description provided for @hrTargetMet.
  ///
  /// In en, this message translates to:
  /// **'The target is met'**
  String get hrTargetMet;

  /// No description provided for @hrTargetPerDay.
  ///
  /// In en, this message translates to:
  /// **'{money} a day needed ({days} working days left)'**
  String hrTargetPerDay(String money, String days);

  /// No description provided for @hrTargetMonthOver.
  ///
  /// In en, this message translates to:
  /// **'The month is over'**
  String get hrTargetMonthOver;

  /// No description provided for @hrTargetNone.
  ///
  /// In en, this message translates to:
  /// **'No target this month'**
  String get hrTargetNone;

  /// No description provided for @hrTargetNoneBody.
  ///
  /// In en, this message translates to:
  /// **'It will show here once the office sets one.'**
  String get hrTargetNoneBody;

  /// No description provided for @hrTargetBranches.
  ///
  /// In en, this message translates to:
  /// **'By branch'**
  String get hrTargetBranches;

  /// No description provided for @hrTargetBranchLine.
  ///
  /// In en, this message translates to:
  /// **'collected {collection} · sales {sales} ({count})'**
  String hrTargetBranchLine(String collection, String sales, String count);

  /// No description provided for @hrTargetErpNote.
  ///
  /// In en, this message translates to:
  /// **'This is the ERP\'s monthly target. The app\'s daily target is separate.'**
  String get hrTargetErpNote;

  /// No description provided for @attOverrideBadge.
  ///
  /// In en, this message translates to:
  /// **'Changed by admin'**
  String get attOverrideBadge;

  /// No description provided for @attOverrideStatus.
  ///
  /// In en, this message translates to:
  /// **'Changed by admin: {status}'**
  String attOverrideStatus(String status);

  /// No description provided for @attOverrideReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String attOverrideReason(String reason);

  /// No description provided for @attOverrideBy.
  ///
  /// In en, this message translates to:
  /// **'{name} · {at}'**
  String attOverrideBy(String name, String at);

  /// No description provided for @attOverridePresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get attOverridePresent;

  /// No description provided for @attOverrideHalfDay.
  ///
  /// In en, this message translates to:
  /// **'Half day present'**
  String get attOverrideHalfDay;

  /// No description provided for @attOverrideAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get attOverrideAbsent;

  /// No description provided for @attOverrideLeave.
  ///
  /// In en, this message translates to:
  /// **'On leave'**
  String get attOverrideLeave;

  /// No description provided for @attOverrideHoliday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get attOverrideHoliday;

  /// No description provided for @attOverrideWeeklyOff.
  ///
  /// In en, this message translates to:
  /// **'Weekly off'**
  String get attOverrideWeeklyOff;

  /// No description provided for @attOverrideLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get attOverrideLate;

  /// No description provided for @attMonthPresent.
  ///
  /// In en, this message translates to:
  /// **'Present: {days} days'**
  String attMonthPresent(String days);

  /// No description provided for @attMarkPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get attMarkPresent;

  /// No description provided for @attMarkLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get attMarkLate;

  /// No description provided for @attMarkHalfDay.
  ///
  /// In en, this message translates to:
  /// **'Half day'**
  String get attMarkHalfDay;

  /// No description provided for @attMarkAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get attMarkAbsent;

  /// No description provided for @attMarkLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get attMarkLeave;

  /// No description provided for @attMarkHoliday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get attMarkHoliday;

  /// No description provided for @attMarkWeeklyOff.
  ///
  /// In en, this message translates to:
  /// **'Weekly off'**
  String get attMarkWeeklyOff;

  /// No description provided for @attMarkNoData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get attMarkNoData;

  /// No description provided for @attMarkUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get attMarkUpcoming;

  /// No description provided for @attMonthToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get attMonthToday;

  /// No description provided for @attColIn.
  ///
  /// In en, this message translates to:
  /// **'In'**
  String get attColIn;

  /// No description provided for @attColOut.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get attColOut;

  /// No description provided for @attColBreak.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get attColBreak;

  /// No description provided for @attBreakCount.
  ///
  /// In en, this message translates to:
  /// **'{duration} ({count})'**
  String attBreakCount(String duration, String count);

  /// No description provided for @attMonthStale.
  ///
  /// In en, this message translates to:
  /// **'Offline — last updated {time}'**
  String attMonthStale(String time);

  /// No description provided for @attMonthNotFetched.
  ///
  /// In en, this message translates to:
  /// **'Offline — this month has not been fetched yet'**
  String get attMonthNotFetched;

  /// No description provided for @attDayFutureLabel.
  ///
  /// In en, this message translates to:
  /// **'{date}, upcoming day: {mark}'**
  String attDayFutureLabel(String date, String mark);

  /// No description provided for @syncEntityCowork.
  ///
  /// In en, this message translates to:
  /// **'Joint work'**
  String get syncEntityCowork;

  /// No description provided for @syncEntityCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get syncEntityCustomers;

  /// No description provided for @syncEntityPins.
  ///
  /// In en, this message translates to:
  /// **'Location proposals'**
  String get syncEntityPins;

  /// No description provided for @syncEntityPromises.
  ///
  /// In en, this message translates to:
  /// **'Promises'**
  String get syncEntityPromises;

  /// No description provided for @syncEntityVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get syncEntityVisits;

  /// No description provided for @syncEntityTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get syncEntityTasks;

  /// No description provided for @syncProgressStarting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get syncProgressStarting;

  /// No description provided for @syncProgressLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading {what}: {count}'**
  String syncProgressLoading(String what, String count);

  /// No description provided for @syncProgressDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get syncProgressDone;

  /// No description provided for @showPin.
  ///
  /// In en, this message translates to:
  /// **'Show PIN'**
  String get showPin;

  /// No description provided for @hidePin.
  ///
  /// In en, this message translates to:
  /// **'Hide PIN'**
  String get hidePin;

  /// No description provided for @attendanceSaving.
  ///
  /// In en, this message translates to:
  /// **'Giving attendance…'**
  String get attendanceSaving;

  /// No description provided for @attendanceSavedTick.
  ///
  /// In en, this message translates to:
  /// **'Saved on the phone'**
  String get attendanceSavedTick;

  /// No description provided for @attendanceSavedIn.
  ///
  /// In en, this message translates to:
  /// **'Work started. It goes to the office when online.'**
  String get attendanceSavedIn;

  /// No description provided for @attendanceSavedOut.
  ///
  /// In en, this message translates to:
  /// **'Work ended. It goes to the office when online.'**
  String get attendanceSavedOut;

  /// No description provided for @attendanceUploadedAll.
  ///
  /// In en, this message translates to:
  /// **'All work is uploaded'**
  String get attendanceUploadedAll;

  /// No description provided for @attendanceUploadLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} item(s) still waiting — they go by themselves when the network is back'**
  String attendanceUploadLeft(String count);

  /// No description provided for @attendanceUploadRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get attendanceUploadRetry;

  /// No description provided for @loginWithPin.
  ///
  /// In en, this message translates to:
  /// **'Sign in with PIN'**
  String get loginWithPin;

  /// No description provided for @mapNoPinShort.
  ///
  /// In en, this message translates to:
  /// **'No location {count}'**
  String mapNoPinShort(String count);

  /// No description provided for @loginHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginHeroTitle;

  /// No description provided for @navAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get navAdmin;

  /// No description provided for @adminTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get adminTitle;

  /// No description provided for @adminOfflineNoData.
  ///
  /// In en, this message translates to:
  /// **'No internet. Connect and pull down to load.'**
  String get adminOfflineNoData;

  /// No description provided for @adminOfflineShowingLast.
  ///
  /// In en, this message translates to:
  /// **'No internet — showing what was loaded at {time}.'**
  String adminOfflineShowingLast(String time);

  /// No description provided for @adminOfflineAction.
  ///
  /// In en, this message translates to:
  /// **'No internet. Nothing was saved — try again when online.'**
  String get adminOfflineAction;

  /// No description provided for @adminForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission for this.'**
  String get adminForbidden;

  /// No description provided for @adminNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found in your area.'**
  String get adminNotFound;

  /// No description provided for @adminFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load. Try again.'**
  String get adminFailed;

  /// No description provided for @adminAsOf.
  ///
  /// In en, this message translates to:
  /// **'As of {time}'**
  String adminAsOf(String time);

  /// No description provided for @adminDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get adminDashboardTitle;

  /// No description provided for @adminDashboardHint.
  ///
  /// In en, this message translates to:
  /// **'Today\'s collection, attendance, visits and cash'**
  String get adminDashboardHint;

  /// No description provided for @adminLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Live staff'**
  String get adminLiveTitle;

  /// No description provided for @adminLiveHint.
  ///
  /// In en, this message translates to:
  /// **'Last locations and GPS status'**
  String get adminLiveHint;

  /// No description provided for @adminBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance today'**
  String get adminBoardTitle;

  /// No description provided for @adminBoardHint.
  ///
  /// In en, this message translates to:
  /// **'On duty, late, absent, on leave — and change a day'**
  String get adminBoardHint;

  /// No description provided for @adminCollectedToday.
  ///
  /// In en, this message translates to:
  /// **'Collected today'**
  String get adminCollectedToday;

  /// No description provided for @adminReceipts.
  ///
  /// In en, this message translates to:
  /// **'{count} receipts'**
  String adminReceipts(String count);

  /// No description provided for @adminTargetOf.
  ///
  /// In en, this message translates to:
  /// **'Target {value}'**
  String adminTargetOf(String value);

  /// No description provided for @adminErpPosted.
  ///
  /// In en, this message translates to:
  /// **'In the ERP'**
  String get adminErpPosted;

  /// No description provided for @adminPendingInErp.
  ///
  /// In en, this message translates to:
  /// **'Pending in ERP'**
  String get adminPendingInErp;

  /// No description provided for @adminPendingInErpAmount.
  ///
  /// In en, this message translates to:
  /// **'Pending in ERP {amount}'**
  String adminPendingInErpAmount(String amount);

  /// No description provided for @adminPendingInErpNote.
  ///
  /// In en, this message translates to:
  /// **'Field collections the ERP has not posted yet. Not an official balance.'**
  String get adminPendingInErpNote;

  /// No description provided for @adminThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get adminThisMonth;

  /// No description provided for @adminWorkToday.
  ///
  /// In en, this message translates to:
  /// **'Work today'**
  String get adminWorkToday;

  /// No description provided for @adminVisitsToday.
  ///
  /// In en, this message translates to:
  /// **'Visits today'**
  String get adminVisitsToday;

  /// No description provided for @adminPromisesDue.
  ///
  /// In en, this message translates to:
  /// **'Promises due today'**
  String get adminPromisesDue;

  /// No description provided for @adminOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue customers'**
  String get adminOverdue;

  /// No description provided for @adminPinApprovals.
  ///
  /// In en, this message translates to:
  /// **'Pins to approve'**
  String get adminPinApprovals;

  /// No description provided for @adminCashTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get adminCashTitle;

  /// No description provided for @adminCashInHand.
  ///
  /// In en, this message translates to:
  /// **'Cash with staff'**
  String get adminCashInHand;

  /// No description provided for @adminStaffCount.
  ///
  /// In en, this message translates to:
  /// **'{count} staff'**
  String adminStaffCount(String count);

  /// No description provided for @adminPendingDeposits.
  ///
  /// In en, this message translates to:
  /// **'Deposits to verify'**
  String get adminPendingDeposits;

  /// No description provided for @adminOverLimit.
  ///
  /// In en, this message translates to:
  /// **'Over cash limit'**
  String get adminOverLimit;

  /// No description provided for @adminErpLine.
  ///
  /// In en, this message translates to:
  /// **'ERP last synced {time}'**
  String adminErpLine(String time);

  /// No description provided for @adminErpNever.
  ///
  /// In en, this message translates to:
  /// **'ERP has not synced yet'**
  String get adminErpNever;

  /// No description provided for @adminErpFailed.
  ///
  /// In en, this message translates to:
  /// **'{count} failed to post'**
  String adminErpFailed(String count);

  /// No description provided for @adminPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get adminPresent;

  /// No description provided for @adminLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get adminLate;

  /// No description provided for @adminAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get adminAbsent;

  /// No description provided for @adminOnLeave.
  ///
  /// In en, this message translates to:
  /// **'On leave'**
  String get adminOnLeave;

  /// No description provided for @adminOnDutyNow.
  ///
  /// In en, this message translates to:
  /// **'On duty now'**
  String get adminOnDutyNow;

  /// No description provided for @adminHalfDayCount.
  ///
  /// In en, this message translates to:
  /// **'{count} half day'**
  String adminHalfDayCount(String count);

  /// No description provided for @adminAbsentLate.
  ///
  /// In en, this message translates to:
  /// **'{absent} absent · {late} late'**
  String adminAbsentLate(String absent, String late);

  /// No description provided for @adminTrackingTitle.
  ///
  /// In en, this message translates to:
  /// **'Tracking (on duty now)'**
  String get adminTrackingTitle;

  /// No description provided for @adminTrackingAllOk.
  ///
  /// In en, this message translates to:
  /// **'Everyone on duty is sending location.'**
  String get adminTrackingAllOk;

  /// No description provided for @adminNoOneOnDuty.
  ///
  /// In en, this message translates to:
  /// **'No one is on duty now.'**
  String get adminNoOneOnDuty;

  /// No description provided for @adminTrackOk.
  ///
  /// In en, this message translates to:
  /// **'Sending location'**
  String get adminTrackOk;

  /// No description provided for @adminTrackGpsOff.
  ///
  /// In en, this message translates to:
  /// **'GPS off'**
  String get adminTrackGpsOff;

  /// No description provided for @adminTrackPermission.
  ///
  /// In en, this message translates to:
  /// **'Location permission denied'**
  String get adminTrackPermission;

  /// No description provided for @adminTrackLost.
  ///
  /// In en, this message translates to:
  /// **'No signal'**
  String get adminTrackLost;

  /// No description provided for @adminTrackBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery saving blocks tracking'**
  String get adminTrackBattery;

  /// No description provided for @adminTrackOldApp.
  ///
  /// In en, this message translates to:
  /// **'Old app version'**
  String get adminTrackOldApp;

  /// No description provided for @adminSince.
  ///
  /// In en, this message translates to:
  /// **'since {time}'**
  String adminSince(String time);

  /// No description provided for @adminLastSignal.
  ///
  /// In en, this message translates to:
  /// **'last signal {time}'**
  String adminLastSignal(String time);

  /// No description provided for @adminLocationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Last locations'**
  String get adminLocationsTitle;

  /// No description provided for @adminLiveMapEmpty.
  ///
  /// In en, this message translates to:
  /// **'No positions yet today.'**
  String get adminLiveMapEmpty;

  /// No description provided for @adminMapLabel.
  ///
  /// In en, this message translates to:
  /// **'Map of {count} staff positions'**
  String adminMapLabel(String count);

  /// No description provided for @adminFresh.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get adminFresh;

  /// No description provided for @adminStale.
  ///
  /// In en, this message translates to:
  /// **'Old'**
  String get adminStale;

  /// No description provided for @adminLost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get adminLost;

  /// No description provided for @adminBattery.
  ///
  /// In en, this message translates to:
  /// **'battery {pct}'**
  String adminBattery(String pct);

  /// No description provided for @adminMock.
  ///
  /// In en, this message translates to:
  /// **'Fake GPS'**
  String get adminMock;

  /// No description provided for @adminApprox.
  ///
  /// In en, this message translates to:
  /// **'approximate'**
  String get adminApprox;

  /// No description provided for @adminFromAttendance.
  ///
  /// In en, this message translates to:
  /// **'from attendance'**
  String get adminFromAttendance;

  /// No description provided for @adminTodayWork.
  ///
  /// In en, this message translates to:
  /// **'{visits} visits · {amount}'**
  String adminTodayWork(String visits, String amount);

  /// No description provided for @adminPrevDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get adminPrevDay;

  /// No description provided for @adminNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get adminNextDay;

  /// No description provided for @adminTodayDate.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String adminTodayDate(String date);

  /// No description provided for @adminBoardEmpty.
  ///
  /// In en, this message translates to:
  /// **'No attendance on this date.'**
  String get adminBoardEmpty;

  /// No description provided for @adminGroupNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get adminGroupNotStarted;

  /// No description provided for @adminGroupOff.
  ///
  /// In en, this message translates to:
  /// **'Weekly off / holiday'**
  String get adminGroupOff;

  /// No description provided for @adminGroupDone.
  ///
  /// In en, this message translates to:
  /// **'Day finished'**
  String get adminGroupDone;

  /// No description provided for @adminFirstIn.
  ///
  /// In en, this message translates to:
  /// **'in {time}'**
  String adminFirstIn(String time);

  /// No description provided for @adminLastOut.
  ///
  /// In en, this message translates to:
  /// **'out {time}'**
  String adminLastOut(String time);

  /// No description provided for @adminLateBy.
  ///
  /// In en, this message translates to:
  /// **'late {duration}'**
  String adminLateBy(String duration);

  /// No description provided for @adminDayStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get adminDayStatus;

  /// No description provided for @adminFirstInLabel.
  ///
  /// In en, this message translates to:
  /// **'Work in'**
  String get adminFirstInLabel;

  /// No description provided for @adminLastOutLabel.
  ///
  /// In en, this message translates to:
  /// **'Work out'**
  String get adminLastOutLabel;

  /// No description provided for @adminDutyTime.
  ///
  /// In en, this message translates to:
  /// **'On duty'**
  String get adminDutyTime;

  /// No description provided for @adminBreakTime.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get adminBreakTime;

  /// No description provided for @adminOvertime.
  ///
  /// In en, this message translates to:
  /// **'Overtime'**
  String get adminOvertime;

  /// No description provided for @adminOverrideTitle.
  ///
  /// In en, this message translates to:
  /// **'Change this day'**
  String get adminOverrideTitle;

  /// No description provided for @adminOverrideHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the day\'s status and write why. The punches and photos stay as they are; the staff member is told.'**
  String get adminOverrideHint;

  /// No description provided for @adminOverrideReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (at least 5 letters)'**
  String get adminOverrideReason;

  /// No description provided for @adminOverrideReasonError.
  ///
  /// In en, this message translates to:
  /// **'Write a reason of at least 5 letters.'**
  String get adminOverrideReasonError;

  /// No description provided for @adminOverrideRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the change'**
  String get adminOverrideRemove;

  /// No description provided for @adminOverrideSave.
  ///
  /// In en, this message translates to:
  /// **'Save change'**
  String get adminOverrideSave;

  /// No description provided for @adminOverrideConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Change {name}\'s day, {date}?'**
  String adminOverrideConfirmTitle(String name, String date);

  /// No description provided for @adminOverrideConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'New status: {status}\nReason: {reason}\nIt is saved on the server at once and the staff member is told.'**
  String adminOverrideConfirmBody(String status, String reason);

  /// No description provided for @adminOverrideSaved.
  ///
  /// In en, this message translates to:
  /// **'Day changed.'**
  String get adminOverrideSaved;

  /// No description provided for @adminOverrideRemoved.
  ///
  /// In en, this message translates to:
  /// **'Change removed. The day follows its punches again.'**
  String get adminOverrideRemoved;

  /// No description provided for @adminOverrideHistory.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get adminOverrideHistory;

  /// No description provided for @adminErpSyncState.
  ///
  /// In en, this message translates to:
  /// **'ERP: {state}'**
  String adminErpSyncState(String state);

  /// No description provided for @adminErpSynced.
  ///
  /// In en, this message translates to:
  /// **'accepted'**
  String get adminErpSynced;

  /// No description provided for @adminErpRefused.
  ///
  /// In en, this message translates to:
  /// **'refused'**
  String get adminErpRefused;

  /// No description provided for @adminRuleFutureDate.
  ///
  /// In en, this message translates to:
  /// **'A day after today cannot be changed.'**
  String get adminRuleFutureDate;

  /// No description provided for @adminRuleOwnDay.
  ///
  /// In en, this message translates to:
  /// **'You cannot change your own attendance.'**
  String get adminRuleOwnDay;

  /// No description provided for @adminRuleLocked.
  ///
  /// In en, this message translates to:
  /// **'The ERP has finalised payroll for this day; it cannot be changed.'**
  String get adminRuleLocked;

  /// No description provided for @adminInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get adminInboxTitle;

  /// No description provided for @adminInboxHint.
  ///
  /// In en, this message translates to:
  /// **'Conflicts, tracking and other problems'**
  String get adminInboxHint;

  /// No description provided for @adminInboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs attention.'**
  String get adminInboxEmpty;

  /// No description provided for @adminInboxResolve.
  ///
  /// In en, this message translates to:
  /// **'Mark handled'**
  String get adminInboxResolve;

  /// No description provided for @adminInboxResolved.
  ///
  /// In en, this message translates to:
  /// **'Marked handled.'**
  String get adminInboxResolved;

  /// No description provided for @adminCollectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get adminCollectionsTitle;

  /// No description provided for @adminCollectionsHint.
  ///
  /// In en, this message translates to:
  /// **'Today\'s receipts, pending in ERP, conflicts'**
  String get adminCollectionsHint;

  /// No description provided for @adminCashHint.
  ///
  /// In en, this message translates to:
  /// **'Cash with each staff member and deposits'**
  String get adminCashHint;

  /// No description provided for @adminPromisesTitle.
  ///
  /// In en, this message translates to:
  /// **'Promises'**
  String get adminPromisesTitle;

  /// No description provided for @adminPromisesHint.
  ///
  /// In en, this message translates to:
  /// **'Due today and broken without follow-up'**
  String get adminPromisesHint;

  /// No description provided for @adminLookupTitle.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get adminLookupTitle;

  /// No description provided for @adminLookupHint.
  ///
  /// In en, this message translates to:
  /// **'Customer, staff, phone or code'**
  String get adminLookupHint;

  /// No description provided for @adminLookupHelp.
  ///
  /// In en, this message translates to:
  /// **'Type at least 2 letters and search.'**
  String get adminLookupHelp;

  /// No description provided for @adminOnlyReturned.
  ///
  /// In en, this message translates to:
  /// **'returned invoice only'**
  String get adminOnlyReturned;

  /// No description provided for @adminApprovalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get adminApprovalsTitle;

  /// No description provided for @adminApprovalsHint.
  ///
  /// In en, this message translates to:
  /// **'Leave, pins, tags and new phones'**
  String get adminApprovalsHint;

  /// No description provided for @adminStaffTitle.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get adminStaffTitle;

  /// No description provided for @adminStaffHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone in your area, with their phone'**
  String get adminStaffHint;

  /// No description provided for @adminTargetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Targets'**
  String get adminTargetsTitle;

  /// No description provided for @adminTargetsHint.
  ///
  /// In en, this message translates to:
  /// **'Today\'s daily target of each staff member'**
  String get adminTargetsHint;

  /// No description provided for @adminFilterToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get adminFilterToday;

  /// No description provided for @adminNothingHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show.'**
  String get adminNothingHere;

  /// No description provided for @adminNothingWaiting.
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting.'**
  String get adminNothingWaiting;

  /// No description provided for @adminRowsTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} · {amount}'**
  String adminRowsTotal(String count, String amount);

  /// No description provided for @adminStatusConflict.
  ///
  /// In en, this message translates to:
  /// **'Conflict'**
  String get adminStatusConflict;

  /// No description provided for @adminStatusPostFailed.
  ///
  /// In en, this message translates to:
  /// **'ERP posting failed'**
  String get adminStatusPostFailed;

  /// No description provided for @adminStatusVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get adminStatusVoided;

  /// No description provided for @adminStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get adminStatusRefunded;

  /// No description provided for @adminMethodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get adminMethodCash;

  /// No description provided for @adminMethodBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get adminMethodBank;

  /// No description provided for @adminReceiptNo.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get adminReceiptNo;

  /// No description provided for @adminCollector.
  ///
  /// In en, this message translates to:
  /// **'Collected by'**
  String get adminCollector;

  /// No description provided for @adminMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get adminMethod;

  /// No description provided for @adminRecordedAt.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get adminRecordedAt;

  /// No description provided for @adminVoidTitle.
  ///
  /// In en, this message translates to:
  /// **'Void this collection'**
  String get adminVoidTitle;

  /// No description provided for @adminVoidConfirm.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get adminVoidConfirm;

  /// No description provided for @adminVoidDone.
  ///
  /// In en, this message translates to:
  /// **'Collection voided.'**
  String get adminVoidDone;

  /// No description provided for @adminMoneyLine.
  ///
  /// In en, this message translates to:
  /// **'{amount} from {customer}'**
  String adminMoneyLine(String amount, String customer);

  /// No description provided for @adminReceiptLine.
  ///
  /// In en, this message translates to:
  /// **'Receipt {receipt} · {collector}'**
  String adminReceiptLine(String receipt, String collector);

  /// No description provided for @adminResolveRetry.
  ///
  /// In en, this message translates to:
  /// **'Send to the ERP again'**
  String get adminResolveRetry;

  /// No description provided for @adminResolveAdvance.
  ///
  /// In en, this message translates to:
  /// **'Post as advance'**
  String get adminResolveAdvance;

  /// No description provided for @adminResolveRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund to the customer'**
  String get adminResolveRefund;

  /// No description provided for @adminResolveDone.
  ///
  /// In en, this message translates to:
  /// **'Decision saved.'**
  String get adminResolveDone;

  /// No description provided for @adminCashLimit.
  ///
  /// In en, this message translates to:
  /// **'limit {amount}'**
  String adminCashLimit(String amount);

  /// No description provided for @adminDepositsTitle.
  ///
  /// In en, this message translates to:
  /// **'Latest deposits'**
  String get adminDepositsTitle;

  /// No description provided for @adminNonCash.
  ///
  /// In en, this message translates to:
  /// **'non-cash {amount}'**
  String adminNonCash(String amount);

  /// No description provided for @adminBrokenNoFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Broken, not followed up'**
  String get adminBrokenNoFollowUp;

  /// No description provided for @adminPaidTowards.
  ///
  /// In en, this message translates to:
  /// **'paid {amount}'**
  String adminPaidTowards(String amount);

  /// No description provided for @adminAttempt.
  ///
  /// In en, this message translates to:
  /// **'attempt {n}'**
  String adminAttempt(String n);

  /// No description provided for @adminApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get adminApprove;

  /// No description provided for @adminApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved.'**
  String get adminApproved;

  /// No description provided for @adminRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected.'**
  String get adminRejected;

  /// No description provided for @adminLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave requests'**
  String get adminLeaveTitle;

  /// No description provided for @adminLeaveDates.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to} ({days} days)'**
  String adminLeaveDates(String from, String to, String days);

  /// No description provided for @adminLeaveCasual.
  ///
  /// In en, this message translates to:
  /// **'Casual'**
  String get adminLeaveCasual;

  /// No description provided for @adminLeaveSick.
  ///
  /// In en, this message translates to:
  /// **'Sick'**
  String get adminLeaveSick;

  /// No description provided for @adminLeaveOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get adminLeaveOther;

  /// No description provided for @adminPinDistance.
  ///
  /// In en, this message translates to:
  /// **'picked {distance} away'**
  String adminPinDistance(String distance);

  /// No description provided for @adminPinFirst.
  ///
  /// In en, this message translates to:
  /// **'first pin'**
  String get adminPinFirst;

  /// No description provided for @adminTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer tags'**
  String get adminTagsTitle;

  /// No description provided for @adminTagCleared.
  ///
  /// In en, this message translates to:
  /// **'Balance cleared — remove the tag?'**
  String get adminTagCleared;

  /// No description provided for @adminTagAsked.
  ///
  /// In en, this message translates to:
  /// **'tagged by {name}'**
  String adminTagAsked(String name);

  /// No description provided for @adminOutstanding.
  ///
  /// In en, this message translates to:
  /// **'owes {amount}'**
  String adminOutstanding(String amount);

  /// No description provided for @adminDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Phones'**
  String get adminDevicesTitle;

  /// No description provided for @adminDeviceReinstall.
  ///
  /// In en, this message translates to:
  /// **'likely a reinstall'**
  String get adminDeviceReinstall;

  /// No description provided for @adminDeviceUnsafe.
  ///
  /// In en, this message translates to:
  /// **'rooted or emulator'**
  String get adminDeviceUnsafe;

  /// No description provided for @adminDeviceApproveNote.
  ///
  /// In en, this message translates to:
  /// **'An older phone of this person may be signed out.'**
  String get adminDeviceApproveNote;

  /// No description provided for @adminDevicePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get adminDevicePending;

  /// No description provided for @adminDeviceUnbound.
  ///
  /// In en, this message translates to:
  /// **'Unbound'**
  String get adminDeviceUnbound;

  /// No description provided for @adminStaffFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Filter by name, phone or code'**
  String get adminStaffFilterHint;

  /// No description provided for @adminInactive.
  ///
  /// In en, this message translates to:
  /// **'inactive'**
  String get adminInactive;

  /// No description provided for @adminActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminActive;

  /// No description provided for @adminRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get adminRole;

  /// No description provided for @adminRoleSuperAdmin.
  ///
  /// In en, this message translates to:
  /// **'Super admin'**
  String get adminRoleSuperAdmin;

  /// No description provided for @adminRoleAreaManager.
  ///
  /// In en, this message translates to:
  /// **'Area manager'**
  String get adminRoleAreaManager;

  /// No description provided for @adminRoleBranchManager.
  ///
  /// In en, this message translates to:
  /// **'Branch manager'**
  String get adminRoleBranchManager;

  /// No description provided for @adminRoleFieldStaff.
  ///
  /// In en, this message translates to:
  /// **'Field staff'**
  String get adminRoleFieldStaff;

  /// No description provided for @adminRoleViewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get adminRoleViewer;

  /// No description provided for @adminEmployeeCode.
  ///
  /// In en, this message translates to:
  /// **'Employee code'**
  String get adminEmployeeCode;

  /// No description provided for @adminPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get adminPhone;

  /// No description provided for @adminCashLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Cash limit'**
  String get adminCashLimitLabel;

  /// No description provided for @adminLastLogin.
  ///
  /// In en, this message translates to:
  /// **'Last login'**
  String get adminLastLogin;

  /// No description provided for @adminPhoneHealth.
  ///
  /// In en, this message translates to:
  /// **'Their phone'**
  String get adminPhoneHealth;

  /// No description provided for @adminAppVersion.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get adminAppVersion;

  /// No description provided for @adminLastSync.
  ///
  /// In en, this message translates to:
  /// **'Last sync'**
  String get adminLastSync;

  /// No description provided for @adminWaitingOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Waiting on the phone'**
  String get adminWaitingOnPhone;

  /// No description provided for @adminWaitingCounts.
  ///
  /// In en, this message translates to:
  /// **'{items} items · {photos} photos'**
  String adminWaitingCounts(String items, String photos);

  /// No description provided for @adminPhotosFailed.
  ///
  /// In en, this message translates to:
  /// **'Photos failed'**
  String get adminPhotosFailed;

  /// No description provided for @adminOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get adminOn;

  /// No description provided for @adminLocationPermission.
  ///
  /// In en, this message translates to:
  /// **'Location permission'**
  String get adminLocationPermission;

  /// No description provided for @adminTargetsNote.
  ///
  /// In en, this message translates to:
  /// **'The app\'s daily targets for today; working days only.'**
  String get adminTargetsNote;

  /// No description provided for @adminDayOff.
  ///
  /// In en, this message translates to:
  /// **'Day off'**
  String get adminDayOff;

  /// No description provided for @adminVisitsTarget.
  ///
  /// In en, this message translates to:
  /// **'{visits} visits'**
  String adminVisitsTarget(String visits);

  /// No description provided for @adminTargetPersonal.
  ///
  /// In en, this message translates to:
  /// **'personal'**
  String get adminTargetPersonal;

  /// No description provided for @adminTargetBranch.
  ///
  /// In en, this message translates to:
  /// **'branch default'**
  String get adminTargetBranch;

  /// No description provided for @adminRuleAlreadyDecided.
  ///
  /// In en, this message translates to:
  /// **'Someone already decided this.'**
  String get adminRuleAlreadyDecided;

  /// No description provided for @adminRuleOwnLeave.
  ///
  /// In en, this message translates to:
  /// **'You cannot decide your own leave.'**
  String get adminRuleOwnLeave;

  /// No description provided for @adminRuleRefused.
  ///
  /// In en, this message translates to:
  /// **'The server refused: {reason}'**
  String adminRuleRefused(String reason);

  /// No description provided for @adminSectionOffice.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get adminSectionOffice;

  /// No description provided for @adminHrTitle.
  ///
  /// In en, this message translates to:
  /// **'HR and salary'**
  String get adminHrTitle;

  /// No description provided for @adminHrErpNote.
  ///
  /// In en, this message translates to:
  /// **'These are the ERP\'s own figures for the month.'**
  String get adminHrErpNote;

  /// No description provided for @adminHrAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance (ERP)'**
  String get adminHrAttendance;

  /// No description provided for @adminHrPayable.
  ///
  /// In en, this message translates to:
  /// **'Days paid'**
  String get adminHrPayable;

  /// No description provided for @adminHrDeducted.
  ///
  /// In en, this message translates to:
  /// **'Days deducted'**
  String get adminHrDeducted;

  /// No description provided for @adminHrLocal.
  ///
  /// In en, this message translates to:
  /// **'The ERP has not answered; these are the app\'s own counts.'**
  String get adminHrLocal;

  /// No description provided for @adminHrPayslip.
  ///
  /// In en, this message translates to:
  /// **'Payslip'**
  String get adminHrPayslip;

  /// No description provided for @adminHrNoPayslip.
  ///
  /// In en, this message translates to:
  /// **'No payslip for this month yet.'**
  String get adminHrNoPayslip;

  /// No description provided for @adminHrGross.
  ///
  /// In en, this message translates to:
  /// **'Gross'**
  String get adminHrGross;

  /// No description provided for @adminHrDeductions.
  ///
  /// In en, this message translates to:
  /// **'Deductions'**
  String get adminHrDeductions;

  /// No description provided for @adminHrNet.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get adminHrNet;

  /// No description provided for @adminHrPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get adminHrPaid;

  /// No description provided for @adminHrUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get adminHrUnpaid;

  /// No description provided for @adminHrFinal.
  ///
  /// In en, this message translates to:
  /// **'Final'**
  String get adminHrFinal;

  /// No description provided for @adminHrDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft — may change'**
  String get adminHrDraft;

  /// No description provided for @adminHrAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance still owed'**
  String get adminHrAdvance;

  /// No description provided for @adminHrTarget.
  ///
  /// In en, this message translates to:
  /// **'ERP target'**
  String get adminHrTarget;

  /// No description provided for @adminHrCollectionTarget.
  ///
  /// In en, this message translates to:
  /// **'Collection target'**
  String get adminHrCollectionTarget;

  /// No description provided for @adminHrCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get adminHrCollected;

  /// No description provided for @adminHrSalesTarget.
  ///
  /// In en, this message translates to:
  /// **'Sales target'**
  String get adminHrSalesTarget;

  /// No description provided for @adminHrSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get adminHrSales;

  /// No description provided for @adminPrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get adminPrevMonth;

  /// No description provided for @adminNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get adminNextMonth;

  /// No description provided for @adminHrQualityTitle.
  ///
  /// In en, this message translates to:
  /// **'HR data problems'**
  String get adminHrQualityTitle;

  /// No description provided for @adminHrQualityHint.
  ///
  /// In en, this message translates to:
  /// **'Staff without an ERP employee, refused attendance'**
  String get adminHrQualityHint;

  /// No description provided for @adminHrSyncOff.
  ///
  /// In en, this message translates to:
  /// **'The ERP HR link is off; nothing is sent to the ERP.'**
  String get adminHrSyncOff;

  /// No description provided for @adminHrUnlinked.
  ///
  /// In en, this message translates to:
  /// **'No ERP employee'**
  String get adminHrUnlinked;

  /// No description provided for @adminHrWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String adminHrWaiting(String count);

  /// No description provided for @adminHrProblems.
  ///
  /// In en, this message translates to:
  /// **'Refused by the ERP'**
  String get adminHrProblems;

  /// No description provided for @adminNoticesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notices'**
  String get adminNoticesTitle;

  /// No description provided for @adminNoticesHint.
  ///
  /// In en, this message translates to:
  /// **'Send a notice and see who read it'**
  String get adminNoticesHint;

  /// No description provided for @adminNoticeNew.
  ///
  /// In en, this message translates to:
  /// **'New notice'**
  String get adminNoticeNew;

  /// No description provided for @adminNoticeRead.
  ///
  /// In en, this message translates to:
  /// **'{read} of {total} read'**
  String adminNoticeRead(String read, String total);

  /// No description provided for @adminNoticeReadAt.
  ///
  /// In en, this message translates to:
  /// **'read {time}'**
  String adminNoticeReadAt(String time);

  /// No description provided for @adminNoticeNotRead.
  ///
  /// In en, this message translates to:
  /// **'not read yet'**
  String get adminNoticeNotRead;

  /// No description provided for @adminNoticeTitleBn.
  ///
  /// In en, this message translates to:
  /// **'Title (Bangla)'**
  String get adminNoticeTitleBn;

  /// No description provided for @adminNoticeBodyBn.
  ///
  /// In en, this message translates to:
  /// **'Message (Bangla)'**
  String get adminNoticeBodyBn;

  /// No description provided for @adminNoticeTitleEn.
  ///
  /// In en, this message translates to:
  /// **'Title (English, optional)'**
  String get adminNoticeTitleEn;

  /// No description provided for @adminNoticeBodyEn.
  ///
  /// In en, this message translates to:
  /// **'Message (English, optional)'**
  String get adminNoticeBodyEn;

  /// No description provided for @adminNoticeRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get adminNoticeRequired;

  /// No description provided for @adminNoticeAck.
  ///
  /// In en, this message translates to:
  /// **'Ask everyone to confirm they read it'**
  String get adminNoticeAck;

  /// No description provided for @adminNoticeEveryone.
  ///
  /// In en, this message translates to:
  /// **'It goes to everyone in your area.'**
  String get adminNoticeEveryone;

  /// No description provided for @adminNoticeSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get adminNoticeSend;

  /// No description provided for @adminNoticeSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send this notice?'**
  String get adminNoticeSendTitle;

  /// No description provided for @adminNoticeSent.
  ///
  /// In en, this message translates to:
  /// **'Notice sent.'**
  String get adminNoticeSent;

  /// No description provided for @adminAuditTitle.
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get adminAuditTitle;

  /// No description provided for @adminAuditHint.
  ///
  /// In en, this message translates to:
  /// **'Who changed what, day by day'**
  String get adminAuditHint;

  /// No description provided for @adminSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get adminSaved;

  /// No description provided for @adminSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get adminSettingsTitle;

  /// No description provided for @adminSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Duty hours, rules and limits (view)'**
  String get adminSettingsHint;

  /// No description provided for @adminSettingsReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read only here. Change settings in admin-web, where each has its own form.'**
  String get adminSettingsReadOnly;

  /// No description provided for @adminSystemTitle.
  ///
  /// In en, this message translates to:
  /// **'ERP and sync'**
  String get adminSystemTitle;

  /// No description provided for @adminSystemHint.
  ///
  /// In en, this message translates to:
  /// **'ERP link, sync from ERP, phones\' sync'**
  String get adminSystemHint;

  /// No description provided for @adminErpOk.
  ///
  /// In en, this message translates to:
  /// **'ERP link is working'**
  String get adminErpOk;

  /// No description provided for @adminErpTrouble.
  ///
  /// In en, this message translates to:
  /// **'ERP link has problems'**
  String get adminErpTrouble;

  /// No description provided for @adminErpMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get adminErpMode;

  /// No description provided for @adminErpWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to post'**
  String get adminErpWaiting;

  /// No description provided for @adminErpFailedLabel.
  ///
  /// In en, this message translates to:
  /// **'Failed to post'**
  String get adminErpFailedLabel;

  /// No description provided for @adminErpFailures.
  ///
  /// In en, this message translates to:
  /// **'Failures in a row'**
  String get adminErpFailures;

  /// No description provided for @adminErpSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync from ERP now'**
  String get adminErpSyncNow;

  /// No description provided for @adminErpSyncNote.
  ///
  /// In en, this message translates to:
  /// **'Customers changed in the ERP are pulled in the background. Money is never changed.'**
  String get adminErpSyncNote;

  /// No description provided for @adminErpSyncQueued.
  ///
  /// In en, this message translates to:
  /// **'ERP sync started.'**
  String get adminErpSyncQueued;

  /// No description provided for @adminPhonesSync.
  ///
  /// In en, this message translates to:
  /// **'Phones'**
  String get adminPhonesSync;

  /// No description provided for @adminPendingItems.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String adminPendingItems(String count);

  /// No description provided for @adminAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get adminAccountTitle;

  /// No description provided for @adminResetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get adminResetPassword;

  /// No description provided for @adminResetNote.
  ///
  /// In en, this message translates to:
  /// **'A temporary password is made; they must change it at the next login.'**
  String get adminResetNote;

  /// No description provided for @adminTempPassword.
  ///
  /// In en, this message translates to:
  /// **'Temporary password'**
  String get adminTempPassword;

  /// No description provided for @adminCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get adminCopy;

  /// No description provided for @adminDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get adminDeactivate;

  /// No description provided for @adminDeactivateNote.
  ///
  /// In en, this message translates to:
  /// **'They are signed out and cannot log in. Their saved work stays.'**
  String get adminDeactivateNote;

  /// No description provided for @adminActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get adminActivate;

  /// No description provided for @adminUnbind.
  ///
  /// In en, this message translates to:
  /// **'Unbind phone'**
  String get adminUnbind;

  /// No description provided for @adminUnbindNote.
  ///
  /// In en, this message translates to:
  /// **'The phone is signed out; it needs approval to be used again.'**
  String get adminUnbindNote;

  /// No description provided for @adminSectionToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get adminSectionToday;

  /// No description provided for @adminSectionMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get adminSectionMoney;

  /// No description provided for @adminSectionTechnical.
  ///
  /// In en, this message translates to:
  /// **'Office · technical'**
  String get adminSectionTechnical;

  /// No description provided for @adminNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet'**
  String get adminNoInternet;

  /// No description provided for @adminNoInternetBanner.
  ///
  /// In en, this message translates to:
  /// **'No internet. Admin screens show the last loaded data until the phone is online again.'**
  String get adminNoInternetBanner;

  /// No description provided for @adminServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Server problem'**
  String get adminServerTitle;

  /// No description provided for @adminServerProblem.
  ///
  /// In en, this message translates to:
  /// **'The server or the ERP did not answer. Your internet is fine — try again in a moment.'**
  String get adminServerProblem;

  /// No description provided for @adminServerShowingLast.
  ///
  /// In en, this message translates to:
  /// **'Server or ERP problem — showing what was loaded at {time}. Pull down to try again.'**
  String adminServerShowingLast(String time);

  /// No description provided for @adminServerAction.
  ///
  /// In en, this message translates to:
  /// **'The server or the ERP did not answer. Nothing was saved — try again in a moment.'**
  String get adminServerAction;

  /// No description provided for @adminAsOfUpdating.
  ///
  /// In en, this message translates to:
  /// **'As of {time} · updating…'**
  String adminAsOfUpdating(String time);

  /// No description provided for @adminAsOfUpdatingProgress.
  ///
  /// In en, this message translates to:
  /// **'As of {time} · updating {done}/{total} · {pct}'**
  String adminAsOfUpdatingProgress(
    String time,
    String done,
    String total,
    String pct,
  );

  /// No description provided for @adminLoadingProgress.
  ///
  /// In en, this message translates to:
  /// **'Loading {done}/{total} · {pct}'**
  String adminLoadingProgress(String done, String total, String pct);

  /// No description provided for @adminPinReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Pin correction'**
  String get adminPinReviewTitle;

  /// No description provided for @adminPinCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current pin'**
  String get adminPinCurrent;

  /// No description provided for @adminPinProposed.
  ///
  /// In en, this message translates to:
  /// **'Proposed'**
  String get adminPinProposed;

  /// No description provided for @adminPinMove.
  ///
  /// In en, this message translates to:
  /// **'Moves {distance}'**
  String adminPinMove(String distance);

  /// No description provided for @adminPinMoveLabel.
  ///
  /// In en, this message translates to:
  /// **'Pin moves'**
  String get adminPinMoveLabel;

  /// No description provided for @adminPinAccuracy.
  ///
  /// In en, this message translates to:
  /// **'accuracy ±{distance}'**
  String adminPinAccuracy(String distance);

  /// No description provided for @adminPinAccuracyLabel.
  ///
  /// In en, this message translates to:
  /// **'GPS accuracy'**
  String get adminPinAccuracyLabel;

  /// No description provided for @adminPinPhoneAway.
  ///
  /// In en, this message translates to:
  /// **'Phone was away'**
  String get adminPinPhoneAway;

  /// No description provided for @adminPinMethodGps.
  ///
  /// In en, this message translates to:
  /// **'GPS at the door'**
  String get adminPinMethodGps;

  /// No description provided for @adminPinMethodMap.
  ///
  /// In en, this message translates to:
  /// **'Picked on the map'**
  String get adminPinMethodMap;

  /// No description provided for @adminPinHasPhoto.
  ///
  /// In en, this message translates to:
  /// **'photo'**
  String get adminPinHasPhoto;

  /// No description provided for @adminPinPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get adminPinPhoto;

  /// No description provided for @adminPinPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be loaded.'**
  String get adminPinPhotoFailed;

  /// No description provided for @adminPinMockWarn.
  ///
  /// In en, this message translates to:
  /// **'The phone reported a fake location when this pin was picked. Check before approving.'**
  String get adminPinMockWarn;

  /// No description provided for @adminPinAutoApplied.
  ///
  /// In en, this message translates to:
  /// **'Already applied: the customer had no pin.'**
  String get adminPinAutoApplied;

  /// No description provided for @adminPinOpenCustomer.
  ///
  /// In en, this message translates to:
  /// **'Open customer'**
  String get adminPinOpenCustomer;

  /// No description provided for @adminPinNoPoint.
  ///
  /// In en, this message translates to:
  /// **'No position was sent with this correction.'**
  String get adminPinNoPoint;

  /// No description provided for @adminPinBy.
  ///
  /// In en, this message translates to:
  /// **'Proposed by'**
  String get adminPinBy;

  /// No description provided for @adminPinDecided.
  ///
  /// In en, this message translates to:
  /// **'This correction has been decided.'**
  String get adminPinDecided;

  /// No description provided for @adminLiveAutoRefresh.
  ///
  /// In en, this message translates to:
  /// **'Updates every minute while this screen is open.'**
  String get adminLiveAutoRefresh;

  /// No description provided for @adminLiveShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show everyone'**
  String get adminLiveShowAll;

  /// No description provided for @adminLiveCluster.
  ///
  /// In en, this message translates to:
  /// **'{count} staff here — tap to zoom in'**
  String adminLiveCluster(String count);

  /// No description provided for @adminLastSeen.
  ///
  /// In en, this message translates to:
  /// **'seen {time}'**
  String adminLastSeen(String time);

  /// No description provided for @adminBatteryLabel.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get adminBatteryLabel;

  /// No description provided for @adminLiveMockWarn.
  ///
  /// In en, this message translates to:
  /// **'This phone reports a fake location.'**
  String get adminLiveMockWarn;

  /// No description provided for @adminCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get adminCall;

  /// No description provided for @adminRouteToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s route'**
  String get adminRouteToday;

  /// No description provided for @adminRouteEmpty.
  ///
  /// In en, this message translates to:
  /// **'No route on this day.'**
  String get adminRouteEmpty;

  /// No description provided for @adminRouteStops.
  ///
  /// In en, this message translates to:
  /// **'Stops'**
  String get adminRouteStops;

  /// No description provided for @adminRouteStopUnknown.
  ///
  /// In en, this message translates to:
  /// **'No customer nearby'**
  String get adminRouteStopUnknown;

  /// No description provided for @adminRouteFromPin.
  ///
  /// In en, this message translates to:
  /// **'{distance} from the pin'**
  String adminRouteFromPin(String distance);

  /// No description provided for @adminRouteVisited.
  ///
  /// In en, this message translates to:
  /// **'visit recorded'**
  String get adminRouteVisited;

  /// No description provided for @adminMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance by month'**
  String get adminMonthTitle;

  /// No description provided for @adminWdSat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get adminWdSat;

  /// No description provided for @adminWdSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get adminWdSun;

  /// No description provided for @adminWdMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get adminWdMon;

  /// No description provided for @adminWdTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get adminWdTue;

  /// No description provided for @adminWdWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get adminWdWed;

  /// No description provided for @adminWdThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get adminWdThu;

  /// No description provided for @adminWdFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get adminWdFri;

  /// No description provided for @adminCalPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get adminCalPresent;

  /// No description provided for @adminCalLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get adminCalLate;

  /// No description provided for @adminCalHalfDay.
  ///
  /// In en, this message translates to:
  /// **'Half day'**
  String get adminCalHalfDay;

  /// No description provided for @adminCalAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get adminCalAbsent;

  /// No description provided for @adminCalLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get adminCalLeave;

  /// No description provided for @adminCalOff.
  ///
  /// In en, this message translates to:
  /// **'Off / holiday'**
  String get adminCalOff;

  /// No description provided for @adminCalOpen.
  ///
  /// In en, this message translates to:
  /// **'Today, still open'**
  String get adminCalOpen;

  /// No description provided for @adminCalNoRecord.
  ///
  /// In en, this message translates to:
  /// **'No record'**
  String get adminCalNoRecord;

  /// No description provided for @adminCalOverridden.
  ///
  /// In en, this message translates to:
  /// **'Changed by admin'**
  String get adminCalOverridden;

  /// No description provided for @adminCalDay.
  ///
  /// In en, this message translates to:
  /// **'{date}: {status}'**
  String adminCalDay(String date, String status);

  /// No description provided for @adminCalTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a day to see it or change it.'**
  String get adminCalTapHint;

  /// No description provided for @adminMonthLog.
  ///
  /// In en, this message translates to:
  /// **'Admin changes this month'**
  String get adminMonthLog;

  /// No description provided for @adminMonthLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No admin changes this month.'**
  String get adminMonthLogEmpty;

  /// No description provided for @adminMonthLogLine.
  ///
  /// In en, this message translates to:
  /// **'{date}: {from} → {to}'**
  String adminMonthLogLine(String date, String from, String to);

  /// No description provided for @adminOverrideMissing.
  ///
  /// In en, this message translates to:
  /// **'You can see this day, but changing it needs the \"attendance.override\" permission. Ask the owner to add it to your role on admin-web.'**
  String get adminOverrideMissing;

  /// No description provided for @adminOverrideAnyDay.
  ///
  /// In en, this message translates to:
  /// **'Any earlier day can be changed with the arrows above; a later day cannot.'**
  String get adminOverrideAnyDay;

  /// No description provided for @attOverrideSentence.
  ///
  /// In en, this message translates to:
  /// **'Your attendance on {date} was marked \"{status}\" by {admin}: {reason}'**
  String attOverrideSentence(
    String date,
    String status,
    String admin,
    String reason,
  );

  /// No description provided for @attOverrideAnAdmin.
  ///
  /// In en, this message translates to:
  /// **'an admin'**
  String get attOverrideAnAdmin;

  /// No description provided for @adminOverrideAsRecorded.
  ///
  /// In en, this message translates to:
  /// **'As recorded'**
  String get adminOverrideAsRecorded;

  /// No description provided for @actionClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get actionClear;

  /// No description provided for @adminYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get adminYes;

  /// No description provided for @adminNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get adminNo;

  /// No description provided for @adminReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get adminReasonLabel;

  /// No description provided for @adminSettingsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get adminSettingsSearch;

  /// No description provided for @adminSettingsChangedOnly.
  ///
  /// In en, this message translates to:
  /// **'Changed from default only'**
  String get adminSettingsChangedOnly;

  /// No description provided for @adminSettingDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get adminSettingDefault;

  /// No description provided for @adminSettingGlobal.
  ///
  /// In en, this message translates to:
  /// **'All branches'**
  String get adminSettingGlobal;

  /// No description provided for @adminSettingBranch.
  ///
  /// In en, this message translates to:
  /// **'This branch'**
  String get adminSettingBranch;

  /// No description provided for @adminSettingDeprecated.
  ///
  /// In en, this message translates to:
  /// **'Not used any more'**
  String get adminSettingDeprecated;

  /// No description provided for @adminSettingDeprecatedNote.
  ///
  /// In en, this message translates to:
  /// **'The server no longer reads this setting; it is kept for older apps.'**
  String get adminSettingDeprecatedNote;

  /// No description provided for @adminSettingBetween.
  ///
  /// In en, this message translates to:
  /// **'{min} to {max}'**
  String adminSettingBetween(String min, String max);

  /// No description provided for @adminSettingAtLeast.
  ///
  /// In en, this message translates to:
  /// **'At least {min}'**
  String adminSettingAtLeast(String min);

  /// No description provided for @adminSettingAtMost.
  ///
  /// In en, this message translates to:
  /// **'At most {max}'**
  String adminSettingAtMost(String max);

  /// No description provided for @adminSettingNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get adminSettingNow;

  /// No description provided for @adminSettingFrom.
  ///
  /// In en, this message translates to:
  /// **'Set for'**
  String get adminSettingFrom;

  /// No description provided for @adminSettingDefaultValue.
  ///
  /// In en, this message translates to:
  /// **'Default value'**
  String get adminSettingDefaultValue;

  /// No description provided for @adminSettingAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get adminSettingAllowed;

  /// No description provided for @adminSettingOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get adminSettingOptions;

  /// No description provided for @adminSettingPerBranch.
  ///
  /// In en, this message translates to:
  /// **'Can differ by branch'**
  String get adminSettingPerBranch;

  /// No description provided for @adminSettingUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last changed'**
  String get adminSettingUpdated;

  /// No description provided for @adminAuditAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get adminAuditAll;

  /// No description provided for @adminAuditWhoTarget.
  ///
  /// In en, this message translates to:
  /// **'{actor} → {target}'**
  String adminAuditWhoTarget(String actor, String target);

  /// No description provided for @adminAuditBy.
  ///
  /// In en, this message translates to:
  /// **'By'**
  String get adminAuditBy;

  /// No description provided for @adminAuditAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get adminAuditAbout;

  /// No description provided for @adminAuditWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get adminAuditWhen;

  /// No description provided for @adminAuditChanges.
  ///
  /// In en, this message translates to:
  /// **'What changed'**
  String get adminAuditChanges;

  /// No description provided for @adminAuditDiffLine.
  ///
  /// In en, this message translates to:
  /// **'{field}: {before} to {after}'**
  String adminAuditDiffLine(String field, String before, String after);

  /// No description provided for @bootstrapFailedOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Connect and try again; it continues from what is already downloaded.'**
  String get bootstrapFailedOffline;

  /// No description provided for @bootstrapFailedSlow.
  ///
  /// In en, this message translates to:
  /// **'The server is answering slowly. Try again; it continues from where it stopped.'**
  String get bootstrapFailedSlow;

  /// No description provided for @bootstrapFailedServer.
  ///
  /// In en, this message translates to:
  /// **'The server had a problem. Try again in a moment.'**
  String get bootstrapFailedServer;

  /// No description provided for @bootstrapFailedOther.
  ///
  /// In en, this message translates to:
  /// **'Could not download ({code}). Try again.'**
  String bootstrapFailedOther(String code);

  /// No description provided for @bootstrapResumeNote.
  ///
  /// In en, this message translates to:
  /// **'{count} records are already saved on the phone.'**
  String bootstrapResumeNote(String count);

  /// No description provided for @snapshotRunning.
  ///
  /// In en, this message translates to:
  /// **'Downloading · {count} so far'**
  String snapshotRunning(String count);

  /// No description provided for @snapshotStopped.
  ///
  /// In en, this message translates to:
  /// **'Download paused · {count} so far'**
  String snapshotStopped(String count);

  /// No description provided for @adminInboxOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get adminInboxOpen;

  /// No description provided for @adminInboxSnoozed.
  ///
  /// In en, this message translates to:
  /// **'Snoozed'**
  String get adminInboxSnoozed;

  /// No description provided for @adminInboxNoneSnoozed.
  ///
  /// In en, this message translates to:
  /// **'Nothing is snoozed.'**
  String get adminInboxNoneSnoozed;

  /// No description provided for @adminInboxDue.
  ///
  /// In en, this message translates to:
  /// **'{amount} due {date}'**
  String adminInboxDue(String amount, String date);

  /// No description provided for @adminBrokeTimes.
  ///
  /// In en, this message translates to:
  /// **'broke {n} times'**
  String adminBrokeTimes(String n);

  /// No description provided for @adminSeverity.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get adminSeverity;

  /// No description provided for @adminSeverityCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get adminSeverityCritical;

  /// No description provided for @adminSeverityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get adminSeverityHigh;

  /// No description provided for @adminSeverityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get adminSeverityMedium;

  /// No description provided for @adminSeverityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get adminSeverityLow;

  /// No description provided for @adminCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get adminCustomer;

  /// No description provided for @adminPromisedAmount.
  ///
  /// In en, this message translates to:
  /// **'Promised'**
  String get adminPromisedAmount;

  /// No description provided for @adminPromisedDate.
  ///
  /// In en, this message translates to:
  /// **'Promised for'**
  String get adminPromisedDate;

  /// No description provided for @adminBreakCount.
  ///
  /// In en, this message translates to:
  /// **'Broken promises'**
  String get adminBreakCount;

  /// No description provided for @adminRaisedAt.
  ///
  /// In en, this message translates to:
  /// **'Raised'**
  String get adminRaisedAt;

  /// No description provided for @adminOpenCustomer.
  ///
  /// In en, this message translates to:
  /// **'Open customer'**
  String get adminOpenCustomer;

  /// No description provided for @adminOpenStaff.
  ///
  /// In en, this message translates to:
  /// **'Open staff'**
  String get adminOpenStaff;

  /// No description provided for @adminOpenItem.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get adminOpenItem;

  /// No description provided for @adminSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get adminSnooze;

  /// No description provided for @adminSnoozeHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get adminSnoozeHour;

  /// No description provided for @adminSnoozeTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow 9 AM'**
  String get adminSnoozeTomorrow;

  /// No description provided for @adminSnoozeThreeDays.
  ///
  /// In en, this message translates to:
  /// **'3 days'**
  String get adminSnoozeThreeDays;

  /// No description provided for @adminInboxSnoozedUntil.
  ///
  /// In en, this message translates to:
  /// **'Snoozed until {time}.'**
  String adminInboxSnoozedUntil(String time);

  /// No description provided for @adminPromisesToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get adminPromisesToday;

  /// No description provided for @adminPromisesByCustomer.
  ///
  /// In en, this message translates to:
  /// **'By customer'**
  String get adminPromisesByCustomer;

  /// No description provided for @adminBrokenPeriod.
  ///
  /// In en, this message translates to:
  /// **'Broken promises, {from} – {to}'**
  String adminBrokenPeriod(String from, String to);

  /// No description provided for @adminBrokenTotals.
  ///
  /// In en, this message translates to:
  /// **'{customers} customers · {broken} broken · {partial} partly kept'**
  String adminBrokenTotals(String customers, String broken, String partial);

  /// No description provided for @adminBrokenNotBalance.
  ///
  /// In en, this message translates to:
  /// **'Amounts are what the promises said, not a balance.'**
  String get adminBrokenNotBalance;

  /// No description provided for @adminBrokenCounts.
  ///
  /// In en, this message translates to:
  /// **'{broken} broken, {partial} partly'**
  String adminBrokenCounts(String broken, String partial);

  /// No description provided for @adminBrokenAllTime.
  ///
  /// In en, this message translates to:
  /// **'{n} in all'**
  String adminBrokenAllTime(String n);

  /// No description provided for @adminLastPromise.
  ///
  /// In en, this message translates to:
  /// **'last {date}'**
  String adminLastPromise(String date);

  /// No description provided for @adminBrokenTruncated.
  ///
  /// In en, this message translates to:
  /// **'Only the 500 largest are shown.'**
  String get adminBrokenTruncated;

  /// No description provided for @promiseByMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get promiseByMe;

  /// No description provided for @detailInvoices.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get detailInvoices;

  /// No description provided for @detailInvoiceNo.
  ///
  /// In en, this message translates to:
  /// **'Invoice {no}'**
  String detailInvoiceNo(String no);

  /// No description provided for @promiseOwnerIs.
  ///
  /// In en, this message translates to:
  /// **'customer of {name}'**
  String promiseOwnerIs(String name);

  /// No description provided for @promisePaidByCollection.
  ///
  /// In en, this message translates to:
  /// **'Paid {amount} on {date}, collected by {name}'**
  String promisePaidByCollection(String amount, String date, String name);

  /// No description provided for @promisePaidByErp.
  ///
  /// In en, this message translates to:
  /// **'ERP payment {amount} on {date}'**
  String promisePaidByErp(String amount, String date);

  /// No description provided for @promiseCollectedBy.
  ///
  /// In en, this message translates to:
  /// **'collected by {name}'**
  String promiseCollectedBy(String name);

  /// No description provided for @promisePaidAtOffice.
  ///
  /// In en, this message translates to:
  /// **'paid at the office'**
  String get promisePaidAtOffice;

  /// No description provided for @promiseRegisteredBy.
  ///
  /// In en, this message translates to:
  /// **'in the ERP by {name}'**
  String promiseRegisteredBy(String name);

  /// No description provided for @promisePendingInErp.
  ///
  /// In en, this message translates to:
  /// **'pending in ERP'**
  String get promisePendingInErp;

  /// No description provided for @adminTargetsMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly (ERP)'**
  String get adminTargetsMonthly;

  /// No description provided for @adminTargetsDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily (field)'**
  String get adminTargetsDaily;

  /// No description provided for @adminPaceAhead.
  ///
  /// In en, this message translates to:
  /// **'Ahead'**
  String get adminPaceAhead;

  /// No description provided for @adminPaceOn.
  ///
  /// In en, this message translates to:
  /// **'On pace'**
  String get adminPaceOn;

  /// No description provided for @adminPaceBehind.
  ///
  /// In en, this message translates to:
  /// **'Behind'**
  String get adminPaceBehind;

  /// No description provided for @adminPaceNoTarget.
  ///
  /// In en, this message translates to:
  /// **'No target'**
  String get adminPaceNoTarget;

  /// No description provided for @adminTargetProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {target} · {pct}'**
  String adminTargetProgress(String done, String target, String pct);

  /// No description provided for @adminTargetNone.
  ///
  /// In en, this message translates to:
  /// **'{done}, no target set'**
  String adminTargetNone(String done);

  /// No description provided for @adminTargetsExpected.
  ///
  /// In en, this message translates to:
  /// **'By today about {pct}% of the month is gone (the line on each bar).'**
  String adminTargetsExpected(String pct);

  /// No description provided for @adminTargetsCounts.
  ///
  /// In en, this message translates to:
  /// **'{linked} of {all} linked to the ERP · {behind} behind on collection'**
  String adminTargetsCounts(String linked, String all, String behind);

  /// No description provided for @adminTargetsErpNote.
  ///
  /// In en, this message translates to:
  /// **'ERP figures, as the ERP sent them. Field collections are shown on the Daily tab, never added to these.'**
  String get adminTargetsErpNote;

  /// No description provided for @adminTargetsStale.
  ///
  /// In en, this message translates to:
  /// **'The ERP could not be reached. Showing its answer from {time}.'**
  String adminTargetsStale(String time);

  /// No description provided for @adminTargetsHrOff.
  ///
  /// In en, this message translates to:
  /// **'ERP HR sync is off, so monthly ERP targets cannot be shown here. Daily field targets still work.'**
  String get adminTargetsHrOff;

  /// No description provided for @adminTargetNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Not linked to an ERP employee: no ERP target.'**
  String get adminTargetNotLinked;

  /// No description provided for @adminTargetEdit.
  ///
  /// In en, this message translates to:
  /// **'Set target'**
  String get adminTargetEdit;

  /// No description provided for @adminTargetFor.
  ///
  /// In en, this message translates to:
  /// **'Monthly ERP target for {month}'**
  String adminTargetFor(String month);

  /// No description provided for @adminTargetNotes.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get adminTargetNotes;

  /// No description provided for @adminTargetAmountError.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one amount in taka.'**
  String get adminTargetAmountError;

  /// No description provided for @adminTargetSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set this target?'**
  String get adminTargetSetTitle;

  /// No description provided for @adminTargetRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this target?'**
  String get adminTargetRemoveTitle;

  /// No description provided for @adminTargetRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove target'**
  String get adminTargetRemove;

  /// No description provided for @adminTargetErpNote.
  ///
  /// In en, this message translates to:
  /// **'Saved in the ERP at once.'**
  String get adminTargetErpNote;

  /// No description provided for @adminTargetSaved.
  ///
  /// In en, this message translates to:
  /// **'Target saved in the ERP.'**
  String get adminTargetSaved;

  /// No description provided for @adminTargetRemoved.
  ///
  /// In en, this message translates to:
  /// **'Target removed.'**
  String get adminTargetRemoved;

  /// No description provided for @adminTargetErpRejected.
  ///
  /// In en, this message translates to:
  /// **'The ERP refused it: {message}'**
  String adminTargetErpRejected(String message);

  /// No description provided for @adminFieldMonthToDate.
  ///
  /// In en, this message translates to:
  /// **'Field, month to date'**
  String get adminFieldMonthToDate;

  /// No description provided for @adminErpAsOf.
  ///
  /// In en, this message translates to:
  /// **'ERP as of {time}'**
  String adminErpAsOf(String time);

  /// No description provided for @adminErpSource.
  ///
  /// In en, this message translates to:
  /// **'ERP: {name}'**
  String adminErpSource(String name);

  /// No description provided for @adminErpCorrectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Corrected in the ERP'**
  String get adminErpCorrectionTitle;

  /// No description provided for @attOverrideStatusErp.
  ///
  /// In en, this message translates to:
  /// **'Corrected in the ERP: {status}'**
  String attOverrideStatusErp(String status);

  /// No description provided for @adminStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Work and ranking'**
  String get adminStatsTitle;

  /// No description provided for @adminStatsDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get adminStatsDay;

  /// No description provided for @adminStatsMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get adminStatsMonth;

  /// No description provided for @adminStatsNone.
  ///
  /// In en, this message translates to:
  /// **'No work recorded for this person in this period.'**
  String get adminStatsNone;

  /// No description provided for @adminStatsPlace.
  ///
  /// In en, this message translates to:
  /// **'{what}: {place} of {count}'**
  String adminStatsPlace(String what, String place, String count);

  /// No description provided for @adminStatsVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get adminStatsVisits;

  /// No description provided for @adminStatsVisitsCount.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get adminStatsVisitsCount;

  /// No description provided for @adminStatsUnique.
  ///
  /// In en, this message translates to:
  /// **'Customers visited'**
  String get adminStatsUnique;

  /// No description provided for @adminStatsCowork.
  ///
  /// In en, this message translates to:
  /// **'Joint visits'**
  String get adminStatsCowork;

  /// No description provided for @adminStatsDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get adminStatsDistance;

  /// No description provided for @adminStatsKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String adminStatsKm(String km);

  /// No description provided for @adminStatsCollections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get adminStatsCollections;

  /// No description provided for @adminStatsCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected ({count})'**
  String adminStatsCollected(String count);

  /// No description provided for @adminStatsInErp.
  ///
  /// In en, this message translates to:
  /// **'In the ERP'**
  String get adminStatsInErp;

  /// No description provided for @adminStatsErpTitle.
  ///
  /// In en, this message translates to:
  /// **'The ERP\'s own figure'**
  String get adminStatsErpTitle;

  /// No description provided for @adminStatsErpCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get adminStatsErpCollected;

  /// No description provided for @adminStatsErpField.
  ///
  /// In en, this message translates to:
  /// **'From the field app'**
  String get adminStatsErpField;

  /// No description provided for @adminStatsErpOffice.
  ///
  /// In en, this message translates to:
  /// **'At the office'**
  String get adminStatsErpOffice;

  /// No description provided for @adminStatsErpSales.
  ///
  /// In en, this message translates to:
  /// **'Sales ({count})'**
  String adminStatsErpSales(String count);

  /// No description provided for @adminStatsErpNote.
  ///
  /// In en, this message translates to:
  /// **'Not added to field money'**
  String get adminStatsErpNote;

  /// No description provided for @adminStatsNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Not linked to an ERP employee: no ERP figure.'**
  String get adminStatsNotLinked;

  /// No description provided for @adminStatsErpNone.
  ///
  /// In en, this message translates to:
  /// **'The ERP did not answer; its figure is not shown.'**
  String get adminStatsErpNone;

  /// No description provided for @adminStatsPromises.
  ///
  /// In en, this message translates to:
  /// **'Promises'**
  String get adminStatsPromises;

  /// No description provided for @adminStatsMade.
  ///
  /// In en, this message translates to:
  /// **'Made'**
  String get adminStatsMade;

  /// No description provided for @adminStatsKept.
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get adminStatsKept;

  /// No description provided for @adminStatsBroken.
  ///
  /// In en, this message translates to:
  /// **'Broken'**
  String get adminStatsBroken;

  /// No description provided for @adminStatsPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly kept'**
  String get adminStatsPartial;

  /// No description provided for @adminStatsRepeat.
  ///
  /// In en, this message translates to:
  /// **'Promised again and again: {count} customers'**
  String adminStatsRepeat(String count);

  /// No description provided for @adminStatsRepeatLine.
  ///
  /// In en, this message translates to:
  /// **'{count} promises · {broken} broken'**
  String adminStatsRepeatLine(String count, String broken);

  /// No description provided for @adminStatsRepeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Promised again and again'**
  String get adminStatsRepeatTitle;

  /// No description provided for @adminStatsSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get adminStatsSeeAll;

  /// No description provided for @adminStatsFieldWork.
  ///
  /// In en, this message translates to:
  /// **'Field work'**
  String get adminStatsFieldWork;

  /// No description provided for @adminStatsPins.
  ///
  /// In en, this message translates to:
  /// **'Pins'**
  String get adminStatsPins;

  /// No description provided for @adminStatsPinsLine.
  ///
  /// In en, this message translates to:
  /// **'{approved} approved · {rejected} rejected · {pending} waiting · {set} set directly'**
  String adminStatsPinsLine(
    String approved,
    String rejected,
    String pending,
    String set,
  );

  /// No description provided for @adminStatsPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places created'**
  String get adminStatsPlaces;

  /// No description provided for @adminStatsPhones.
  ///
  /// In en, this message translates to:
  /// **'Phone numbers'**
  String get adminStatsPhones;

  /// No description provided for @adminStatsPhonesLine.
  ///
  /// In en, this message translates to:
  /// **'{added} added · {removed} removed'**
  String adminStatsPhonesLine(String added, String removed);

  /// No description provided for @adminStatsTags.
  ///
  /// In en, this message translates to:
  /// **'Tag requests'**
  String get adminStatsTags;

  /// No description provided for @adminStatsNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get adminStatsNotes;

  /// No description provided for @adminStatsAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get adminStatsAttendance;

  /// No description provided for @adminStatsPresent.
  ///
  /// In en, this message translates to:
  /// **'Present days'**
  String get adminStatsPresent;

  /// No description provided for @adminStatsLate.
  ///
  /// In en, this message translates to:
  /// **'Late days'**
  String get adminStatsLate;

  /// No description provided for @adminStatsRanking.
  ///
  /// In en, this message translates to:
  /// **'Ranking'**
  String get adminStatsRanking;

  /// No description provided for @adminStatsPinPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get adminStatsPinPending;

  /// No description provided for @adminStatsPinApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get adminStatsPinApproved;

  /// No description provided for @adminStatsPinRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get adminStatsPinRejected;

  /// No description provided for @adminStatsPinAuto.
  ///
  /// In en, this message translates to:
  /// **'Applied automatically'**
  String get adminStatsPinAuto;

  /// No description provided for @adminStatsPinSet.
  ///
  /// In en, this message translates to:
  /// **'Set directly'**
  String get adminStatsPinSet;

  /// No description provided for @addrErpLabel.
  ///
  /// In en, this message translates to:
  /// **'ERP'**
  String get addrErpLabel;

  /// No description provided for @addrErpLabelLong.
  ///
  /// In en, this message translates to:
  /// **'ERP address'**
  String get addrErpLabelLong;

  /// No description provided for @addrSecondaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Second address'**
  String get addrSecondaryLabel;

  /// No description provided for @addrAddedBy.
  ///
  /// In en, this message translates to:
  /// **'Added by {who}'**
  String addrAddedBy(String who);

  /// No description provided for @addrChangedBy.
  ///
  /// In en, this message translates to:
  /// **'Changed by {who}'**
  String addrChangedBy(String who);

  /// No description provided for @addrOffice.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get addrOffice;

  /// No description provided for @addrWaitingSend.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get addrWaitingSend;

  /// No description provided for @addrPendingChip.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get addrPendingChip;

  /// No description provided for @addrRequestWaitingSend.
  ///
  /// In en, this message translates to:
  /// **'Request waiting to send'**
  String get addrRequestWaitingSend;

  /// No description provided for @addrPendingEdit.
  ///
  /// In en, this message translates to:
  /// **'Asked to change it to: {text}'**
  String addrPendingEdit(String text);

  /// No description provided for @addrPendingRemove.
  ///
  /// In en, this message translates to:
  /// **'Asked to remove it'**
  String get addrPendingRemove;

  /// No description provided for @addrReasonIs.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String addrReasonIs(String reason);

  /// No description provided for @addrOfflineConflict.
  ///
  /// In en, this message translates to:
  /// **'Someone else added an address first, so yours was sent for approval. Nothing to retry.'**
  String get addrOfflineConflict;

  /// No description provided for @addrOfflineConflictShort.
  ///
  /// In en, this message translates to:
  /// **'Added offline while another address existed'**
  String get addrOfflineConflictShort;

  /// No description provided for @addrAdd.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get addrAdd;

  /// No description provided for @addrRequestEdit.
  ///
  /// In en, this message translates to:
  /// **'Ask to change'**
  String get addrRequestEdit;

  /// No description provided for @addrRequestRemove.
  ///
  /// In en, this message translates to:
  /// **'Ask to remove'**
  String get addrRequestRemove;

  /// No description provided for @addrEditDirect.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get addrEditDirect;

  /// No description provided for @addrRemoveDirect.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get addrRemoveDirect;

  /// No description provided for @addrHistory.
  ///
  /// In en, this message translates to:
  /// **'Address history'**
  String get addrHistory;

  /// No description provided for @addrReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get addrReasonLabel;

  /// No description provided for @addrErrEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write the address'**
  String get addrErrEmpty;

  /// No description provided for @addrErrSame.
  ///
  /// In en, this message translates to:
  /// **'This is the address already saved'**
  String get addrErrSame;

  /// No description provided for @addrErrTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the address within {max} characters'**
  String addrErrTooLong(String max);

  /// No description provided for @addrErrReasonShort.
  ///
  /// In en, this message translates to:
  /// **'Write a reason of at least {min} characters'**
  String addrErrReasonShort(String min);

  /// No description provided for @addrErrReasonLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the reason within {max} characters'**
  String addrErrReasonLong(String max);

  /// No description provided for @addrSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get addrSendRequest;

  /// No description provided for @addrAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a second address'**
  String get addrAddTitle;

  /// No description provided for @addrAddNote.
  ///
  /// In en, this message translates to:
  /// **'The ERP address stays as it is. Once added, changing or removing this address needs approval.'**
  String get addrAddNote;

  /// No description provided for @addrRequestEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask to change the second address'**
  String get addrRequestEditTitle;

  /// No description provided for @addrRequestRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask to remove the second address'**
  String get addrRequestRemoveTitle;

  /// No description provided for @addrRequestNote.
  ///
  /// In en, this message translates to:
  /// **'The current address stays until a manager decides. Works without internet; it is sent when you are online.'**
  String get addrRequestNote;

  /// No description provided for @addrEditDirectTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the second address'**
  String get addrEditDirectTitle;

  /// No description provided for @addrRemoveDirectTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the second address'**
  String get addrRemoveDirectTitle;

  /// No description provided for @addrDirectNote.
  ///
  /// In en, this message translates to:
  /// **'Applied at once for everyone, no approval needed. Works without internet; it is sent when you are online.'**
  String get addrDirectNote;

  /// No description provided for @addrSaved.
  ///
  /// In en, this message translates to:
  /// **'Address added'**
  String get addrSaved;

  /// No description provided for @addrRequested.
  ///
  /// In en, this message translates to:
  /// **'Request sent for approval'**
  String get addrRequested;

  /// No description provided for @addrChanged.
  ///
  /// In en, this message translates to:
  /// **'Address changed'**
  String get addrChanged;

  /// No description provided for @addrRemoved.
  ///
  /// In en, this message translates to:
  /// **'Address removed'**
  String get addrRemoved;

  /// No description provided for @addrHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No changes yet'**
  String get addrHistoryEmpty;

  /// No description provided for @addrHistoryOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet. Address history needs internet.'**
  String get addrHistoryOffline;

  /// No description provided for @addrStatusApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get addrStatusApplied;

  /// No description provided for @addrStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get addrStatusPending;

  /// No description provided for @addrStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get addrStatusApproved;

  /// No description provided for @addrStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get addrStatusRejected;

  /// No description provided for @addrStatusSuperseded.
  ///
  /// In en, this message translates to:
  /// **'Replaced'**
  String get addrStatusSuperseded;

  /// No description provided for @addrKindAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get addrKindAdded;

  /// No description provided for @addrKindSetByOffice.
  ///
  /// In en, this message translates to:
  /// **'Set by the office'**
  String get addrKindSetByOffice;

  /// No description provided for @addrKindRemovedByOffice.
  ///
  /// In en, this message translates to:
  /// **'Removed by the office'**
  String get addrKindRemovedByOffice;

  /// No description provided for @addrKindEditRequest.
  ///
  /// In en, this message translates to:
  /// **'Request to change'**
  String get addrKindEditRequest;

  /// No description provided for @addrKindConflictRequest.
  ///
  /// In en, this message translates to:
  /// **'Added offline, sent for approval'**
  String get addrKindConflictRequest;

  /// No description provided for @addrKindRemoveRequest.
  ///
  /// In en, this message translates to:
  /// **'Request to remove'**
  String get addrKindRemoveRequest;

  /// No description provided for @addrDecidedBy.
  ///
  /// In en, this message translates to:
  /// **'Decided by {who}'**
  String addrDecidedBy(String who);

  /// No description provided for @addrPrevious.
  ///
  /// In en, this message translates to:
  /// **'Before: {text}'**
  String addrPrevious(String text);

  /// No description provided for @adminAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'Address requests'**
  String get adminAddressTitle;

  /// No description provided for @adminAddressNow.
  ///
  /// In en, this message translates to:
  /// **'Now: {text}'**
  String adminAddressNow(String text);

  /// No description provided for @adminAddressErp.
  ///
  /// In en, this message translates to:
  /// **'ERP: {text}'**
  String adminAddressErp(String text);

  /// No description provided for @syncEntityAddress.
  ///
  /// In en, this message translates to:
  /// **'Second address'**
  String get syncEntityAddress;

  /// No description provided for @addrDecidedNotice.
  ///
  /// In en, this message translates to:
  /// **'Your address request was decided'**
  String get addrDecidedNotice;

  /// No description provided for @adminVisitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get adminVisitsTitle;

  /// No description provided for @adminVisitsHint.
  ///
  /// In en, this message translates to:
  /// **'Who visited whom, from where, how far from the pin'**
  String get adminVisitsHint;

  /// No description provided for @adminVisitsOf.
  ///
  /// In en, this message translates to:
  /// **'Visits of {name}'**
  String adminVisitsOf(String name);

  /// No description provided for @adminVisitDistance.
  ///
  /// In en, this message translates to:
  /// **'{distance} from the pin'**
  String adminVisitDistance(String distance);

  /// No description provided for @adminVisitNoPin.
  ///
  /// In en, this message translates to:
  /// **'The customer has no pin'**
  String get adminVisitNoPin;

  /// No description provided for @adminVisitNoPoint.
  ///
  /// In en, this message translates to:
  /// **'No location'**
  String get adminVisitNoPoint;

  /// No description provided for @adminVisitOffDuty.
  ///
  /// In en, this message translates to:
  /// **'Off duty, location not kept'**
  String get adminVisitOffDuty;

  /// No description provided for @adminVisitMock.
  ///
  /// In en, this message translates to:
  /// **'Fake GPS'**
  String get adminVisitMock;

  /// No description provided for @adminVisitAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy {distance}'**
  String adminVisitAccuracy(String distance);

  /// No description provided for @adminVisitFixAt.
  ///
  /// In en, this message translates to:
  /// **'Location taken at {time}'**
  String adminVisitFixAt(String time);

  /// No description provided for @adminVisitOpenCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get adminVisitOpenCustomer;

  /// No description provided for @adminVisitOpenMap.
  ///
  /// In en, this message translates to:
  /// **'Open on the route map'**
  String get adminVisitOpenMap;

  /// No description provided for @adminVisitMapLabel.
  ///
  /// In en, this message translates to:
  /// **'Map of the visit point and the customer pin'**
  String get adminVisitMapLabel;

  /// No description provided for @adminVisitPin.
  ///
  /// In en, this message translates to:
  /// **'Customer pin'**
  String get adminVisitPin;

  /// No description provided for @adminVisitPoint.
  ///
  /// In en, this message translates to:
  /// **'Visit point'**
  String get adminVisitPoint;

  /// No description provided for @adminStaffVisitsToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s visits'**
  String get adminStaffVisitsToday;

  /// No description provided for @visitOffDutyNoGps.
  ///
  /// In en, this message translates to:
  /// **'Not on duty: no location is taken; the visit is still saved'**
  String get visitOffDutyNoGps;

  /// No description provided for @quickDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get quickDeposit;

  /// No description provided for @depositScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get depositScreenTitle;

  /// No description provided for @depositNow.
  ///
  /// In en, this message translates to:
  /// **'Make a deposit'**
  String get depositNow;

  /// No description provided for @depositPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Deposits · pending in ERP'**
  String get depositPendingTitle;

  /// No description provided for @depositPostedTitle.
  ///
  /// In en, this message translates to:
  /// **'Deposits · posted in ERP'**
  String get depositPostedTitle;

  /// No description provided for @todayDepositedShort.
  ///
  /// In en, this message translates to:
  /// **'Deposited today'**
  String get todayDepositedShort;

  /// No description provided for @homeViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get homeViewDetails;

  /// No description provided for @homeOpenDeposit.
  ///
  /// In en, this message translates to:
  /// **'Open Deposit'**
  String get homeOpenDeposit;

  /// No description provided for @homeOpenAttendance.
  ///
  /// In en, this message translates to:
  /// **'Open Attendance'**
  String get homeOpenAttendance;

  /// No description provided for @dutyGlanceEnded.
  ///
  /// In en, this message translates to:
  /// **'Work ended'**
  String get dutyGlanceEnded;

  /// No description provided for @dutyGlanceNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get dutyGlanceNotStarted;

  /// No description provided for @promiseNewAction.
  ///
  /// In en, this message translates to:
  /// **'New promise'**
  String get promiseNewAction;

  /// No description provided for @promisePickCustomer.
  ///
  /// In en, this message translates to:
  /// **'Promise for whom? Pick a customer'**
  String get promisePickCustomer;

  /// No description provided for @syncDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get syncDetailTitle;

  /// No description provided for @syncTapForDetail.
  ///
  /// In en, this message translates to:
  /// **'Tap an item to see everything about it'**
  String get syncTapForDetail;

  /// No description provided for @syncStateHeld.
  ///
  /// In en, this message translates to:
  /// **'Waiting for something it needs first (e.g. a photo)'**
  String get syncStateHeld;

  /// No description provided for @syncStatePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get syncStatePending;

  /// No description provided for @syncStateSending.
  ///
  /// In en, this message translates to:
  /// **'Sending now'**
  String get syncStateSending;

  /// No description provided for @syncStateFailed.
  ///
  /// In en, this message translates to:
  /// **'Not accepted by the server'**
  String get syncStateFailed;

  /// No description provided for @syncStateDone.
  ///
  /// In en, this message translates to:
  /// **'Already sent'**
  String get syncStateDone;

  /// No description provided for @syncDetailState.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get syncDetailState;

  /// No description provided for @syncDetailSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone'**
  String get syncDetailSaved;

  /// No description provided for @syncDetailAttempts.
  ///
  /// In en, this message translates to:
  /// **'Tries'**
  String get syncDetailAttempts;

  /// No description provided for @syncDetailNextTry.
  ///
  /// In en, this message translates to:
  /// **'Next try'**
  String get syncDetailNextTry;

  /// No description provided for @syncDetailNextTryNow.
  ///
  /// In en, this message translates to:
  /// **'As soon as there is internet'**
  String get syncDetailNextTryNow;

  /// No description provided for @syncDetailError.
  ///
  /// In en, this message translates to:
  /// **'Last problem'**
  String get syncDetailError;

  /// No description provided for @syncDetailNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get syncDetailNone;

  /// No description provided for @syncDetailCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get syncDetailCustomer;

  /// No description provided for @syncDetailWaitsFor.
  ///
  /// In en, this message translates to:
  /// **'Waits for'**
  String get syncDetailWaitsFor;

  /// No description provided for @syncDetailOp.
  ///
  /// In en, this message translates to:
  /// **'Kind of change'**
  String get syncDetailOp;

  /// No description provided for @syncDetailId.
  ///
  /// In en, this message translates to:
  /// **'Work ID'**
  String get syncDetailId;

  /// No description provided for @syncDetailData.
  ///
  /// In en, this message translates to:
  /// **'Everything saved in this work'**
  String get syncDetailData;

  /// No description provided for @syncDiscardAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get syncDiscardAction;

  /// No description provided for @syncDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this work?'**
  String get syncDiscardTitle;

  /// No description provided for @syncDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this {what}. If you delete it, it will never be sent and cannot be brought back.'**
  String syncDiscardBody(String what);

  /// No description provided for @syncDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete it'**
  String get syncDiscardConfirm;

  /// No description provided for @syncDiscardDone.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get syncDiscardDone;

  /// No description provided for @syncDiscardMoneyLocked.
  ///
  /// In en, this message translates to:
  /// **'Money records cannot be deleted from the phone. Talk to your manager.'**
  String get syncDiscardMoneyLocked;

  /// No description provided for @syncDetailCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy all details'**
  String get syncDetailCopy;

  /// No description provided for @syncEntityVisitPhoto.
  ///
  /// In en, this message translates to:
  /// **'Visit photo'**
  String get syncEntityVisitPhoto;

  /// No description provided for @syncVisitPhotoNote.
  ///
  /// In en, this message translates to:
  /// **'The visit itself is on the server. Only the photo link was not accepted; the photo is safe. Deleting this item does not change the visit.'**
  String get syncVisitPhotoNote;

  /// No description provided for @visitSavedNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'Visit saved, but the photo could not be kept'**
  String get visitSavedNoPhoto;

  /// No description provided for @actionUnderstood.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get actionUnderstood;

  /// No description provided for @adminActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not be done. Nothing was changed; try again.'**
  String get adminActionFailed;

  /// No description provided for @navigateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open a map. No maps app or browser was found on this phone.'**
  String get navigateFailed;

  /// No description provided for @statusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get statusRefunded;

  /// No description provided for @statusReversedInErp.
  ///
  /// In en, this message translates to:
  /// **'Removed in the ERP'**
  String get statusReversedInErp;

  /// No description provided for @collectionNotCountedNote.
  ///
  /// In en, this message translates to:
  /// **'This payment no longer counts anywhere (collected today, cash in hand, deposits). The record is kept.'**
  String get collectionNotCountedNote;

  /// No description provided for @depositNotCountedLine.
  ///
  /// In en, this message translates to:
  /// **'of which {amount} ({count} collections) no longer counts'**
  String depositNotCountedLine(String amount, String count);

  /// No description provided for @customerNotOnPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This customer is not on this phone'**
  String get customerNotOnPhoneTitle;

  /// No description provided for @customerNotOnPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'It comes with the next sync, or fetch it now (needs internet).'**
  String get customerNotOnPhoneBody;

  /// No description provided for @customerNotOnPhoneLoad.
  ///
  /// In en, this message translates to:
  /// **'Fetch now'**
  String get customerNotOnPhoneLoad;

  /// No description provided for @customerNotOnPhoneOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet. Try again when online.'**
  String get customerNotOnPhoneOffline;

  /// No description provided for @customerNotOnPhoneGone.
  ///
  /// In en, this message translates to:
  /// **'This customer is no longer in your list.'**
  String get customerNotOnPhoneGone;

  /// No description provided for @newAssignmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'New assignments'**
  String get newAssignmentsTitle;

  /// No description provided for @newAssignmentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No customers were assigned to you in the last 7 days'**
  String get newAssignmentsEmpty;

  /// No description provided for @newAssignmentsSince.
  ///
  /// In en, this message translates to:
  /// **'Assigned {at}'**
  String newAssignmentsSince(String at);

  /// No description provided for @adminSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get adminSending;

  /// No description provided for @adminRowsTotalOfAll.
  ///
  /// In en, this message translates to:
  /// **'First {count} shown · total {amount}'**
  String adminRowsTotalOfAll(String count, String amount);

  /// No description provided for @adminFirstPageOnly.
  ///
  /// In en, this message translates to:
  /// **'The phone shows the first {count}. See the full list in admin-web.'**
  String adminFirstPageOnly(String count);

  /// No description provided for @promiseStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Not accepted'**
  String get promiseStatusRejected;

  /// No description provided for @photoNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be stored on the phone, so nothing was saved. Free some space and try again.'**
  String get photoNotSaved;

  /// No description provided for @noticesAllOffice.
  ///
  /// In en, this message translates to:
  /// **'All office notices'**
  String get noticesAllOffice;

  /// No description provided for @noticesAllOfficeBody.
  ///
  /// In en, this message translates to:
  /// **'Every notice sent in your area, with who has read it'**
  String get noticesAllOfficeBody;

  /// No description provided for @dutyNoticeSince.
  ///
  /// In en, this message translates to:
  /// **'On duty since {time}'**
  String dutyNoticeSince(String time);

  /// No description provided for @dutyNoticeGpsOn.
  ///
  /// In en, this message translates to:
  /// **'GPS on (±{m} m)'**
  String dutyNoticeGpsOn(String m);

  /// No description provided for @dutyNoticeGpsWeak.
  ///
  /// In en, this message translates to:
  /// **'GPS weak'**
  String get dutyNoticeGpsWeak;

  /// No description provided for @dutyNoticeGpsOff.
  ///
  /// In en, this message translates to:
  /// **'GPS off'**
  String get dutyNoticeGpsOff;

  /// No description provided for @dutyNoticeLastSent.
  ///
  /// In en, this message translates to:
  /// **'Last sent {time}'**
  String dutyNoticeLastSent(String time);

  /// No description provided for @dutyNoticeNotSent.
  ///
  /// In en, this message translates to:
  /// **'Nothing sent yet'**
  String get dutyNoticeNotSent;

  /// No description provided for @dutyNoticeWaiting.
  ///
  /// In en, this message translates to:
  /// **'{n} waiting to sync'**
  String dutyNoticeWaiting(String n);

  /// No description provided for @trackHealthNotifications.
  ///
  /// In en, this message translates to:
  /// **'Duty notifications are off, so your duty status is hidden. Tap to turn them on.'**
  String get trackHealthNotifications;

  /// No description provided for @meSectionWork.
  ///
  /// In en, this message translates to:
  /// **'Work & attendance'**
  String get meSectionWork;

  /// No description provided for @meSectionWorkHint.
  ///
  /// In en, this message translates to:
  /// **'Attendance, leave, tasks, requests and your month'**
  String get meSectionWorkHint;

  /// No description provided for @meSectionMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get meSectionMoney;

  /// No description provided for @meSectionMoneyHint.
  ///
  /// In en, this message translates to:
  /// **'Cash in hand and handovers'**
  String get meSectionMoneyHint;

  /// No description provided for @meSectionNotices.
  ///
  /// In en, this message translates to:
  /// **'Notices'**
  String get meSectionNotices;

  /// No description provided for @meSectionNoticesHint.
  ///
  /// In en, this message translates to:
  /// **'Notices from the office'**
  String get meSectionNoticesHint;

  /// No description provided for @meSectionData.
  ///
  /// In en, this message translates to:
  /// **'Sync & data'**
  String get meSectionData;

  /// No description provided for @meSectionDataHint.
  ///
  /// In en, this message translates to:
  /// **'What is waiting to send, and any problems'**
  String get meSectionDataHint;

  /// No description provided for @meSectionTracking.
  ///
  /// In en, this message translates to:
  /// **'Location & battery'**
  String get meSectionTracking;

  /// No description provided for @meSectionTrackingHint.
  ///
  /// In en, this message translates to:
  /// **'Whether live location works while on duty'**
  String get meSectionTrackingHint;

  /// No description provided for @meSectionApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get meSectionApp;

  /// No description provided for @meSectionAppHint.
  ///
  /// In en, this message translates to:
  /// **'Language, display and about the app'**
  String get meSectionAppHint;

  /// No description provided for @meSectionOffice.
  ///
  /// In en, this message translates to:
  /// **'Office tools'**
  String get meSectionOffice;

  /// No description provided for @meSectionOfficeHint.
  ///
  /// In en, this message translates to:
  /// **'Staff, attendance, money and approvals — in the Admin tab'**
  String get meSectionOfficeHint;

  /// No description provided for @meAllSettings.
  ///
  /// In en, this message translates to:
  /// **'All settings'**
  String get meAllSettings;

  /// No description provided for @meOpenAdmin.
  ///
  /// In en, this message translates to:
  /// **'Open Admin'**
  String get meOpenAdmin;

  /// No description provided for @adminGapsTitle.
  ///
  /// In en, this message translates to:
  /// **'GPS off and silent times'**
  String get adminGapsTitle;

  /// No description provided for @adminGapGpsOff.
  ///
  /// In en, this message translates to:
  /// **'GPS off'**
  String get adminGapGpsOff;

  /// No description provided for @adminGapPermission.
  ///
  /// In en, this message translates to:
  /// **'Location permission off'**
  String get adminGapPermission;

  /// No description provided for @adminGapSilent.
  ///
  /// In en, this message translates to:
  /// **'No signal from the phone'**
  String get adminGapSilent;

  /// No description provided for @adminGapStill.
  ///
  /// In en, this message translates to:
  /// **'still going'**
  String get adminGapStill;

  /// No description provided for @adminGapsNone.
  ///
  /// In en, this message translates to:
  /// **'No gaps while on duty'**
  String get adminGapsNone;

  /// No description provided for @adminGapsTotal.
  ///
  /// In en, this message translates to:
  /// **'GPS off {off} · silent {silent}'**
  String adminGapsTotal(String off, String silent);

  /// No description provided for @adminTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get adminTasksTitle;

  /// No description provided for @adminTasksHint.
  ///
  /// In en, this message translates to:
  /// **'Give staff tasks and check them when done'**
  String get adminTasksHint;

  /// No description provided for @adminTaskTabWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your check'**
  String get adminTaskTabWaiting;

  /// No description provided for @adminTaskTabOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get adminTaskTabOpen;

  /// No description provided for @adminTaskTabDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get adminTaskTabDone;

  /// No description provided for @adminTaskTabCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get adminTaskTabCancelled;

  /// No description provided for @adminTaskTabCount.
  ///
  /// In en, this message translates to:
  /// **'{label} {n}'**
  String adminTaskTabCount(String label, String n);

  /// No description provided for @adminTaskOverdueCount.
  ///
  /// In en, this message translates to:
  /// **'{n} past the due date'**
  String adminTaskOverdueCount(String n);

  /// No description provided for @adminTaskWaitingHelp.
  ///
  /// In en, this message translates to:
  /// **'The staff member says the work is done. Verify it or send it back.'**
  String get adminTaskWaitingHelp;

  /// No description provided for @adminTaskNew.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get adminTaskNew;

  /// No description provided for @adminTaskAssignee.
  ///
  /// In en, this message translates to:
  /// **'Given to'**
  String get adminTaskAssignee;

  /// No description provided for @adminTaskNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get adminTaskNote;

  /// No description provided for @adminTaskResolveNote.
  ///
  /// In en, this message translates to:
  /// **'Staff member\'s note'**
  String get adminTaskResolveNote;

  /// No description provided for @adminTaskResolveAt.
  ///
  /// In en, this message translates to:
  /// **'Marked done {time}'**
  String adminTaskResolveAt(String time);

  /// No description provided for @adminTaskGivenBy.
  ///
  /// In en, this message translates to:
  /// **'Given by {name} {time}'**
  String adminTaskGivenBy(String name, String time);

  /// No description provided for @adminTaskVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify as done'**
  String get adminTaskVerify;

  /// No description provided for @adminTaskVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Accept the task as done?'**
  String get adminTaskVerifyTitle;

  /// No description provided for @adminTaskVerified.
  ///
  /// In en, this message translates to:
  /// **'Task verified as done'**
  String get adminTaskVerified;

  /// No description provided for @adminTaskReject.
  ///
  /// In en, this message translates to:
  /// **'Send back'**
  String get adminTaskReject;

  /// No description provided for @adminTaskRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Send the task back?'**
  String get adminTaskRejectTitle;

  /// No description provided for @adminTaskRejectHelp.
  ///
  /// In en, this message translates to:
  /// **'The staff member sees the reason and the task opens again.'**
  String get adminTaskRejectHelp;

  /// No description provided for @adminTaskRejected.
  ///
  /// In en, this message translates to:
  /// **'Task sent back'**
  String get adminTaskRejected;

  /// No description provided for @adminTaskCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel task'**
  String get adminTaskCancel;

  /// No description provided for @adminTaskCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this task?'**
  String get adminTaskCancelTitle;

  /// No description provided for @adminTaskCancelHelp.
  ///
  /// In en, this message translates to:
  /// **'The staff member is told. A cancelled task cannot be opened again.'**
  String get adminTaskCancelHelp;

  /// No description provided for @adminTaskCancelled.
  ///
  /// In en, this message translates to:
  /// **'Task cancelled'**
  String get adminTaskCancelled;

  /// No description provided for @adminTaskPickStaff.
  ///
  /// In en, this message translates to:
  /// **'Choose a staff member'**
  String get adminTaskPickStaff;

  /// No description provided for @adminTaskStaffRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a staff member'**
  String get adminTaskStaffRequired;

  /// No description provided for @adminTaskNoStaff.
  ///
  /// In en, this message translates to:
  /// **'No field staff to give a task to'**
  String get adminTaskNoStaff;

  /// No description provided for @adminTaskTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'What to do'**
  String get adminTaskTitleLabel;

  /// No description provided for @adminTaskTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Write the task'**
  String get adminTaskTitleRequired;

  /// No description provided for @adminTaskNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get adminTaskNoteHint;

  /// No description provided for @adminTaskDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get adminTaskDueLabel;

  /// No description provided for @adminTaskDuePick.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get adminTaskDuePick;

  /// No description provided for @adminTaskDueClear.
  ///
  /// In en, this message translates to:
  /// **'Remove the date'**
  String get adminTaskDueClear;

  /// No description provided for @adminTaskDuePast.
  ///
  /// In en, this message translates to:
  /// **'Pick today or a later date'**
  String get adminTaskDuePast;

  /// No description provided for @adminTaskGive.
  ///
  /// In en, this message translates to:
  /// **'Give the task'**
  String get adminTaskGive;

  /// No description provided for @adminTaskGiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Give this task to {name}?'**
  String adminTaskGiveTitle(String name);

  /// No description provided for @adminTaskGiven.
  ///
  /// In en, this message translates to:
  /// **'Task given'**
  String get adminTaskGiven;

  /// No description provided for @adminRuleTaskOpen.
  ///
  /// In en, this message translates to:
  /// **'The staff member has not marked it done yet.'**
  String get adminRuleTaskOpen;

  /// No description provided for @adminRuleTaskResolved.
  ///
  /// In en, this message translates to:
  /// **'The task was already verified as done.'**
  String get adminRuleTaskResolved;

  /// No description provided for @adminRuleTaskCancelled.
  ///
  /// In en, this message translates to:
  /// **'The task was already cancelled.'**
  String get adminRuleTaskCancelled;

  /// No description provided for @adminRuleTaskChanged.
  ///
  /// In en, this message translates to:
  /// **'The task changed meanwhile. Look at it again.'**
  String get adminRuleTaskChanged;

  /// No description provided for @adminRuleTaskAssignee.
  ///
  /// In en, this message translates to:
  /// **'This person cannot get tasks: inactive, not field staff, or outside your branches.'**
  String get adminRuleTaskAssignee;

  /// No description provided for @adminRuleTaskDuePast.
  ///
  /// In en, this message translates to:
  /// **'That date has passed. Pick today or a later date.'**
  String get adminRuleTaskDuePast;

  /// No description provided for @adminRuleReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Write a reason of at least 5 characters.'**
  String get adminRuleReasonRequired;

  /// No description provided for @adminRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Staff requests'**
  String get adminRequestsTitle;

  /// No description provided for @adminRequestsHint.
  ///
  /// In en, this message translates to:
  /// **'See and settle what staff ask, report or complain about'**
  String get adminRequestsHint;

  /// No description provided for @adminRequestTabAction.
  ///
  /// In en, this message translates to:
  /// **'Needs action'**
  String get adminRequestTabAction;

  /// No description provided for @adminRequestTabMine.
  ///
  /// In en, this message translates to:
  /// **'Assigned to me'**
  String get adminRequestTabMine;

  /// No description provided for @adminRequestAge.
  ///
  /// In en, this message translates to:
  /// **'{age} ago'**
  String adminRequestAge(String age);

  /// No description provided for @adminRequestFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get adminRequestFromLabel;

  /// No description provided for @adminRequestBranchLabel.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get adminRequestBranchLabel;

  /// No description provided for @adminRequestWithLabel.
  ///
  /// In en, this message translates to:
  /// **'With now'**
  String get adminRequestWithLabel;

  /// No description provided for @adminRequestSentLabel.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get adminRequestSentLabel;

  /// No description provided for @adminRequestResolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution note'**
  String get adminRequestResolution;

  /// No description provided for @adminRequestViewOnly.
  ///
  /// In en, this message translates to:
  /// **'You can see it and comment only.'**
  String get adminRequestViewOnly;

  /// No description provided for @adminRequestSuperAdminLevel.
  ///
  /// In en, this message translates to:
  /// **'This is at super admin level; only they can act on it.'**
  String get adminRequestSuperAdminLevel;

  /// No description provided for @adminRequestAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get adminRequestAssign;

  /// No description provided for @adminRequestAssignTitle.
  ///
  /// In en, this message translates to:
  /// **'Give this request to {name}?'**
  String adminRequestAssignTitle(String name);

  /// No description provided for @adminRequestAssigned.
  ///
  /// In en, this message translates to:
  /// **'Request assigned'**
  String get adminRequestAssigned;

  /// No description provided for @adminRequestForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get adminRequestForward;

  /// No description provided for @adminRequestForwardTo.
  ///
  /// In en, this message translates to:
  /// **'Forward to'**
  String get adminRequestForwardTo;

  /// No description provided for @adminRequestForwardPerson.
  ///
  /// In en, this message translates to:
  /// **'A person'**
  String get adminRequestForwardPerson;

  /// No description provided for @adminRequestForwardTitle.
  ///
  /// In en, this message translates to:
  /// **'Forward to {to}?'**
  String adminRequestForwardTitle(String to);

  /// No description provided for @adminRequestForwarded.
  ///
  /// In en, this message translates to:
  /// **'Request forwarded'**
  String get adminRequestForwarded;

  /// No description provided for @adminRequestResolve.
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get adminRequestResolve;

  /// No description provided for @adminRequestResolveTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark this request resolved?'**
  String get adminRequestResolveTitle;

  /// No description provided for @adminRequestResolveHelp.
  ///
  /// In en, this message translates to:
  /// **'Write what was done. The sender sees it.'**
  String get adminRequestResolveHelp;

  /// No description provided for @adminRequestResolved.
  ///
  /// In en, this message translates to:
  /// **'Request resolved'**
  String get adminRequestResolved;

  /// No description provided for @adminRequestClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get adminRequestClose;

  /// No description provided for @adminRequestCloseTitle.
  ///
  /// In en, this message translates to:
  /// **'Close this request?'**
  String get adminRequestCloseTitle;

  /// No description provided for @adminRequestCloseHelp.
  ///
  /// In en, this message translates to:
  /// **'A closed request takes no comments. It can be reopened if needed.'**
  String get adminRequestCloseHelp;

  /// No description provided for @adminRequestClosed.
  ///
  /// In en, this message translates to:
  /// **'Request closed'**
  String get adminRequestClosed;

  /// No description provided for @adminRequestReopenHelp.
  ///
  /// In en, this message translates to:
  /// **'Say why you reopen it. It goes back to where it was.'**
  String get adminRequestReopenHelp;

  /// No description provided for @adminRequestNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get adminRequestNote;

  /// No description provided for @adminRequestNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'Write a note (up to 1000 characters)'**
  String get adminRequestNoteRequired;

  /// No description provided for @adminRequestCommented.
  ///
  /// In en, this message translates to:
  /// **'Comment sent'**
  String get adminRequestCommented;

  /// No description provided for @adminRequestPickPerson.
  ///
  /// In en, this message translates to:
  /// **'Choose a person'**
  String get adminRequestPickPerson;

  /// No description provided for @adminRequestNoPeople.
  ///
  /// In en, this message translates to:
  /// **'Nobody found'**
  String get adminRequestNoPeople;

  /// No description provided for @adminRuleRequestClosed.
  ///
  /// In en, this message translates to:
  /// **'The request is closed.'**
  String get adminRuleRequestClosed;

  /// No description provided for @adminRuleRequestResolved.
  ///
  /// In en, this message translates to:
  /// **'The request was already resolved.'**
  String get adminRuleRequestResolved;

  /// No description provided for @adminRuleRequestOpen.
  ///
  /// In en, this message translates to:
  /// **'The request is still open; it need not be reopened.'**
  String get adminRuleRequestOpen;

  /// No description provided for @adminRuleRequestTarget.
  ///
  /// In en, this message translates to:
  /// **'This person cannot take requests: inactive, or does not work with requests.'**
  String get adminRuleRequestTarget;

  /// No description provided for @adminAttSumTitle.
  ///
  /// In en, this message translates to:
  /// **'Attendance month summary'**
  String get adminAttSumTitle;

  /// No description provided for @adminAttSumOpen.
  ///
  /// In en, this message translates to:
  /// **'Month summary'**
  String get adminAttSumOpen;

  /// No description provided for @adminAttSumSortAbsent.
  ///
  /// In en, this message translates to:
  /// **'Most absent first'**
  String get adminAttSumSortAbsent;

  /// No description provided for @adminAttSumSortLate.
  ///
  /// In en, this message translates to:
  /// **'Most late first'**
  String get adminAttSumSortLate;

  /// No description provided for @adminAttSumSortName.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get adminAttSumSortName;

  /// No description provided for @adminAttSumTotals.
  ///
  /// In en, this message translates to:
  /// **'{people} people · absent {absent} days in all · late {late} days · leave {leave} days'**
  String adminAttSumTotals(
    String people,
    String absent,
    String late,
    String leave,
  );

  /// No description provided for @adminAttSumSoFar.
  ///
  /// In en, this message translates to:
  /// **'Counted up to {date}'**
  String adminAttSumSoFar(String date);

  /// No description provided for @adminAttSumNote.
  ///
  /// In en, this message translates to:
  /// **'The server\'s count. Days cut for late coming are not part of absent.'**
  String get adminAttSumNote;

  /// No description provided for @adminAttSumLine.
  ///
  /// In en, this message translates to:
  /// **'Present {present} days · late {late} days · leave {leave} days'**
  String adminAttSumLine(String present, String late, String leave);

  /// No description provided for @adminAttSumHalfDays.
  ///
  /// In en, this message translates to:
  /// **'Half days {n}'**
  String adminAttSumHalfDays(String n);

  /// No description provided for @adminAttSumLateCut.
  ///
  /// In en, this message translates to:
  /// **'Cut for late {n} days'**
  String adminAttSumLateCut(String n);

  /// No description provided for @adminAttSumLateTime.
  ///
  /// In en, this message translates to:
  /// **'Late in all {time}'**
  String adminAttSumLateTime(String time);

  /// No description provided for @adminAttSumOvertime.
  ///
  /// In en, this message translates to:
  /// **'Overtime {time}'**
  String adminAttSumOvertime(String time);

  /// No description provided for @adminAttSumOffWorked.
  ///
  /// In en, this message translates to:
  /// **'Worked on {n} off days'**
  String adminAttSumOffWorked(String n);

  /// No description provided for @adminAttSumAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent {n} days'**
  String adminAttSumAbsent(String n);

  /// No description provided for @adminAttSumNoAbsent.
  ///
  /// In en, this message translates to:
  /// **'No absent day'**
  String get adminAttSumNoAbsent;

  /// No description provided for @adminMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move customers'**
  String get adminMoveTitle;

  /// No description provided for @adminMoveOpen.
  ///
  /// In en, this message translates to:
  /// **'Move customers to another staff member'**
  String get adminMoveOpen;

  /// No description provided for @adminMoveFrom.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s customers: {n}'**
  String adminMoveFrom(String name, String n);

  /// No description provided for @adminMoveReceiver.
  ///
  /// In en, this message translates to:
  /// **'Who gets them'**
  String get adminMoveReceiver;

  /// No description provided for @adminMovePickReceiver.
  ///
  /// In en, this message translates to:
  /// **'Pick who gets them'**
  String get adminMovePickReceiver;

  /// No description provided for @adminMoveSamePerson.
  ///
  /// In en, this message translates to:
  /// **'They cannot go to the same person. Pick someone else.'**
  String get adminMoveSamePerson;

  /// No description provided for @adminMovePickCustomers.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one customer'**
  String get adminMovePickCustomers;

  /// No description provided for @adminMoveTooMany.
  ///
  /// In en, this message translates to:
  /// **'At most {n} customers can be moved at a time'**
  String adminMoveTooMany(String n);

  /// No description provided for @adminMoveReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get adminMoveReason;

  /// No description provided for @adminMoveReasonError.
  ///
  /// In en, this message translates to:
  /// **'Write a reason of at least 3 characters.'**
  String get adminMoveReasonError;

  /// No description provided for @adminMoveNoCustomers.
  ///
  /// In en, this message translates to:
  /// **'This staff member has no customers'**
  String get adminMoveNoCustomers;

  /// No description provided for @adminMoveFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Filter by name or code'**
  String get adminMoveFilterHint;

  /// No description provided for @adminMoveSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all ({n})'**
  String adminMoveSelectAll(String n);

  /// No description provided for @adminMoveDue.
  ///
  /// In en, this message translates to:
  /// **'Due {amount}'**
  String adminMoveDue(String amount);

  /// No description provided for @adminMovePicked.
  ///
  /// In en, this message translates to:
  /// **'{n} customers picked'**
  String adminMovePicked(String n);

  /// No description provided for @adminMoveSend.
  ///
  /// In en, this message translates to:
  /// **'Move customers'**
  String get adminMoveSend;

  /// No description provided for @adminMoveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Move the customers?'**
  String get adminMoveConfirmTitle;

  /// No description provided for @adminMoveConfirmLine.
  ///
  /// In en, this message translates to:
  /// **'{n} customers will move from {from} to {to}'**
  String adminMoveConfirmLine(String n, String from, String to);

  /// No description provided for @adminMoveReasonLine.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String adminMoveReasonLine(String reason);

  /// No description provided for @adminMoveSent.
  ///
  /// In en, this message translates to:
  /// **'Customers moved'**
  String get adminMoveSent;

  /// No description provided for @adminMoveResultAll.
  ///
  /// In en, this message translates to:
  /// **'{n} customers moved.'**
  String adminMoveResultAll(String n);

  /// No description provided for @adminMoveResult.
  ///
  /// In en, this message translates to:
  /// **'{n} customers moved. {skipped} were not moved: they were already with that person, or outside your scope.'**
  String adminMoveResult(String n, String skipped);

  /// No description provided for @adminMoveNoReceiver.
  ///
  /// In en, this message translates to:
  /// **'No other field staff to give them to'**
  String get adminMoveNoReceiver;

  /// No description provided for @adminRuleAssignmentChanged.
  ///
  /// In en, this message translates to:
  /// **'These customers\' assignments changed meanwhile. Check the list again.'**
  String get adminRuleAssignmentChanged;

  /// No description provided for @adminUTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily target'**
  String get adminUTargetTitle;

  /// No description provided for @adminUTargetLine.
  ///
  /// In en, this message translates to:
  /// **'{amount} · {visits} visits'**
  String adminUTargetLine(String amount, String visits);

  /// No description provided for @adminUTargetToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s target'**
  String get adminUTargetToday;

  /// No description provided for @adminUTargetSource.
  ///
  /// In en, this message translates to:
  /// **'Which target'**
  String get adminUTargetSource;

  /// No description provided for @adminUTargetBranchDefault.
  ///
  /// In en, this message translates to:
  /// **'Branch default: {line}'**
  String adminUTargetBranchDefault(String line);

  /// No description provided for @adminUTargetAheadSet.
  ///
  /// In en, this message translates to:
  /// **'New target from {date}: {line}'**
  String adminUTargetAheadSet(String date, String line);

  /// No description provided for @adminUTargetAheadCleared.
  ///
  /// In en, this message translates to:
  /// **'Back to the branch default from {date}'**
  String adminUTargetAheadCleared(String date);

  /// No description provided for @adminUTargetSet.
  ///
  /// In en, this message translates to:
  /// **'Set target'**
  String get adminUTargetSet;

  /// No description provided for @adminUTargetClear.
  ///
  /// In en, this message translates to:
  /// **'Use the branch default'**
  String get adminUTargetClear;

  /// No description provided for @adminUTargetClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Use the branch default?'**
  String get adminUTargetClearTitle;

  /// No description provided for @adminUTargetCleared.
  ///
  /// In en, this message translates to:
  /// **'Back to the branch default'**
  String get adminUTargetCleared;

  /// No description provided for @adminUTargetHistory.
  ///
  /// In en, this message translates to:
  /// **'Target changes'**
  String get adminUTargetHistory;

  /// No description provided for @adminUTargetNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No personal target has been set yet'**
  String get adminUTargetNoHistory;

  /// No description provided for @adminUTargetHistCleared.
  ///
  /// In en, this message translates to:
  /// **'Back to the branch default'**
  String get adminUTargetHistCleared;

  /// No description provided for @adminUTargetFromDate.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String adminUTargetFromDate(String date);

  /// No description provided for @adminUTargetLater.
  ///
  /// In en, this message translates to:
  /// **'Starts later'**
  String get adminUTargetLater;

  /// No description provided for @adminUTargetSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set {name}\'s daily target?'**
  String adminUTargetSetTitle(String name);

  /// No description provided for @adminUTargetConfirmLine.
  ///
  /// In en, this message translates to:
  /// **'{amount} collected and {visits} visits a day'**
  String adminUTargetConfirmLine(String amount, String visits);

  /// No description provided for @adminUTargetSaved.
  ///
  /// In en, this message translates to:
  /// **'Target saved'**
  String get adminUTargetSaved;

  /// No description provided for @adminUTargetAmount.
  ///
  /// In en, this message translates to:
  /// **'Daily collection target'**
  String get adminUTargetAmount;

  /// No description provided for @adminUTargetAmountError.
  ///
  /// In en, this message translates to:
  /// **'Write the amount in taka (0 or more)'**
  String get adminUTargetAmountError;

  /// No description provided for @adminUTargetVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits a day'**
  String get adminUTargetVisits;

  /// No description provided for @adminUTargetVisitsError.
  ///
  /// In en, this message translates to:
  /// **'Write visits from 0 to {max}'**
  String adminUTargetVisitsError(String max);

  /// No description provided for @adminUTargetFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts on'**
  String get adminUTargetFromLabel;

  /// No description provided for @adminUTargetFromToday.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String adminUTargetFromToday(String date);

  /// No description provided for @adminUTargetFromPast.
  ///
  /// In en, this message translates to:
  /// **'It cannot start before today'**
  String get adminUTargetFromPast;

  /// No description provided for @adminUTargetReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get adminUTargetReason;

  /// No description provided for @adminUTargetReasonError.
  ///
  /// In en, this message translates to:
  /// **'Write a reason of 3 to 300 characters.'**
  String get adminUTargetReasonError;

  /// No description provided for @adminRuleTargetPast.
  ///
  /// In en, this message translates to:
  /// **'A past day\'s target cannot change. Start it today or later.'**
  String get adminRuleTargetPast;

  /// No description provided for @adminRuleTargetNoStaff.
  ///
  /// In en, this message translates to:
  /// **'This person is not active field staff in your scope.'**
  String get adminRuleTargetNoStaff;

  /// No description provided for @syncEntityHandover.
  ///
  /// In en, this message translates to:
  /// **'Handover'**
  String get syncEntityHandover;

  /// No description provided for @syncEntityCashClosing.
  ///
  /// In en, this message translates to:
  /// **'Day cash closing'**
  String get syncEntityCashClosing;

  /// No description provided for @syncEntityContact.
  ///
  /// In en, this message translates to:
  /// **'Contact attempt'**
  String get syncEntityContact;

  /// No description provided for @syncEntityNoticeRead.
  ///
  /// In en, this message translates to:
  /// **'Notice read'**
  String get syncEntityNoticeRead;

  /// No description provided for @syncEntityTaskDone.
  ///
  /// In en, this message translates to:
  /// **'Task done'**
  String get syncEntityTaskDone;

  /// No description provided for @syncEntitySelfie.
  ///
  /// In en, this message translates to:
  /// **'Attendance photo'**
  String get syncEntitySelfie;

  /// No description provided for @syncEntityPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get syncEntityPhone;

  /// No description provided for @syncEntityProspect.
  ///
  /// In en, this message translates to:
  /// **'Prospect'**
  String get syncEntityProspect;

  /// No description provided for @syncEntityRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get syncEntityRequest;

  /// No description provided for @syncEntityRequestComment.
  ///
  /// In en, this message translates to:
  /// **'Request comment'**
  String get syncEntityRequestComment;

  /// No description provided for @errorLocalReadBody.
  ///
  /// In en, this message translates to:
  /// **'The data on the phone could not be read. Try again; nothing was deleted.'**
  String get errorLocalReadBody;

  /// No description provided for @trackingPausedBreak.
  ///
  /// In en, this message translates to:
  /// **'On break — location off. It starts again when the break ends.'**
  String get trackingPausedBreak;

  /// No description provided for @trackBufWaiting.
  ///
  /// In en, this message translates to:
  /// **'{n} locations are waiting on the phone to be sent'**
  String trackBufWaiting(String n);

  /// No description provided for @trackBufSetAside.
  ///
  /// In en, this message translates to:
  /// **'Today the server refused {n} locations — they are kept aside on the phone'**
  String trackBufSetAside(String n);

  /// No description provided for @trackBufDropped.
  ///
  /// In en, this message translates to:
  /// **'Today {n} of the oldest locations were removed: too many were waiting unsent'**
  String trackBufDropped(String n);

  /// No description provided for @oemGuideTranssionName.
  ///
  /// In en, this message translates to:
  /// **'Tecno / Infinix / itel (HiOS, XOS)'**
  String get oemGuideTranssionName;

  /// No description provided for @oemGuideTranssionStep1.
  ///
  /// In en, this message translates to:
  /// **'Phone Master app → Auto-start management → turn this app on'**
  String get oemGuideTranssionStep1;

  /// No description provided for @oemGuideTranssionStep2.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → [this app] → Battery → No restrictions (or Allow background activity)'**
  String get oemGuideTranssionStep2;

  /// No description provided for @oemGuideTranssionStep3.
  ///
  /// In en, this message translates to:
  /// **'Open Recent apps → pull this app\'s card down to lock it (padlock)'**
  String get oemGuideTranssionStep3;

  /// No description provided for @mapFallbackNotice.
  ///
  /// In en, this message translates to:
  /// **'Map service not available, showing the backup map'**
  String get mapFallbackNotice;

  /// No description provided for @mapClusterA11y.
  ///
  /// In en, this message translates to:
  /// **'{n} customers here; tap to zoom in'**
  String mapClusterA11y(String n);

  /// No description provided for @offlineMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline map'**
  String get offlineMapTitle;

  /// No description provided for @offlineMapHint.
  ///
  /// In en, this message translates to:
  /// **'Map pictures kept on this phone; they show without a network'**
  String get offlineMapHint;

  /// No description provided for @offlineMapUsed.
  ///
  /// In en, this message translates to:
  /// **'{size} MB used'**
  String offlineMapUsed(String size);

  /// No description provided for @offlineMapCap.
  ///
  /// In en, this message translates to:
  /// **'At most {size} MB; the oldest pictures go by themselves'**
  String offlineMapCap(String size);

  /// No description provided for @offlineMapClear.
  ///
  /// In en, this message translates to:
  /// **'Clear map cache'**
  String get offlineMapClear;

  /// No description provided for @offlineMapClearHint.
  ///
  /// In en, this message translates to:
  /// **'Deletes only map pictures, none of your work'**
  String get offlineMapClearHint;

  /// No description provided for @offlineMapCleared.
  ///
  /// In en, this message translates to:
  /// **'Map cache cleared'**
  String get offlineMapCleared;

  /// No description provided for @offlineMapDownload.
  ///
  /// In en, this message translates to:
  /// **'Download my area'**
  String get offlineMapDownload;

  /// No description provided for @offlineMapDownloadHint.
  ///
  /// In en, this message translates to:
  /// **'Your customers\' area, to see it without a network'**
  String get offlineMapDownloadHint;

  /// No description provided for @offlineMapEstimate.
  ///
  /// In en, this message translates to:
  /// **'{tiles} pictures, about {size} MB, {area} km²'**
  String offlineMapEstimate(String tiles, String size, String area);

  /// No description provided for @offlineMapProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} pictures'**
  String offlineMapProgress(String done, String total);

  /// No description provided for @offlineMapDone.
  ///
  /// In en, this message translates to:
  /// **'Area downloaded'**
  String get offlineMapDone;

  /// No description provided for @offlineMapCancelled.
  ///
  /// In en, this message translates to:
  /// **'Download cancelled'**
  String get offlineMapCancelled;

  /// No description provided for @offlineMapFailed.
  ///
  /// In en, this message translates to:
  /// **'Download stopped; check the network and try again'**
  String get offlineMapFailed;

  /// No description provided for @offlineMapTooBig.
  ///
  /// In en, this message translates to:
  /// **'The area is {area} km²; at most {max} km² can be saved'**
  String offlineMapTooBig(String area, String max);

  /// No description provided for @offlineMapTooMany.
  ///
  /// In en, this message translates to:
  /// **'That many pictures would not fit in the map cache'**
  String get offlineMapTooMany;

  /// No description provided for @offlineMapNoPins.
  ///
  /// In en, this message translates to:
  /// **'No customer has a location yet, so there is no area to save'**
  String get offlineMapNoPins;

  /// No description provided for @offlineMapNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This map service does not allow saving areas; only what you have viewed is kept'**
  String get offlineMapNotAllowed;

  /// No description provided for @fixGood.
  ///
  /// In en, this message translates to:
  /// **'Location accurate ±{accuracy}'**
  String fixGood(String accuracy);

  /// No description provided for @fixWeak.
  ///
  /// In en, this message translates to:
  /// **'Location rough ±{accuracy}'**
  String fixWeak(String accuracy);

  /// No description provided for @fixPoor.
  ///
  /// In en, this message translates to:
  /// **'Location poor ±{accuracy}'**
  String fixPoor(String accuracy);

  /// No description provided for @fixAccuracyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Accuracy unknown'**
  String get fixAccuracyUnknown;

  /// No description provided for @fixStillSaves.
  ///
  /// In en, this message translates to:
  /// **'You can still save'**
  String get fixStillSaves;

  /// No description provided for @pinCheckNear.
  ///
  /// In en, this message translates to:
  /// **'At the customer\'s pin'**
  String get pinCheckNear;

  /// No description provided for @pinCheckFar.
  ///
  /// In en, this message translates to:
  /// **'Far from the pin'**
  String get pinCheckFar;

  /// No description provided for @pinCheckUncertain.
  ///
  /// In en, this message translates to:
  /// **'Can\'t tell if at the pin'**
  String get pinCheckUncertain;

  /// No description provided for @pinCheckNoPin.
  ///
  /// In en, this message translates to:
  /// **'The customer has no pin'**
  String get pinCheckNoPin;

  /// No description provided for @pinCheckNoLocation.
  ///
  /// In en, this message translates to:
  /// **'No location'**
  String get pinCheckNoLocation;

  /// No description provided for @pinUncertainNear.
  ///
  /// In en, this message translates to:
  /// **'Can\'t tell if at the pin (about {distance} from it)'**
  String pinUncertainNear(String distance);

  /// No description provided for @farBodyRough.
  ///
  /// In en, this message translates to:
  /// **'You are about {distance} from the customer\'s pin (location ±{accuracy}). You can still record it; the office will see the distance.'**
  String farBodyRough(String distance, String accuracy);

  /// No description provided for @farBodyUnknown.
  ///
  /// In en, this message translates to:
  /// **'You are about {distance} from the customer\'s pin (accuracy unknown). You can still record it; the office will see the distance.'**
  String farBodyUnknown(String distance);

  /// No description provided for @adminVisitUncertain.
  ///
  /// In en, this message translates to:
  /// **'{distance} from the pin, location ±{accuracy}: not sure'**
  String adminVisitUncertain(String distance, String accuracy);

  /// No description provided for @distanceOffDutyHint.
  ///
  /// In en, this message translates to:
  /// **'Distances show once you start duty'**
  String get distanceOffDutyHint;

  /// No description provided for @locationGateStepPrecise.
  ///
  /// In en, this message translates to:
  /// **'Turn on precise location'**
  String get locationGateStepPrecise;

  /// No description provided for @locationGateStepPreciseHint.
  ///
  /// In en, this message translates to:
  /// **'The phone now gives only an approximate location, which can be off by a few kilometres. Press the button and choose \"Precise\". If settings open: Permissions → Location → turn on \"Use precise location\", then come back to the app.'**
  String get locationGateStepPreciseHint;

  /// No description provided for @locationGateAllowPrecise.
  ///
  /// In en, this message translates to:
  /// **'Turn on precise location'**
  String get locationGateAllowPrecise;

  /// No description provided for @todayDoneSection.
  ///
  /// In en, this message translates to:
  /// **'Done today ({n})'**
  String todayDoneSection(String n);

  /// No description provided for @todayDoneShow.
  ///
  /// In en, this message translates to:
  /// **'Tap to show'**
  String get todayDoneShow;

  /// No description provided for @todayDoneHide.
  ///
  /// In en, this message translates to:
  /// **'Tap to hide'**
  String get todayDoneHide;

  /// No description provided for @homeDayProgress.
  ///
  /// In en, this message translates to:
  /// **'Today {done} of {total} customers done'**
  String homeDayProgress(String done, String total);

  /// No description provided for @homeNextCustomer.
  ///
  /// In en, this message translates to:
  /// **'Next customer (nearest)'**
  String get homeNextCustomer;

  /// No description provided for @trackBufStatesSetAside.
  ///
  /// In en, this message translates to:
  /// **'Today the server refused {n} status reports (GPS, permission) — they are kept aside on the phone'**
  String trackBufStatesSetAside(String n);

  /// No description provided for @syncConflictHintManagerReview.
  ///
  /// In en, this message translates to:
  /// **'Your manager will decide after checking with the customer.'**
  String get syncConflictHintManagerReview;

  /// No description provided for @syncConflictHintOfficeFix.
  ///
  /// In en, this message translates to:
  /// **'There is a problem on the ERP side; the office will fix it.'**
  String get syncConflictHintOfficeFix;

  /// No description provided for @syncConflictHintSentForApproval.
  ///
  /// In en, this message translates to:
  /// **'Your change is waiting for a manager to approve it.'**
  String get syncConflictHintSentForApproval;

  /// No description provided for @syncConflictKeepReceipt.
  ///
  /// In en, this message translates to:
  /// **'Keep the receipt. Do not collect this money again.'**
  String get syncConflictKeepReceipt;

  /// No description provided for @syncConflictNotifiedAt.
  ///
  /// In en, this message translates to:
  /// **'Office alerted: {time}'**
  String syncConflictNotifiedAt(String time);

  /// No description provided for @syncOnPhone.
  ///
  /// In en, this message translates to:
  /// **'{count} on this phone'**
  String syncOnPhone(String count);

  /// No description provided for @syncConflictCallManager.
  ///
  /// In en, this message translates to:
  /// **'Call your manager ({name})'**
  String syncConflictCallManager(String name);

  /// No description provided for @syncConflictAskManager.
  ///
  /// In en, this message translates to:
  /// **'Ask your manager ({name})'**
  String syncConflictAskManager(String name);

  /// No description provided for @adminStageFigure.
  ///
  /// In en, this message translates to:
  /// **'{label}: {money} ({count})'**
  String adminStageFigure(String label, String money, String count);

  /// No description provided for @adminStageFigureShort.
  ///
  /// In en, this message translates to:
  /// **'{label} {money}'**
  String adminStageFigureShort(String label, String money);

  /// No description provided for @adminGroupProblems.
  ///
  /// In en, this message translates to:
  /// **'{n} problems'**
  String adminGroupProblems(String n);

  /// No description provided for @adminWaitingFor.
  ///
  /// In en, this message translates to:
  /// **'waiting {time}'**
  String adminWaitingFor(String time);

  /// No description provided for @adminLeaveTakenThisYear.
  ///
  /// In en, this message translates to:
  /// **'Took {n} days of leave earlier this year'**
  String adminLeaveTakenThisYear(String n);

  /// No description provided for @adminLeaveOverlap.
  ///
  /// In en, this message translates to:
  /// **'Also on leave then: {name} ({from}–{to}, {state})'**
  String adminLeaveOverlap(String name, String from, String to, String state);

  /// No description provided for @adminLeaveOverlapApproved.
  ///
  /// In en, this message translates to:
  /// **'approved'**
  String get adminLeaveOverlapApproved;

  /// No description provided for @adminLeaveOverlapPending.
  ///
  /// In en, this message translates to:
  /// **'waiting'**
  String get adminLeaveOverlapPending;

  /// No description provided for @invoicePaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Money on this invoice'**
  String get invoicePaymentsTitle;

  /// No description provided for @invoicePaymentsErp.
  ///
  /// In en, this message translates to:
  /// **'Posted in ERP'**
  String get invoicePaymentsErp;

  /// No description provided for @invoicePaymentsPending.
  ///
  /// In en, this message translates to:
  /// **'Pending in ERP (taken in the field)'**
  String get invoicePaymentsPending;

  /// No description provided for @invoicePaymentReversed.
  ///
  /// In en, this message translates to:
  /// **'reversed in ERP'**
  String get invoicePaymentReversed;

  /// No description provided for @invoicePaymentNoAllocation.
  ///
  /// In en, this message translates to:
  /// **'The ERP did not say which installments'**
  String get invoicePaymentNoAllocation;

  /// No description provided for @invoicePaymentWentTo.
  ///
  /// In en, this message translates to:
  /// **'Went to installments: {lines}'**
  String invoicePaymentWentTo(String lines);

  /// No description provided for @invoiceInstallmentShare.
  ///
  /// In en, this message translates to:
  /// **'no. {seq} ({money})'**
  String invoiceInstallmentShare(String seq, String money);

  /// No description provided for @invoicePendingAllocation.
  ///
  /// In en, this message translates to:
  /// **'Which installments: known once posted in ERP'**
  String get invoicePendingAllocation;

  /// No description provided for @scheduleNextDue.
  ///
  /// In en, this message translates to:
  /// **'Next installment'**
  String get scheduleNextDue;

  /// No description provided for @adminNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Look at now'**
  String get adminNowTitle;

  /// No description provided for @adminNowChip.
  ///
  /// In en, this message translates to:
  /// **'{name} · {n}'**
  String adminNowChip(String name, String n);

  /// No description provided for @teamTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Team today'**
  String get teamTodayTitle;

  /// No description provided for @teamTodayAll.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get teamTodayAll;

  /// No description provided for @teamTodayVisits.
  ///
  /// In en, this message translates to:
  /// **'{n} visits'**
  String teamTodayVisits(String n);

  /// No description provided for @teamTodayPosted.
  ///
  /// In en, this message translates to:
  /// **'Posted {money}'**
  String teamTodayPosted(String money);

  /// No description provided for @teamTodayPending.
  ///
  /// In en, this message translates to:
  /// **'Pending {money}'**
  String teamTodayPending(String money);

  /// No description provided for @pinAddressSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Address here (suggested): {line}'**
  String pinAddressSuggestion(String line);

  /// No description provided for @adminPromiseMadeBy.
  ///
  /// In en, this message translates to:
  /// **'Promised by {name}'**
  String adminPromiseMadeBy(String name);

  /// No description provided for @adminPromiseFollowUpBy.
  ///
  /// In en, this message translates to:
  /// **'Follow-up: {name}'**
  String adminPromiseFollowUpBy(String name);

  /// No description provided for @adminPromiseMakerLabel.
  ///
  /// In en, this message translates to:
  /// **'Promised by'**
  String get adminPromiseMakerLabel;

  /// No description provided for @adminPromiseFollowUpLabel.
  ///
  /// In en, this message translates to:
  /// **'Follows up'**
  String get adminPromiseFollowUpLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
