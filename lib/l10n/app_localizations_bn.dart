// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appName => 'হাওলাদার ইলেকট্রনিক্স';

  @override
  String get appTagline => 'মাঠের আদায় ও ভিজিট';

  @override
  String get navToday => 'আজ';

  @override
  String get navCustomers => 'গ্রাহক';

  @override
  String get navMap => 'ম্যাপ';

  @override
  String get navMe => 'আমি';

  @override
  String get actionCollect => 'আদায়';

  @override
  String get actionVisit => 'ভিজিট';

  @override
  String get actionPromise => 'Promise';

  @override
  String get actionNote => 'নোট';

  @override
  String get actionCall => 'কল';

  @override
  String get actionNavigate => 'পথ দেখুন';

  @override
  String get actionDetails => 'বিস্তারিত';

  @override
  String get actionSave => 'সংরক্ষণ';

  @override
  String get actionCancel => 'বাতিল';

  @override
  String get actionContinue => 'এগিয়ে যান';

  @override
  String get actionBack => 'পেছনে';

  @override
  String get actionDone => 'শেষ';

  @override
  String get actionRetry => 'আবার চেষ্টা করুন';

  @override
  String get actionSyncNow => 'এখনই সিঙ্ক করুন';

  @override
  String get actionAccept => 'গ্রহণ';

  @override
  String get actionReject => 'প্রত্যাখ্যান';

  @override
  String get actionUndo => 'পূর্বাবস্থা';

  @override
  String get actionChange => 'পরিবর্তন';

  @override
  String get actionSeeAll => 'সব দেখুন';

  @override
  String get actionReceiptPdf => 'রসিদ পিডিএফ (প্রিন্ট বা সেভ)';

  @override
  String get actionShareReceipt => 'রসিদ শেয়ার';

  @override
  String get actionNewPromise => 'নতুন promise';

  @override
  String get loginTitle => 'লগইন';

  @override
  String get loginSubtitle =>
      'ব্রাঞ্চ ম্যানেজারের দেওয়া ফোন নম্বর ও পাসওয়ার্ড দিন';

  @override
  String get loginPhone => 'ফোন নম্বর';

  @override
  String get loginPassword => 'পাসওয়ার্ড';

  @override
  String get loginButton => 'লগইন করুন';

  @override
  String get loginErrorInvalid => 'ফোন নম্বর বা পাসওয়ার্ড ভুল';

  @override
  String get loginErrorNetwork =>
      'ইন্টারনেট নেই। প্রথমবার লগইনে ইন্টারনেট লাগবে।';

  @override
  String loginErrorLocked(String time) {
    return 'অনেকবার ভুল পাসওয়ার্ড। $time এর পর আবার চেষ্টা করুন।';
  }

  @override
  String get loginErrorLockedNoTime =>
      'অনেকবার ভুল পাসওয়ার্ড। কিছুক্ষণ পর আবার চেষ্টা করুন।';

  @override
  String loginErrorLockedIp(String time) {
    return 'এই নেটওয়ার্ক থেকে অনেকবার ভুল চেষ্টা হয়েছে। $time এর পর আবার চেষ্টা করুন।';
  }

  @override
  String get loginErrorLockedIpNoTime =>
      'এই নেটওয়ার্ক থেকে অনেকবার ভুল চেষ্টা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।';

  @override
  String loginDeviceRequestId(String id) {
    return 'অনুরোধ নম্বর: $id';
  }

  @override
  String get loginDeviceNotApproved =>
      'এই ফোনটি নতুন। অনুমোদনের অনুরোধ অফিসে পাঠানো হয়েছে। ম্যানেজার অনুমোদন দিলে আবার লগইন করুন।';

  @override
  String get loginAccountDisabled =>
      'অফিস আপনার অ্যাকাউন্ট বন্ধ করেছে। অ্যাপে টাকা আদায় বা অন্য কোনো কাজ করা যাবে না। যে কাজ এখনো পাঠানো হয়নি তা এই ফোনে নিরাপদে থাকবে, অফিস অ্যাকাউন্ট আবার চালু করলে পাঠানো হবে। ব্রাঞ্চ ম্যানেজারের সাথে কথা বলুন।';

  @override
  String get loginDeviceRevoked =>
      'অফিস এই ফোনটি আপনার অ্যাকাউন্ট থেকে সরিয়ে দিয়েছে। এই ফোনে টাকা আদায় বা অন্য কোনো কাজ করা যাবে না। যে কাজ এখনো পাঠানো হয়নি তা এই ফোনে নিরাপদে থাকবে। ব্রাঞ্চ ম্যানেজারকে ফোনটি আবার অনুমোদন দিতে বলুন, তারপর লগইন করুন।';

  @override
  String get loginRetry => 'আবার চেষ্টা';

  @override
  String get loginErrorOtherUserUnsynced =>
      'এই ফোনে আগের ব্যবহারকারীর কিছু তথ্য এখনও অফিসে পাঠানো হয়নি। আগের ব্যবহারকারীকে এই ফোনে লগইন করে সব তথ্য পাঠাতে বলুন, তারপর আবার লগইন করুন।';

  @override
  String loginErrorForbidden(String code) {
    return 'লগইন করা যাচ্ছে না (কোড: $code)। এই কোডটি ব্রাঞ্চ ম্যানেজারকে জানান।';
  }

  @override
  String get loginDemoHint => 'ডেমো: 01712345678 / demo1234';

  @override
  String get showPassword => 'পাসওয়ার্ড দেখান';

  @override
  String get hidePassword => 'পাসওয়ার্ড লুকান';

  @override
  String get changePasswordTitle => 'নতুন পাসওয়ার্ড দিন';

  @override
  String get changePasswordBody =>
      'নিরাপত্তার জন্য কাজ শুরুর আগে একটি নতুন পাসওয়ার্ড বেছে নিন।';

  @override
  String get changePasswordCurrent => 'বর্তমান পাসওয়ার্ড';

  @override
  String get changePasswordNew => 'নতুন পাসওয়ার্ড (কমপক্ষে ৮ অক্ষর)';

  @override
  String get changePasswordConfirm => 'নতুন পাসওয়ার্ড আবার দিন';

  @override
  String get changePasswordMismatch => 'দুটি পাসওয়ার্ড মেলেনি';

  @override
  String get changePasswordTooShort => 'কমপক্ষে ৮ অক্ষর দিন';

  @override
  String get changePasswordWrong => 'বর্তমান পাসওয়ার্ড ভুল';

  @override
  String get changePasswordOnline => 'পাসওয়ার্ড বদলাতে ইন্টারনেট লাগবে';

  @override
  String get pinSetupTitle => '৪ সংখ্যার পিন দিন';

  @override
  String get pinSetupBody =>
      'এই পিন দিয়ে দ্রুত অ্যাপ খুলবেন। পিন শুধু এই ফোনেই থাকে।';

  @override
  String get pinConfirmTitle => 'পিন আবার দিন';

  @override
  String get pinMismatch => 'পিন মেলেনি। আবার চেষ্টা করুন।';

  @override
  String get pinWeak => 'খুব সহজ পিন। ১২৩৪ বা ১১১১ দেবেন না।';

  @override
  String get pinUnlockTitle => 'পিন দিন';

  @override
  String get pinChecking => 'পিন যাচাই হচ্ছে, লগইন চলছে…';

  @override
  String pinUnlockGreeting(String name) {
    return 'আবার স্বাগতম, $name';
  }

  @override
  String pinWrong(int left) {
    return 'পিন ভুল। আর $left বার চেষ্টা করা যাবে।';
  }

  @override
  String get pinLockedOut =>
      'অনেকবার ভুল পিন। পাসওয়ার্ড দিয়ে লগইন করুন। আপনার সংরক্ষিত কাজ নিরাপদ আছে।';

  @override
  String get pinForgot => 'পিন ভুলে গেছেন? পাসওয়ার্ড দিয়ে লগইন';

  @override
  String get keypadBackspace => 'মুছুন';

  @override
  String get keypadClear => 'সব মুছুন';

  @override
  String get consentTitle => 'এই অ্যাপ কী রেকর্ড করে';

  @override
  String get consentIntro => 'কাজ শুরুর আগে এটি পড়ে নিন।';

  @override
  String get consentDutyOnly =>
      'লোকেশন শুধু ডিউটির সময় রেকর্ড হয় (কাজ শুরু থেকে কাজ শেষ পর্যন্ত)। ডিউটির বাইরে কখনো না।';

  @override
  String get consentWhy =>
      'এটি ম্যাপে ভিজিট দেখাতে, আদায় নিশ্চিত করতে ও রুট পরিকল্পনায় ব্যবহার হয়।';

  @override
  String get consentVisible =>
      'ট্র্যাকিং চালু থাকলে সবসময় একটি নোটিফিকেশন ও স্ট্যাটাস চিহ্ন দেখবেন।';

  @override
  String get consentPhotos =>
      'ছবি শুধু ক্যামেরা দিয়ে তোলা হয়, তারিখ, সময় ও স্থানসহ।';

  @override
  String get consentRetention => 'লোকেশনের তথ্য ৯০ দিন পরে মুছে ফেলা হয়।';

  @override
  String get consentAgree => 'আমি বুঝেছি ও সম্মত';

  @override
  String consentVersion(String version) {
    return 'গোপনীয়তা নীতি $version';
  }

  @override
  String get primerTitle => 'ফোনে এগুলোর অনুমতি দিন';

  @override
  String get primerBody => 'মাঠে কাজ করতে অ্যাপের কয়েকটি অনুমতি লাগবে।';

  @override
  String get primerLocation => 'লোকেশন';

  @override
  String get primerLocationBody =>
      'আদায় ও ভিজিটে আপনার অবস্থান যুক্ত করতে এবং ডিউটির সময় অবস্থান জানাতে। \"অ্যাপ ব্যবহারের সময়\" অনুমতিই যথেষ্ট: একটি নোটিফিকেশন দেখিয়ে স্ক্রিন বন্ধ থাকলেও ট্র্যাকিং চলে।';

  @override
  String get primerCamera => 'ক্যামেরা';

  @override
  String get primerCameraBody =>
      'ভিজিট ও জমা স্লিপের ছবির জন্য। গ্যালারি কখনো ব্যবহার হয় না।';

  @override
  String get primerNotifications => 'নোটিফিকেশন';

  @override
  String get primerNotificationsBody =>
      'Promise-এর রিমাইন্ডার ও ম্যানেজারের বার্তার জন্য।';

  @override
  String get primerBattery => 'ব্যাটারি অপটিমাইজেশন';

  @override
  String get primerBatteryBody =>
      'কিছু ফোন ব্যাকগ্রাউন্ডে অ্যাপ বন্ধ করে দেয়। ডিউটির সময় অ্যাপ চালু রাখার উপায় দেখিয়ে দেব।';

  @override
  String get primerAllow => 'অনুমতি দিন';

  @override
  String get primerAllowed => 'দেওয়া হয়েছে';

  @override
  String get primerLater => 'পরে';

  @override
  String get bootstrapTitle => 'আপনার গ্রাহকদের তথ্য আনা হচ্ছে';

  @override
  String get bootstrapBody =>
      'অফলাইনে কাজ করার জন্য আপনার গ্রাহকদের তথ্য ডাউনলোড হচ্ছে।';

  @override
  String get bootstrapFailed =>
      'ডাউনলোড হয়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।';

  @override
  String greetingMorning(String name) {
    return 'শুভ সকাল, $name';
  }

  @override
  String greetingAfternoon(String name) {
    return 'শুভ অপরাহ্ন, $name';
  }

  @override
  String greetingEvening(String name) {
    return 'শুভ সন্ধ্যা, $name';
  }

  @override
  String get syncSynced => 'সিঙ্ক হয়েছে';

  @override
  String get syncSyncing => 'সিঙ্ক হচ্ছে…';

  @override
  String syncQueued(String count) {
    return '$countটি অপেক্ষমাণ';
  }

  @override
  String syncProblems(String count) {
    return '$countটি সমস্যা';
  }

  @override
  String get syncOffline => 'অফলাইন';

  @override
  String get networkOnline => 'অনলাইন';

  @override
  String get savedOnPhone => 'ফোনে সংরক্ষিত · সিঙ্ক হবে';

  @override
  String get reachedServer => 'সার্ভারে পৌঁছেছে';

  @override
  String get dutyOff => 'ডিউটির বাইরে';

  @override
  String get dutyOn => 'ডিউটিতে';

  @override
  String dutyOnSince(String time) {
    return 'ডিউটিতে · $time থেকে';
  }

  @override
  String get dutyOnBreak => 'বিরতিতে';

  @override
  String dutyBreakSince(String duration) {
    return 'বিরতিতে · $duration';
  }

  @override
  String get dutyTracking => 'ট্র্যাকিং চালু';

  @override
  String get dutyStartWork => 'কাজ শুরু';

  @override
  String get dutyEndWork => 'কাজ শেষ';

  @override
  String get dutyStartBreak => 'বিরতি শুরু';

  @override
  String get dutyEndBreak => 'বিরতি শেষ';

  @override
  String get dutyDetails => 'আজকের ডিউটির তথ্য';

  @override
  String get expandShow => 'বিস্তারিত';

  @override
  String get expandHide => 'লুকান';

  @override
  String get todayCollectedDetails => 'আজকের আদায়ের বিস্তারিত';

  @override
  String get dutyRowShift => 'অফিস সময়';

  @override
  String get dutyRowIn => 'হাজিরা';

  @override
  String get dutyRowBreak => 'বিরতি';

  @override
  String get dutyRowOut => 'কাজ শেষ';

  @override
  String get dutyRowOvertime => 'ওভারটাইম';

  @override
  String get dutyOnTime => 'সময়মতো';

  @override
  String get dutyNotYet => 'এখনো না';

  @override
  String dutyBreakOf(String taken, String limit) {
    return '$limit-এর মধ্যে $taken';
  }

  @override
  String get dutyOfficeOver => 'অফিস সময় শেষ। এখন কাজ শেষ করতে পারেন।';

  @override
  String get dutyEndBreakFirst =>
      'আগে বিরতি শেষ করুন, তারপর কাজ শেষ করতে পারবেন।';

  @override
  String get dutyNotStarted => 'আজ এখনো কাজ শুরু করেননি';

  @override
  String dutyEnded(String time) {
    return '$time-এ কাজ শেষ হয়েছে';
  }

  @override
  String get todayDeposited => 'আজ জমা দিয়েছি';

  @override
  String get todayCashInHand => 'হাতে নগদ';

  @override
  String get todayCollected => 'আজকের আদায়';

  @override
  String todayOfTarget(String target) {
    return 'লক্ষ্য $target';
  }

  @override
  String get todayVisits => 'ভিজিট';

  @override
  String get todayCashOnHand => 'হাতে নগদ';

  @override
  String todayProblemsBanner(String count) {
    return '$countটি সমস্যা দেখুন';
  }

  @override
  String todayHandoverBanner(String name) {
    return '$name আপনাকে গ্রাহক হস্তান্তর করছেন';
  }

  @override
  String get todayPromisedSection => 'আজ promise';

  @override
  String get todayDueSection => 'আজ দেয়';

  @override
  String get todayOverdueSection => 'বকেয়া · কাছের আগে';

  @override
  String get todayAllDone => 'আজকের কাজ শেষ';

  @override
  String get todayAllDoneBody => 'আজকের কোনো promise বা দেয় বাকি নেই।';

  @override
  String get homeKpiPromised => 'Promise';

  @override
  String get homeKpiDue => 'আজ দেয়';

  @override
  String get homeKpiOverdue => 'বকেয়া';

  @override
  String homeKpiLabel(String label, String count) {
    return '$label: $count জন';
  }

  @override
  String get homeWorkListTitle => 'আজকের কাজের তালিকা';

  @override
  String get homeWorkListBody => 'Promise, আজ দেয়, তারপর কাছের বকেয়া';

  @override
  String get homeLoading => 'লোড হচ্ছে…';

  @override
  String homeTargetPct(String pct) {
    return '$pct% পূরণ';
  }

  @override
  String todayCashWarning(String pct) {
    return 'হাতে নগদ সীমার $pct%। শীঘ্রই জমা দিন।';
  }

  @override
  String get customersTitle => 'গ্রাহক';

  @override
  String get customersSearch => 'নাম, কোড, মোবাইল বা ইনভয়েস নম্বর';

  @override
  String get filterAll => 'সব';

  @override
  String get filterDueToday => 'আজ দেয়';

  @override
  String get filterOverdue => 'বকেয়া';

  @override
  String get filterPromisedToday => 'Promise আজ';

  @override
  String get filterMine => 'আমার';

  @override
  String get filterBadSuggested => 'সম্ভাব্য খারাপ';

  @override
  String get filterTagged => 'চিহ্নিত';

  @override
  String get filterNoPin => 'পিন নেই';

  @override
  String get filterPaidThisMonth => 'এ মাসে দিয়েছে';

  @override
  String get filterNotPaidThisMonth => 'এ মাসে দেয়নি';

  @override
  String get sortBy => 'সাজান';

  @override
  String get sortDistance => 'কাছের আগে';

  @override
  String get sortDaysOverdue => 'বেশি বকেয়া দিন';

  @override
  String get sortAmount => 'বেশি বকেয়া টাকা';

  @override
  String get sortName => 'নাম';

  @override
  String get customersEmpty => 'কোনো গ্রাহক মেলেনি';

  @override
  String get customersEmptyBody => 'অন্য ফিল্টার বা খোঁজ দিয়ে চেষ্টা করুন।';

  @override
  String get customersReload => 'গ্রাহক আবার লোড করুন';

  @override
  String customersLoadingCount(String count) {
    return 'গ্রাহক লোড হচ্ছে… ($count জন)';
  }

  @override
  String get customersLoading => 'আপনার ব্রাঞ্চের গ্রাহক লোড হচ্ছে…';

  @override
  String get customersLoadingBody =>
      'প্রথমবার এক মিনিট লাগতে পারে। ইন্টারনেট চালু রাখুন।';

  @override
  String get customersNone => 'এই ফোনে এখনও কোনো গ্রাহক নেই';

  @override
  String get customersNoneBody =>
      'ব্রাঞ্চের গ্রাহক আনতে নিচে টানুন বা আবার লোড চাপুন।';

  @override
  String get customersLoadFailed => 'গ্রাহক লোড করা যায়নি';

  @override
  String customersLoadFailedBody(String code) {
    return 'ইন্টারনেট দেখে নিচে টানুন বা আবার লোড চাপুন। কোড: $code';
  }

  @override
  String customersCount(String count) {
    return '$count জন গ্রাহক';
  }

  @override
  String get statusOverdue => 'বকেয়া';

  @override
  String statusOverdueDays(String days) {
    return '$days বকেয়া';
  }

  @override
  String get statusDueToday => 'আজ দেয়';

  @override
  String get statusPromised => 'Promise';

  @override
  String get statusCurrent => 'নিয়মিত';

  @override
  String get statusPaid => 'পরিশোধিত';

  @override
  String get statusBadSuggested => 'সম্ভাব্য খারাপ';

  @override
  String get statusTagged => 'চিহ্নিত';

  @override
  String get statusPending => 'অপেক্ষমাণ';

  @override
  String get statusMock => 'নকল জিপিএস';

  @override
  String get statusQueued => 'ফোনে আছে';

  @override
  String get statusSent => 'ইআরপি-তে অপেক্ষমাণ';

  @override
  String get statusPosted => 'পোস্ট হয়েছে';

  @override
  String get statusConflict => 'ম্যানেজার দেখছেন';

  @override
  String get statusRejected => 'গৃহীত হয়নি';

  @override
  String get statusDeleted => 'অফিস মুছে দিয়েছে';

  @override
  String get statusResolved => 'সমাধান হয়েছে';

  @override
  String get statusVoided => 'বাতিল';

  @override
  String get statusVoidedByOffice => 'অফিস বাতিল করেছে';

  @override
  String get statusDeletedByYou => 'আপনি মুছেছেন';

  @override
  String collectionVoidedBy(String name) {
    return '$name';
  }

  @override
  String get detailOutstanding => 'মোট বকেয়া';

  @override
  String detailAsOfErp(String time) {
    return 'ইআরপি অনুযায়ী · $time';
  }

  @override
  String detailPendingField(String amount) {
    return 'আপনার $amount ইআরপি-তে অপেক্ষমাণ';
  }

  @override
  String get detailPlans => 'প্ল্যান';

  @override
  String get detailInstallment => 'কিস্তি';

  @override
  String detailInstallments(String paid, String total) {
    return '$totalটির মধ্যে $paidটি পরিশোধ';
  }

  @override
  String detailFinalDue(String date) {
    return 'শেষ কিস্তি $date';
  }

  @override
  String get detailSchedule => 'কিস্তির তালিকা';

  @override
  String get detailTimeline => 'টাইমলাইন';

  @override
  String get detailNotes => 'নোট';

  @override
  String get detailVisits => 'ভিজিট';

  @override
  String get detailPromises => 'Promise';

  @override
  String get detailGuarantor => 'জামিনদার';

  @override
  String get detailNoPin => 'এই গ্রাহকের ম্যাপ পিন নেই';

  @override
  String get detailBadSuggestion => 'সম্ভাব্য খারাপ গ্রাহক';

  @override
  String detailBadSuggestionBody(String date, String amount) {
    return 'শেষ কিস্তির তারিখ $date পেরিয়ে গেছে, বকেয়া $amount। এটি শুধু একটি পরামর্শ।';
  }

  @override
  String detailTaggedBy(String name, String reason) {
    return '$name চিহ্নিত করেছেন: $reason';
  }

  @override
  String detailOpenPromise(String amount, String date) {
    return '$date-এ $amount দেওয়ার promise';
  }

  @override
  String get detailNothingYet => 'এখনো কিছু নেই';

  @override
  String get scheduleDue => 'দেয়';

  @override
  String get schedulePaid => 'পরিশোধ';

  @override
  String get scheduleOverdue => 'বকেয়া';

  @override
  String get scheduleUpcoming => 'আসন্ন';

  @override
  String get schedulePartial => 'আংশিক';

  @override
  String timelineErpPayment(String amount, String source) {
    return '$source-এ $amount জমা';
  }

  @override
  String get timelineOffice => 'অফিস';

  @override
  String get timelineField => 'মাঠ';

  @override
  String timelineCollection(String amount) {
    return '$amount আদায়';
  }

  @override
  String timelineVisit(String outcome) {
    return 'ভিজিট · $outcome';
  }

  @override
  String timelinePromise(String amount, String date) {
    return '$date-এর জন্য $amount promise';
  }

  @override
  String get collectTitle => 'কিস্তি আদায়';

  @override
  String get collectStepAmount => 'টাকা';

  @override
  String get collectStepMethod => 'মাধ্যম';

  @override
  String get collectStepReview => 'যাচাই';

  @override
  String collectChipInstallment(String amount) {
    return 'কিস্তি $amount';
  }

  @override
  String collectChipOverdue(String amount) {
    return 'বকেয়া $amount';
  }

  @override
  String collectChipPromise(String amount) {
    return 'Promise $amount';
  }

  @override
  String get collectOverOutstanding =>
      'মোট বকেয়ার চেয়ে বেশি। এটি যাচাইয়ের জন্য চিহ্নিত হবে।';

  @override
  String get collectEnterAmount => 'টাকার পরিমাণ দিন';

  @override
  String get collectMethodCash => 'নগদ';

  @override
  String get collectMethodBkash => 'বিকাশ';

  @override
  String get collectMethodNagad => 'নগদ (Nagad)';

  @override
  String get collectMethodRocket => 'রকেট';

  @override
  String get collectMethodBank => 'ব্যাংক';

  @override
  String get collectMethodOther => 'অন্যান্য';

  @override
  String get collectTxnId => 'ট্রানজেকশন আইডি';

  @override
  String get collectTxnInvalid =>
      'ট্রানজেকশন আইডি দেখুন: বিকাশ ১০টি, নগদ/রকেট ৮–১২টি, অন্যগুলো ৮–২০টি অক্ষর ও সংখ্যা';

  @override
  String get collectPhysicalReceipt => 'কাগজের রসিদ নং (ঐচ্ছিক)';

  @override
  String get collectPayerName => 'যিনি দিলেন (গ্রাহক না হলে)';

  @override
  String get collectNote => 'নোট (ঐচ্ছিক)';

  @override
  String get collectReviewCustomer => 'গ্রাহক';

  @override
  String get collectReviewPlan => 'প্ল্যান';

  @override
  String get collectReviewAmount => 'টাকা';

  @override
  String get collectReviewMethod => 'মাধ্যম';

  @override
  String get collectReviewReceipt => 'রসিদ নং';

  @override
  String collectGpsAccurate(String meters) {
    return 'অবস্থান $meters মি নির্ভুল';
  }

  @override
  String get collectGpsSearching => 'অবস্থান খোঁজা হচ্ছে…';

  @override
  String get collectGpsNone =>
      'অবস্থান পাওয়া যায়নি। সংরক্ষণ হবে, চিহ্নিত থাকবে।';

  @override
  String get collectGpsMock => 'নকল লোকেশন ধরা পড়েছে। এটি চিহ্নিত থাকবে।';

  @override
  String get collectHoldToConfirm => 'নিশ্চিত করতে চেপে ধরুন';

  @override
  String get collectHoldHint => 'ধরে রাখুন…';

  @override
  String get collectSuccessTitle => 'আদায় সংরক্ষিত';

  @override
  String get collectCashLimitBlocked =>
      'হাতে নগদ সীমার বেশি। আরও আদায়ের আগে নগদ জমা দিন।';

  @override
  String get collectNoReceipts => 'রসিদ নম্বর শেষ। একবার ইন্টারনেটে যুক্ত হোন।';

  @override
  String get collectOfflineReceipt =>
      'অফলাইন রসিদ নম্বর ব্যবহার হয়েছে। এটি যাচাই হবে।';

  @override
  String get receiptTitle => 'মাঠ রসিদ';

  @override
  String get receiptPendingErp => 'ইআরপি-তে পোস্টের অপেক্ষায়';

  @override
  String get receiptCollector => 'আদায়কারী';

  @override
  String get receiptHotline => 'হটলাইন';

  @override
  String get receiptInvoice => 'ইনভয়েস';

  @override
  String get receiptInvoiceTotal => 'মোট বিল';

  @override
  String get receiptPaidToday => 'আজকের পরিশোধ';

  @override
  String get receiptRemainingAfter => 'এই পরিশোধের পর বাকি';

  @override
  String get receiptRemainingNote => 'মাঠের হিসাব · ERP তে আপডেট হলে চূড়ান্ত';

  @override
  String get visitTitle => 'ভিজিট চেক-ইন';

  @override
  String get visitOutcome => 'কী হলো?';

  @override
  String get visitOutcomePaid => 'পরিশোধ করেছেন';

  @override
  String get visitOutcomePartial => 'আংশিক দিয়েছেন';

  @override
  String get visitOutcomePromised => 'Promise দিয়েছেন';

  @override
  String get visitOutcomeNotHome => 'বাড়িতে নেই';

  @override
  String get visitOutcomeRefused => 'দিতে অস্বীকার';

  @override
  String get visitOutcomeShifted => 'ঠিকানা বদলেছেন';

  @override
  String get visitOutcomeDead => 'গ্রাহক মারা গেছেন';

  @override
  String get visitOutcomeRunaway => 'পলাতক';

  @override
  String get visitOutcomeReturn => 'পণ্য ফেরত দিতে চান';

  @override
  String get visitOutcomeOther => 'অন্যান্য';

  @override
  String get visitTakePhoto => 'ছবি তুলুন';

  @override
  String get visitRetake => 'আবার তুলুন';

  @override
  String get visitPhotoAdded => 'ছবি যুক্ত হয়েছে';

  @override
  String get visitCameraOnly => 'শুধু ক্যামেরা। গ্যালারি ব্যবহার করা যাবে না।';

  @override
  String get visitSaved => 'ভিজিট সংরক্ষিত';

  @override
  String visitFar(String distance) {
    return 'আপনি গ্রাহকের পিন থেকে $distance দূরে';
  }

  @override
  String get promiseTitle => 'টাকা দেওয়ার promise';

  @override
  String get promiseDate => 'তারিখ';

  @override
  String get promiseAmount => 'টাকা';

  @override
  String get promiseToday => 'আজ';

  @override
  String get promiseTomorrow => 'আগামীকাল';

  @override
  String get promiseIn3 => '৩ দিন পর';

  @override
  String get promiseIn7 => '৭ দিন পর';

  @override
  String get promisePickDate => 'তারিখ বাছুন';

  @override
  String get promiseReminder => 'সেদিন সকাল ৯টায় রিমাইন্ডার পাবেন।';

  @override
  String get promiseSaved => 'Promise সংরক্ষিত';

  @override
  String get noteTitle => 'নোট লিখুন';

  @override
  String get noteHint => 'কী হলো লিখুন…';

  @override
  String get noteCategory => 'ধরন';

  @override
  String get noteCatGeneral => 'সাধারণ';

  @override
  String get noteCatAddress => 'ঠিকানা';

  @override
  String get noteCatFamily => 'পরিবার';

  @override
  String get noteCatPayment => 'পেমেন্ট';

  @override
  String get noteSaved => 'নোট সংরক্ষিত';

  @override
  String get tagTitle => 'খারাপ গ্রাহক হিসেবে চিহ্নিত করুন';

  @override
  String get untagTitle => 'চিহ্ন সরান';

  @override
  String get tagReason => 'কারণ';

  @override
  String get tagReasonLongOverdue => 'দীর্ঘদিন বকেয়া';

  @override
  String get tagReasonAbsconded => 'পলাতক';

  @override
  String get tagReasonRefuses => 'দিতে অস্বীকার';

  @override
  String get tagReasonOther => 'অন্যান্য';

  @override
  String get tagReasonHint => 'ব্যাখ্যা লিখুন (কমপক্ষে ১০ অক্ষর)';

  @override
  String get tagSaved => 'চিহ্ন সংরক্ষিত · ম্যানেজার দেখবেন';

  @override
  String get meTitle => 'আমি';

  @override
  String get meAttendance => 'হাজিরা';

  @override
  String get meCash => 'নগদ';

  @override
  String get meHandovers => 'হস্তান্তর';

  @override
  String get meSyncCentre => 'সিঙ্ক সেন্টার';

  @override
  String get meSettings => 'সেটিংস';

  @override
  String get meLogout => 'লগআউট';

  @override
  String meInToday(String time) {
    return '$time-এ শুরু';
  }

  @override
  String meBreakTotal(String duration) {
    return 'বিরতি $duration';
  }

  @override
  String meLate(String minutes) {
    return '$minutes দেরি';
  }

  @override
  String get cashOnHand => 'হাতে আছে';

  @override
  String cashLimit(String amount) {
    return 'সীমা $amount';
  }

  @override
  String get cashDeposit => 'সব জমা দিন';

  @override
  String get cashDepositTitle => 'হাতের সব জমা দিন';

  @override
  String get cashDepositTo => 'কোথায় জমা';

  @override
  String get cashDestCashier => 'ব্রাঞ্চ ক্যাশিয়ার';

  @override
  String get cashDestBank => 'ব্যাংক';

  @override
  String get cashDestManager => 'ম্যানেজার';

  @override
  String get cashReference => 'রেফারেন্স / স্লিপ নং';

  @override
  String get cashDepositSaved => 'জমা হয়েছে · ইআরপিতে যাবে';

  @override
  String get cashDeposits => 'জমা';

  @override
  String get cashNoDeposits => 'এখনো কোনো জমা নেই';

  @override
  String get cashTodayCash => 'আজ নগদ';

  @override
  String get cashTodayMobile => 'আজ মোবাইল';

  @override
  String get syncCentreTitle => 'সিঙ্ক সেন্টার';

  @override
  String syncLastSuccess(String time) {
    return 'শেষ সিঙ্ক $time';
  }

  @override
  String get syncNever => 'এখনো সিঙ্ক হয়নি';

  @override
  String syncOldest(String time) {
    return 'সবচেয়ে পুরনো অপেক্ষমাণ: $time';
  }

  @override
  String get syncWaitingTitle => 'আপলোডের অপেক্ষায়';

  @override
  String get syncNothingWaiting => 'সব আপলোড হয়ে গেছে';

  @override
  String get syncProblemsTitle => 'সমস্যা';

  @override
  String get syncNoProblems => 'কোনো সমস্যা নেই';

  @override
  String get syncProblemManager => 'আপনার ম্যানেজারকে জানানো হয়েছে।';

  @override
  String get syncProblemMoneyHint =>
      'টাকার তথ্য কখনো মোছা হয় না। ম্যানেজারের সাথে যোগাযোগ করুন।';

  @override
  String get syncEntityCollection => 'আদায়';

  @override
  String get syncEntityVisit => 'ভিজিট';

  @override
  String get syncEntityNote => 'নোট';

  @override
  String get syncEntityPromise => 'Promise';

  @override
  String get syncEntityDeposit => 'জমা';

  @override
  String get syncEntityAttendance => 'হাজিরা';

  @override
  String get syncEntityTag => 'চিহ্ন';

  @override
  String get syncEntityOther => 'অন্যান্য';

  @override
  String get syncDetails => 'বিস্তারিত';

  @override
  String get settingsTitle => 'সেটিংস';

  @override
  String get settingsLanguage => 'ভাষা';

  @override
  String get settingsDigits => 'সংখ্যা';

  @override
  String get settingsDigitsBn => 'বাংলা ১২৩';

  @override
  String get settingsDigitsEn => 'English 123';

  @override
  String get settingsTheme => 'থিম';

  @override
  String get settingsThemeSystem => 'ফোনের মতো';

  @override
  String get settingsThemeLight => 'আলো';

  @override
  String get settingsThemeDark => 'অন্ধকার';

  @override
  String get settingsPrivacy => 'গোপনীয়তা নীতি';

  @override
  String get settingsAbout => 'অ্যাপ সম্পর্কে';

  @override
  String get logoutTitle => 'লগআউট করবেন?';

  @override
  String logoutBlocked(String count) {
    return '$countটি তথ্য এখনো আপলোড হয়নি। আগে ইন্টারনেটে যুক্ত হয়ে সিঙ্ক করুন। কিছুই মোছা হবে না।';
  }

  @override
  String get logoutConfirm => 'এই ফোনের সব তথ্য মুছে যাবে।';

  @override
  String get handoverTitle => 'হস্তান্তর';

  @override
  String handoverFrom(String name) {
    return '$name-এর কাছ থেকে';
  }

  @override
  String get handoverCustomers => 'গ্রাহক';

  @override
  String get handoverOutstanding => 'বকেয়া';

  @override
  String get handoverOverdue => 'বকেয়াদার';

  @override
  String get handoverOpenPromises => 'চলমান promise';

  @override
  String handoverExpires(String time) {
    return '$time-এর মধ্যে জানান';
  }

  @override
  String get handoverNeedsInternet => 'গ্রহণ বা প্রত্যাখ্যানে ইন্টারনেট লাগবে';

  @override
  String get handoverAccepted => 'হস্তান্তর গ্রহণ করা হয়েছে';

  @override
  String get handoverRejected => 'হস্তান্তর প্রত্যাখ্যান করা হয়েছে';

  @override
  String get handoverNone => 'কোনো হস্তান্তর নেই';

  @override
  String get workInTitle => 'দিন শুরু করুন';

  @override
  String get workInBody => 'এখন থেকে কাজ শেষ পর্যন্ত আপনার লোকেশন রেকর্ড হবে।';

  @override
  String get workOutTitle => 'দিনের শেষ';

  @override
  String workOutUnsynced(String count) {
    return '$countটি তথ্য এখনো আপলোড হয়নি। ফোনে নিরাপদ আছে, ইন্টারনেট পেলে আপলোড হবে।';
  }

  @override
  String get workOutCollections => 'আদায়';

  @override
  String get workOutCash => 'নগদ';

  @override
  String get workOutMobile => 'মোবাইল';

  @override
  String get workOutVisits => 'ভিজিট';

  @override
  String get workOutPromises => 'নতুন promise';

  @override
  String get attHubTitle => 'হাজিরা';

  @override
  String get attHubHistory => 'হাজিরার ইতিহাস';

  @override
  String get attHubWorkTime => 'কাজের সময়';

  @override
  String attHubLateWarning(String minutes) {
    return '$minutes দেরি';
  }

  @override
  String attHubOverBreak(String minutes) {
    return 'বিরতি $minutes বেশি';
  }

  @override
  String attHubOvertime(String minutes) {
    return 'ওভারটাইম $minutes';
  }

  @override
  String attHubOffDayWork(String minutes) {
    return 'ছুটির দিনে কাজ: $minutes';
  }

  @override
  String get attHubNoHistory => 'এখনো কোনো ইতিহাস নেই';

  @override
  String get attHubStatusOnDuty => 'কর্মরত';

  @override
  String get attHubStatusOnBreak => 'বিরতিতে';

  @override
  String get attHubStatusOffDuty => 'কাজ শেষ';

  @override
  String get attHubStatusNotStarted => 'শুরু হয়নি';

  @override
  String attHubOut(String time) {
    return '$time-এ শেষ';
  }

  @override
  String get todayWorkBtn => 'আজকের কাজ';

  @override
  String get performanceBtn => 'পারফরম্যান্স';

  @override
  String get attendanceBtn => 'হাজিরা';

  @override
  String get updateTitle => 'আপডেট প্রয়োজন';

  @override
  String get updateBody =>
      'নতুন সংস্করণ লাগবে। আপনার সংরক্ষিত কাজ ফোনেই থাকবে, আপডেটের পরে আপলোড হবে।';

  @override
  String get updateButton => 'আপডেট করুন';

  @override
  String get errorGeneric => 'কিছু একটা ভুল হয়েছে';

  @override
  String get errorNeedsInternet => 'ইন্টারনেট প্রয়োজন';

  @override
  String get offlineSaved => 'ইন্টারনেট নেই — ফোনে সংরক্ষিত';

  @override
  String get demoBanner => 'ডেমো মোড · নমুনা তথ্য';

  @override
  String get required => 'আবশ্যক';

  @override
  String get actionTag => 'ট্যাগ';

  @override
  String get actionUntag => 'ট্যাগ সরান';

  @override
  String get tagSeverity => 'মাত্রা';

  @override
  String get tagSeverityWatch => 'নজরে রাখুন';

  @override
  String get tagSeverityBad => 'খারাপ';

  @override
  String get tagSeverityLegal => 'আইনি ব্যবস্থা';

  @override
  String get tagReasonBrokenPromise => 'বারবার কথা রাখেননি';

  @override
  String get tagReasonFraud => 'প্রতারণার সন্দেহ';

  @override
  String get tagReasonCleared => 'টাকা পরিশোধ করেছেন';

  @override
  String get tagReasonMistake => 'ভুল করে ট্যাগ হয়েছিল';

  @override
  String get tagReasonTooShort => 'কমপক্ষে ১০ অক্ষর লিখুন';

  @override
  String get untagSaved =>
      'ট্যাগ সরানোর অনুরোধ পাঠানো হয়েছে · ম্যানেজার দেখবেন';

  @override
  String get tagPendingReview => 'ম্যানেজারের অনুমোদনের অপেক্ষায়';

  @override
  String get promiseCancel => 'Promise বাতিল';

  @override
  String get promiseCancelled => 'Promise বাতিল হয়েছে';

  @override
  String get promiseNote => 'নোট (ঐচ্ছিক)';

  @override
  String promiseReplaces(String amount, String date) {
    return 'এটি $date তারিখের $amount promise-এর জায়গা নেবে।';
  }

  @override
  String get promiseStatusOpen => 'চলমান';

  @override
  String get promiseStatusKept => 'কথা রেখেছেন';

  @override
  String get promiseStatusPartial => 'আংশিক রেখেছেন';

  @override
  String get promiseStatusBroken => 'কথা রাখেননি';

  @override
  String get promiseStatusCancelled => 'বাতিল';

  @override
  String get promiseStatusSuperseded => 'পরিবর্তিত';

  @override
  String reminderTitle(String name) {
    return 'আজ promise: $name';
  }

  @override
  String reminderBody(String amount) {
    return 'আজ $amount দেওয়ার কথা।';
  }

  @override
  String get handoverReasonHint => 'কেন ফেরত দিচ্ছেন? (কমপক্ষে ১০ অক্ষর)';

  @override
  String handoverReason(String reason) {
    return 'কারণ: $reason';
  }

  @override
  String get handoverStatusPending => 'আপনার উত্তরের অপেক্ষায়';

  @override
  String get handoverStatusAccepted => 'গ্রহণ করেছেন';

  @override
  String get handoverStatusRejected => 'ফেরত দিয়েছেন';

  @override
  String get handoverStatusOther => 'বন্ধ';

  @override
  String get handoverOpenConflicts => 'অমীমাংসিত সমস্যা';

  @override
  String syncProblemRejected(String reason) {
    return 'গ্রহণ করা হয়নি: $reason';
  }

  @override
  String syncProblemConflict(String reason) {
    return 'অফিসে যাচাই দরকার: $reason';
  }

  @override
  String syncWaitingSince(String count, String time) {
    return '$countটি · $time থেকে';
  }

  @override
  String get syncMediaTitle => 'ছবি বাকি';

  @override
  String syncMediaCount(String count) {
    return '$countটি ছবি';
  }

  @override
  String get syncRetryAll => 'সমস্যাগুলো আবার চেষ্টা করুন';

  @override
  String get syncBlockedUpgrade => 'সিঙ্ক চালু রাখতে অ্যাপ আপডেট করুন';

  @override
  String get settingsLanguageBn => 'বাংলা';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String meStaffCode(String code) {
    return 'স্টাফ কোড $code';
  }

  @override
  String meBranch(String branch) {
    return '$branch শাখা';
  }

  @override
  String get logoutButton => 'সাইন আউট ও তথ্য মুছুন';

  @override
  String get mapNoPins => 'ম্যাপে কোনো গ্রাহকের পিন নেই';

  @override
  String get mapTilesOffline =>
      'ম্যাপের জন্য ইন্টারনেট দরকার · পিন দেখা যাচ্ছে';

  @override
  String get mapMyLocation => 'আমার অবস্থান';

  @override
  String mapPinsCount(String count) {
    return 'ম্যাপে $count জন';
  }

  @override
  String get mapAttribution => 'ম্যাপ তথ্য © OpenStreetMap';

  @override
  String get todayNotifications => 'নোটিফিকেশন';

  @override
  String get todayProgressTitle => 'আজকের অগ্রগতি';

  @override
  String get todayNoTarget => 'লক্ষ্য ঠিক করা নেই';

  @override
  String todayMore(String count) {
    return 'আরও $count জন';
  }

  @override
  String todayReceiptsLow(String count) {
    return 'মাত্র $countটি রসিদ নম্বর বাকি। আরও পেতে ইন্টারনেটে যুক্ত হোন।';
  }

  @override
  String get actionMore => 'আরও';

  @override
  String get callHowWasIt => 'কল কেমন হলো?';

  @override
  String get callConnected => 'কথা হয়েছে';

  @override
  String get callNoAnswer => 'ধরেননি';

  @override
  String get callBusy => 'ব্যস্ত';

  @override
  String get callSwitchedOff => 'ফোন বন্ধ';

  @override
  String get callWrongNumber => 'ভুল নম্বর';

  @override
  String get callUnknown => 'কল করা হয়েছে';

  @override
  String get callSaved => 'কল সংরক্ষিত';

  @override
  String timelineCall(String outcome) {
    return 'কল · $outcome';
  }

  @override
  String get trackingNotificationTitle => 'ডিউটিতে · অবস্থান শেয়ার হচ্ছে';

  @override
  String get trackingNotificationText => 'কাজ শেষ করলে বন্ধ হবে।';

  @override
  String get trackingTitle => 'লোকেশন ট্র্যাকিং';

  @override
  String trackingOn(String provider) {
    return 'চালু · $provider';
  }

  @override
  String get trackingOff => 'বন্ধ (শুধু ডিউটির সময় চলে)';

  @override
  String get trackingProviderFree => 'স্ট্যান্ডার্ড';

  @override
  String get trackingProviderPaid => 'প্রিমিয়াম';

  @override
  String get trackingFallback =>
      'এই অ্যাপ ভার্সনে প্রিমিয়াম ট্র্যাকিং নেই; স্ট্যান্ডার্ড চলছে।';

  @override
  String trackingLastPoint(String time) {
    return 'শেষ অবস্থান $time';
  }

  @override
  String trackingPending(String count) {
    return '$countটি অবস্থান অপেক্ষায়';
  }

  @override
  String get oemGuideTitle => 'ব্যাটারি ও ব্যাকগ্রাউন্ড সেটিংস';

  @override
  String get oemGuideSubtitle =>
      'কিছু ফোন স্ক্রিন বন্ধ হলে GPS বন্ধ করে দেয়। ডিউটিতে ট্র্যাকিং চালু রাখতে আপনার ফোন ব্র্যান্ড অনুযায়ী নিচের ধাপগুলো অনুসরণ করুন।';

  @override
  String get oemGuideDone => 'বুঝেছি';

  @override
  String get trackNotifReauth =>
      'লাইভ লোকেশন পাঠানো যাচ্ছে না। অ্যাপটি একবার খুলুন।';

  @override
  String get trackHealthOff =>
      'ডিউটিতে আছেন, কিন্তু লাইভ লোকেশন চলছে না। ঠিক করতে চাপুন।';

  @override
  String get trackHealthAuth =>
      'লাইভ লোকেশন থেমে ছিল, আবার চালু করা হচ্ছে। ইন্টারনেট চালু রাখুন।';

  @override
  String get trackHealthBattery =>
      'ব্যাটারি সেভার লাইভ লোকেশন বন্ধ করে দিতে পারে। অনুমতি দিতে চাপুন।';

  @override
  String get trackSetupTitle => 'ব্যাকগ্রাউন্ডে লোকেশন';

  @override
  String get trackSetupEntry => 'ব্যাকগ্রাউন্ড সেটআপ';

  @override
  String get trackSetupWhy =>
      'ডিউটির সময় অ্যাপ বন্ধ থাকলেও অফিস আপনার লাইভ লোকেশন দেখে। অনেক ফোন ব্যাটারি বাঁচাতে অ্যাপ বন্ধ করে দেয়, তাই নিচের অনুমতিগুলো দিন। ডিউটির বাইরে কখনো লোকেশন নেওয়া হয় না।';

  @override
  String get trackSetupBatteryTitle => '১. ব্যাটারি অপ্টিমাইজেশন বন্ধ করুন';

  @override
  String get trackSetupBatteryBody =>
      'অ্যাপটিকে ব্যাকগ্রাউন্ডে চলতে দিন, যাতে ফোন এটি বন্ধ না করে। পরের পর্দায় “অনুমতি দিন” বা “Allow” চাপুন।';

  @override
  String get trackSetupAllow => 'অনুমতি দিন';

  @override
  String get trackSetupAllowed => 'অনুমতি আছে';

  @override
  String get trackSetupNotAllowed => 'অনুমতি নেই';

  @override
  String get trackSetupUnknown => 'জানা যায়নি';

  @override
  String get trackSetupAutostartTitle =>
      '২. অটোস্টার্ট ও ব্যাকগ্রাউন্ড চালু করুন';

  @override
  String trackSetupAutostartBody(String brand) {
    return 'আপনার ফোন: $brand। নিচের ধাপগুলো করুন; “সেটিংস খুলুন” সরাসরি সেই পর্দায় নিয়ে যাবে (যেখানে সম্ভব)।';
  }

  @override
  String get trackSetupOpenSettings => 'সেটিংস খুলুন';

  @override
  String get trackSetupOpenFailed =>
      'সেটিংস খোলা গেল না। ধাপগুলো দেখে হাতে করে করুন।';

  @override
  String get trackSetupAllBrands => 'অন্য ফোনের নিয়ম দেখুন';

  @override
  String get trackSetupStatusTitle => '৩. এখনকার অবস্থা';

  @override
  String get trackSetupRunning => 'লাইভ লোকেশন চলছে';

  @override
  String get trackSetupNotRunning => 'ডিউটিতে আছেন, কিন্তু লাইভ লোকেশন চলছে না';

  @override
  String get trackSetupOffDuty => 'ডিউটির বাইরে — লোকেশন নেওয়া হচ্ছে না';

  @override
  String get trackSetupAuthFailed =>
      'সার্ভার লোকেশন নিচ্ছে না; অ্যাপ খোলা থাকলে নিজে থেকে ঠিক হয়';

  @override
  String get oemGuideXiaomiName => 'Xiaomi / Redmi / POCO (MIUI)';

  @override
  String get oemGuideXiaomiStep1 =>
      'সেটিংস → Apps → Manage apps → [এই অ্যাপ] → Battery saver → No restrictions';

  @override
  String get oemGuideXiaomiStep2 =>
      'সেটিংস → Apps → Manage apps → [এই অ্যাপ] → Autostart → চালু করুন';

  @override
  String get oemGuideXiaomiStep3 =>
      'সেটিংস → Battery & performance → App battery saver → এই অ্যাপ খুঁজুন → No restrictions';

  @override
  String get oemGuideSamsungName => 'Samsung (One UI)';

  @override
  String get oemGuideSamsungStep1 =>
      'সেটিংস → Apps → [এই অ্যাপ] → Battery → Unrestricted';

  @override
  String get oemGuideSamsungStep2 =>
      'সেটিংস → Device care → Battery → App power management → Sleeping apps → এই অ্যাপ সরান';

  @override
  String get oemGuideSamsungStep3 =>
      'সেটিংস → Apps → [এই অ্যাপ] → Mobile data → Allow background data usage';

  @override
  String get oemGuideOppoName => 'Oppo / Realme (ColorOS)';

  @override
  String get oemGuideOppoStep1 =>
      'সেটিংস → Battery → App power saving → এই অ্যাপ → বন্ধ করুন';

  @override
  String get oemGuideOppoStep2 =>
      'সেটিংস → Apps → [এই অ্যাপ] → Battery usage → Allow background activity';

  @override
  String get oemGuideOppoStep3 =>
      'সেটিংস → Battery → More → App quick freeze → এই অ্যাপ বাদ দিন';

  @override
  String get oemGuideVivoName => 'Vivo (Funtouch OS)';

  @override
  String get oemGuideVivoStep1 =>
      'সেটিংস → Battery → Background app power management → এই অ্যাপ বন্ধ করুন';

  @override
  String get oemGuideVivoStep2 =>
      'iManager → App Management → [এই অ্যাপ] → Background run → Allow';

  @override
  String get oemGuideVivoStep3 =>
      'সেটিংস → Apps → [এই অ্যাপ] → Battery → Unrestricted';

  @override
  String get oemGuideHuaweiName => 'Huawei / Honor (EMUI / MagicUI)';

  @override
  String get oemGuideHuaweiStep1 =>
      'Phone Manager → Launch manager → এই অ্যাপ খুঁজুন → Manage manually';

  @override
  String get oemGuideHuaweiStep2 =>
      'Auto-launch, Secondary launch এবং Run in background চালু করুন';

  @override
  String get oemGuideHuaweiStep3 =>
      'সেটিংস → Battery → App launch → এই অ্যাপ → Manage manually → তিনটিই Allow করুন';

  @override
  String get oemGuideOneplusName => 'OnePlus / Nothing (OxygenOS)';

  @override
  String get oemGuideOneplusStep1 =>
      'সেটিংস → Apps → [এই অ্যাপ] → Battery → Allow background activity';

  @override
  String get oemGuideOneplusStep2 =>
      'সেটিংস → Battery → Battery optimization → All apps → [এই অ্যাপ] → Don\'t optimize';

  @override
  String get oemGuideOtherName => 'অন্যান্য Android ফোন';

  @override
  String get oemGuideOtherStep1 =>
      'সেটিংস → Apps → [এই অ্যাপ] → Battery → Unrestricted বা Don\'t optimize';

  @override
  String get oemGuideOtherStep2 =>
      'সেটিংস → Battery → Battery optimization → এই অ্যাপ খুঁজুন → Don\'t optimize';

  @override
  String visitSuggestTitle(String name) {
    return '$name-এর কাছে আছেন?';
  }

  @override
  String visitSuggestBody(String minutes) {
    return '$minutes ধরে এখানে আছেন। ভিজিট রেকর্ড করবেন?';
  }

  @override
  String get visitSuggestNo => 'এখন না';

  @override
  String get visitSuggestYes => 'ভিজিট লিখুন';

  @override
  String get actionSetLocation => 'লোকেশন দিন';

  @override
  String get actionCorrectLocation => 'লোকেশন ঠিক করুন';

  @override
  String get pinIntro =>
      'ম্যাপ সরিয়ে পিনটা কাস্টমারের দরজার উপর আনুন। কোনো জায়গায় চাপ দিলে সেটা পিনের নিচে চলে আসবে।';

  @override
  String get pinOutside => 'এই অবস্থানটা বাংলাদেশের বাইরে।';

  @override
  String get pinNoteHint => 'চিহ্ন, গেটের রং, তলা…';

  @override
  String get pinSubmit => 'অনুমোদনের জন্য পাঠান';

  @override
  String get pinSent => 'পাঠানো হয়েছে। ম্যানেজার অনুমোদন দিলে পিন বদলাবে।';

  @override
  String get pinPending =>
      'নতুন লোকেশন পাঠানো হয়েছে · ম্যানেজারের অনুমোদনের অপেক্ষায়';

  @override
  String get pinFailed => 'সার্ভার এই লোকেশন নেয়নি। ম্যাপ খুলে আবার পাঠান।';

  @override
  String pinDistanceFromOld(String distance) {
    return 'বর্তমান পিন থেকে $distance';
  }

  @override
  String get pinMapLabel =>
      'ম্যাপ। টেনে সরিয়ে পিনটা কাস্টমারের দরজার উপর আনুন।';

  @override
  String get pinAt => 'পিনের অবস্থান';

  @override
  String pinPhoneDistance(String distance) {
    return 'আপনি পিন থেকে $distance দূরে';
  }

  @override
  String pinPhoneFar(String distance) {
    return 'আপনি পিন থেকে $distance দূরে। ঠিক বাড়ি কিনা দেখে নিন: ম্যানেজার এই দূরত্ব দেখবেন।';
  }

  @override
  String get pinPhoneUnknown => 'আপনার নিজের অবস্থান এখনো জানা যায়নি।';

  @override
  String get pinPhoneMock =>
      'ফোনে নকল লোকেশন দেখাচ্ছে, তাই এই পিন ম্যানেজার দেখে নেবেন।';

  @override
  String get pinWillApply =>
      'এই কাস্টমারের লোকেশন নেই: পাঠানোর সাথে সাথে পিন বসে যাবে।';

  @override
  String get pinWillApplyApprover =>
      'আপনি পিন অনুমোদন করতে পারেন: পাঠানোর সাথে সাথে পিন বসে যাবে।';

  @override
  String get pinNeedsManager => 'নতুন পিন বসার আগে ম্যানেজার দেখে নেবেন।';

  @override
  String get pinPhotoOptional => 'বাড়ি বা দোকানের ছবি (ঐচ্ছিক)';

  @override
  String get pinSubmitApply => 'পিন বসান';

  @override
  String get pinSentApplied => 'সেভ হয়েছে। পাঠানোর সাথে সাথে পিন বসে যাবে।';

  @override
  String get pinApplyWhenSent =>
      'নতুন লোকেশন সেভ হয়েছে · পাঠানোর সাথে সাথে বসবে';

  @override
  String get pinTypeCoords => 'কো-অর্ডিনেট লিখুন বা পেস্ট করুন';

  @override
  String get pinTypeCoordsHelp => 'যেমন 22.70123, 90.37011, বা ম্যাপের লিংক';

  @override
  String get pinTypeCoordsError => 'এই কো-অর্ডিনেট পড়া যায়নি।';

  @override
  String get pinGo => 'যান';

  @override
  String mapNoPinCount(String count) {
    return '$count জনের লোকেশন নেই';
  }

  @override
  String get mapNoPinTitle => 'লোকেশন নেই এমন কাস্টমার';

  @override
  String pinRejected(String reason) {
    return 'লোকেশন অনুমোদন হয়নি: $reason। নতুন করে পাঠাতে চাপুন।';
  }

  @override
  String get attendanceSelfieNeeded =>
      'হাজিরার জন্য আপনার ছবি লাগবে। আবার চাপুন আর ছবি তুলুন।';

  @override
  String get attendanceSelfieHint =>
      'আপনার ছবি তুলতে সামনের ক্যামেরা খুলবে। শুধু ক্যামেরা।';

  @override
  String get mapViewMap => 'ম্যাপ';

  @override
  String get mapViewList => 'লিস্ট';

  @override
  String get mapFilterClear => 'মুছুন';

  @override
  String get mapListEmpty => 'এই ফিল্টারে কোনো কাস্টমার নেই';

  @override
  String get mapListNoFix => 'এখনো GPS পাওয়া যায়নি · পেলে দূরত্ব দেখাবে';

  @override
  String get coworkTitle => 'কো-ওয়ার্ক';

  @override
  String coworkInviteFrom(String name) {
    return '$name আজ আপনার সাথে একসাথে কাজ করতে চান';
  }

  @override
  String coworkWith(String names) {
    return 'সাথে: $names';
  }

  @override
  String get coworkActiveTitle => 'আজ একসাথে কাজ';

  @override
  String coworkYou(String name) {
    return '$name (আপনি)';
  }

  @override
  String get coworkWaiting => 'উত্তরের অপেক্ষায়';

  @override
  String get coworkNoPartnerYet =>
      'কেউ রাজি হলে তবেই ভিজিট কো-ওয়ার্ক হিসেবে গণ্য হবে';

  @override
  String coworkVisitsToday(String n) {
    return 'কো-ওয়ার্ক ভিজিট $n';
  }

  @override
  String get coworkAdd => 'আরও ডাকুন';

  @override
  String get coworkLeave => 'গ্রুপ ছাড়ুন';

  @override
  String get coworkLeaveConfirm =>
      'গ্রুপ ছাড়লে এরপরের ভিজিট আপনার একক ভিজিট হিসেবে গণ্য হবে। আগের কো-ওয়ার্ক ভিজিট আগের মতোই থাকবে।';

  @override
  String get coworkLeaveEndsConfirm =>
      'গ্রুপে আপনারা মাত্র দুজন, তাই আপনি ছাড়লে গ্রুপ শেষ হয়ে যাবে। আগের কো-ওয়ার্ক ভিজিট আগের মতোই থাকবে।';

  @override
  String get coworkCancelRequest => 'অনুরোধ বাতিল';

  @override
  String get coworkCancelConfirm =>
      'এখনো কেউ রাজি হয়নি। যাদের অনুরোধ করেছিলেন, সবার জন্য অনুরোধটি তুলে নেওয়া হবে।';

  @override
  String get coworkCancelled => 'অনুরোধ বাতিল হয়েছে';

  @override
  String get coworkStartTitle => 'সহকর্মীর সাথে কাজ করুন';

  @override
  String get coworkStartBody => 'একসাথে দেওয়া ভিজিট সবার হিসাবে যোগ হয়';

  @override
  String get coworkNeedsInternet => 'পাঠাতে ও উত্তর দিতে ইন্টারনেট লাগবে';

  @override
  String get coworkInviteSection => 'কাকে ডাকবেন?';

  @override
  String coworkSeatsLeft(String n) {
    return 'আরও $n জনকে ডাকা যাবে';
  }

  @override
  String get coworkFull => 'গ্রুপ পূর্ণ, আর কাউকে ডাকা যাবে না';

  @override
  String get coworkOnDuty => 'ডিউটিতে আছেন';

  @override
  String get coworkOffDuty => 'ডিউটিতে নেই';

  @override
  String get coworkInOtherGroup => 'অন্য গ্রুপে আছেন';

  @override
  String get coworkInThisGroup => 'এই গ্রুপে আছেন';

  @override
  String get coworkNoteHint => 'যেমন: কোন এলাকায় যাবেন';

  @override
  String coworkSend(String n) {
    return 'অনুরোধ পাঠান ($n)';
  }

  @override
  String get coworkSent => 'অনুরোধ পাঠানো হয়েছে';

  @override
  String get coworkJoined => 'গ্রুপে যোগ দিয়েছেন';

  @override
  String get coworkDeclined => 'অনুরোধ ফিরিয়ে দিয়েছেন';

  @override
  String get coworkLeft => 'গ্রুপ ছেড়েছেন';

  @override
  String get coworkOffline => 'ইন্টারনেট নেই। সংযোগ পেলে আবার চেষ্টা করুন।';

  @override
  String get coworkErrAlreadyIn =>
      'আপনি আজ অন্য একটি গ্রুপে আছেন। আগে সেটি ছাড়ুন।';

  @override
  String get coworkErrEnded => 'এই গ্রুপ আর চালু নেই';

  @override
  String get coworkErrNotInvited => 'এই অনুরোধ আর চালু নেই';

  @override
  String get coworkErrTooMany => 'গ্রুপে সর্বোচ্চ সদস্য হয়ে গেছে';

  @override
  String get coworkErrInvitee => 'এই সহকর্মীকে ডাকা যাবে না';

  @override
  String get coworkNoColleagues => 'আপনার শাখায় ডাকার মতো কেউ নেই';

  @override
  String get coworkVisitToggle => 'কো-ওয়ার্ক ভিজিট';

  @override
  String coworkVisitWith(String names) {
    return '$names-এর সাথে · সবার হিসাবে যোগ হবে';
  }

  @override
  String get coworkVisitSingle => 'বন্ধ: শুধু আপনার একক ভিজিট';

  @override
  String get coworkBadge => 'কো-ওয়ার্ক';

  @override
  String timelineCoworkWith(String names) {
    return 'সাথে $names';
  }

  @override
  String timelineRecordedBy(String name) {
    return 'লিখেছেন $name';
  }

  @override
  String todayVisitsJoint(String n) {
    return 'কো-ওয়ার্ক $n';
  }

  @override
  String get coworkAsked => 'ডাকা হয়েছে';

  @override
  String get todayTargetMet => 'টার্গেট পূরণ';

  @override
  String get todayTargetPersonal => 'আমার টার্গেট';

  @override
  String get todayOffDay => 'আজ ছুটির দিন, টার্গেট নেই';

  @override
  String get todayVisitTarget => 'ভিজিট টার্গেট';

  @override
  String todayVisitTargetOf(String done, String target) {
    return '$done / $target';
  }

  @override
  String get perfTitle => 'আমার পারফরম্যান্স';

  @override
  String get perfMeSubtitle => 'এই মাসের আদায়, ভিজিট, টার্গেট';

  @override
  String get perfPrevMonth => 'আগের মাস';

  @override
  String get perfNextMonth => 'পরের মাস';

  @override
  String perfCachedAt(String time) {
    return 'ইন্টারনেট নেই। $time-এর হিসাব দেখানো হচ্ছে।';
  }

  @override
  String get perfCollected => 'এই মাসে আদায়';

  @override
  String perfTargetToDate(String toDate, String month) {
    return 'আজ পর্যন্ত লক্ষ্য $toDate · পুরো মাসে $month';
  }

  @override
  String get perfPosted => 'ইআরপি-তে জমা';

  @override
  String get perfPendingErp => 'ইআরপি-তে অপেক্ষমাণ';

  @override
  String get perfVisitCredit => 'ভিজিট ক্রেডিট (আজ পর্যন্ত লক্ষ্যের তুলনায়)';

  @override
  String get perfSoloVisits => 'একক ভিজিট';

  @override
  String get perfCoWorkVisits => 'কো-ওয়ার্ক ভিজিট';

  @override
  String get perfPromisesKept => 'Promise রক্ষা';

  @override
  String perfOf(String a, String b) {
    return '$a/$b';
  }

  @override
  String get perfPresentDays => 'উপস্থিত দিন';

  @override
  String get perfLateDays => 'দেরিতে আসা';

  @override
  String perfRank(String rank, String of) {
    return 'শাখায় আপনার অবস্থান $rank / $of';
  }

  @override
  String get perfRankBy => 'আদায়ের হিসাবে · লিডারবোর্ড দেখুন';

  @override
  String get perfDaily => 'দিনভিত্তিক আদায়';

  @override
  String get perfLegendCollected => 'আদায়';

  @override
  String get perfLegendMet => 'লক্ষ্য পূরণ';

  @override
  String get perfLegendTarget => 'লক্ষ্য';

  @override
  String perfDailySemantics(String total) {
    return 'এই মাসে দিনভিত্তিক আদায়ের চার্ট, মোট $total';
  }

  @override
  String get reportOffline => 'ইন্টারনেট লাগবে। সংযোগ পেলে আবার চেষ্টা করুন।';

  @override
  String get leaderboardTitle => 'লিডারবোর্ড';

  @override
  String get leaderboardHidden => 'লিডারবোর্ড এখন বন্ধ';

  @override
  String get leaderboardHiddenBody => 'অফিস চালু করলে এখানে দেখা যাবে';

  @override
  String get leaderToday => 'আজ';

  @override
  String get leaderMonth => 'এই মাস';

  @override
  String get leaderMetricCollected => 'আদায়';

  @override
  String get leaderMetricVisits => 'ভিজিট ক্রেডিট';

  @override
  String get leaderMetricPromises => 'Promise রক্ষা';

  @override
  String get leaderMetricTarget => 'টার্গেট অর্জন';

  @override
  String get leaderNotRanked => 'র‍্যাঙ্কে নেই (হাজিরা কম)';

  @override
  String get leaderNotRankedMe => 'এই সময়ে আপনার হাজিরা কম, তাই র‍্যাঙ্ক নেই';

  @override
  String get leaderFootnote =>
      'আদায় ধরা হয় মাঠে নেওয়া টাকা (ইআরপি-তে জমা ও অপেক্ষমাণ)। কো-ওয়ার্ক ভিজিট সবার ক্রেডিটে যোগ হয়।';

  @override
  String get noticesTitle => 'নোটিশ';

  @override
  String get noticeTitle => 'নোটিশ';

  @override
  String get noticesEmpty => 'কোনো নোটিশ নেই';

  @override
  String get noticesEmptyBody => 'অফিস থেকে নোটিশ এলে এখানে দেখাবে';

  @override
  String get noticeRead => 'পড়েছি';

  @override
  String get noticeMustRead => 'পড়ে নিশ্চিত করুন';

  @override
  String get noticeUnread => 'নতুন';

  @override
  String noticeFrom(String name) {
    return '$name পাঠিয়েছেন';
  }

  @override
  String get noticeMarkRead => 'পড়েছি';

  @override
  String get noticeThanks => 'ধন্যবাদ, অফিস জানতে পারবে';

  @override
  String noticeReadAt(String time) {
    return '$time-এ পড়েছেন';
  }

  @override
  String noticeReadQueued(String time) {
    return '$time-এ পড়েছেন · নেট পেলে অফিসে যাবে';
  }

  @override
  String get noticeReadFailed => 'অফিসে পাঠানো যায়নি। সিঙ্ক কেন্দ্রে দেখুন।';

  @override
  String todayNoticeOne(String title) {
    return 'নতুন নোটিশ: $title';
  }

  @override
  String todayNoticeMany(String n) {
    return '$nটি নোটিশ পড়ে নিশ্চিত করতে হবে';
  }

  @override
  String noticesUnreadCount(String n) {
    return '$nটি নতুন';
  }

  @override
  String get noticesAllRead => 'সব পড়া হয়েছে';

  @override
  String get leaveTitle => 'ছুটি';

  @override
  String get leaveMeSubtitle => 'আবেদন করুন ও অবস্থা দেখুন';

  @override
  String get leaveNew => 'ছুটির আবেদন';

  @override
  String get leaveTypeCasual => 'নৈমিত্তিক';

  @override
  String get leaveTypeSick => 'অসুস্থতা';

  @override
  String get leaveTypeOther => 'অন্যান্য';

  @override
  String get leavePending => 'অপেক্ষমাণ';

  @override
  String get leaveApproved => 'অনুমোদিত';

  @override
  String get leaveRejected => 'অনুমোদিত হয়নি';

  @override
  String get leaveCancelled => 'বাতিল';

  @override
  String get leaveCancelDone => 'আবেদন বাতিল হয়েছে';

  @override
  String leaveDays(String n) {
    return '$n দিন';
  }

  @override
  String leaveTotalDays(String n) {
    return 'মোট $n দিন';
  }

  @override
  String leaveAskedAt(String time) {
    return 'আবেদন $time';
  }

  @override
  String leaveManagerSaid(String reason) {
    return 'ম্যানেজার: $reason';
  }

  @override
  String get leaveCancelAction => 'বাতিল করুন';

  @override
  String get leaveCancelTitle => 'আবেদন বাতিল করবেন?';

  @override
  String leaveCancelBody(String from, String to) {
    return '$from – $to এর আবেদন বাতিল হবে। দরকার হলে নতুন করে আবেদন করতে পারবেন।';
  }

  @override
  String get leaveCancelConfirm => 'হ্যাঁ, বাতিল';

  @override
  String get leaveEmpty => 'কোনো ছুটির আবেদন নেই';

  @override
  String get leaveEmptyBody => 'নিচের বোতাম চেপে আবেদন করুন';

  @override
  String leaveCachedAt(String time) {
    return 'ইন্টারনেট নেই · $time এর তথ্য দেখাচ্ছে';
  }

  @override
  String get leaveNeedsInternet =>
      'ইন্টারনেট লাগবে। সংযোগ পেলে আবার চেষ্টা করুন।';

  @override
  String get leaveType => 'ছুটির ধরন';

  @override
  String get leaveFrom => 'যেদিন থেকে';

  @override
  String get leaveTo => 'যেদিন পর্যন্ত';

  @override
  String get leaveReason => 'কারণ (ঐচ্ছিক)';

  @override
  String get leaveReasonHint => 'যেমন: বোনের বিয়ে';

  @override
  String get leaveOnlineNote =>
      'আবেদন পাঠাতে ইন্টারনেট লাগবে। ম্যানেজার সিদ্ধান্ত দিলে এখানে দেখাবে।';

  @override
  String get leaveSend => 'আবেদন পাঠান';

  @override
  String get leaveSent => 'আবেদন পাঠানো হয়েছে';

  @override
  String get leaveErrToBeforeFrom => 'শেষের তারিখ শুরুর আগে হতে পারে না';

  @override
  String get leaveErrTooLong => 'একবারে সর্বোচ্চ ৩১ দিনের আবেদন করা যায়';

  @override
  String get leaveErrOverlaps => 'এই দিনগুলোর জন্য আগেই একটি আবেদন আছে';

  @override
  String get leaveErrDecided => 'ম্যানেজার আগেই সিদ্ধান্ত দিয়েছেন';

  @override
  String get calendarTitle => 'ছুটির দিন ও শিফট';

  @override
  String get calendarMeSubtitle => 'সরকারি ছুটি, সাপ্তাহিক ছুটি ও ডিউটির সময়';

  @override
  String get calendarMyShift => 'আমার শিফট';

  @override
  String get calendarDefaultShift => 'শাখার সাধারণ শিফট';

  @override
  String calendarShiftHours(String start, String end) {
    return '$start – $end';
  }

  @override
  String calendarWeeklyOff(String days) {
    return 'সাপ্তাহিক ছুটি: $days';
  }

  @override
  String get calendarNoWeeklyOff => 'সাপ্তাহিক ছুটি নেই';

  @override
  String calendarLateGrace(String grace, String brk) {
    return '$grace পর্যন্ত দেরি ধরা হয় না · বিরতি $brk';
  }

  @override
  String get calendarMyLeave => 'আমার অনুমোদিত ছুটি';

  @override
  String get calendarHolidays => 'ছুটির দিন';

  @override
  String get calendarNoHolidays => 'এই বছরের ছুটির দিন দেওয়া হয়নি';

  @override
  String get calendarNoHolidaysBody => 'অফিস যোগ করলে এখানে দেখাবে';

  @override
  String get calendarNational => 'জাতীয়';

  @override
  String get calendarBranch => 'শাখা';

  @override
  String get weekdaySun => 'রবিবার';

  @override
  String get weekdayMon => 'সোমবার';

  @override
  String get weekdayTue => 'মঙ্গলবার';

  @override
  String get weekdayWed => 'বুধবার';

  @override
  String get weekdayThu => 'বৃহস্পতিবার';

  @override
  String get weekdayFri => 'শুক্রবার';

  @override
  String get weekdaySat => 'শনিবার';

  @override
  String timelineGuarantorCall(String outcome) {
    return 'জামিনদারকে কল · $outcome';
  }

  @override
  String get guarantorNoName => 'নাম নেই';

  @override
  String get guarantorCall => 'জামিনদারকে কল করুন';

  @override
  String get guarantorCallShort => 'কল';

  @override
  String get guarantorNoPhone => 'ফোন নম্বর নেই';

  @override
  String get planCreditSale => 'বাকিতে বিক্রি';

  @override
  String planPayBy(String date) {
    return '$date এর মধ্যে পরিশোধ';
  }

  @override
  String get planReturned => 'ইআরপি-তে ফেরত · আদায়যোগ্য নয়';

  @override
  String get planCancelled => 'ইআরপি-তে বাতিল · আদায়যোগ্য নয়';

  @override
  String get planFreqMonthly => 'মাসিক';

  @override
  String get planFreqWeekly => 'সাপ্তাহিক';

  @override
  String get planFreqDaily => 'দৈনিক';

  @override
  String planFreqEveryNDays(String n) {
    return 'প্রতি $n দিনে';
  }

  @override
  String get planFreqCustom => 'নির্দিষ্ট তারিখে';

  @override
  String get planProducts => 'পণ্য';

  @override
  String planSerials(String list) {
    return 'সিরিয়াল: $list';
  }

  @override
  String get planGuarantor => 'এই কিস্তির জামিনদার';

  @override
  String planWrittenOff(String amount) {
    return 'মওকুফ $amount';
  }

  @override
  String scheduleLateFee(String amount) {
    return 'বিলম্ব ফি $amount সহ';
  }

  @override
  String scheduleLinePaidOn(String date) {
    return '$date-এ পরিশোধ';
  }

  @override
  String scheduleDaysLate(String days) {
    return '$days দিন দেরিতে';
  }

  @override
  String get scheduleMissed => 'কিস্তি বাদ পড়েছে';

  @override
  String scheduleLinePayments(String seq) {
    return '$seq নম্বর কিস্তির পরিশোধ';
  }

  @override
  String scheduleReceiptNo(String no) {
    return 'রসিদ $no';
  }

  @override
  String schedulePaidOf(String paid, String left) {
    return 'পরিশোধ $paid · বাকি $left';
  }

  @override
  String get planTotal => 'ইনভয়েস মোট';

  @override
  String get planPaidSoFar => 'মোট পরিশোধ';

  @override
  String get planLeft => 'বকেয়া';

  @override
  String planRemainingInstallments(String n) {
    return '$nটি বাকি';
  }

  @override
  String planInvoiceDate(String date) {
    return 'ইনভয়েস $date';
  }

  @override
  String planExpiry(String date) {
    return 'মেয়াদ শেষ $date';
  }

  @override
  String planNextInstallment(String date, String amount) {
    return 'পরের কিস্তি $date · $amount';
  }

  @override
  String planMissed(String n, String amount) {
    return 'মিস $nটি · $amount';
  }

  @override
  String get phoneErpPrimary => 'ইআরপি';

  @override
  String get phoneAdded => 'যোগকৃত';

  @override
  String get phoneAddNumber => 'নম্বর যোগ করুন';

  @override
  String get phoneAddTitle => 'ফোন নম্বর যোগ করুন';

  @override
  String get phoneAddHint =>
      'একসাথে কয়েকটি নম্বর দিতে পারেন। ERP-র নম্বর আগের মতোই থাকবে।';

  @override
  String phoneNumberN(String n) {
    return 'নম্বর $n';
  }

  @override
  String get phoneWhose => 'কার নম্বর';

  @override
  String get phoneWhoseHint => 'স্ত্রী, দোকান, ছেলে';

  @override
  String phoneDropRow(String n) {
    return 'নম্বর $n বাদ দিন';
  }

  @override
  String get phoneAnother => 'আরেকটি নম্বর';

  @override
  String get phoneErrInvalid => 'বাংলাদেশের মোবাইল নম্বর দিন (01XXXXXXXXX)';

  @override
  String get phoneErrDuplicate => 'এই নম্বরটি গ্রাহকের আগে থেকেই আছে';

  @override
  String get phoneErrRepeated => 'এই নম্বরটি দুইবার লেখা হয়েছে';

  @override
  String get phoneErrEmpty => 'অন্তত একটি নম্বর লিখুন';

  @override
  String get phoneKeptHere =>
      'এই নম্বরগুলো ফিল্ড সিস্টেমে থাকে; ERP-তে পাঠানো হয় না।';

  @override
  String get phoneSave => 'নম্বর সংরক্ষণ';

  @override
  String phoneSavedN(String n) {
    return '$nটি নম্বর যোগ হয়েছে';
  }

  @override
  String get phonePending => 'সার্ভারে পাঠানোর অপেক্ষায়';

  @override
  String get phoneRemove => 'নম্বর সরান';

  @override
  String get phoneRemoveTitle => 'এই নম্বরটি সরাবেন?';

  @override
  String phoneRemoveBody(String number) {
    return '$number গ্রাহক থেকে সরিয়ে দেওয়া হবে। শুধু মাঠে যোগ করা নম্বর সরানো যায়; অফিসের নম্বর থাকবে।';
  }

  @override
  String get phoneRemoved => 'নম্বর সরানো হয়েছে';

  @override
  String get phoneRemoveOffline =>
      'নম্বর সরাতে ইন্টারনেট লাগবে। অনলাইনে এসে আবার চেষ্টা করুন।';

  @override
  String get phoneRemoveNotAllowed => 'এই নম্বরটি সরানো যাবে না।';

  @override
  String get phoneRequestChange => 'পরিবর্তনের অনুরোধ';

  @override
  String get phoneEdit => 'নম্বর বদলান';

  @override
  String get phoneEditTitle => 'এই নম্বরটি বদলান';

  @override
  String get phoneNumber => 'মোবাইল নম্বর';

  @override
  String get phoneEditSave => 'সংরক্ষণ';

  @override
  String get phoneEdited => 'নম্বর বদলানো হয়েছে';

  @override
  String get phoneErpReadOnly => 'ERP-র নম্বর অ্যাপ থেকে বদলানো যায় না।';

  @override
  String get receiptView => 'রসিদ';

  @override
  String get receiptOpenCustomer => 'গ্রাহক খুলুন';

  @override
  String get receiptNotOnPhone => 'এই রসিদ এই ফোনে নেই';

  @override
  String get cashInHandOpen => 'কোন আদায়ের টাকা হাতে আছে';

  @override
  String get cashInHandTitle => 'হাতে থাকা নগদের হিসাব';

  @override
  String cashInHandInvoice(String no) {
    return 'ইনভয়েস $no';
  }

  @override
  String cashInHandPartOf(String amount) {
    return 'মোট $amount-এর বাকি';
  }

  @override
  String cashInHandPendingDeposits(String amount) {
    return '$amount আগের জমায় দেওয়া হয়েছে';
  }

  @override
  String get cashInHandUnsent =>
      'এই ফোনের কিছু আদায় এখনো সার্ভারে যায়নি; সেগুলো হাতে নগদে ধরা আছে, নেটওয়ার্ক পেলে যাবে।';

  @override
  String get cashInHandEmpty => 'হাতে কোনো নগদ নেই।';

  @override
  String cashInHandMore(String n) {
    return 'আরও $nটি পুরনো আদায় তালিকায় নেই; ওপরের মোটে ধরা আছে।';
  }

  @override
  String get cashInHandHow =>
      'জমা দিলে হাতে থাকা সব নগদ ও সব মোবাইল/ব্যাংক আদায় একসাথে জমা হয়, তারপর ইআরপিতে যায়। জমার আগে প্রতিটি লাইন বদলানো বা মোছা যায়, জমার পর আর যায় না। গ্রাহক খুলতে লাইনে চাপ দিন।';

  @override
  String get cashActionEdit => 'পরিবর্তন';

  @override
  String get cashActionDelete => 'মুছুন';

  @override
  String get cashEditTitle => 'এই আদায় পরিবর্তন করুন';

  @override
  String get cashEditAmount => 'টাকার পরিমাণ (৳)';

  @override
  String get cashEditNote => 'নোট';

  @override
  String get cashEditPayer => 'যিনি দিয়েছেন';

  @override
  String get cashEditSave => 'সংরক্ষণ';

  @override
  String get cashDeleteTitle => 'এই আদায় মুছবেন?';

  @override
  String cashDeleteBody(String amount, String customer) {
    return '$customer-এর $amount আপনার হাতের নগদ থেকে বাদ যাবে। রসিদ নম্বর ব্যবহৃত থাকবে এবং লাইনটি ইতিহাসে মুছে ফেলা হিসেবে থাকবে।';
  }

  @override
  String get cashDeleteReason => 'কারণ (ঐচ্ছিক)';

  @override
  String get cashDeleteConfirm => 'মুছুন';

  @override
  String get cashActionDone => 'হয়েছে';

  @override
  String get cashActionOffline =>
      'ইন্টারনেট লাগবে। অনলাইনে এসে আবার চেষ্টা করুন।';

  @override
  String get cashActionCovered =>
      'এই আদায় জমা হয়ে গেছে, তাই আর বদলানো বা মোছা যাবে না।';

  @override
  String get cashActionNotEditable =>
      'এই আদায় ইতিমধ্যে ERP-তে চলে গেছে, এখান থেকে পরিবর্তন করা যাবে না। অফিসকে জানান।';

  @override
  String get cashActionPosted =>
      'এই আদায় ERP-তে পোস্ট হয়ে গেছে। অফিসকে জানান।';

  @override
  String get cashActionBusy =>
      'এখন ERP-তে পাঠানো হচ্ছে। এক মিনিট পর আবার চেষ্টা করুন।';

  @override
  String get cashActionNotAllowed => 'আপনি এই আদায় পরিবর্তন করতে পারবেন না।';

  @override
  String get cashActionFailed => 'করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String collectionEditedWas(String amount) {
    return 'সম্পাদিত · আগে $amount';
  }

  @override
  String get collectionDeletedTag => 'মুছে ফেলা';

  @override
  String get cashInHandOffline =>
      'ইন্টারনেট নেই — এই ফোনে রাখা হিসাব দেখানো হচ্ছে। জমা দিতে ইন্টারনেট লাগবে।';

  @override
  String get cashInHandServerFailed =>
      'সার্ভারের তালিকা আনা যায়নি — এই ফোনে রাখা হিসাব দেখানো হচ্ছে।';

  @override
  String get boardTabCollection => 'আদায় বোর্ড';

  @override
  String get boardTabBranch => 'শাখার র‍্যাঙ্ক';

  @override
  String get boardAllTime => 'সর্বকালের';

  @override
  String boardMyRank(String rank, String of, String amount) {
    return 'আপনি $rank / $of · যাচাই হওয়া আদায় $amount';
  }

  @override
  String get boardNotRankedMe => 'এই সময়ে আপনার কোনো আদায় এখনো যাচাই হয়নি।';

  @override
  String boardCount(String n) {
    return '$nটি আদায়';
  }

  @override
  String get boardRoleManager => 'ম্যানেজার';

  @override
  String get boardRoleAdmin => 'অ্যাডমিন';

  @override
  String get boardRoleOffice => 'অফিস';

  @override
  String get boardNoPosted => 'এখনো কিছু যাচাই হয়নি';

  @override
  String get boardEmpty => 'এই সময়ে কারও যাচাই হওয়া আদায় নেই।';

  @override
  String get boardFootnoteAll =>
      'শুধু ইআরপি-তে গৃহীত আদায় গোনা হয়; ইআরপি-র অপেক্ষায় থাকা টাকা নয়। সব শাখা এই বোর্ডে আছে।';

  @override
  String get boardFootnoteBranch =>
      'শুধু ইআরপি-তে গৃহীত আদায় গোনা হয়; ইআরপি-র অপেক্ষায় থাকা টাকা নয়। এই বোর্ডে শুধু আপনার শাখা।';

  @override
  String get boardCrown => 'প্রথম স্থান';

  @override
  String get alertsTitle => 'নোটিফিকেশন';

  @override
  String get alertsEmptyTitle => 'আপনার জন্য কিছু অপেক্ষায় নেই';

  @override
  String get alertsEmptyBody =>
      'আজকের promise, নতুন কাজ, যৌথ কাজের অনুরোধ ও অফিসের নোটিশ এখানে দেখা যাবে।';

  @override
  String alertPromiseToday(String amount) {
    return 'আজ $amount দেওয়ার promise';
  }

  @override
  String alertNewTask(String title) {
    return 'নতুন কাজ: $title';
  }

  @override
  String alertCoworkInvite(String name) {
    return '$name যৌথ কাজের অনুরোধ করেছেন';
  }

  @override
  String get alertNoticeUnread => 'অফিসের নোটিশ, এখনো পড়া হয়নি';

  @override
  String get alertNoticeMustRead => 'অফিসের নোটিশ: পড়ে নিশ্চিত করুন';

  @override
  String get alertHandoverWaiting => 'হ্যান্ডওভার আপনার উত্তরের অপেক্ষায়';

  @override
  String get filterAllBranches => 'সব শাখা';

  @override
  String get farTitle => 'গ্রাহকের পিন থেকে দূরে';

  @override
  String farBody(String distance) {
    return 'আপনি গ্রাহকের পিন থেকে $distance দূরে আছেন। তবুও রেকর্ড করা যাবে; অফিস দূরত্বটি দেখতে পাবে।';
  }

  @override
  String get farConfirm => 'তবুও রেকর্ড করুন';

  @override
  String get attTilePending => 'হাজিরা বাকি';

  @override
  String get attTileDone => 'হাজিরা হয়েছে';

  @override
  String get perfWorkHistory => 'দিন অনুযায়ী কাজের ইতিহাস';

  @override
  String get workPosted => 'ERP-তে পোস্ট';

  @override
  String get workPromises => 'Promise';

  @override
  String get workEmptyTitle => 'এই দিনে কোনো কাজ রেকর্ড নেই';

  @override
  String get workTabMine => 'আমার কাজ';

  @override
  String get workTabTeam => 'অন্য কর্মী';

  @override
  String get teamEmptyTitle => 'এই দিনে অন্য কর্মীর কোনো কাজ নেই';

  @override
  String get teamEmptyBody =>
      'আপনার শাখার সহকর্মীদের ভিজিট, promise, আদায় ও পিন নামসহ এখানে দেখা যাবে।';

  @override
  String get alertsTeamSection => 'আজ অন্য কর্মীরা';

  @override
  String get alertsTeamMore => 'সব দেখুন';

  @override
  String get workEmptyBody =>
      'ভিজিট, আদায়, promise, নোট, পিন, কল ও শেষ করা কাজ এখানে দেখা যাবে।';

  @override
  String get workPrevDay => 'আগের দিন';

  @override
  String get workNextDay => 'পরের দিন';

  @override
  String get workPin => 'ম্যাপ পিন পাঠানো হয়েছে';

  @override
  String workTaskDone(String title) {
    return 'কাজ শেষ জানানো হয়েছে: $title';
  }

  @override
  String get marksVisitToday => 'আজ ভিজিট হয়েছে';

  @override
  String get marksVisitMonth => 'এ মাসে ভিজিট হয়েছে';

  @override
  String get marksVisitNone => 'এ মাসে ভিজিট হয়নি';

  @override
  String get marksPaid => 'এ মাসে ERP-তে টাকা জমা হয়েছে';

  @override
  String get marksPending => 'আদায় হয়েছে, ERP-তে অপেক্ষমাণ';

  @override
  String get marksPaidNone => 'এ মাসে টাকা জমা হয়নি';

  @override
  String get marksPromiseOpen => 'Promise আছে';

  @override
  String get marksPromiseNone => 'Promise নেই';

  @override
  String get marksPinSet => 'ম্যাপে পিন আছে';

  @override
  String get marksPinMissing => 'ম্যাপে পিন নেই';

  @override
  String get monthTitle => 'এ মাসে';

  @override
  String monthLastVisit(String date) {
    return 'সর্বশেষ ভিজিট $date';
  }

  @override
  String monthPaid(String amount) {
    return 'ERP-তে জমা $amount';
  }

  @override
  String monthPending(String amount) {
    return 'ERP-তে অপেক্ষমাণ $amount';
  }

  @override
  String monthPromise(String date) {
    return 'Promise $date';
  }

  @override
  String monthInvoices(String total, String open) {
    return 'ইনভয়েস $totalটি · বাকি আছে $openটি';
  }

  @override
  String planRolledHidden(String n) {
    return 'ইআরপি-তে $nটি অপরিশোধিত কিস্তি পরের কিস্তিতে সরানো হয়েছে, তাই দেখানো হচ্ছে না';
  }

  @override
  String get detailDirections => 'যাওয়ার পথ';

  @override
  String get detailNoAddress => 'ERP তে ঠিকানা নেই';

  @override
  String erpRiskBadge(String grade) {
    return 'ইআরপি গ্রেড $grade';
  }

  @override
  String get erpRiskLow => 'কম ঝুঁকি';

  @override
  String get erpRiskMedium => 'মাঝারি ঝুঁকি';

  @override
  String get erpRiskHigh => 'বেশি ঝুঁকি';

  @override
  String timelineCollector(String name) {
    return 'আদায়: $name';
  }

  @override
  String timelineVisitBy(String name) {
    return 'ভিজিট করেছেন $name';
  }

  @override
  String timelinePromiseBy(String name) {
    return 'Promise নিয়েছেন $name';
  }

  @override
  String timelinePinBy(String name) {
    return 'পিন দিয়েছেন $name';
  }

  @override
  String get timelinePinSet => 'গ্রাহকের পিন দেওয়া হয়েছে';

  @override
  String get timelinePinPending =>
      'গ্রাহকের পিন প্রস্তাব · অনুমোদনের অপেক্ষায়';

  @override
  String get timelinePinRejected => 'গ্রাহকের পিন অনুমোদিত হয়নি';

  @override
  String get timelineAdvance => 'অগ্রিম';

  @override
  String get timelineRemoved => 'ইআরপি থেকে মুছে ফেলা';

  @override
  String get collectSameDayWarning =>
      'এই ইনভয়েসে আজ আগেই একটি পেমেন্ট আছে। ইআরপি দিনে একটিই নেয়, তাই অফিসকে সিদ্ধান্ত নিতে হতে পারে।';

  @override
  String get customerAssignedToMe => 'আপনার গ্রাহক';

  @override
  String get customerUnassigned => 'কাউকে বরাদ্দ নেই';

  @override
  String customerAssignedTo(String name) {
    return '$name-এর গ্রাহক';
  }

  @override
  String customerBranch(String branch) {
    return '$branch শাখা';
  }

  @override
  String get tasksTitle => 'আমার কাজ';

  @override
  String get taskTitle => 'কাজ';

  @override
  String get tasksEmpty => 'কোনো কাজ নেই';

  @override
  String get tasksEmptyBody => 'অফিস আপনাকে কাজ দিলে এখানে দেখা যাবে';

  @override
  String get tasksSectionActive => 'করতে হবে';

  @override
  String get tasksSectionWaiting => 'অফিসের যাচাইয়ের অপেক্ষায়';

  @override
  String get tasksSectionClosed => 'শেষ হয়েছে';

  @override
  String get taskStatusOpen => 'করতে হবে';

  @override
  String get taskStatusQueued => 'পাঠানো বাকি';

  @override
  String get taskStatusWaiting => 'অফিস দেখছে';

  @override
  String get taskStatusResolved => 'সম্পন্ন';

  @override
  String get taskStatusCancelled => 'বাতিল';

  @override
  String get taskStatusOverdue => 'সময় পেরিয়েছে';

  @override
  String get taskNew => 'নতুন';

  @override
  String taskDue(String date) {
    return 'শেষ তারিখ $date';
  }

  @override
  String get taskNoDue => 'শেষ তারিখ নেই';

  @override
  String taskFrom(String name) {
    return 'পাঠিয়েছেন $name';
  }

  @override
  String get taskNoteNone => 'কোনো নোট নেই';

  @override
  String get taskMarkDone => 'কাজ হয়েছে';

  @override
  String get taskDoneTitle => 'অফিসকে জানান কাজ হয়েছে';

  @override
  String get taskDoneBody => 'অফিস যাচাই করে তারপর কাজটি সম্পন্ন করবে।';

  @override
  String get taskDoneNoteHint => 'কী করেছেন? (ঐচ্ছিক)';

  @override
  String get taskDoneSend => 'অফিসকে পাঠান';

  @override
  String get taskDoneSent => 'সেভ হয়েছে, অফিস যাচাই করবে';

  @override
  String taskQueuedBanner(String time) {
    return '$time এ ফোনে সেভ হয়েছে। নেটওয়ার্ক পেলে অফিসে যাবে।';
  }

  @override
  String taskWaitingBanner(String time) {
    return '$time এ পাঠানো হয়েছে। অফিস যাচাই করবে।';
  }

  @override
  String taskResolvedBanner(String time) {
    return 'অফিস $time এ সম্পন্ন করেছে';
  }

  @override
  String get taskCancelledBanner => 'অফিস কাজটি বাতিল করেছে';

  @override
  String taskRejectedBanner(String reason) {
    return 'অফিস ফেরত দিয়েছে: $reason';
  }

  @override
  String get taskFailedBanner =>
      'আপনার আগের অনুরোধ নেওয়া হয়নি। আবার পাঠাতে পারেন।';

  @override
  String get taskMyNote => 'আপনার নোট';

  @override
  String get taskOfficeNote => 'অফিসের নোট';

  @override
  String get taskDetails => 'বিবরণ';

  @override
  String get taskHistory => 'ইতিহাস';

  @override
  String get taskEventCreated => 'কাজ দেওয়া হয়েছে';

  @override
  String get taskEventEdited => 'পরিবর্তন করা হয়েছে';

  @override
  String get taskEventResolveRequested => 'কাজ হয়েছে জানানো হয়েছে';

  @override
  String get taskEventVerified => 'অফিস যাচাই করেছে';

  @override
  String get taskEventRejected => 'ফেরত দেওয়া হয়েছে';

  @override
  String get taskEventCancelled => 'বাতিল করা হয়েছে';

  @override
  String todayTasksOverdue(String n) {
    return 'সময় পেরিয়ে যাওয়া কাজ: $nটি';
  }

  @override
  String todayNewAssigned(String n) {
    return 'নতুন দায়িত্ব (গত ৭ দিনে): $n জন কাস্টমার';
  }

  @override
  String todayTasksNew(String n) {
    return 'অফিস থেকে নতুন কাজ: $nটি';
  }

  @override
  String todayTasksOpen(String n) {
    return 'করতে হবে এমন কাজ: $nটি';
  }

  @override
  String tasksOpenCount(String n) {
    return '$nটি বাকি';
  }

  @override
  String get tasksNothingOpen => 'কোনো কাজ বাকি নেই';

  @override
  String get exitAppTitle => 'অ্যাপ বন্ধ করবেন?';

  @override
  String get exitAppBody =>
      'যে কাজ এখনো পাঠানো হয়নি তা এই ফোনে নিরাপদে থাকবে।';

  @override
  String get exitAppStay => 'থাকুন';

  @override
  String get exitAppConfirm => 'অ্যাপ বন্ধ করুন';

  @override
  String visitAlreadyToday(String time, String count) {
    return 'এই গ্রাহককে আজ আগেই $count বার ভিজিট করা হয়েছে (শেষ $time)। আবার ভিজিট রাখা যাবে।';
  }

  @override
  String get primerRequired => 'এই অ্যাপ ব্যবহার করতে সব অনুমতি দেওয়া আবশ্যক';

  @override
  String get primerDeniedLocation =>
      'আপনার ম্যানেজার মাঠের কাজ ট্র্যাক করতে লোকেশন দরকার। অনুমতি দিন।';

  @override
  String get primerDeniedCamera =>
      'ভিজিটের ছবি ও সেলফির জন্য ক্যামেরা অনুমতি দরকার। অনুমতি দিন।';

  @override
  String get primerDeniedNotifications =>
      'রিমাইন্ডার ও বার্তার জন্য নোটিফিকেশন অনুমতি দরকার। অনুমতি দিন।';

  @override
  String get primerDeniedBattery =>
      'ট্র্যাকিং চালু রাখতে ব্যাটারি অপটিমাইজেশন বন্ধ করতে হবে। অনুমতি দিন।';

  @override
  String get primerOpenSettings => 'সেটিংস খুলুন';

  @override
  String get primerDeniedForever =>
      'আপনি এই অনুমতি ব্লক করেছেন। ফোনের সেটিংস থেকে অনুমতি দিন।';

  @override
  String get locationGateTitle => 'লোকেশন চালু করুন';

  @override
  String get locationGateBody =>
      'এই অ্যাপ ব্যবহার করতে লোকেশন চালু থাকতে হবে। কাজের সময় আপনার ম্যানেজারের দেখা দরকার আপনি কোথায়।';

  @override
  String get locationGatePermission => 'লোকেশন অনুমতি দিন';

  @override
  String get locationGateService => 'GPS / লোকেশন চালু করুন';

  @override
  String get locationGateOpenSettings => 'লোকেশন সেটিংস খুলুন';

  @override
  String get locationGateRetry => 'আবার দেখুন';

  @override
  String get attendanceNeedsLocation =>
      'হাজিরার জন্য লোকেশন আবশ্যক। GPS চালু করে আবার চেষ্টা করুন।';

  @override
  String get locationGateBackground =>
      'ট্র্যাকিং স্ক্রিন বন্ধ থাকলেও চলতে \"সবসময়\" লোকেশন অনুমতি দিন।';

  @override
  String get locationGateBackgroundSettings => 'অনুমতি সেটিংস খুলুন';

  @override
  String get gpsStatusOn => 'GPS চালু আছে';

  @override
  String get gpsStatusOff => 'GPS বন্ধ আছে';

  @override
  String get gpsStatusMock => 'ভুয়া GPS শনাক্ত হয়েছে!';

  @override
  String get gpsTurnOn => 'GPS চালু করুন';

  @override
  String get gpsMockWarning =>
      'ভুয়া/মক লোকেশন অনুমোদিত নয়। মক লোকেশন বন্ধ করে আবার চেষ্টা করুন।';

  @override
  String get gpsRequiredForAttendance => 'হাজিরা দিতে GPS চালু থাকতে হবে।';

  @override
  String get gpsRequiredForBreak =>
      'বিরতি শুরু বা শেষ করতে GPS চালু থাকতে হবে।';

  @override
  String get gpsRequiredForWorkOut => 'কাজ শেষ করতে GPS চালু থাকতে হবে।';

  @override
  String get statusDeposited => 'জমা হয়েছে';

  @override
  String get statusDepositFailed => 'জমা হয়নি';

  @override
  String get cashDepositCash => 'হাতে থাকা নগদ';

  @override
  String get cashDepositAmountLabel => 'জমার পরিমাণ';

  @override
  String cashDepositAmountInvalid(String max) {
    return '০ টাকার বেশি এবং সর্বোচ্চ $max লিখুন।';
  }

  @override
  String get cashDepositNonCash => 'মোবাইল / ব্যাংক';

  @override
  String cashDepositNonCashCount(String count) {
    return '$countটি আদায়';
  }

  @override
  String cashDepositTotalCount(String count) {
    return 'মোট $countটি আদায়';
  }

  @override
  String get cashDepositAllHint =>
      'নগদ পুরনো আদায় থেকে জমা হয়। একটি আদায়ের পুরো টাকা জমা হলে তবেই সেটি ইআরপিতে যায়; আংশিক জমা হলে বাকিটা হাতে থাকে এবং সেটি আর বদলানো বা মুছে ফেলা যায় না। যেকোনো জমার সাথে সব মোবাইল/ব্যাংক আদায় যায়।';

  @override
  String get cashDepositNothing => 'জমা দেওয়ার মতো কিছু হাতে নেই।';

  @override
  String get cashDepositSubmit => 'জমা দিন';

  @override
  String get cashDepositConfirmTitle => 'জমা নিশ্চিত করুন';

  @override
  String cashDepositConfirmOnline(String cash, String nonCash, String count) {
    return 'এই $cash নগদ ও $nonCash মোবাইল/ব্যাংক (মোট $countটি আদায়) জমা দিলে অনলাইনে থাকলে সাথে সাথে ইআরপিতে পেমেন্ট হিসেবে চলে যাবে। জমার পর আর বদলানো বা মুছে ফেলা যাবে না।';
  }

  @override
  String cashDepositConfirmOffline(String cash, String nonCash, String count) {
    return 'এখন ইন্টারনেট নেই। এই $cash নগদ ও $nonCash মোবাইল/ব্যাংক (মোট $countটি আদায়) জমা দিলে ফোন অনলাইনে আসার সাথে সাথে ইআরপিতে পেমেন্ট হিসেবে চলে যাবে। জমার পর আর বদলানো বা মুছে ফেলা যাবে না।';
  }

  @override
  String get cashDepositChanged =>
      'হাতে থাকা টাকা এইমাত্র বদলেছে। আবার দেখে জমা দিন।';

  @override
  String cashDepositLine(String count, String amount) {
    return '$countটি আদায় · মোবাইল/ব্যাংক $amount';
  }

  @override
  String get cashDepositWaitingLock =>
      'একটি জমা এখনো পাঠানো বাকি, তাই এখন হাতের কোনো আদায় বদলানো বা মোছা যাবে না।';

  @override
  String get cashSlipTitle => 'ব্যাংক জমা স্লিপ';

  @override
  String get cashSlipNeeded =>
      'ব্যাংকে জমার জন্য জমা স্লিপের ছবি লাগবে। শুধু ক্যামেরা দিয়ে।';

  @override
  String get cashSlipTake => 'স্লিপের ছবি তুলুন';

  @override
  String get cashSlipRetake => 'আবার তুলুন';

  @override
  String get cashSlipUploading => 'স্লিপের ছবি আপলোড হলেই জমা পাঠানো হবে।';

  @override
  String get cashInHandNonCashTitle => 'মোবাইল / ব্যাংক আদায় (জমার সাথে যাবে)';

  @override
  String get cashInHandNotSent => 'এখনো পাঠানো হয়নি; পাঠানোর পর বদলানো যাবে';

  @override
  String get depositFailedMustBeAll =>
      'জমা হয়নি: সার্ভারে আপনার হাতে এই জমার চেয়ে বেশি নগদ আছে (মাঝে কিছু বদলেছে)। জমায় হাতের সব নগদ দিতে হয়।';

  @override
  String get depositFailedExceeds =>
      'জমা হয়নি: সার্ভারে আপনার হাতে এই জমার চেয়ে কম নগদ আছে (কোনো আদায় বাদ গেছে বা বদলেছে)।';

  @override
  String get depositFailedNothing =>
      'জমা হয়নি: জমা দেওয়ার মতো কিছু হাতে ছিল না।';

  @override
  String get depositFailedSlip =>
      'জমা হয়নি: এই ব্যাংক জমার স্লিপের ছবি সার্ভারে পৌঁছায়নি। আবার জমা দিন ও স্লিপের ছবি তুলুন, অথবা শাখার ক্যাশিয়ার বা ম্যানেজারের কাছে জমা দিন।';

  @override
  String get depositFailedChanged =>
      'জমা হয়নি: জমার সময় একটি আদায় বদলে গেছে বা বাতিল হয়েছে।';

  @override
  String depositFailedOther(String code) {
    return 'জমা হয়নি ($code)।';
  }

  @override
  String get depositFailedBack =>
      'আদায়গুলো আবার আপনার হাতে আছে, বদলানোও যাবে। আবার জমা দিন।';

  @override
  String get depositAgain => 'আবার জমা দিন';

  @override
  String get collectWhichInvoice => 'কোন ইনভয়েসের টাকা';

  @override
  String collectInvoiceCount(String count) {
    return 'এই গ্রাহকের $countটি খোলা ইনভয়েস — সঠিকটি বেছে নিন';
  }

  @override
  String get customerRefresh => 'সার্ভার থেকে আবার লোড করুন';

  @override
  String get customerRefreshDone => 'সার্ভার থেকে হালনাগাদ হয়েছে';

  @override
  String get customerRefreshOffline =>
      'ইন্টারনেট লাগবে। ফোনে রাখা তথ্য দেখানো হচ্ছে।';

  @override
  String get customerRefreshBusy =>
      'ইআরপি এখন ব্যস্ত। এক মিনিট পরে আবার চেষ্টা করুন।';

  @override
  String get customerRefreshNotFound =>
      'সার্ভারে এই গ্রাহক আর আপনার তালিকায় নেই। ফোনের তথ্য রাখা আছে।';

  @override
  String get customerRefreshDenied =>
      'এই গ্রাহক আবার লোড করার অনুমতি আপনার নেই।';

  @override
  String customerRefreshFailed(String code) {
    return 'আবার লোড করা যায়নি। রাখা তথ্য দেখানো হচ্ছে। কোড: $code';
  }

  @override
  String get placeIconShop => 'দোকান';

  @override
  String get placeIconMarket => 'বাজার';

  @override
  String get placeIconMosque => 'মসজিদ';

  @override
  String get placeIconSchool => 'স্কুল';

  @override
  String get placeIconBank => 'ব্যাংক';

  @override
  String get placeIconHospital => 'হাসপাতাল';

  @override
  String get placeIconBusStop => 'বাস স্ট্যান্ড';

  @override
  String get placeIconOffice => 'অফিস';

  @override
  String get placeIconLandmark => 'চিহ্ন';

  @override
  String get placeIconOther => 'অন্যান্য';

  @override
  String get placeNewTitle => 'ম্যাপে নতুন জায়গা';

  @override
  String get placeEditTitle => 'জায়গাটি বদলান';

  @override
  String get placeNewHint => 'আপনার শাখার সবাই মার্কারের পাশে নামটি দেখবেন।';

  @override
  String get placeName => 'নাম';

  @override
  String get placeNameHint => 'যেমন: করিম স্টোর';

  @override
  String get placeNameRequired => 'একটি নাম লিখুন';

  @override
  String get placeKind => 'জায়গার ধরন';

  @override
  String get placeNote => 'নোট (ইচ্ছা হলে)';

  @override
  String get placeNoteHint => 'যেমন: নীল গেট, চায়ের দোকানের পাশে';

  @override
  String get placeAdd => 'ম্যাপে যোগ করুন';

  @override
  String get placeSave => 'সংরক্ষণ করুন';

  @override
  String placeSavedNew(String name) {
    return '$name ম্যাপে যোগ হয়েছে';
  }

  @override
  String get placeSaved => 'সংরক্ষিত হয়েছে';

  @override
  String get placeGone => 'এই জায়গাটি আর ম্যাপে নেই।';

  @override
  String get placeAddedByMe => 'আপনি এই জায়গাটি যোগ করেছেন';

  @override
  String placeAddedBy(String name) {
    return 'যোগ করেছেন $name';
  }

  @override
  String get placeWaitingToSend => 'ফোনে সংরক্ষিত; ইন্টারনেট পেলে পাঠানো হবে।';

  @override
  String get placeMoveQueued =>
      'আপনার সরানোর অনুরোধ সংরক্ষিত, ইন্টারনেট পেলে পাঠানো হবে। অফিস অনুমোদন না দেওয়া পর্যন্ত মার্কার আগের জায়গায় থাকবে।';

  @override
  String placeMovePending(String name) {
    return '$name সরাতে বলেছেন; অফিসের অনুমোদনের অপেক্ষায়।';
  }

  @override
  String get placeMoveApproved => 'অফিস অনুরোধ মতো সরিয়েছে।';

  @override
  String placeMoveRejected(String reason) {
    return 'অফিস সরায়নি: $reason';
  }

  @override
  String get placeEdit => 'সম্পাদনা';

  @override
  String get placeRequestMove => 'সরাতে বলুন';

  @override
  String placeUpdatedAt(String at) {
    return 'শেষ পরিবর্তন $at';
  }

  @override
  String get placeErrMovePending => 'অন্য কেউ আগেই সরাতে বলেছেন।';

  @override
  String get placeErrMoveTooShort => 'নতুন জায়গা প্রায় আগের জায়গাতেই।';

  @override
  String get placeErrOutside => 'এই জায়গাটি বাংলাদেশের বাইরে।';

  @override
  String get placeErrNotOwner =>
      'যিনি যোগ করেছেন বা অফিস ছাড়া কেউ বদলাতে পারবেন না।';

  @override
  String get placeErrGeneric => 'সার্ভার এই পরিবর্তন গ্রহণ করেনি।';

  @override
  String placeMoveTitle(String name) {
    return '$name সরান';
  }

  @override
  String get placeMoveHint => 'পিনটি সঠিক জায়গায় না বসা পর্যন্ত ম্যাপ সরান।';

  @override
  String placeMoveDistance(String n) {
    return 'এখনকার জায়গা থেকে $n মিটার';
  }

  @override
  String get placeMoveReason => 'কেন? (ইচ্ছা হলে)';

  @override
  String get placeMoveSent => 'অফিসে পাঠানো হয়েছে। অনুমোদন দিলে মার্কার সরবে।';

  @override
  String get placeMoveDragFirst => 'আগে ম্যাপ সরান';

  @override
  String get placeMoveSend => 'অফিসে পাঠান';

  @override
  String get placeMoveNow => 'সরান';

  @override
  String get placeMoveNowHint =>
      'পিনটি সঠিক জায়গায় না বসা পর্যন্ত ম্যাপ সরান। সংরক্ষণ করলেই মার্কার সরে যাবে, ইন্টারনেট না থাকলেও।';

  @override
  String get placeMoveNowSave => 'এখানে সরান';

  @override
  String get placeMovedNow =>
      'সরানো হয়েছে। ইন্টারনেট পেলে সার্ভারে পাঠানো হবে।';

  @override
  String get syncEntityPlace => 'ম্যাপের জায়গা';

  @override
  String placeProblem(String name, String reason) {
    return '$name: $reason';
  }

  @override
  String get placeProblemMoveBack =>
      'সরানো গ্রহণ করা হয়নি, তাই মার্কার সার্ভারের জায়গায় ফিরে গেছে।';

  @override
  String get placeErrMoveNeedsManage => 'সরাসরি জায়গা সরাতে পারে শুধু অফিস।';

  @override
  String get filterInstallment => 'কিস্তি';

  @override
  String get filterCredit => 'বাকি বিক্রি';

  @override
  String get kindInstallment => 'কিস্তি';

  @override
  String get kindCredit => 'বাকি';

  @override
  String kindInstallmentCount(String n) {
    return '$n কিস্তি';
  }

  @override
  String kindCreditCount(String n) {
    return '$n বাকি';
  }

  @override
  String kindLabelA11y(String kinds) {
    return 'খোলা ইনভয়েস: $kinds';
  }

  @override
  String monthVisitWho(String name) {
    return 'ভিজিট: $name';
  }

  @override
  String get monthToday => 'আজ';

  @override
  String monthPaidAmount(String amount) {
    return 'পরিশোধ: $amount';
  }

  @override
  String monthPromiseAmount(String amount) {
    return 'Promise: $amount';
  }

  @override
  String promisedBy(String name) {
    return 'Promise নিয়েছেন: $name';
  }

  @override
  String get kindCash => 'নগদ';

  @override
  String kindCashCount(String n) {
    return '$n নগদ';
  }

  @override
  String get planCashSale => 'নগদ বিক্রি';

  @override
  String get monthOffice => 'অফিস';

  @override
  String monthMore(String n) {
    return '+$n';
  }

  @override
  String get mediaQueueHint =>
      'ছবিগুলো অন্য কাজ থেকে আলাদাভাবে নিজে থেকেই সার্ভারে যায়। সার্ভার ছবি না পাওয়া পর্যন্ত এই ফোন থেকে কিছু মোছা হয় না।';

  @override
  String get mediaStuckHint =>
      'এই ছবিগুলো বারবার পাঠানো যাচ্ছে না। ফোন নিজে থেকেই আবার চেষ্টা করছে; এখনই পাঠাতে ‘আবার চেষ্টা করুন’ চাপুন। সার্ভার ছবি না পাওয়া পর্যন্ত এই ফোন থেকে কিছু মোছা হয় না।';

  @override
  String get mediaKindSelfie => 'হাজিরার ছবি';

  @override
  String get mediaKindVisit => 'ভিজিটের ছবি';

  @override
  String get mediaKindSlip => 'জমার স্লিপ';

  @override
  String get mediaKindPin => 'পিনের ছবি';

  @override
  String get mediaKindOther => 'ছবি';

  @override
  String get mediaStateWaiting => 'আপলোডের অপেক্ষায়';

  @override
  String mediaStateFailed(String reason) {
    return 'এখনো আপলোড হয়নি: $reason';
  }

  @override
  String mediaNextTry(String tries, String time) {
    return '$tries বার চেষ্টা হয়েছে · $time-এ আবার চেষ্টা করবে';
  }

  @override
  String get mediaRetryAll => 'সব এখন আপলোড করুন';

  @override
  String get mediaReasonNetwork => 'সার্ভারের সাথে সংযোগ নেই';

  @override
  String get mediaReasonTimeout => 'নেটওয়ার্ক খুব ধীর ছিল';

  @override
  String get mediaReasonMissing => 'ছবির ফাইল এই ফোনে আর নেই';

  @override
  String get mediaReasonDeleted => 'অফিস সার্ভার থেকে এই ছবি মুছে ফেলেছে';

  @override
  String get mediaReasonInvalid => 'সার্ভার ছবির তথ্য গ্রহণ করেনি';

  @override
  String get mediaReasonSignature => 'আপলোড লিংক গ্রহণ হয়নি বা মেয়াদ শেষ';

  @override
  String get mediaReasonNotUploaded => 'সার্ভার ছবিটি পায়নি';

  @override
  String get mediaReasonServer => 'সার্ভার এখন উত্তর দিচ্ছে না';

  @override
  String mediaReasonCode(String code) {
    return 'সার্ভারের উত্তর: $code';
  }

  @override
  String mediaStepPresign(String reason) {
    return '$reason (আপলোড লিংক নেওয়ার সময়)';
  }

  @override
  String mediaStepUpload(String reason) {
    return '$reason (ছবি পাঠানোর সময়)';
  }

  @override
  String mediaStepConfirm(String reason) {
    return '$reason (নিশ্চিত করার সময়)';
  }

  @override
  String get attNotRequired =>
      'আপনার অ্যাকাউন্টে হাজিরা দিতে হয় না। এখানে কিছু করার নেই।';

  @override
  String get leaderboardMeSubtitle => 'এই মাসে কে সবচেয়ে বেশি আদায় করেছেন';

  @override
  String get promiseFollowUpAction => 'নতুন promise (ফলো-আপ)';

  @override
  String promiseFollowUpOf(String amount, String date) {
    return '$date তারিখের $amount এর ভাঙা promise-এর ফলো-আপ';
  }

  @override
  String promiseAttempt(String n) {
    return 'চেষ্টা $n';
  }

  @override
  String get todayBrokenTitle => 'ভাঙা promise: ফলো-আপ করুন';

  @override
  String todayBrokenRow(String amount, String date) {
    return '$amount · $date তারিখে দেওয়ার কথা ছিল';
  }

  @override
  String get prospectsTitle => 'সম্ভাব্য গ্রাহক';

  @override
  String get prospectsMeSubtitle =>
      'যারা কিনতে পারেন: লিখে রাখুন, অফিস যোগাযোগ করবে';

  @override
  String get prospectAdd => 'যোগ করুন';

  @override
  String get prospectsEmpty => 'এখনো কোনো সম্ভাব্য গ্রাহক নেই';

  @override
  String get prospectsEmptyBody =>
      'কেউ কিনতে পারেন মনে হলে এখানে যোগ করুন, ইন্টারনেট ছাড়াও।';

  @override
  String get prospectStatusNew => 'নতুন';

  @override
  String get prospectStatusContacted => 'যোগাযোগ হয়েছে';

  @override
  String get prospectStatusConverted => 'গ্রাহক হয়েছেন';

  @override
  String get prospectStatusClosed => 'বাদ দেওয়া হয়েছে';

  @override
  String get prospectByMe => 'আপনি';

  @override
  String prospectAddedBy(String name, String time) {
    return 'যোগ করেছেন $name · $time';
  }

  @override
  String get prospectHasLocation => 'জায়গা সংরক্ষিত';

  @override
  String get prospectWaiting => 'পাঠানোর অপেক্ষায়';

  @override
  String prospectRefused(String code) {
    return 'সার্ভার গ্রহণ করেনি: $code';
  }

  @override
  String get prospectEdit => 'পরিবর্তন';

  @override
  String get prospectNewTitle => 'নতুন সম্ভাব্য গ্রাহক';

  @override
  String get prospectEditTitle => 'সম্ভাব্য গ্রাহক পরিবর্তন';

  @override
  String get prospectName => 'নাম';

  @override
  String get prospectPhone => 'মোবাইল নম্বর';

  @override
  String get prospectPhoneMore => 'আরেকটি মোবাইল নম্বর (ঐচ্ছিক)';

  @override
  String get prospectAddPhone => 'নম্বর যোগ করুন';

  @override
  String get prospectAddress => 'ঠিকানা (ঐচ্ছিক)';

  @override
  String get prospectNote => 'নোট (ঐচ্ছিক)';

  @override
  String get prospectLocation => 'এখন যেখানে আছি তা সংরক্ষণ';

  @override
  String get prospectLocationHint => 'শুধু যদি এখন তাঁর কাছে থাকেন';

  @override
  String get prospectLocationOffDuty => 'ডিউটিতে থাকলেই শুধু জায়গা নেওয়া হয়';

  @override
  String get prospectSaved => 'সংরক্ষিত। ইন্টারনেট পেলে অফিসে যাবে।';

  @override
  String get prospectOfflineHint =>
      'ইন্টারনেট ছাড়াও চলে। পাঠানোর আগ পর্যন্ত পরিবর্তন করা যায়।';

  @override
  String get prospectErrName => 'একটি নাম লিখুন';

  @override
  String get prospectErrNameLong => 'নাম খুব বড় (সর্বোচ্চ ১২০ অক্ষর)';

  @override
  String get prospectErrPhone => 'অন্তত একটি মোবাইল নম্বর লিখুন';

  @override
  String get prospectErrPhoneInvalid =>
      'একটি মোবাইল নম্বর সঠিক নয় (01XXXXXXXXX)';

  @override
  String get prospectErrPhoneRepeated => 'একই নম্বর দুবার লেখা হয়েছে';

  @override
  String get prospectErrAddressLong => 'ঠিকানা খুব বড় (সর্বোচ্চ ৫০০ অক্ষর)';

  @override
  String get prospectErrNoteLong => 'নোট খুব বড় (সর্বোচ্চ ১০০০ অক্ষর)';

  @override
  String get prospectErrNotEditable =>
      'এটি পাঠানো হয়ে গেছে; এখন শুধু অফিস পরিবর্তন করতে পারে';

  @override
  String get prospectRefusedInvalid => 'সার্ভার নাম বা কোনো নম্বর গ্রহণ করেনি';

  @override
  String get prospectRefusedNotAllowed =>
      'আপনার অ্যাকাউন্টে সম্ভাব্য গ্রাহক যোগ করার অনুমতি নেই';

  @override
  String get requestsTitle => 'আমার অনুরোধ';

  @override
  String get requestsMeSubtitle => 'অফিসকে জানান, রিপোর্ট বা অনুরোধ করুন';

  @override
  String get requestNew => 'নতুন অনুরোধ';

  @override
  String get requestNewTitle => 'নতুন অনুরোধ / রিপোর্ট';

  @override
  String get requestDetailTitle => 'অনুরোধ';

  @override
  String get requestTypeLabel => 'কী ধরনের';

  @override
  String get requestTypeRequest => 'অনুরোধ';

  @override
  String get requestTypeReport => 'রিপোর্ট';

  @override
  String get requestTypeInform => 'জানানো';

  @override
  String get requestTypeComplaint => 'অভিযোগ';

  @override
  String get requestSendTo => 'কাকে পাঠাবেন';

  @override
  String get requestToAreaManager => 'এরিয়া ম্যানেজারকে';

  @override
  String get requestToAreaManagerHint => 'সাধারণ বিষয়';

  @override
  String get requestToSuperAdmin => 'সুপার অ্যাডমিনকে — খুব জরুরি';

  @override
  String get requestToSuperAdminHint => 'শুধু খুব জরুরি বিষয়ে';

  @override
  String get requestPriorityNormalShort => 'এরিয়া ম্যানেজার';

  @override
  String get requestPriorityImportantShort => 'সুপার অ্যাডমিন · খুব জরুরি';

  @override
  String get requestTitleField => 'বিষয়';

  @override
  String get requestDetailsField => 'বিস্তারিত';

  @override
  String get requestCustomer => 'গ্রাহক';

  @override
  String get requestCustomerRemove => 'গ্রাহক বাদ দিন';

  @override
  String get requestCustomerAction => 'অফিসকে জানান';

  @override
  String requestPhotos(String max) {
    return 'ছবি (ঐচ্ছিক, সর্বোচ্চ $maxটি)';
  }

  @override
  String get requestPhotosShort => 'ছবি';

  @override
  String get requestAddPhoto => 'ক্যামেরায় ছবি তুলুন';

  @override
  String get requestRemovePhoto => 'ছবি বাদ দিন';

  @override
  String get requestSend => 'পাঠান';

  @override
  String get requestSaved => 'সংরক্ষিত। নেট পেলে অফিসে যাবে।';

  @override
  String get requestOfflineHint =>
      'ইন্টারনেট ছাড়াও পাঠানো যায়: ফোনে রাখা হয়, নেট পেলে নিজে থেকেই যায়।';

  @override
  String get requestErrTitle => 'বিষয় লিখুন';

  @override
  String get requestErrTitleLong => 'বিষয় অনেক লম্বা (সর্বোচ্চ ১৬০ অক্ষর)';

  @override
  String get requestErrDetails => 'বিস্তারিত লিখুন';

  @override
  String get requestErrDetailsLong =>
      'বিস্তারিত অনেক লম্বা (সর্বোচ্চ ৪০০০ অক্ষর)';

  @override
  String get requestErrPhotos => 'সর্বোচ্চ ৫টি ছবি দেওয়া যায়';

  @override
  String get requestErrComment => 'মন্তব্য লিখুন';

  @override
  String get requestErrCommentLong =>
      'মন্তব্য অনেক লম্বা (সর্বোচ্চ ২০০০ অক্ষর)';

  @override
  String get requestErrNotOpen => 'এই অনুরোধে আর মন্তব্য করা যায় না';

  @override
  String requestRefused(String code) {
    return 'সার্ভার গ্রহণ করেনি: $code';
  }

  @override
  String get requestRefusedInvalid => 'সার্ভার বিষয় বা বিস্তারিত গ্রহণ করেনি';

  @override
  String get requestRefusedNotAllowed =>
      'আপনার অ্যাকাউন্ট থেকে অনুরোধ পাঠানো যায় না';

  @override
  String get requestFilterOpen => 'খোলা';

  @override
  String get requestFilterResolved => 'সমাধান হয়েছে';

  @override
  String get requestsAssignedToMe => 'আমাকে দেওয়া হয়েছে';

  @override
  String get requestsMine => 'আমার পাঠানো';

  @override
  String get requestsEmpty => 'কোনো অনুরোধ নেই';

  @override
  String get requestsEmptyBody =>
      'অফিসকে কিছু জানাতে বা চাইতে \"নতুন অনুরোধ\" চাপুন';

  @override
  String get requestStatusOpen => 'খোলা';

  @override
  String get requestStatusForwarded => 'পাঠানো হয়েছে';

  @override
  String get requestStatusAssigned => 'দায়িত্ব দেওয়া হয়েছে';

  @override
  String get requestStatusInProgress => 'কাজ চলছে';

  @override
  String get requestStatusResolved => 'সমাধান হয়েছে';

  @override
  String get requestStatusClosed => 'বন্ধ';

  @override
  String get requestStatusReopened => 'আবার খোলা';

  @override
  String get requestStatusQueued => 'পাঠানোর অপেক্ষায়';

  @override
  String get requestStatusRefused => 'গ্রহণ হয়নি';

  @override
  String requestFrom(String name) {
    return 'পাঠিয়েছেন $name';
  }

  @override
  String get requestNewsMark => 'নতুন আপডেট';

  @override
  String get requestHolder => 'এখন যার কাছে';

  @override
  String get requestSentBy => 'পাঠিয়েছেন';

  @override
  String get requestCreatedAt => 'পাঠানোর সময়';

  @override
  String get requestPhotosWaiting => 'ছবি আপলোডের অপেক্ষায়; তারপর অনুরোধ যাবে';

  @override
  String get requestTimeline => 'ইতিহাস';

  @override
  String get requestByMe => 'আমি';

  @override
  String get requestEventCreated => 'পাঠানো হয়েছে';

  @override
  String requestEventForwarded(String name) {
    return '$name-এর কাছে পাঠানো হয়েছে';
  }

  @override
  String get requestEventForwardedNoName => 'অন্য কারো কাছে পাঠানো হয়েছে';

  @override
  String requestEventAssigned(String name) {
    return 'দায়িত্ব দেওয়া হয়েছে: $name';
  }

  @override
  String get requestEventAssignedNoName => 'দায়িত্ব দেওয়া হয়েছে';

  @override
  String get requestEventComment => 'মন্তব্য';

  @override
  String get requestEventResolved => 'সমাধান হয়েছে';

  @override
  String get requestEventReopened => 'আবার খোলা হয়েছে';

  @override
  String get requestCommentHint => 'মন্তব্য লিখুন';

  @override
  String get requestCommentSend => 'মন্তব্য পাঠান';

  @override
  String get requestCommentSaved => 'মন্তব্য সংরক্ষিত। নেট পেলে যাবে।';

  @override
  String get requestCommentPending => 'পাঠানোর অপেক্ষায়';

  @override
  String get requestCommentFailed => 'সার্ভার মন্তব্যটি গ্রহণ করেনি';

  @override
  String get requestClosedNoComment =>
      'এটি বন্ধ করা হয়েছে। মন্তব্য করতে আগে আবার খুলুন।';

  @override
  String alertRequestChanged(String title) {
    return 'আপনার অনুরোধে আপডেট: $title';
  }

  @override
  String alertRequestAssigned(String title) {
    return 'আপনাকে দেওয়া হয়েছে: $title';
  }

  @override
  String alertRequestResolved(String title) {
    return 'সমাধান হয়েছে: $title';
  }

  @override
  String alertRequestComment(String title) {
    return 'নতুন মন্তব্য: $title';
  }

  @override
  String get requestQueueAreaManager => 'এরিয়া ম্যানেজার';

  @override
  String get requestQueueSuperAdmin => 'সুপার অ্যাডমিন';

  @override
  String requestEventStatusChanged(String status) {
    return 'অবস্থা বদলেছে: $status';
  }

  @override
  String get requestEventClosed => 'বন্ধ করা হয়েছে';

  @override
  String get requestResolution => 'সমাধানের কথা';

  @override
  String get requestReopen => 'আবার খুলুন';

  @override
  String get requestReopenTitle => 'অনুরোধ আবার খুলবেন?';

  @override
  String get requestReopenBody =>
      'কেন আবার খুলছেন লিখুন। এর জন্য ইন্টারনেট লাগবে।';

  @override
  String get requestReopenNoteHint => 'কারণ';

  @override
  String get requestReopenDone => 'আবার খোলা হয়েছে';

  @override
  String get requestReopenOffline =>
      'ইন্টারনেট নেই। নেট পেলে আবার চেষ্টা করুন।';

  @override
  String requestReopenFailed(String code) {
    return 'আবার খোলা যায়নি: $code';
  }

  @override
  String get requestErrNote => 'কারণ লিখুন';

  @override
  String get requestErrNoteLong => 'কারণ অনেক লম্বা (সর্বোচ্চ ১০০০ অক্ষর)';

  @override
  String get tagKindAbsconded => 'পলাতক';

  @override
  String get tagKindLegal => 'আইনি ব্যবস্থা';

  @override
  String get tagKindRefused => 'দিতে অস্বীকার';

  @override
  String get tagKindOther => 'খারাপ ট্যাগ';

  @override
  String get tagKindFraud => 'প্রতারণার সন্দেহ';

  @override
  String get tagKindBrokenPromise => 'বারবার কথা রাখেননি';

  @override
  String get tagKindPlanEnded => 'দীর্ঘদিন বকেয়া';

  @override
  String tagA11y(String kind) {
    return 'খারাপ ট্যাগ: $kind';
  }

  @override
  String tagVisitA11y(String kind) {
    return 'শেষ ভিজিটে $kind';
  }

  @override
  String get tagRowPreview => 'গ্রাহকের সারিতে এভাবে দেখাবে';

  @override
  String get tagWatchPreview =>
      'নজরে রাখার চিহ্ন: তালিকায় শুধু \"চিহ্নিত\" দেখাবে, রঙিন ফ্রেম নয়।';

  @override
  String detailRunawayVisit(String when) {
    return 'শেষ ভিজিটে পলাতক লেখা হয়েছে · $when';
  }

  @override
  String get homeFilterBroken => 'ভাঙা promise';

  @override
  String get homeFilterEmpty => 'এই তালিকায় কেউ নেই';

  @override
  String get homeFilterEmptyBody => 'অন্য তালিকা দেখতে উপরের একটি বেছে নিন।';

  @override
  String get homeFilterShowAll => 'সব দেখুন';

  @override
  String get homeFiltersA11y => 'কাজের তালিকার ফিল্টার';

  @override
  String get quickCash => 'হাতে নগদ';

  @override
  String get quickActionsA11y => 'শর্টকাট';

  @override
  String quickBadgeA11y(String label, String count) {
    return '$label: $countটি অপেক্ষায়';
  }

  @override
  String get settingsSectionAccount => 'অ্যাকাউন্ট';

  @override
  String get settingsSectionWork => 'কাজ';

  @override
  String get settingsSectionLocation => 'লোকেশন ও ব্যাটারি';

  @override
  String get settingsSectionDisplay => 'ভাষা ও প্রদর্শন';

  @override
  String get settingsSectionPrivacy => 'গোপনীয়তা';

  @override
  String get settingsSectionAbout => 'সাহায্য ও অ্যাপ সম্পর্কে';

  @override
  String get roleFieldStaff => 'ফিল্ড স্টাফ';

  @override
  String get roleBranchManager => 'শাখা ম্যানেজার';

  @override
  String get roleAreaManager => 'এরিয়া ম্যানেজার';

  @override
  String get roleSuperAdmin => 'সুপার অ্যাডমিন';

  @override
  String get roleViewer => 'ভিউয়ার';

  @override
  String get settingsLogoutHint => 'আগে সব কাজ সিঙ্ক হতে হবে';

  @override
  String get settingsSyncHint => 'পাঠানোর অবস্থা';

  @override
  String get settingsTrackingHint => 'শুধু ডিউটির সময়';

  @override
  String get settingsTrackingOn => 'চালু';

  @override
  String get settingsTrackingOff => 'বন্ধ';

  @override
  String get settingsTrackingProblem => 'সমস্যা আছে';

  @override
  String get settingsBatteryGuideHint => 'আপনার ফোনের জন্য ধাপগুলো';

  @override
  String get settingsLanguageHint => 'অ্যাপের লেখার ভাষা';

  @override
  String get settingsDigitsHint => 'অঙ্কের ধরন';

  @override
  String get settingsThemeHint => 'আলো বা অন্ধকার পর্দা';

  @override
  String get settingsHighContrastTitle => 'হাই কনট্রাস্ট';

  @override
  String get settingsHighContrastHint => 'রোদে পড়তে সুবিধা';

  @override
  String get settingsDeviceTitle => 'ডিভাইস আইডি';

  @override
  String get settingsDeviceHint => 'অফিস চাইলে জানান';

  @override
  String get settingsServerTitle => 'সার্ভার';

  @override
  String get settingsServerHint => 'অ্যাপ যে সার্ভারে কাজ পাঠায়';

  @override
  String get settingsServerLive => 'লাইভ';

  @override
  String get settingsServerDemo => 'ডেমো';

  @override
  String get settingsMeHint => 'ভাষা, থিম, লোকেশন, গোপনীয়তা';

  @override
  String get settingsCalendarHint => 'ছুটি ও ডিউটির সময়';

  @override
  String get statusReturned => 'ফেরত';

  @override
  String get returnedCustomerMark => 'ফেরত পণ্যের customer';

  @override
  String get returnedCustomerOnlyA11y =>
      'ফেরত পণ্যের customer, সব চালান ফেরত, খোলা যাবে না';

  @override
  String get returnedInvoicesTitle => 'ফেরত চালান';

  @override
  String get returnedInvoicesNote =>
      'ইআরপি-তে ফেরত। কোনো হিসাবে ধরা হয় না, আদায়ও নেওয়া যায় না।';

  @override
  String get returnedInvoiceNoPayments => 'এই চালানে কোনো জমা নেই';

  @override
  String returnedPaymentsTitle(String count) {
    return 'জমা ($countটি)';
  }

  @override
  String get returnedPaymentMark => 'ফেরত চালানের জমা · হিসাবে ধরা হয় না';

  @override
  String get lateSmall => 'ছোট late';

  @override
  String get lateBig => 'বড় late';

  @override
  String get lateHalfDay => 'অর্ধেক duty';

  @override
  String lateToday(String time) {
    return 'আজ $time late';
  }

  @override
  String lateTodayHalf(String time) {
    return 'আজ $time late · অর্ধেক duty';
  }

  @override
  String lateDay(String time) {
    return '$time late';
  }

  @override
  String lateDayHalf(String time) {
    return '$time late · অর্ধেক duty';
  }

  @override
  String get lateMakesAbsent => 'এই late-এ ১ দিন অনুপস্থিত ধরা হলো';

  @override
  String get lateSummaryTitle => 'এ মাসের late';

  @override
  String lateSmallProgress(String n, String per) {
    return 'ছোট late $n/$per';
  }

  @override
  String lateSmallCount(String n) {
    return 'ছোট late $n';
  }

  @override
  String lateBigProgress(String n, String per) {
    return 'বড় late $n/$per';
  }

  @override
  String lateDeduct(String days) {
    return 'কাটা যাবে $days দিন';
  }

  @override
  String get lateNoneThisMonth => 'এ মাসে কোনো late নেই';

  @override
  String lateTotals(String small, String big) {
    return 'ছোট late মোট $small দিন · বড় late মোট $big দিন';
  }

  @override
  String lateRuleGrace(String grace) {
    return '$grace পর্যন্ত late নয়';
  }

  @override
  String lateRuleSmall(String big, String n) {
    return '$big-এর কম late: প্রতি $nটিতে ১ দিন অনুপস্থিত';
  }

  @override
  String lateRuleSmallOff(String big) {
    return '$big-এর কম late: দিন কাটা যায় না';
  }

  @override
  String lateRuleAll(String n) {
    return 'late: প্রতি $nটিতে ১ দিন অনুপস্থিত';
  }

  @override
  String get lateRuleAllOff => 'late-এ দিন কাটা যায় না';

  @override
  String lateRuleBig(String big) {
    return '$big বা বেশি late: সেদিন অর্ধেক duty (½ দিন কাটা)';
  }

  @override
  String get lateRuleReset => 'প্রতি মাসে নতুন করে গোনা';

  @override
  String get attMonthTitle => 'মাসের হাজিরা';

  @override
  String get monthOpen => 'মাসের হিসাব';

  @override
  String get monthPrev => 'আগের মাস';

  @override
  String get monthNext => 'পরের মাস';

  @override
  String get monthNoDays => 'এ মাসের কোনো দিন এই ফোনে নেই';

  @override
  String get monthEstimate =>
      'অফলাইন: এই ফোনের দিনগুলো থেকে হিসাব। নেট এলে সার্ভারের হিসাব আসবে।';

  @override
  String monthSavedAt(String time) {
    return 'সংরক্ষিত হিসাব · $time';
  }

  @override
  String get marksPaidEarlier => 'আগে দেওয়া, এই promise-এর জন্য নয়';

  @override
  String get marksPromiseBroken => 'শেষ promise ভেঙেছে';

  @override
  String get marksPromisePartial => 'শেষ promise আংশিক রেখেছেন';

  @override
  String promiseMarkBroken(String days) {
    return 'ভেঙেছে · $days';
  }

  @override
  String promiseMarkBrokenTimes(String n, String days) {
    return 'ভেঙেছে ×$n · $days';
  }

  @override
  String promiseMarkPartial(String paid, String total, String days) {
    return 'আংশিক $paid/$total · $days';
  }

  @override
  String promiseMarkPaidOpen(String date) {
    return 'পরিশোধ · promise খোলা $date';
  }

  @override
  String get promiseMarkPaidOpenNoDate => 'পরিশোধ · promise খোলা';

  @override
  String promiseMarkAgain(String date) {
    return 'আবার promise $date';
  }

  @override
  String get promiseMarkAgainNoDate => 'আবার promise';

  @override
  String promiseMarkOpen(String date) {
    return 'promise $date';
  }

  @override
  String get promiseMarkOpenNoDate => 'promise খোলা';

  @override
  String get homeKpiBroken => 'ভাঙা promise';

  @override
  String get quickPromises => 'Promise';

  @override
  String get promiseScreenTitle => 'Promise';

  @override
  String get promiseTabBroken => 'ভাঙা';

  @override
  String get promiseTabToday => 'আজ';

  @override
  String get promiseTabUpcoming => 'আসছে';

  @override
  String get promiseTabAll => 'সব';

  @override
  String promiseTabA11y(String tab, String count) {
    return '$tab: $countটি';
  }

  @override
  String get promiseTabEmpty => 'এখানে কোনো promise নেই';

  @override
  String get promiseBrokenEmpty => 'কোনো ভাঙা promise নেই';

  @override
  String get promiseBrokenEmptyBody =>
      'সবাই promise রেখেছেন, বা পরে টাকা দিয়েছেন।';

  @override
  String get promiseResolvedKept => 'promise রেখেছেন';

  @override
  String get promiseResolvedPaid => 'promise ভাঙার পরে টাকা দিয়েছেন';

  @override
  String promiseForDate(String date) {
    return '$date তারিখের';
  }

  @override
  String get promiseHistoryTitle => 'Promise-এর ইতিহাস';

  @override
  String get promiseHistorySeeAll => 'সব দেখুন';

  @override
  String get promiseHistoryEmpty => 'এখনো কোনো promise নেই';

  @override
  String promiseHistoryRow(String amount, String date) {
    return '$date তারিখে $amount';
  }

  @override
  String promiseHistoryMadeOn(String date) {
    return 'নেওয়া $date';
  }

  @override
  String promiseHistoryPaidTowards(String paid, String total) {
    return 'দিয়েছেন $total-এর $paid';
  }

  @override
  String get promiseHistoryOffline =>
      'ইন্টারনেট নেই: এই ফোনে যা আছে তা দেখানো হচ্ছে। পুরো ইতিহাস আনতে নিচে টানুন।';

  @override
  String get promiseHistoryNotFound =>
      'সার্ভারে এই গ্রাহক আপনার তালিকায় নেই। এই ফোনে যা আছে তা দেখানো হচ্ছে।';

  @override
  String get promiseHistoryFailed =>
      'পুরো ইতিহাস আনা যায়নি। এই ফোনে যা আছে তা দেখানো হচ্ছে।';

  @override
  String get promiseHistoryMore => 'আরও দেখুন';

  @override
  String get promiseMonthNone => 'এই মাসে কোনো promise নেই';

  @override
  String promiseMonthMade(String n) {
    return 'এই মাসে $n promise';
  }

  @override
  String promiseMonthKept(String n) {
    return '$n রেখেছেন';
  }

  @override
  String promiseMonthBroken(String n) {
    return '$n ভাঙা';
  }

  @override
  String promiseMonthPartial(String n) {
    return '$n আংশিক';
  }

  @override
  String get erpAgeJustNow => 'এইমাত্র';

  @override
  String erpAgeMinutes(String n) {
    return '$n মিনিট আগে';
  }

  @override
  String erpAgeHours(String n) {
    return '$n ঘণ্টা আগে';
  }

  @override
  String erpAgeDays(String n) {
    return '$n দিন আগে';
  }

  @override
  String freshPullUpdated(String age) {
    return 'ERP থেকে আপডেট হয়েছে · $age';
  }

  @override
  String get freshPullPartial =>
      'ERP থেকে কিছু আপডেট হয়েছে, বাকিটা পরের সিঙ্কে আসবে';

  @override
  String freshPullRecent(String age) {
    return 'ERP-র তথ্য হালনাগাদ আছে · আপডেট $age';
  }

  @override
  String freshPullBusy(String age) {
    return 'ERP আপডেট চলছে, শেষ আপডেট $age';
  }

  @override
  String freshPullErpDown(String age) {
    return 'ERP সাড়া দেয়নি, শেষ আপডেট $age';
  }

  @override
  String get freshPullErpDownNoTime =>
      'ERP সাড়া দেয়নি। অফিসের সর্বশেষ তথ্য দেখানো হচ্ছে।';

  @override
  String get freshPullSynced => 'সার্ভারের সাথে সিঙ্ক হয়েছে';

  @override
  String get freshPullOffline => 'ইন্টারনেট নেই। ফোনে রাখা তথ্য দেখানো হচ্ছে।';

  @override
  String freshPullFailed(String code) {
    return 'সিঙ্ক হয়নি। ফোনে রাখা তথ্য দেখানো হচ্ছে। কোড: $code';
  }

  @override
  String homeErpUpdated(String age) {
    return 'ERP আপডেট $age';
  }

  @override
  String homeErpUpdatedLabel(String age) {
    return 'ERP থেকে শেষ আপডেট: $age';
  }

  @override
  String customerFreshErp(String age) {
    return 'ERP থেকে · $age';
  }

  @override
  String customerFreshNotInErp(String age) {
    return 'ERP-তে পাওয়া যায়নি, শেষ আপডেট $age';
  }

  @override
  String get locationGateDutyTitle => 'ডিউটির জন্য লোকেশন দরকার';

  @override
  String get locationGateDutyBody =>
      'আপনার কাজ লোকেশনসহ রেকর্ড হয়, অ্যাপ বন্ধ থাকলেও। নিচের ধাপগুলো করুন; অ্যাপ নিজেই আবার খুলবে।';

  @override
  String get locationGateStepPermission => '১. লোকেশনের অনুমতি দিন';

  @override
  String get locationGateStepPermissionHint =>
      'বোতাম চাপুন এবং \"অ্যাপ ব্যবহারের সময়\" বেছে নিন।';

  @override
  String get locationGateStepAlways => '২. \"সবসময় অনুমতি দিন\" বেছে নিন';

  @override
  String get locationGateStepAlwaysHint =>
      'যে স্ক্রিন খুলবে সেখানে: অনুমতি → লোকেশন → \"সবসময় অনুমতি দিন\"। তারপর অ্যাপে ফিরে আসুন।';

  @override
  String get locationGateStepGps => '৩. GPS চালু করুন';

  @override
  String get locationGateStepGpsHint =>
      'বোতাম চাপুন, তারপর যে বক্স আসবে সেখানে \"OK\" চাপুন।';

  @override
  String get locationGateAllowAlways => 'সবসময় অনুমতি দিন';

  @override
  String get locationGateStepDone => 'হয়ে গেছে';

  @override
  String get locationGateStepTodo => 'এখনও বাকি';

  @override
  String get actionLocationTitle => 'লোকেশন দরকার';

  @override
  String get actionLocationOff => 'GPS বন্ধ। চালু করে আবার সেভ করুন।';

  @override
  String get actionLocationPermission =>
      'অ্যাপের লোকেশন ব্যবহারের অনুমতি নেই। অনুমতি দিয়ে আবার সেভ করুন।';

  @override
  String get actionLocationNoFix =>
      'আপনার লোকেশন এখনও পাওয়া যায়নি। খোলা জায়গায় একটু দাঁড়িয়ে আবার সেভ করুন।';

  @override
  String get prospectLocationRequired =>
      'এর সাথে আপনার লোকেশন সেভ হবে (অফিসের নিয়ম)।';

  @override
  String get trackingAlertGpsOffTitle => 'GPS বন্ধ — এখনই চালু করুন';

  @override
  String get trackingAlertGpsOffBody =>
      'আপনি ডিউটিতে আছেন: লোকেশন দরকার। চাপ দিয়ে চালু করুন।';

  @override
  String get trackingAlertLostTitle => 'আপনার লোকেশন যাচ্ছে না — অ্যাপ খুলুন';

  @override
  String get trackingAlertLostBody => 'অ্যাপটি একবার খুলুন, লোকেশন আবার যাবে।';

  @override
  String get trackingAlertChannel => 'লোকেশন সতর্কতা';

  @override
  String get pushChannelPromises => 'Promise-এর রিমাইন্ডার';

  @override
  String get pushChannelGeneral => 'বার্তা ও নোটিশ';

  @override
  String get hrAttendanceTitle => 'আমার হাজিরা (ERP)';

  @override
  String get hrOffDayTitle => 'আমার weekly off';

  @override
  String get hrPayslipTitle => 'আমার বেতন';

  @override
  String get hrAdvanceTitle => 'আমার অগ্রিম';

  @override
  String get hrTargetTitle => 'আমার target';

  @override
  String get hrSettingsTitle => 'অফিসের হিসাব (ERP)';

  @override
  String get hrMeSubtitle => 'হাজিরা, বেতন, অগ্রিম, target';

  @override
  String get hrSourceErp => 'ERP অনুযায়ী';

  @override
  String get hrSourceLocal => 'অ্যাপের হিসাব';

  @override
  String hrStale(String at) {
    return 'ERP-এর শেষ তথ্য · $at';
  }

  @override
  String hrSavedAt(String at) {
    return 'ফোনে সেভ · $at';
  }

  @override
  String get hrLocked => 'বেতন চূড়ান্ত';

  @override
  String get hrReasonSyncOff => 'ERP যোগ হয়নি';

  @override
  String get hrReasonNotLinked => 'employee জোড়া নেই';

  @override
  String get hrReasonErpHrOff => 'ERP-তে HR বন্ধ';

  @override
  String get hrReasonErpDown => 'ERP সাড়া দেয়নি';

  @override
  String get hrReasonUnknown => 'কারণ জানা নেই';

  @override
  String get hrOffline => 'অফলাইন — নেট এলে আবার দেখুন';

  @override
  String get hrOfflineShowingSaved => 'অফলাইন: ফোনে সেভ করা তথ্য দেখছেন।';

  @override
  String get hrFeatureOff => 'অফিস এখনও ERP-এর হিসাব চালু করেনি।';

  @override
  String get hrNotLinked => 'ERP এ আপনার employee জোড়া নেই, office এ জানান';

  @override
  String get hrNotLinkedBody =>
      'অফিস জোড়া দিলে এখানে আপনার হাজিরা, বেতন আর target দেখতে পাবেন।';

  @override
  String get hrErpDown => 'ERP এখন সাড়া দিচ্ছে না।';

  @override
  String get hrMonthSummaryTitle => 'মাসের হিসাব';

  @override
  String get hrNoSummary => 'এ মাসের হিসাব এখনও আসেনি।';

  @override
  String get hrNoDays => 'এ মাসের কোনো দিন নেই';

  @override
  String hrDays(String days) {
    return '$days দিন';
  }

  @override
  String get hrPayableDays => 'পাওয়া যাবে';

  @override
  String get hrDeductionDays => 'কাটা যাবে';

  @override
  String get hrPresentDays => 'উপস্থিত';

  @override
  String get hrAbsentDays => 'অনুপস্থিত';

  @override
  String get hrHalfDays => 'অর্ধেক duty';

  @override
  String get hrLates => 'late';

  @override
  String hrLateCounts(String small, String big) {
    return 'ছোট $small · বড় $big';
  }

  @override
  String get hrOffDayDuties => 'off-day duty';

  @override
  String hrOffDayDutyWithPay(String days, String money) {
    return '$days দিন · $money';
  }

  @override
  String get hrOvertime => 'overtime';

  @override
  String hrOvertimeOf(String dur) {
    return 'overtime $dur';
  }

  @override
  String get hrOffDaysLabel => 'ছুটি';

  @override
  String hrOffsAndHolidays(String offs, String holidays) {
    return 'weekly off $offs · ছুটি $holidays';
  }

  @override
  String get hrPendingDays => 'অপেক্ষায়';

  @override
  String get hrHalfDay => 'অর্ধেক duty';

  @override
  String get hrOffDayDutyBadge => 'off-day duty';

  @override
  String hrDayLate(String dur) {
    return '$dur late';
  }

  @override
  String get hrCorrected => 'অফিস ঠিক করেছে';

  @override
  String hrCorrectedBy(String reason) {
    return 'অফিস ঠিক করেছে: $reason';
  }

  @override
  String get hrStatusPresent => 'উপস্থিত';

  @override
  String get hrStatusHalfDay => 'অর্ধেক duty';

  @override
  String get hrStatusAbsent => 'অনুপস্থিত';

  @override
  String get hrStatusHoliday => 'ছুটির দিন';

  @override
  String get hrStatusWeeklyOff => 'weekly off';

  @override
  String get hrStatusOffDayDuty => 'off-day duty';

  @override
  String get hrStatusPending => 'অপেক্ষায়';

  @override
  String get hrStatusNotEmployed => 'চাকরিতে ছিলেন না';

  @override
  String get hrRulesTitle => 'নিয়ম';

  @override
  String get hrRulePerDay => 'এক দিনের বেতন = মাসের মোট বেতন ÷ ৩০';

  @override
  String get hrRuleAbsent => 'এক দিন অনুপস্থিত = এক দিনের বেতন কাটা';

  @override
  String get hrRuleBigLate => 'বড় late = অর্ধেক duty (আধ দিনের বেতন কাটা)';

  @override
  String get hrRuleSmallLate => '৩টি ছোট late = এক দিনের বেতন কাটা';

  @override
  String get hrRuleOffDayDuty =>
      'weekly off-এ বিকাল ৪টার আগে হাজিরা দিলে off-day duty: ৩০০ টাকা (বা আপনার নিজের rate)';

  @override
  String hrRuleOffDayDutyPaid(String money) {
    return 'weekly off-এ বিকাল ৪টার আগে হাজিরা দিলে off-day duty; এ মাসে $money';
  }

  @override
  String get hrRuleOvertime => 'off day-তে রাত ৯টার পরে overtime গোনা হয়';

  @override
  String get hrOffDayDutyHint => '৪টার আগে হাজিরা দিলে ৩০০ টাকা off-day duty';

  @override
  String get hrOffDayChooseWork => 'কাজ করব';

  @override
  String get hrOffDayChooseOff => 'ছুটি থাকব';

  @override
  String get hrOffDayWillWork => 'কাজ করবেন';

  @override
  String get hrOffDayWillRest => 'ছুটি';

  @override
  String get hrOffDayWindowOpen => 'দুপুর ১২টা পর্যন্ত বাছতে পারবেন';

  @override
  String hrOffDayTimeLeft(String dur) {
    return 'আর $dur বাকি';
  }

  @override
  String hrOffDayOpensOn(String date) {
    return '$date থেকে বাছতে পারবেন';
  }

  @override
  String get hrOffDayWindowClosed => 'সময় শেষ — আর বদলানো যাবে না';

  @override
  String get hrOffDaySavedWork => 'লেখা হয়েছে: কাজ করবেন';

  @override
  String get hrOffDaySavedOff => 'লেখা হয়েছে: ছুটি থাকবেন';

  @override
  String get hrOffDayNeedsNet =>
      'এটি বদলাতে ইন্টারনেট দরকার। নেট এলে আবার চাপ দিন।';

  @override
  String get hrOffDayWindowRefused => 'সময় শেষ হয়ে গেছে, আর বদলানো যাবে না।';

  @override
  String get hrOffDayErpRefused => 'অফিসের হিসাব এটি নেয়নি। শাখা অফিসে জানান।';

  @override
  String get hrOffDayOfflineBanner =>
      'অফলাইন: ফোনে সেভ করা তালিকা। বাছতে নেট দরকার।';

  @override
  String get hrNoOffDays => 'আসছে কোনো weekly off নেই';

  @override
  String get hrNoOffDaysBody => 'এ মাসে আর কোনো ছুটির দিন বাকি নেই।';

  @override
  String hrHolidayOn(String weekday) {
    return '$weekday · ছুটির দিন';
  }

  @override
  String hrOffDayCardTitle(String date) {
    return '$date-এ weekly off — কাজ করবেন?';
  }

  @override
  String get hrPayNet => 'হাতে পাবেন (net)';

  @override
  String get hrPayDraft => 'খসড়া';

  @override
  String get hrPayFinalized => 'চূড়ান্ত';

  @override
  String get hrPayDraftHint => 'অফিস এখনও চূড়ান্ত করেনি, বদলাতে পারে।';

  @override
  String get hrPayPaid => 'দেওয়া হয়েছে';

  @override
  String get hrPayUnpaid => 'বাকি';

  @override
  String get hrPayComponents => 'বেতনের অংশ';

  @override
  String get hrPayGross => 'মোট (gross)';

  @override
  String hrPayPerDay(String money) {
    return 'এক দিনের হিসাব $money (gross ÷ ৩০)';
  }

  @override
  String get hrPayBasic => 'মূল বেতন';

  @override
  String get hrPayHouseRent => 'বাড়ি ভাড়া';

  @override
  String get hrPayMedical => 'চিকিৎসা';

  @override
  String get hrPayTransport => 'যাতায়াত';

  @override
  String get hrPayMobile => 'মোবাইল';

  @override
  String get hrPayOther => 'অন্যান্য';

  @override
  String get hrPayDeductions => 'যা কাটা হয়েছে';

  @override
  String get hrPayNoDeductions => 'এ মাসে কিছু কাটা হয়নি';

  @override
  String get hrPayDeductAbsent => 'অনুপস্থিত';

  @override
  String get hrPayDeductHalfDay => 'অর্ধেক duty';

  @override
  String get hrPayDeductLate => 'late';

  @override
  String get hrPayDeductNotEmployed => 'চাকরিতে ছিলেন না';

  @override
  String hrPayExplain(String money, String days) {
    return '$money × $days দিন';
  }

  @override
  String get hrPayDeductionTotal => 'মোট কাটা';

  @override
  String hrPayCapped(String money) {
    return 'সীমা আছে: পুরো হিসাব ছিল $money';
  }

  @override
  String get hrPayAdditions => 'যা যোগ হয়েছে';

  @override
  String get hrPayNoAdditions => 'এ মাসে কিছু যোগ হয়নি';

  @override
  String get hrPayOffDayPay => 'off-day duty';

  @override
  String hrPayOffDayPayExplain(String days) {
    return '$days দিন off day-তে কাজ';
  }

  @override
  String get hrPayPerformanceBonus => 'performance bonus';

  @override
  String get hrPayOvertimeBonus => 'overtime bonus';

  @override
  String get hrPayAdditionTotal => 'মোট যোগ';

  @override
  String get hrPayNone => 'এ মাসের বেতন এখনও হয়নি';

  @override
  String get hrPayNoneBody => 'অফিস বেতন করলে এখানে দেখতে পাবেন।';

  @override
  String get hrAdvanceOutstanding => 'এখনও দিতে হবে';

  @override
  String get hrAdvanceTaken => 'মোট নিয়েছেন';

  @override
  String get hrAdvanceRecovered => 'শোধ হয়েছে';

  @override
  String get hrAdvanceNextDeduction => 'পরের বেতনে কাটা যাবে';

  @override
  String get hrAdvanceDeductedThisMonth => 'এ মাসে কাটা হয়েছে';

  @override
  String get hrAdvanceLeftAfter => 'এরপর বাকি';

  @override
  String get hrAdvanceItems => 'অগ্রিমগুলো';

  @override
  String hrAdvanceMonthly(String money) {
    return 'মাসে $money করে কাটা';
  }

  @override
  String get hrAdvanceNone => 'আপনার কোনো অগ্রিম নেই';

  @override
  String get hrTargetCollection => 'আদায়ের target';

  @override
  String get hrTargetSales => 'বিক্রির target';

  @override
  String get hrTargetOf => 'target';

  @override
  String get hrTargetLeft => 'বাকি';

  @override
  String get hrTargetMet => 'target হয়ে গেছে';

  @override
  String hrTargetPerDay(String money, String days) {
    return 'দিনে দরকার $money ($days কাজের দিন বাকি)';
  }

  @override
  String get hrTargetMonthOver => 'মাস শেষ';

  @override
  String get hrTargetNone => 'এ মাসে কোনো target নেই';

  @override
  String get hrTargetNoneBody => 'অফিস target দিলে এখানে দেখতে পাবেন।';

  @override
  String get hrTargetBranches => 'শাখা অনুযায়ী';

  @override
  String hrTargetBranchLine(String collection, String sales, String count) {
    return 'আদায় $collection · বিক্রি $sales ($countটি)';
  }

  @override
  String get hrTargetErpNote =>
      'এটি ERP-এর মাসিক target। অ্যাপের দিনের target আলাদা।';

  @override
  String get attOverrideBadge => 'অ্যাডমিন পরিবর্তন করেছেন';

  @override
  String attOverrideStatus(String status) {
    return 'অ্যাডমিন পরিবর্তন করেছেন: $status';
  }

  @override
  String attOverrideReason(String reason) {
    return 'কারণ: $reason';
  }

  @override
  String attOverrideBy(String name, String at) {
    return '$name · $at';
  }

  @override
  String get attOverridePresent => 'উপস্থিত';

  @override
  String get attOverrideHalfDay => 'অর্ধেক দিন উপস্থিত';

  @override
  String get attOverrideAbsent => 'অনুপস্থিত';

  @override
  String get attOverrideLeave => 'ছুটি';

  @override
  String get attOverrideHoliday => 'ছুটির দিন';

  @override
  String get attOverrideWeeklyOff => 'সাপ্তাহিক ছুটি';

  @override
  String get attOverrideLate => 'লেট';

  @override
  String attMonthPresent(String days) {
    return 'উপস্থিত: $days দিন';
  }

  @override
  String get attMarkPresent => 'উপস্থিত';

  @override
  String get attMarkLate => 'দেরি';

  @override
  String get attMarkHalfDay => 'অর্ধেক দিন';

  @override
  String get attMarkAbsent => 'অনুপস্থিত';

  @override
  String get attMarkLeave => 'ছুটি';

  @override
  String get attMarkHoliday => 'ছুটির দিন';

  @override
  String get attMarkWeeklyOff => 'সাপ্তাহিক ছুটি';

  @override
  String get attMarkNoData => 'তথ্য নেই';

  @override
  String get attMarkUpcoming => 'সামনে';

  @override
  String get attMonthToday => 'আজ';

  @override
  String get attColIn => 'শুরু';

  @override
  String get attColOut => 'শেষ';

  @override
  String get attColBreak => 'বিরতি';

  @override
  String attBreakCount(String duration, String count) {
    return '$duration ($countটি)';
  }

  @override
  String attMonthStale(String time) {
    return 'অফলাইন — শেষ আপডেট $time';
  }

  @override
  String get attMonthNotFetched => 'অফলাইন — এই মাস এখনো আনা হয়নি';

  @override
  String attDayFutureLabel(String date, String mark) {
    return '$date, সামনের দিন: $mark';
  }

  @override
  String get syncEntityCowork => 'একসাথে কাজ';

  @override
  String get syncEntityCustomers => 'গ্রাহক';

  @override
  String get syncEntityPins => 'লোকেশন প্রস্তাব';

  @override
  String get syncEntityPromises => 'Promise';

  @override
  String get syncEntityVisits => 'ভিজিট';

  @override
  String get syncEntityTasks => 'কাজ';

  @override
  String get syncProgressStarting => 'সংযোগ হচ্ছে…';

  @override
  String syncProgressLoading(String what, String count) {
    return '$what লোড হচ্ছে: $count';
  }

  @override
  String get syncProgressDone => 'সম্পন্ন';

  @override
  String get showPin => 'PIN দেখান';

  @override
  String get hidePin => 'PIN লুকান';

  @override
  String get attendanceSaving => 'হাজিরা দেওয়া হচ্ছে…';

  @override
  String get attendanceSavedTick => 'ফোনে সেভ হয়েছে';

  @override
  String get attendanceSavedIn => 'কাজ শুরু হয়েছে। নেট এলে অফিসে যাবে।';

  @override
  String get attendanceSavedOut => 'কাজ শেষ হয়েছে। নেট এলে অফিসে যাবে।';

  @override
  String get attendanceUploadedAll => 'সব কাজ আপলোড হয়েছে';

  @override
  String attendanceUploadLeft(String count) {
    return '$count টি কাজ এখনো বাকি — নেট পেলে নিজে থেকে যাবে';
  }

  @override
  String get attendanceUploadRetry => 'আবার চেষ্টা';

  @override
  String get loginWithPin => 'PIN দিয়ে লগইন করুন';

  @override
  String mapNoPinShort(String count) {
    return 'লোকেশন নেই $count';
  }

  @override
  String get loginHeroTitle => 'লগইন করুন';

  @override
  String get navAdmin => 'অ্যাডমিন';

  @override
  String get adminTitle => 'অ্যাডমিন';

  @override
  String get adminOfflineNoData =>
      'ইন্টারনেট নেই। নেট চালু করে নিচে টেনে লোড করুন।';

  @override
  String adminOfflineShowingLast(String time) {
    return 'ইন্টারনেট নেই — $time এ লোড করা তথ্য দেখানো হচ্ছে।';
  }

  @override
  String get adminOfflineAction =>
      'ইন্টারনেট নেই। কিছুই সেভ হয়নি — নেট এলে আবার চেষ্টা করুন।';

  @override
  String get adminForbidden => 'এটি দেখার বা করার অনুমতি আপনার নেই।';

  @override
  String get adminNotFound => 'আপনার এলাকায় পাওয়া যায়নি।';

  @override
  String get adminFailed => 'লোড করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String adminAsOf(String time) {
    return '$time পর্যন্ত';
  }

  @override
  String get adminDashboardTitle => 'ড্যাশবোর্ড';

  @override
  String get adminDashboardHint => 'আজকের কালেকশন, হাজিরা, ভিজিট ও ক্যাশ';

  @override
  String get adminLiveTitle => 'লাইভ স্টাফ';

  @override
  String get adminLiveHint => 'শেষ লোকেশন ও GPS অবস্থা';

  @override
  String get adminBoardTitle => 'আজকের হাজিরা';

  @override
  String get adminBoardHint => 'ডিউটিতে, দেরি, অনুপস্থিত, ছুটি — দিন পরিবর্তন';

  @override
  String get adminCollectedToday => 'আজ কালেকশন';

  @override
  String adminReceipts(String count) {
    return '$countটি রসিদ';
  }

  @override
  String adminTargetOf(String value) {
    return 'টার্গেট $value';
  }

  @override
  String get adminErpPosted => 'ERP তে জমা';

  @override
  String get adminPendingInErp => 'ERP তে বাকি';

  @override
  String adminPendingInErpAmount(String amount) {
    return 'ERP তে বাকি $amount';
  }

  @override
  String get adminPendingInErpNote =>
      'মাঠের কালেকশন, ERP এখনো জমা করেনি। এটি অফিসিয়াল হিসাব নয়।';

  @override
  String get adminThisMonth => 'এই মাসে';

  @override
  String get adminWorkToday => 'আজকের কাজ';

  @override
  String get adminVisitsToday => 'আজ ভিজিট';

  @override
  String get adminPromisesDue => 'আজ promise';

  @override
  String get adminOverdue => 'বকেয়া গ্রাহক';

  @override
  String get adminPinApprovals => 'অনুমোদনের অপেক্ষায় লোকেশন';

  @override
  String get adminCashTitle => 'ক্যাশ';

  @override
  String get adminCashInHand => 'স্টাফের হাতে ক্যাশ';

  @override
  String adminStaffCount(String count) {
    return '$count জন';
  }

  @override
  String get adminPendingDeposits => 'যাচাইয়ের অপেক্ষায় জমা';

  @override
  String get adminOverLimit => 'ক্যাশ সীমার বেশি';

  @override
  String adminErpLine(String time) {
    return 'ERP শেষ সিঙ্ক $time';
  }

  @override
  String get adminErpNever => 'ERP এখনো সিঙ্ক হয়নি';

  @override
  String adminErpFailed(String count) {
    return '$countটি জমা হয়নি';
  }

  @override
  String get adminPresent => 'উপস্থিত';

  @override
  String get adminLate => 'দেরি';

  @override
  String get adminAbsent => 'অনুপস্থিত';

  @override
  String get adminOnLeave => 'ছুটিতে';

  @override
  String get adminOnDutyNow => 'এখন ডিউটিতে';

  @override
  String adminHalfDayCount(String count) {
    return '$count জন হাফ ডে';
  }

  @override
  String adminAbsentLate(String absent, String late) {
    return '$absent অনুপস্থিত · $late দেরি';
  }

  @override
  String get adminTrackingTitle => 'ট্র্যাকিং (এখন ডিউটিতে)';

  @override
  String get adminTrackingAllOk => 'ডিউটিতে থাকা সবাই লোকেশন পাঠাচ্ছেন।';

  @override
  String get adminNoOneOnDuty => 'এখন কেউ ডিউটিতে নেই।';

  @override
  String get adminTrackOk => 'লোকেশন যাচ্ছে';

  @override
  String get adminTrackGpsOff => 'GPS বন্ধ';

  @override
  String get adminTrackPermission => 'লোকেশনের অনুমতি নেই';

  @override
  String get adminTrackLost => 'সিগন্যাল নেই';

  @override
  String get adminTrackBattery => 'ব্যাটারি সেভিং ট্র্যাকিং আটকাচ্ছে';

  @override
  String get adminTrackOldApp => 'পুরনো অ্যাপ ভার্সন';

  @override
  String adminSince(String time) {
    return '$time থেকে';
  }

  @override
  String adminLastSignal(String time) {
    return 'শেষ সিগন্যাল $time';
  }

  @override
  String get adminLocationsTitle => 'শেষ লোকেশন';

  @override
  String get adminLiveMapEmpty => 'আজ এখনো কোনো লোকেশন নেই।';

  @override
  String adminMapLabel(String count) {
    return '$count জন স্টাফের লোকেশনের ম্যাপ';
  }

  @override
  String get adminFresh => 'লাইভ';

  @override
  String get adminStale => 'পুরনো';

  @override
  String get adminLost => 'হারানো';

  @override
  String adminBattery(String pct) {
    return 'ব্যাটারি $pct';
  }

  @override
  String get adminMock => 'ভুয়া GPS';

  @override
  String get adminApprox => 'আনুমানিক';

  @override
  String get adminFromAttendance => 'হাজিরা থেকে';

  @override
  String adminTodayWork(String visits, String amount) {
    return '$visits ভিজিট · $amount';
  }

  @override
  String get adminPrevDay => 'আগের দিন';

  @override
  String get adminNextDay => 'পরের দিন';

  @override
  String adminTodayDate(String date) {
    return 'আজ, $date';
  }

  @override
  String get adminBoardEmpty => 'এই তারিখে কোনো হাজিরা নেই।';

  @override
  String get adminGroupNotStarted => 'শুরু করেননি';

  @override
  String get adminGroupOff => 'সাপ্তাহিক ছুটি / ছুটির দিন';

  @override
  String get adminGroupDone => 'দিন শেষ';

  @override
  String adminFirstIn(String time) {
    return 'শুরু $time';
  }

  @override
  String adminLastOut(String time) {
    return 'শেষ $time';
  }

  @override
  String adminLateBy(String duration) {
    return 'দেরি $duration';
  }

  @override
  String get adminDayStatus => 'অবস্থা';

  @override
  String get adminFirstInLabel => 'কাজ শুরু';

  @override
  String get adminLastOutLabel => 'কাজ শেষ';

  @override
  String get adminDutyTime => 'ডিউটি সময়';

  @override
  String get adminBreakTime => 'বিরতি';

  @override
  String get adminOvertime => 'ওভারটাইম';

  @override
  String get adminOverrideTitle => 'এই দিন পরিবর্তন';

  @override
  String get adminOverrideHint =>
      'দিনের অবস্থা বাছুন ও কারণ লিখুন। পাঞ্চ ও ছবি যেমন আছে থাকবে; স্টাফকে জানানো হবে।';

  @override
  String get adminOverrideReason => 'কারণ (কমপক্ষে ৫ অক্ষর)';

  @override
  String get adminOverrideReasonError => 'কমপক্ষে ৫ অক্ষরের কারণ লিখুন।';

  @override
  String get adminOverrideRemove => 'পরিবর্তন বাতিল';

  @override
  String get adminOverrideSave => 'পরিবর্তন সেভ করুন';

  @override
  String adminOverrideConfirmTitle(String name, String date) {
    return '$name এর $date এর দিন পরিবর্তন করবেন?';
  }

  @override
  String adminOverrideConfirmBody(String status, String reason) {
    return 'নতুন অবস্থা: $status\nকারণ: $reason\nএখনই সার্ভারে সেভ হবে এবং স্টাফকে জানানো হবে।';
  }

  @override
  String get adminOverrideSaved => 'দিন পরিবর্তন হয়েছে।';

  @override
  String get adminOverrideRemoved =>
      'পরিবর্তন বাতিল হয়েছে। দিন আবার পাঞ্চ অনুযায়ী।';

  @override
  String get adminOverrideHistory => 'পরিবর্তনের ইতিহাস';

  @override
  String adminErpSyncState(String state) {
    return 'ERP: $state';
  }

  @override
  String get adminErpSynced => 'গ্রহণ করেছে';

  @override
  String get adminErpRefused => 'ফেরত দিয়েছে';

  @override
  String get adminRuleFutureDate => 'আজকের পরের দিন পরিবর্তন করা যায় না।';

  @override
  String get adminRuleOwnDay => 'নিজের হাজিরা নিজে পরিবর্তন করা যায় না।';

  @override
  String get adminRuleLocked =>
      'এই দিনের বেতন ERP তে চূড়ান্ত হয়েছে; পরিবর্তন করা যাবে না।';

  @override
  String get adminInboxTitle => 'মনোযোগ দরকার';

  @override
  String get adminInboxHint => 'কনফ্লিক্ট, ট্র্যাকিং ও অন্যান্য সমস্যা';

  @override
  String get adminInboxEmpty => 'এখন কিছুতে মনোযোগ দরকার নেই।';

  @override
  String get adminInboxResolve => 'সমাধান হয়েছে';

  @override
  String get adminInboxResolved => 'সমাধান হিসেবে চিহ্নিত।';

  @override
  String get adminCollectionsTitle => 'কালেকশন';

  @override
  String get adminCollectionsHint => 'আজকের রসিদ, ERP তে বাকি, কনফ্লিক্ট';

  @override
  String get adminCashHint => 'প্রত্যেক স্টাফের হাতে ক্যাশ ও জমা';

  @override
  String get adminPromisesTitle => 'Promise';

  @override
  String get adminPromisesHint => 'আজকের ও ফলো-আপ ছাড়া ভাঙা promise';

  @override
  String get adminLookupTitle => 'খুঁজুন';

  @override
  String get adminLookupHint => 'গ্রাহক, স্টাফ, ফোন বা কোড';

  @override
  String get adminLookupHelp => 'কমপক্ষে ২ অক্ষর লিখে খুঁজুন।';

  @override
  String get adminOnlyReturned => 'শুধু ফেরত ইনভয়েস';

  @override
  String get adminApprovalsTitle => 'অনুমোদন';

  @override
  String get adminApprovalsHint => 'ছুটি, লোকেশন, ট্যাগ ও নতুন ফোন';

  @override
  String get adminStaffTitle => 'স্টাফ';

  @override
  String get adminStaffHint => 'আপনার এলাকার সবাই, তাদের ফোনসহ';

  @override
  String get adminTargetsTitle => 'টার্গেট';

  @override
  String get adminTargetsHint => 'প্রত্যেক স্টাফের আজকের টার্গেট';

  @override
  String get adminFilterToday => 'আজ';

  @override
  String get adminNothingHere => 'দেখানোর মতো কিছু নেই।';

  @override
  String get adminNothingWaiting => 'কিছু অপেক্ষায় নেই।';

  @override
  String adminRowsTotal(String count, String amount) {
    return '$countটি · $amount';
  }

  @override
  String get adminStatusConflict => 'কনফ্লিক্ট';

  @override
  String get adminStatusPostFailed => 'ERP তে জমা ব্যর্থ';

  @override
  String get adminStatusVoided => 'বাতিল';

  @override
  String get adminStatusRefunded => 'ফেরত দেওয়া';

  @override
  String get adminMethodCash => 'নগদ';

  @override
  String get adminMethodBank => 'ব্যাংক';

  @override
  String get adminReceiptNo => 'রসিদ';

  @override
  String get adminCollector => 'কালেক্টর';

  @override
  String get adminMethod => 'মাধ্যম';

  @override
  String get adminRecordedAt => 'রেকর্ড';

  @override
  String get adminVoidTitle => 'এই কালেকশন বাতিল';

  @override
  String get adminVoidConfirm => 'বাতিল করুন';

  @override
  String get adminVoidDone => 'কালেকশন বাতিল হয়েছে।';

  @override
  String adminMoneyLine(String amount, String customer) {
    return '$customer এর $amount';
  }

  @override
  String adminReceiptLine(String receipt, String collector) {
    return 'রসিদ $receipt · $collector';
  }

  @override
  String get adminResolveRetry => 'আবার ERP তে পাঠান';

  @override
  String get adminResolveAdvance => 'অগ্রিম হিসেবে জমা';

  @override
  String get adminResolveRefund => 'গ্রাহককে ফেরত';

  @override
  String get adminResolveDone => 'সিদ্ধান্ত সেভ হয়েছে।';

  @override
  String adminCashLimit(String amount) {
    return 'সীমা $amount';
  }

  @override
  String get adminDepositsTitle => 'সাম্প্রতিক জমা';

  @override
  String adminNonCash(String amount) {
    return 'নগদ ছাড়া $amount';
  }

  @override
  String get adminBrokenNoFollowUp => 'ভাঙা, ফলো-আপ হয়নি';

  @override
  String adminPaidTowards(String amount) {
    return 'দিয়েছে $amount';
  }

  @override
  String adminAttempt(String n) {
    return '$n নম্বর চেষ্টা';
  }

  @override
  String get adminApprove => 'অনুমোদন';

  @override
  String get adminApproved => 'অনুমোদিত।';

  @override
  String get adminRejected => 'বাতিল করা হয়েছে।';

  @override
  String get adminLeaveTitle => 'ছুটির আবেদন';

  @override
  String adminLeaveDates(String from, String to, String days) {
    return '$from – $to ($days দিন)';
  }

  @override
  String get adminLeaveCasual => 'সাধারণ';

  @override
  String get adminLeaveSick => 'অসুস্থতা';

  @override
  String get adminLeaveOther => 'অন্যান্য';

  @override
  String adminPinDistance(String distance) {
    return '$distance দূর থেকে বাছা';
  }

  @override
  String get adminPinFirst => 'প্রথম লোকেশন';

  @override
  String get adminTagsTitle => 'গ্রাহক ট্যাগ';

  @override
  String get adminTagCleared => 'বকেয়া শোধ — ট্যাগ তুলবেন?';

  @override
  String adminTagAsked(String name) {
    return '$name ট্যাগ দিয়েছেন';
  }

  @override
  String adminOutstanding(String amount) {
    return 'বকেয়া $amount';
  }

  @override
  String get adminDevicesTitle => 'ফোন';

  @override
  String get adminDeviceReinstall => 'সম্ভবত আবার ইনস্টল';

  @override
  String get adminDeviceUnsafe => 'রুটেড বা ইমুলেটর';

  @override
  String get adminDeviceApproveNote =>
      'এই ব্যক্তির পুরনো ফোন সাইন আউট হতে পারে।';

  @override
  String get adminDevicePending => 'অনুমোদনের অপেক্ষায়';

  @override
  String get adminDeviceUnbound => 'সংযোগ বিচ্ছিন্ন';

  @override
  String get adminStaffFilterHint => 'নাম, ফোন বা কোড দিয়ে খুঁজুন';

  @override
  String get adminInactive => 'নিষ্ক্রিয়';

  @override
  String get adminActive => 'সক্রিয়';

  @override
  String get adminRole => 'ভূমিকা';

  @override
  String get adminRoleSuperAdmin => 'সুপার অ্যাডমিন';

  @override
  String get adminRoleAreaManager => 'এরিয়া ম্যানেজার';

  @override
  String get adminRoleBranchManager => 'ব্রাঞ্চ ম্যানেজার';

  @override
  String get adminRoleFieldStaff => 'মাঠকর্মী';

  @override
  String get adminRoleViewer => 'দর্শক';

  @override
  String get adminEmployeeCode => 'কর্মী কোড';

  @override
  String get adminPhone => 'ফোন';

  @override
  String get adminCashLimitLabel => 'ক্যাশ সীমা';

  @override
  String get adminLastLogin => 'শেষ লগইন';

  @override
  String get adminPhoneHealth => 'তাদের ফোন';

  @override
  String get adminAppVersion => 'অ্যাপ ভার্সন';

  @override
  String get adminLastSync => 'শেষ সিঙ্ক';

  @override
  String get adminWaitingOnPhone => 'ফোনে অপেক্ষায়';

  @override
  String adminWaitingCounts(String items, String photos) {
    return '$itemsটি কাজ · $photosটি ছবি';
  }

  @override
  String get adminPhotosFailed => 'ছবি পাঠানো ব্যর্থ';

  @override
  String get adminOn => 'চালু';

  @override
  String get adminLocationPermission => 'লোকেশন অনুমতি';

  @override
  String get adminTargetsNote => 'আজকের দৈনিক টার্গেট; শুধু কাজের দিনে।';

  @override
  String get adminDayOff => 'ছুটির দিন';

  @override
  String adminVisitsTarget(String visits) {
    return '$visits ভিজিট';
  }

  @override
  String get adminTargetPersonal => 'ব্যক্তিগত';

  @override
  String get adminTargetBranch => 'ব্রাঞ্চের ডিফল্ট';

  @override
  String get adminRuleAlreadyDecided => 'অন্য কেউ এটি আগেই সিদ্ধান্ত দিয়েছেন।';

  @override
  String get adminRuleOwnLeave => 'নিজের ছুটি নিজে অনুমোদন করা যায় না।';

  @override
  String adminRuleRefused(String reason) {
    return 'সার্ভার গ্রহণ করেনি: $reason';
  }

  @override
  String get adminSectionOffice => 'অফিস';

  @override
  String get adminHrTitle => 'এইচআর ও বেতন';

  @override
  String get adminHrErpNote => 'এগুলো মাসের ERP এর নিজস্ব হিসাব।';

  @override
  String get adminHrAttendance => 'হাজিরা (ERP)';

  @override
  String get adminHrPayable => 'বেতনের দিন';

  @override
  String get adminHrDeducted => 'কাটা দিন';

  @override
  String get adminHrLocal => 'ERP উত্তর দেয়নি; এগুলো অ্যাপের নিজস্ব হিসাব।';

  @override
  String get adminHrPayslip => 'বেতন স্লিপ';

  @override
  String get adminHrNoPayslip => 'এই মাসের বেতন স্লিপ এখনো হয়নি।';

  @override
  String get adminHrGross => 'মোট বেতন';

  @override
  String get adminHrDeductions => 'কর্তন';

  @override
  String get adminHrNet => 'নিট বেতন';

  @override
  String get adminHrPaid => 'পরিশোধিত';

  @override
  String get adminHrUnpaid => 'বাকি';

  @override
  String get adminHrFinal => 'চূড়ান্ত';

  @override
  String get adminHrDraft => 'খসড়া — বদলাতে পারে';

  @override
  String get adminHrAdvance => 'অগ্রিম বাকি';

  @override
  String get adminHrTarget => 'ERP টার্গেট';

  @override
  String get adminHrCollectionTarget => 'কালেকশন টার্গেট';

  @override
  String get adminHrCollected => 'কালেকশন';

  @override
  String get adminHrSalesTarget => 'বিক্রয় টার্গেট';

  @override
  String get adminHrSales => 'বিক্রয়';

  @override
  String get adminPrevMonth => 'আগের মাস';

  @override
  String get adminNextMonth => 'পরের মাস';

  @override
  String get adminHrQualityTitle => 'এইচআর ডেটা সমস্যা';

  @override
  String get adminHrQualityHint => 'ERP কর্মী নেই এমন স্টাফ, ফেরত হাজিরা';

  @override
  String get adminHrSyncOff => 'ERP এইচআর সংযোগ বন্ধ; ERP তে কিছু যায় না।';

  @override
  String get adminHrUnlinked => 'ERP কর্মী নেই';

  @override
  String adminHrWaiting(String count) {
    return '$countটি অপেক্ষায়';
  }

  @override
  String get adminHrProblems => 'ERP ফেরত দিয়েছে';

  @override
  String get adminNoticesTitle => 'নোটিশ';

  @override
  String get adminNoticesHint => 'নোটিশ পাঠান ও কে পড়েছে দেখুন';

  @override
  String get adminNoticeNew => 'নতুন নোটিশ';

  @override
  String adminNoticeRead(String read, String total) {
    return '$total জনের $read জন পড়েছেন';
  }

  @override
  String adminNoticeReadAt(String time) {
    return 'পড়েছেন $time';
  }

  @override
  String get adminNoticeNotRead => 'এখনো পড়েননি';

  @override
  String get adminNoticeTitleBn => 'শিরোনাম (বাংলা)';

  @override
  String get adminNoticeBodyBn => 'বার্তা (বাংলা)';

  @override
  String get adminNoticeTitleEn => 'শিরোনাম (ইংরেজি, ঐচ্ছিক)';

  @override
  String get adminNoticeBodyEn => 'বার্তা (ইংরেজি, ঐচ্ছিক)';

  @override
  String get adminNoticeRequired => 'লিখতে হবে';

  @override
  String get adminNoticeAck => 'সবাইকে পড়েছি নিশ্চিত করতে বলুন';

  @override
  String get adminNoticeEveryone => 'আপনার এলাকার সবার কাছে যাবে।';

  @override
  String get adminNoticeSend => 'পাঠান';

  @override
  String get adminNoticeSendTitle => 'এই নোটিশ পাঠাবেন?';

  @override
  String get adminNoticeSent => 'নোটিশ পাঠানো হয়েছে।';

  @override
  String get adminAuditTitle => 'অডিট লগ';

  @override
  String get adminAuditHint => 'কে কী বদলেছেন, দিন অনুযায়ী';

  @override
  String get adminSaved => 'সেভ হয়েছে।';

  @override
  String get adminSettingsTitle => 'সেটিংস';

  @override
  String get adminSettingsHint => 'ডিউটি সময়, নিয়ম ও সীমা (দেখুন)';

  @override
  String get adminSettingsReadOnly =>
      'এখানে শুধু দেখা যায়। সেটিংস admin-web এ বদলান।';

  @override
  String get adminSystemTitle => 'ERP ও সিঙ্ক';

  @override
  String get adminSystemHint => 'ERP সংযোগ, ERP থেকে সিঙ্ক, ফোনের সিঙ্ক';

  @override
  String get adminErpOk => 'ERP সংযোগ ঠিক আছে';

  @override
  String get adminErpTrouble => 'ERP সংযোগে সমস্যা';

  @override
  String get adminErpMode => 'মোড';

  @override
  String get adminErpWaiting => 'জমার অপেক্ষায়';

  @override
  String get adminErpFailedLabel => 'জমা ব্যর্থ';

  @override
  String get adminErpFailures => 'পরপর ব্যর্থ';

  @override
  String get adminErpSyncNow => 'এখনই ERP থেকে সিঙ্ক';

  @override
  String get adminErpSyncNote =>
      'ERP তে বদলানো গ্রাহক পেছনে আনা হবে। টাকার হিসাব বদলায় না।';

  @override
  String get adminErpSyncQueued => 'ERP সিঙ্ক শুরু হয়েছে।';

  @override
  String get adminPhonesSync => 'ফোন';

  @override
  String adminPendingItems(String count) {
    return '$countটি অপেক্ষায়';
  }

  @override
  String get adminAccountTitle => 'অ্যাকাউন্ট';

  @override
  String get adminResetPassword => 'পাসওয়ার্ড রিসেট';

  @override
  String get adminResetNote =>
      'একটি অস্থায়ী পাসওয়ার্ড তৈরি হবে; পরের লগইনে বদলাতে হবে।';

  @override
  String get adminTempPassword => 'অস্থায়ী পাসওয়ার্ড';

  @override
  String get adminCopy => 'কপি';

  @override
  String get adminDeactivate => 'নিষ্ক্রিয় করুন';

  @override
  String get adminDeactivateNote =>
      'তাঁরা সাইন আউট হবেন ও লগইন করতে পারবেন না। জমা কাজ থাকবে।';

  @override
  String get adminActivate => 'সক্রিয় করুন';

  @override
  String get adminUnbind => 'ফোন বিচ্ছিন্ন';

  @override
  String get adminUnbindNote =>
      'ফোনটি সাইন আউট হবে; আবার ব্যবহারে অনুমোদন লাগবে।';

  @override
  String get adminSectionToday => 'আজ';

  @override
  String get adminSectionMoney => 'টাকা';

  @override
  String get adminSectionTechnical => 'অফিস · টেকনিক্যাল';

  @override
  String get adminNoInternet => 'ইন্টারনেট নেই';

  @override
  String get adminNoInternetBanner =>
      'ইন্টারনেট নেই। ফোন আবার অনলাইনে না আসা পর্যন্ত শেষ লোড করা তথ্য দেখানো হবে।';

  @override
  String get adminServerTitle => 'সার্ভারে সমস্যা';

  @override
  String get adminServerProblem =>
      'সার্ভার বা ERP উত্তর দেয়নি। আপনার ইন্টারনেট ঠিক আছে — একটু পরে আবার চেষ্টা করুন।';

  @override
  String adminServerShowingLast(String time) {
    return 'সার্ভার বা ERP তে সমস্যা — $time এ লোড করা তথ্য দেখানো হচ্ছে। আবার চেষ্টা করতে নিচে টানুন।';
  }

  @override
  String get adminServerAction =>
      'সার্ভার বা ERP উত্তর দেয়নি। কিছুই সেভ হয়নি — একটু পরে আবার চেষ্টা করুন।';

  @override
  String adminAsOfUpdating(String time) {
    return '$time পর্যন্ত · আপডেট হচ্ছে…';
  }

  @override
  String adminAsOfUpdatingProgress(
    String time,
    String done,
    String total,
    String pct,
  ) {
    return '$time পর্যন্ত · আপডেট হচ্ছে $done/$total · $pct';
  }

  @override
  String adminLoadingProgress(String done, String total, String pct) {
    return 'লোড হচ্ছে $done/$total · $pct';
  }

  @override
  String get adminPinReviewTitle => 'লোকেশন সংশোধন';

  @override
  String get adminPinCurrent => 'বর্তমান পিন';

  @override
  String get adminPinProposed => 'প্রস্তাবিত';

  @override
  String adminPinMove(String distance) {
    return '$distance সরবে';
  }

  @override
  String get adminPinMoveLabel => 'পিন সরবে';

  @override
  String adminPinAccuracy(String distance) {
    return 'সঠিকতা ±$distance';
  }

  @override
  String get adminPinAccuracyLabel => 'GPS সঠিকতা';

  @override
  String get adminPinPhoneAway => 'ফোন দূরে ছিল';

  @override
  String get adminPinMethodGps => 'দরজায় দাঁড়িয়ে GPS';

  @override
  String get adminPinMethodMap => 'ম্যাপে বাছা';

  @override
  String get adminPinHasPhoto => 'ছবি আছে';

  @override
  String get adminPinPhoto => 'ছবি';

  @override
  String get adminPinPhotoFailed => 'ছবি লোড করা যায়নি।';

  @override
  String get adminPinMockWarn =>
      'এই পিন বাছার সময় ফোন ভুয়া লোকেশন জানিয়েছে। অনুমোদনের আগে যাচাই করুন।';

  @override
  String get adminPinAutoApplied =>
      'আগেই বসানো হয়েছে: গ্রাহকের কোনো পিন ছিল না।';

  @override
  String get adminPinOpenCustomer => 'গ্রাহক দেখুন';

  @override
  String get adminPinNoPoint => 'এই সংশোধনের সাথে কোনো লোকেশন আসেনি।';

  @override
  String get adminPinBy => 'প্রস্তাব করেছেন';

  @override
  String get adminPinDecided => 'এই সংশোধনের সিদ্ধান্ত হয়ে গেছে।';

  @override
  String get adminLiveAutoRefresh =>
      'এই স্ক্রিন খোলা থাকলে প্রতি মিনিটে আপডেট হয়।';

  @override
  String get adminLiveShowAll => 'সবাইকে দেখান';

  @override
  String adminLiveCluster(String count) {
    return 'এখানে $count জন — বড় করে দেখতে চাপুন';
  }

  @override
  String adminLastSeen(String time) {
    return 'শেষ দেখা $time';
  }

  @override
  String get adminBatteryLabel => 'ব্যাটারি';

  @override
  String get adminLiveMockWarn => 'এই ফোন ভুয়া লোকেশন জানাচ্ছে।';

  @override
  String get adminCall => 'কল করুন';

  @override
  String get adminRouteToday => 'আজকের রুট';

  @override
  String get adminRouteEmpty => 'এই দিনে কোনো রুট নেই।';

  @override
  String get adminRouteStops => 'থামা জায়গা';

  @override
  String get adminRouteStopUnknown => 'কাছে কোনো গ্রাহক নেই';

  @override
  String adminRouteFromPin(String distance) {
    return 'পিন থেকে $distance';
  }

  @override
  String get adminRouteVisited => 'ভিজিট হয়েছে';

  @override
  String get adminMonthTitle => 'মাসের হাজিরা';

  @override
  String get adminWdSat => 'শনি';

  @override
  String get adminWdSun => 'রবি';

  @override
  String get adminWdMon => 'সোম';

  @override
  String get adminWdTue => 'মঙ্গল';

  @override
  String get adminWdWed => 'বুধ';

  @override
  String get adminWdThu => 'বৃহ';

  @override
  String get adminWdFri => 'শুক্র';

  @override
  String get adminCalPresent => 'উপস্থিত';

  @override
  String get adminCalLate => 'লেট';

  @override
  String get adminCalHalfDay => 'অর্ধেক দিন';

  @override
  String get adminCalAbsent => 'অনুপস্থিত';

  @override
  String get adminCalLeave => 'ছুটি';

  @override
  String get adminCalOff => 'বন্ধ / সরকারি ছুটি';

  @override
  String get adminCalOpen => 'আজ, চলছে';

  @override
  String get adminCalNoRecord => 'রেকর্ড নেই';

  @override
  String get adminCalOverridden => 'অ্যাডমিন বদলেছেন';

  @override
  String adminCalDay(String date, String status) {
    return '$date: $status';
  }

  @override
  String get adminCalTapHint => 'কোনো দিন দেখতে বা বদলাতে সেই দিনে চাপুন।';

  @override
  String get adminMonthLog => 'এই মাসে অ্যাডমিনের পরিবর্তন';

  @override
  String get adminMonthLogEmpty => 'এই মাসে অ্যাডমিন কিছু বদলাননি।';

  @override
  String adminMonthLogLine(String date, String from, String to) {
    return '$date: $from → $to';
  }

  @override
  String get adminOverrideMissing =>
      'আপনি দিনটি দেখতে পারছেন, কিন্তু বদলাতে \"attendance.override\" অনুমতি লাগবে। admin-web এ আপনার রোলে এটি যোগ করতে মালিককে বলুন।';

  @override
  String get adminOverrideAnyDay =>
      'উপরের তীর দিয়ে আগের যেকোনো দিন বদলানো যায়; সামনের দিন নয়।';

  @override
  String attOverrideSentence(
    String date,
    String status,
    String admin,
    String reason,
  ) {
    return '$date তারিখে আপনার হাজিরা $admin \"$status\" করেছেন: $reason';
  }

  @override
  String get attOverrideAnAdmin => 'অ্যাডমিন';

  @override
  String get adminOverrideAsRecorded => 'রেকর্ড অনুযায়ী';

  @override
  String get actionClear => 'মুছুন';

  @override
  String get adminYes => 'হ্যাঁ';

  @override
  String get adminNo => 'না';

  @override
  String get adminReasonLabel => 'কারণ';

  @override
  String get adminSettingsSearch => 'সেটিং খুঁজুন';

  @override
  String get adminSettingsChangedOnly => 'শুধু বদলানোগুলো';

  @override
  String get adminSettingDefault => 'ডিফল্ট';

  @override
  String get adminSettingGlobal => 'সব ব্রাঞ্চে';

  @override
  String get adminSettingBranch => 'এই ব্রাঞ্চে';

  @override
  String get adminSettingDeprecated => 'আর ব্যবহার হয় না';

  @override
  String get adminSettingDeprecatedNote =>
      'সার্ভার এই সেটিং আর পড়ে না; পুরনো অ্যাপের জন্য রাখা আছে।';

  @override
  String adminSettingBetween(String min, String max) {
    return '$min থেকে $max';
  }

  @override
  String adminSettingAtLeast(String min) {
    return 'কমপক্ষে $min';
  }

  @override
  String adminSettingAtMost(String max) {
    return 'সর্বোচ্চ $max';
  }

  @override
  String get adminSettingNow => 'এখন';

  @override
  String get adminSettingFrom => 'কোথায় ঠিক করা';

  @override
  String get adminSettingDefaultValue => 'ডিফল্ট মান';

  @override
  String get adminSettingAllowed => 'অনুমোদিত সীমা';

  @override
  String get adminSettingOptions => 'অপশন';

  @override
  String get adminSettingPerBranch => 'ব্রাঞ্চভেদে আলাদা হতে পারে';

  @override
  String get adminSettingUpdated => 'শেষ পরিবর্তন';

  @override
  String get adminAuditAll => 'সব';

  @override
  String adminAuditWhoTarget(String actor, String target) {
    return '$actor → $target';
  }

  @override
  String get adminAuditBy => 'যিনি করেছেন';

  @override
  String get adminAuditAbout => 'যার বিষয়ে';

  @override
  String get adminAuditWhen => 'কখন';

  @override
  String get adminAuditChanges => 'কী বদলেছে';

  @override
  String adminAuditDiffLine(String field, String before, String after) {
    return '$field: $before থেকে $after';
  }

  @override
  String get bootstrapFailedOffline =>
      'ইন্টারনেট সংযোগ নেই। সংযোগ দিয়ে আবার চেষ্টা করুন; যা নামানো হয়েছে সেখান থেকে চলবে।';

  @override
  String get bootstrapFailedSlow =>
      'সার্ভার ধীরে উত্তর দিচ্ছে। আবার চেষ্টা করুন; যেখানে থেমেছে সেখান থেকে চলবে।';

  @override
  String get bootstrapFailedServer =>
      'সার্ভারে সমস্যা হয়েছে। একটু পরে আবার চেষ্টা করুন।';

  @override
  String bootstrapFailedOther(String code) {
    return 'ডাউনলোড হয়নি ($code)। আবার চেষ্টা করুন।';
  }

  @override
  String bootstrapResumeNote(String count) {
    return '$countটি রেকর্ড ফোনে রাখা হয়ে গেছে।';
  }

  @override
  String snapshotRunning(String count) {
    return 'ডাউনলোড চলছে · এ পর্যন্ত $count';
  }

  @override
  String snapshotStopped(String count) {
    return 'ডাউনলোড থেমে আছে · এ পর্যন্ত $count';
  }

  @override
  String get adminInboxOpen => 'খোলা';

  @override
  String get adminInboxSnoozed => 'পরে দেখব';

  @override
  String get adminInboxNoneSnoozed => 'পরে দেখার জন্য কিছু রাখা নেই।';

  @override
  String adminInboxDue(String amount, String date) {
    return '$amount, $date এ দেওয়ার কথা';
  }

  @override
  String adminBrokeTimes(String n) {
    return '$n বার কথা রাখেননি';
  }

  @override
  String get adminSeverity => 'গুরুত্ব';

  @override
  String get adminSeverityCritical => 'জরুরি';

  @override
  String get adminSeverityHigh => 'বেশি';

  @override
  String get adminSeverityMedium => 'মাঝারি';

  @override
  String get adminSeverityLow => 'কম';

  @override
  String get adminCustomer => 'গ্রাহক';

  @override
  String get adminPromisedAmount => 'দেওয়ার কথা';

  @override
  String get adminPromisedDate => 'যেদিন দেওয়ার কথা';

  @override
  String get adminBreakCount => 'কথা না রাখা';

  @override
  String get adminRaisedAt => 'কখন উঠেছে';

  @override
  String get adminOpenCustomer => 'গ্রাহক খুলুন';

  @override
  String get adminOpenStaff => 'স্টাফ খুলুন';

  @override
  String get adminOpenItem => 'খুলুন';

  @override
  String get adminSnooze => 'পরে দেখব';

  @override
  String get adminSnoozeHour => '1 ঘণ্টা পরে';

  @override
  String get adminSnoozeTomorrow => 'কাল সকাল 9টায়';

  @override
  String get adminSnoozeThreeDays => '3 দিন পরে';

  @override
  String adminInboxSnoozedUntil(String time) {
    return '$time পর্যন্ত সরিয়ে রাখা হলো।';
  }

  @override
  String get adminPromisesToday => 'আজ';

  @override
  String get adminPromisesByCustomer => 'গ্রাহক অনুযায়ী';

  @override
  String adminBrokenPeriod(String from, String to) {
    return 'কথা না রাখা, $from – $to';
  }

  @override
  String adminBrokenTotals(String customers, String broken, String partial) {
    return '$customers জন গ্রাহক · $brokenটি ভাঙা · $partialটি আংশিক';
  }

  @override
  String get adminBrokenNotBalance =>
      'টাকার অঙ্ক promise-এর, বকেয়া হিসাব নয়।';

  @override
  String adminBrokenCounts(String broken, String partial) {
    return '$brokenটি ভাঙা, $partialটি আংশিক';
  }

  @override
  String adminBrokenAllTime(String n) {
    return 'মোট $nটি';
  }

  @override
  String adminLastPromise(String date) {
    return 'শেষ $date';
  }

  @override
  String get adminBrokenTruncated => 'শুধু বড় 500টি দেখানো হচ্ছে।';

  @override
  String get promiseByMe => 'আমি';

  @override
  String get detailInvoices => 'ইনভয়েস';

  @override
  String detailInvoiceNo(String no) {
    return 'ইনভয়েস $no';
  }

  @override
  String promiseOwnerIs(String name) {
    return '$name এর গ্রাহক';
  }

  @override
  String promisePaidByCollection(String amount, String date, String name) {
    return '$date এ $amount দিয়েছেন, নিয়েছেন $name';
  }

  @override
  String promisePaidByErp(String amount, String date) {
    return 'ERP তে $date এ $amount জমা';
  }

  @override
  String promiseCollectedBy(String name) {
    return 'নিয়েছেন $name';
  }

  @override
  String get promisePaidAtOffice => 'অফিসে দিয়েছেন';

  @override
  String promiseRegisteredBy(String name) {
    return 'ERP তে তুলেছেন $name';
  }

  @override
  String get promisePendingInErp => 'ERP তে বাকি';

  @override
  String get adminTargetsMonthly => 'মাসিক (ERP)';

  @override
  String get adminTargetsDaily => 'দৈনিক (মাঠ)';

  @override
  String get adminPaceAhead => 'এগিয়ে';

  @override
  String get adminPaceOn => 'ঠিক পথে';

  @override
  String get adminPaceBehind => 'পিছিয়ে';

  @override
  String get adminPaceNoTarget => 'টার্গেট নেই';

  @override
  String adminTargetProgress(String done, String target, String pct) {
    return '$target এর মধ্যে $done · $pct';
  }

  @override
  String adminTargetNone(String done) {
    return '$done, টার্গেট দেওয়া নেই';
  }

  @override
  String adminTargetsExpected(String pct) {
    return 'আজ পর্যন্ত মাসের প্রায় $pct% পার হয়েছে (প্রতিটি বারের দাগ)।';
  }

  @override
  String adminTargetsCounts(String linked, String all, String behind) {
    return '$all জনের মধ্যে $linked জন ERP তে যুক্ত · কালেকশনে পিছিয়ে $behind জন';
  }

  @override
  String get adminTargetsErpNote =>
      'ERP যা পাঠিয়েছে সেই হিসাব। মাঠের কালেকশন দৈনিক ট্যাবে, এর সাথে যোগ করা হয় না।';

  @override
  String adminTargetsStale(String time) {
    return 'ERP পাওয়া যায়নি। $time এর তথ্য দেখানো হচ্ছে।';
  }

  @override
  String get adminTargetsHrOff =>
      'ERP HR সিঙ্ক বন্ধ, তাই মাসিক ERP টার্গেট এখানে দেখানো যাচ্ছে না। দৈনিক মাঠের টার্গেট চলছে।';

  @override
  String get adminTargetNotLinked =>
      'ERP কর্মীর সাথে যুক্ত নন: ERP টার্গেট নেই।';

  @override
  String get adminTargetEdit => 'টার্গেট দিন';

  @override
  String adminTargetFor(String month) {
    return '$month মাসের ERP টার্গেট';
  }

  @override
  String get adminTargetNotes => 'নোট (ইচ্ছা হলে)';

  @override
  String get adminTargetAmountError => 'অন্তত একটি টাকার অঙ্ক লিখুন।';

  @override
  String get adminTargetSetTitle => 'এই টার্গেট দেবেন?';

  @override
  String get adminTargetRemoveTitle => 'এই টার্গেট মুছবেন?';

  @override
  String get adminTargetRemove => 'টার্গেট মুছুন';

  @override
  String get adminTargetErpNote => 'সাথে সাথে ERP তে সেভ হবে।';

  @override
  String get adminTargetSaved => 'টার্গেট ERP তে সেভ হয়েছে।';

  @override
  String get adminTargetRemoved => 'টার্গেট মুছে ফেলা হয়েছে।';

  @override
  String adminTargetErpRejected(String message) {
    return 'ERP নেয়নি: $message';
  }

  @override
  String get adminFieldMonthToDate => 'মাঠ, মাসের এ পর্যন্ত';

  @override
  String adminErpAsOf(String time) {
    return 'ERP, $time পর্যন্ত';
  }

  @override
  String adminErpSource(String name) {
    return 'ERP: $name';
  }

  @override
  String get adminErpCorrectionTitle => 'ERP তে সংশোধন';

  @override
  String attOverrideStatusErp(String status) {
    return 'ERP তে সংশোধন করা হয়েছে: $status';
  }

  @override
  String get adminStatsTitle => 'কাজের হিসাব ও অবস্থান';

  @override
  String get adminStatsDay => 'দিন';

  @override
  String get adminStatsMonth => 'মাস';

  @override
  String get adminStatsNone => 'এই সময়ে এই স্টাফের কোনো কাজ নেই।';

  @override
  String adminStatsPlace(String what, String place, String count) {
    return '$what: $count জনের মধ্যে $place';
  }

  @override
  String get adminStatsVisits => 'ভিজিট';

  @override
  String get adminStatsVisitsCount => 'ভিজিট';

  @override
  String get adminStatsUnique => 'যত গ্রাহক';

  @override
  String get adminStatsCowork => 'একসাথে ভিজিট';

  @override
  String get adminStatsDistance => 'দূরত্ব';

  @override
  String adminStatsKm(String km) {
    return '$km কিমি';
  }

  @override
  String get adminStatsCollections => 'কালেকশন';

  @override
  String adminStatsCollected(String count) {
    return 'আদায় ($countটি)';
  }

  @override
  String get adminStatsInErp => 'ERP তে উঠেছে';

  @override
  String get adminStatsErpTitle => 'ERP এর নিজের হিসাব';

  @override
  String get adminStatsErpCollected => 'আদায়';

  @override
  String get adminStatsErpField => 'ফিল্ড অ্যাপ থেকে';

  @override
  String get adminStatsErpOffice => 'অফিসে';

  @override
  String adminStatsErpSales(String count) {
    return 'বিক্রি ($countটি)';
  }

  @override
  String get adminStatsErpNote => 'মাঠের টাকার সাথে যোগ হয় না';

  @override
  String get adminStatsNotLinked => 'ERP কর্মীর সাথে যুক্ত নন: ERP হিসাব নেই।';

  @override
  String get adminStatsErpNone =>
      'ERP উত্তর দেয়নি; তার হিসাব দেখানো যাচ্ছে না।';

  @override
  String get adminStatsPromises => 'Promise';

  @override
  String get adminStatsMade => 'নেওয়া';

  @override
  String get adminStatsKept => 'রেখেছেন';

  @override
  String get adminStatsBroken => 'ভাঙা';

  @override
  String get adminStatsPartial => 'আংশিক';

  @override
  String adminStatsRepeat(String count) {
    return 'বারবার promise: $count জন গ্রাহক';
  }

  @override
  String adminStatsRepeatLine(String count, String broken) {
    return '$countটি promise · $brokenটি ভাঙা';
  }

  @override
  String get adminStatsRepeatTitle => 'বারবার promise';

  @override
  String get adminStatsSeeAll => 'সব দেখুন';

  @override
  String get adminStatsFieldWork => 'মাঠের কাজ';

  @override
  String get adminStatsPins => 'পিন';

  @override
  String adminStatsPinsLine(
    String approved,
    String rejected,
    String pending,
    String set,
  ) {
    return '$approved অনুমোদিত · $rejected বাতিল · $pending অপেক্ষায় · $set সরাসরি';
  }

  @override
  String get adminStatsPlaces => 'নতুন জায়গা';

  @override
  String get adminStatsPhones => 'ফোন নম্বর';

  @override
  String adminStatsPhonesLine(String added, String removed) {
    return '$added যোগ · $removed বাদ';
  }

  @override
  String get adminStatsTags => 'ট্যাগের অনুরোধ';

  @override
  String get adminStatsNotes => 'নোট';

  @override
  String get adminStatsAttendance => 'হাজিরা';

  @override
  String get adminStatsPresent => 'উপস্থিত দিন';

  @override
  String get adminStatsLate => 'লেট দিন';

  @override
  String get adminStatsRanking => 'অবস্থান';

  @override
  String get adminStatsPinPending => 'অপেক্ষায়';

  @override
  String get adminStatsPinApproved => 'অনুমোদিত';

  @override
  String get adminStatsPinRejected => 'বাতিল';

  @override
  String get adminStatsPinAuto => 'নিজে থেকে বসেছে';

  @override
  String get adminStatsPinSet => 'সরাসরি বসানো';

  @override
  String get addrErpLabel => 'ERP';

  @override
  String get addrErpLabelLong => 'ERP ঠিকানা';

  @override
  String get addrSecondaryLabel => 'দ্বিতীয় ঠিকানা';

  @override
  String addrAddedBy(String who) {
    return 'যোগ করেছেন: $who';
  }

  @override
  String addrChangedBy(String who) {
    return 'পরিবর্তন করেছেন: $who';
  }

  @override
  String get addrOffice => 'অফিস';

  @override
  String get addrWaitingSend => 'পাঠানোর অপেক্ষায়';

  @override
  String get addrPendingChip => 'অনুমোদনের অপেক্ষায়';

  @override
  String get addrRequestWaitingSend => 'অনুরোধ পাঠানোর অপেক্ষায়';

  @override
  String addrPendingEdit(String text) {
    return 'পরিবর্তনের অনুরোধ: $text';
  }

  @override
  String get addrPendingRemove => 'মুছে ফেলার অনুরোধ করা হয়েছে';

  @override
  String addrReasonIs(String reason) {
    return 'কারণ: $reason';
  }

  @override
  String get addrOfflineConflict =>
      'অন্য কেউ আগেই একটি ঠিকানা যোগ করেছেন, তাই আপনার ঠিকানাটি অনুমোদনের জন্য পাঠানো হয়েছে। আবার চেষ্টা করার দরকার নেই।';

  @override
  String get addrOfflineConflictShort => 'অফলাইনে যোগ করা, তখন অন্য ঠিকানা ছিল';

  @override
  String get addrAdd => 'ঠিকানা যোগ করুন';

  @override
  String get addrRequestEdit => 'পরিবর্তনের অনুরোধ';

  @override
  String get addrRequestRemove => 'মুছে ফেলার অনুরোধ';

  @override
  String get addrEditDirect => 'সম্পাদনা';

  @override
  String get addrRemoveDirect => 'মুছুন';

  @override
  String get addrHistory => 'ঠিকানার ইতিহাস';

  @override
  String get addrReasonLabel => 'কারণ';

  @override
  String get addrErrEmpty => 'ঠিকানা লিখুন';

  @override
  String get addrErrSame => 'এই ঠিকানাটিই এখন আছে';

  @override
  String addrErrTooLong(String max) {
    return 'ঠিকানা $max অক্ষরের মধ্যে রাখুন';
  }

  @override
  String addrErrReasonShort(String min) {
    return 'কারণ অন্তত $min অক্ষরে লিখুন';
  }

  @override
  String addrErrReasonLong(String max) {
    return 'কারণ $max অক্ষরের মধ্যে রাখুন';
  }

  @override
  String get addrSendRequest => 'অনুরোধ পাঠান';

  @override
  String get addrAddTitle => 'দ্বিতীয় ঠিকানা যোগ করুন';

  @override
  String get addrAddNote =>
      'ERP-র ঠিকানা যেমন আছে তেমনই থাকবে। একবার যোগ করলে এই ঠিকানা পরিবর্তন বা মুছতে অনুমোদন লাগবে।';

  @override
  String get addrRequestEditTitle => 'দ্বিতীয় ঠিকানা পরিবর্তনের অনুরোধ';

  @override
  String get addrRequestRemoveTitle => 'দ্বিতীয় ঠিকানা মুছে ফেলার অনুরোধ';

  @override
  String get addrRequestNote =>
      'ম্যানেজার সিদ্ধান্ত না দেওয়া পর্যন্ত এখনকার ঠিকানাই থাকবে। ইন্টারনেট ছাড়াও করা যায়; অনলাইনে এলে পাঠানো হবে।';

  @override
  String get addrEditDirectTitle => 'দ্বিতীয় ঠিকানা পরিবর্তন করুন';

  @override
  String get addrRemoveDirectTitle => 'দ্বিতীয় ঠিকানা মুছে ফেলুন';

  @override
  String get addrDirectNote =>
      'অনুমোদন ছাড়াই সবার জন্য সঙ্গে সঙ্গে কার্যকর হবে। ইন্টারনেট ছাড়াও করা যায়; অনলাইনে এলে পাঠানো হবে।';

  @override
  String get addrSaved => 'ঠিকানা যোগ হয়েছে';

  @override
  String get addrRequested => 'অনুরোধ অনুমোদনের জন্য পাঠানো হয়েছে';

  @override
  String get addrChanged => 'ঠিকানা পরিবর্তন হয়েছে';

  @override
  String get addrRemoved => 'ঠিকানা মুছে ফেলা হয়েছে';

  @override
  String get addrHistoryEmpty => 'এখনো কোনো পরিবর্তন নেই';

  @override
  String get addrHistoryOffline =>
      'ইন্টারনেট নেই। ঠিকানার ইতিহাস দেখতে ইন্টারনেট লাগবে।';

  @override
  String get addrStatusApplied => 'কার্যকর';

  @override
  String get addrStatusPending => 'অপেক্ষায়';

  @override
  String get addrStatusApproved => 'অনুমোদিত';

  @override
  String get addrStatusRejected => 'বাতিল';

  @override
  String get addrStatusSuperseded => 'প্রতিস্থাপিত';

  @override
  String get addrKindAdded => 'যোগ করা হয়েছে';

  @override
  String get addrKindSetByOffice => 'অফিস থেকে দেওয়া';

  @override
  String get addrKindRemovedByOffice => 'অফিস থেকে মুছে ফেলা';

  @override
  String get addrKindEditRequest => 'পরিবর্তনের অনুরোধ';

  @override
  String get addrKindConflictRequest => 'অফলাইনে যোগ, অনুমোদনের জন্য পাঠানো';

  @override
  String get addrKindRemoveRequest => 'মুছে ফেলার অনুরোধ';

  @override
  String addrDecidedBy(String who) {
    return 'সিদ্ধান্ত দিয়েছেন: $who';
  }

  @override
  String addrPrevious(String text) {
    return 'আগে ছিল: $text';
  }

  @override
  String get adminAddressTitle => 'ঠিকানার অনুরোধ';

  @override
  String adminAddressNow(String text) {
    return 'এখন: $text';
  }

  @override
  String adminAddressErp(String text) {
    return 'ERP: $text';
  }

  @override
  String get syncEntityAddress => 'দ্বিতীয় ঠিকানা';

  @override
  String get addrDecidedNotice => 'আপনার ঠিকানার অনুরোধের সিদ্ধান্ত হয়েছে';

  @override
  String get adminVisitsTitle => 'ভিজিট';

  @override
  String get adminVisitsHint => 'কে কোথা থেকে কার কাছে গেছে, পিন থেকে দূরত্ব';

  @override
  String adminVisitsOf(String name) {
    return '$name-এর ভিজিট';
  }

  @override
  String adminVisitDistance(String distance) {
    return 'দূরত্ব $distance';
  }

  @override
  String get adminVisitNoPin => 'কাস্টমারের পিন নেই';

  @override
  String get adminVisitNoPoint => 'লোকেশন পাওয়া যায়নি';

  @override
  String get adminVisitOffDuty => 'ডিউটির বাইরে, লোকেশন রাখা হয়নি';

  @override
  String get adminVisitMock => 'নকল লোকেশন';

  @override
  String adminVisitAccuracy(String distance) {
    return 'নির্ভুলতা $distance';
  }

  @override
  String adminVisitFixAt(String time) {
    return 'লোকেশন নেওয়া $time-এ';
  }

  @override
  String get adminVisitOpenCustomer => 'কাস্টমার';

  @override
  String get adminVisitOpenMap => 'ম্যাপে রুট দেখুন';

  @override
  String get adminVisitMapLabel => 'ভিজিটের জায়গা ও কাস্টমারের পিনের ম্যাপ';

  @override
  String get adminVisitPin => 'কাস্টমারের পিন';

  @override
  String get adminVisitPoint => 'ভিজিটের জায়গা';

  @override
  String get adminStaffVisitsToday => 'আজকের ভিজিট';

  @override
  String get visitOffDutyNoGps =>
      'ডিউটিতে নেই: লোকেশন নেওয়া হচ্ছে না, ভিজিট সেভ হবে';

  @override
  String get quickDeposit => 'জমা';

  @override
  String get depositScreenTitle => 'জমা';

  @override
  String get depositNow => 'জমা দিন';

  @override
  String get depositPendingTitle => 'জমা · ERP-তে পোস্টের অপেক্ষায়';

  @override
  String get depositPostedTitle => 'জমা · ERP-তে পোস্ট হয়েছে';

  @override
  String get todayDepositedShort => 'আজ জমা';

  @override
  String get homeViewDetails => 'বিস্তারিত দেখুন';

  @override
  String get homeOpenDeposit => 'জমা পাতা খুলুন';

  @override
  String get homeOpenAttendance => 'হাজিরা পাতা খুলুন';

  @override
  String get dutyGlanceEnded => 'কাজ শেষ';

  @override
  String get dutyGlanceNotStarted => 'কাজ শুরু হয়নি';

  @override
  String get promiseNewAction => 'নতুন promise';

  @override
  String get promisePickCustomer => 'কার promise? গ্রাহক বাছুন';

  @override
  String get syncDetailTitle => 'বিস্তারিত';

  @override
  String get syncTapForDetail => 'কোনো কাজে চাপলে তার সব বিস্তারিত দেখাবে';

  @override
  String get syncStateHeld => 'আগে অন্য কিছুর অপেক্ষায় (যেমন ছবি)';

  @override
  String get syncStatePending => 'পাঠানোর অপেক্ষায়';

  @override
  String get syncStateSending => 'পাঠানো হচ্ছে';

  @override
  String get syncStateFailed => 'সার্ভার গ্রহণ করেনি';

  @override
  String get syncStateDone => 'পাঠানো হয়ে গেছে';

  @override
  String get syncDetailState => 'অবস্থা';

  @override
  String get syncDetailSaved => 'ফোনে সেভ হয়েছে';

  @override
  String get syncDetailAttempts => 'চেষ্টা হয়েছে';

  @override
  String get syncDetailNextTry => 'পরের চেষ্টা';

  @override
  String get syncDetailNextTryNow => 'ইন্টারনেট পেলেই';

  @override
  String get syncDetailError => 'শেষ সমস্যা';

  @override
  String get syncDetailNone => 'নেই';

  @override
  String get syncDetailCustomer => 'গ্রাহক';

  @override
  String get syncDetailWaitsFor => 'যার অপেক্ষায়';

  @override
  String get syncDetailOp => 'পরিবর্তনের ধরন';

  @override
  String get syncDetailId => 'কাজের ID';

  @override
  String get syncDetailData => 'এই কাজে যা যা সেভ আছে';

  @override
  String get syncDiscardAction => 'মুছুন';

  @override
  String get syncDiscardTitle => 'এই কাজটি মুছবেন?';

  @override
  String syncDiscardBody(String what) {
    return 'সার্ভার এই $what গ্রহণ করেনি। মুছে ফেললে এটি আর কখনো পাঠানো হবে না, ফেরতও আনা যাবে না।';
  }

  @override
  String get syncDiscardConfirm => 'মুছে ফেলুন';

  @override
  String get syncDiscardDone => 'মুছে ফেলা হয়েছে';

  @override
  String get syncDiscardMoneyLocked =>
      'টাকার তথ্য ফোন থেকে মোছা যায় না। ম্যানেজারের সাথে কথা বলুন।';

  @override
  String get syncDetailCopy => 'সব বিস্তারিত কপি করুন';

  @override
  String get syncEntityVisitPhoto => 'ভিজিটের ছবি';

  @override
  String get syncVisitPhotoNote =>
      'ভিজিটটি সার্ভারে জমা হয়েছে। সার্ভার শুধু ছবির সংযোগ নেয়নি; ছবিটি নিরাপদে আছে। এটি মুছে ফেললে ভিজিটের কিছু হবে না।';

  @override
  String get visitSavedNoPhoto => 'ভিজিট সংরক্ষিত, কিন্তু ছবি রাখা যায়নি';

  @override
  String get actionUnderstood => 'ঠিক আছে';

  @override
  String get adminActionFailed =>
      'করা যায়নি। কিছুই বদলায়নি; আবার চেষ্টা করুন।';

  @override
  String get navigateFailed =>
      'ম্যাপ খোলা যায়নি। এই ফোনে ম্যাপ অ্যাপ বা ব্রাউজার পাওয়া যায়নি।';

  @override
  String get statusRefunded => 'ফেরত দেওয়া হয়েছে';

  @override
  String get statusReversedInErp => 'ERP থেকে বাদ দেওয়া হয়েছে';

  @override
  String get collectionNotCountedNote =>
      'এই পেমেন্ট আর কোনো হিসাবে ধরা হয় না (আজকের আদায়, হাতের নগদ, জমা)। রেকর্ডটি রাখা আছে।';

  @override
  String depositNotCountedLine(String amount, String count) {
    return 'এর মধ্যে $amount ($countটি আদায়) আর হিসাবে ধরা হয় না';
  }

  @override
  String get customerNotOnPhoneTitle => 'এই গ্রাহক এই ফোনে নেই';

  @override
  String get customerNotOnPhoneBody =>
      'সিঙ্ক হলে আসবে, অথবা এখনই আনুন (ইন্টারনেট লাগবে)।';

  @override
  String get customerNotOnPhoneLoad => 'এখনই আনুন';

  @override
  String get customerNotOnPhoneOffline =>
      'ইন্টারনেট নেই। নেট পেলে আবার চেষ্টা করুন।';

  @override
  String get customerNotOnPhoneGone => 'এই গ্রাহক এখন আপনার তালিকায় নেই।';

  @override
  String get newAssignmentsTitle => 'নতুন দায়িত্ব';

  @override
  String get newAssignmentsEmpty => 'গত ৭ দিনে নতুন কোনো গ্রাহক দেওয়া হয়নি';

  @override
  String newAssignmentsSince(String at) {
    return 'দায়িত্ব পেয়েছেন $at';
  }

  @override
  String get adminSending => 'পাঠানো হচ্ছে…';

  @override
  String adminRowsTotalOfAll(String count, String amount) {
    return 'প্রথম $countটি দেখানো · মোট $amount';
  }

  @override
  String adminFirstPageOnly(String count) {
    return 'ফোনে প্রথম $countটি দেখানো হচ্ছে। পুরো তালিকা অ্যাডমিন ওয়েবে দেখুন।';
  }

  @override
  String get promiseStatusRejected => 'সার্ভার নেয়নি';

  @override
  String get photoNotSaved =>
      'ছবি ফোনে রাখা যায়নি, তাই কিছুই সেভ হয়নি। ফোনে জায়গা খালি করে আবার চেষ্টা করুন।';

  @override
  String get noticesAllOffice => 'অফিসের সব নোটিশ';

  @override
  String get noticesAllOfficeBody =>
      'আপনার এলাকায় পাঠানো প্রতিটি নোটিশ, কে পড়েছেন তা সহ';

  @override
  String dutyNoticeSince(String time) {
    return 'ডিউটি শুরু $time';
  }

  @override
  String dutyNoticeGpsOn(String m) {
    return 'GPS চালু (±$m মি.)';
  }

  @override
  String get dutyNoticeGpsWeak => 'GPS দুর্বল';

  @override
  String get dutyNoticeGpsOff => 'GPS বন্ধ';

  @override
  String dutyNoticeLastSent(String time) {
    return 'শেষ পাঠানো $time';
  }

  @override
  String get dutyNoticeNotSent => 'এখনও কিছু পাঠানো হয়নি';

  @override
  String dutyNoticeWaiting(String n) {
    return '$nটি পাঠানোর অপেক্ষায়';
  }

  @override
  String get trackHealthNotifications =>
      'ডিউটির নোটিফিকেশন বন্ধ, তাই ফোনের উপরে ডিউটির অবস্থা দেখা যাচ্ছে না। চালু করতে চাপুন।';

  @override
  String get meSectionWork => 'কাজ ও হাজিরা';

  @override
  String get meSectionWorkHint => 'হাজিরা, ছুটি, কাজ, অনুরোধ ও মাসের হিসাব';

  @override
  String get meSectionMoney => 'টাকা';

  @override
  String get meSectionMoneyHint => 'হাতে থাকা নগদ ও হস্তান্তর';

  @override
  String get meSectionNotices => 'নোটিশ';

  @override
  String get meSectionNoticesHint => 'অফিস থেকে পাঠানো নোটিশ';

  @override
  String get meSectionData => 'সিঙ্ক ও ডাটা';

  @override
  String get meSectionDataHint => 'পাঠানোর অপেক্ষায় থাকা কাজ ও সমস্যা';

  @override
  String get meSectionTracking => 'লোকেশন ও ব্যাটারি';

  @override
  String get meSectionTrackingHint => 'ডিউটিতে লাইভ লোকেশন ঠিকমতো চলছে কি না';

  @override
  String get meSectionApp => 'অ্যাপ';

  @override
  String get meSectionAppHint => 'ভাষা, দেখার ধরন ও অ্যাপের তথ্য';

  @override
  String get meSectionOffice => 'অফিসের কাজ';

  @override
  String get meSectionOfficeHint =>
      'কর্মী, হাজিরা, টাকা ও অনুমোদন — অ্যাডমিন ট্যাবে';

  @override
  String get meAllSettings => 'সব সেটিংস';

  @override
  String get meOpenAdmin => 'অ্যাডমিন খুলুন';

  @override
  String get adminGapsTitle => 'GPS বন্ধ ও নীরব সময়';

  @override
  String get adminGapGpsOff => 'GPS বন্ধ';

  @override
  String get adminGapPermission => 'লোকেশনের অনুমতি বন্ধ';

  @override
  String get adminGapSilent => 'ফোন থেকে কোনো সাড়া নেই';

  @override
  String get adminGapStill => 'এখনও চলছে';

  @override
  String get adminGapsNone => 'ডিউটির সময়ে কোনো ফাঁক নেই';

  @override
  String adminGapsTotal(String off, String silent) {
    return 'GPS বন্ধ $off · নীরব $silent';
  }

  @override
  String get adminTasksTitle => 'কাজ';

  @override
  String get adminTasksHint => 'স্টাফকে কাজ দিন, শেষ হলে যাচাই করুন';

  @override
  String get adminTaskTabWaiting => 'যাচাই বাকি';

  @override
  String get adminTaskTabOpen => 'চলছে';

  @override
  String get adminTaskTabDone => 'শেষ';

  @override
  String get adminTaskTabCancelled => 'বাতিল';

  @override
  String adminTaskTabCount(String label, String n) {
    return '$label $n';
  }

  @override
  String adminTaskOverdueCount(String n) {
    return '$nটি কাজের শেষ তারিখ পেরিয়ে গেছে';
  }

  @override
  String get adminTaskWaitingHelp =>
      'স্টাফ কাজ শেষ বলেছেন। দেখে যাচাই করুন বা ফেরত পাঠান।';

  @override
  String get adminTaskNew => 'নতুন কাজ';

  @override
  String get adminTaskAssignee => 'যাকে দেওয়া';

  @override
  String get adminTaskNote => 'নোট';

  @override
  String get adminTaskResolveNote => 'স্টাফের নোট';

  @override
  String adminTaskResolveAt(String time) {
    return 'কাজ শেষ জানিয়েছেন $time';
  }

  @override
  String adminTaskGivenBy(String name, String time) {
    return '$name দিয়েছেন $time';
  }

  @override
  String get adminTaskVerify => 'যাচাই করে শেষ';

  @override
  String get adminTaskVerifyTitle => 'কাজটি শেষ হয়েছে বলে মানবেন?';

  @override
  String get adminTaskVerified => 'কাজটি শেষ হিসেবে মানা হয়েছে';

  @override
  String get adminTaskReject => 'ফেরত পাঠান';

  @override
  String get adminTaskRejectTitle => 'কাজটি ফেরত পাঠাবেন?';

  @override
  String get adminTaskRejectHelp =>
      'কারণটি স্টাফ দেখতে পাবেন, কাজটি আবার চালু হবে।';

  @override
  String get adminTaskRejected => 'কাজটি ফেরত পাঠানো হয়েছে';

  @override
  String get adminTaskCancel => 'কাজ বাতিল';

  @override
  String get adminTaskCancelTitle => 'কাজটি বাতিল করবেন?';

  @override
  String get adminTaskCancelHelp =>
      'স্টাফকে জানানো হবে। বাতিল কাজ আর চালু করা যায় না।';

  @override
  String get adminTaskCancelled => 'কাজটি বাতিল করা হয়েছে';

  @override
  String get adminTaskPickStaff => 'স্টাফ বেছে নিন';

  @override
  String get adminTaskStaffRequired => 'একজন স্টাফ বেছে নিতে হবে';

  @override
  String get adminTaskNoStaff => 'কাজ দেওয়ার মতো মাঠকর্মী নেই';

  @override
  String get adminTaskTitleLabel => 'কী করতে হবে';

  @override
  String get adminTaskTitleRequired => 'কাজটি লিখতে হবে';

  @override
  String get adminTaskNoteHint => 'নোট (না দিলেও চলবে)';

  @override
  String get adminTaskDueLabel => 'শেষ করার তারিখ';

  @override
  String get adminTaskDuePick => 'তারিখ বাছুন';

  @override
  String get adminTaskDueClear => 'তারিখ সরান';

  @override
  String get adminTaskDuePast => 'আজ বা পরের কোনো তারিখ দিন';

  @override
  String get adminTaskGive => 'কাজ দিন';

  @override
  String adminTaskGiveTitle(String name) {
    return '$name-কে এই কাজ দেবেন?';
  }

  @override
  String get adminTaskGiven => 'কাজ দেওয়া হয়েছে';

  @override
  String get adminRuleTaskOpen => 'স্টাফ এখনো কাজটি শেষ বলেননি।';

  @override
  String get adminRuleTaskResolved => 'কাজটি আগেই শেষ হিসেবে মানা হয়েছে।';

  @override
  String get adminRuleTaskCancelled => 'কাজটি আগেই বাতিল হয়েছে।';

  @override
  String get adminRuleTaskChanged => 'এর মধ্যে কাজটি বদলে গেছে। আবার দেখে নিন।';

  @override
  String get adminRuleTaskAssignee =>
      'এই স্টাফকে কাজ দেওয়া যায় না: তিনি বন্ধ, মাঠকর্মী নন, বা আপনার শাখার নন।';

  @override
  String get adminRuleTaskDuePast =>
      'তারিখটি পেরিয়ে গেছে। আজ বা পরের তারিখ দিন।';

  @override
  String get adminRuleReasonRequired => 'কমপক্ষে ৫ অক্ষরের কারণ লিখুন।';

  @override
  String get adminRequestsTitle => 'স্টাফের অনুরোধ';

  @override
  String get adminRequestsHint =>
      'স্টাফের অনুরোধ, রিপোর্ট ও অভিযোগ দেখুন, সমাধান করুন';

  @override
  String get adminRequestTabAction => 'কাজ বাকি';

  @override
  String get adminRequestTabMine => 'আমার কাছে';

  @override
  String adminRequestAge(String age) {
    return '$age আগে';
  }

  @override
  String get adminRequestFromLabel => 'পাঠিয়েছেন';

  @override
  String get adminRequestBranchLabel => 'শাখা';

  @override
  String get adminRequestWithLabel => 'এখন কার কাছে';

  @override
  String get adminRequestSentLabel => 'পাঠানোর সময়';

  @override
  String get adminRequestResolution => 'সমাধানের নোট';

  @override
  String get adminRequestViewOnly => 'আপনি শুধু দেখতে ও মন্তব্য করতে পারেন।';

  @override
  String get adminRequestSuperAdminLevel =>
      'এটি সুপার অ্যাডমিনের দায়িত্বে; শুধু তাঁরাই ব্যবস্থা নিতে পারেন।';

  @override
  String get adminRequestAssign => 'কাউকে দিন';

  @override
  String adminRequestAssignTitle(String name) {
    return '$name-কে এই অনুরোধ দেবেন?';
  }

  @override
  String get adminRequestAssigned => 'অনুরোধটি দেওয়া হয়েছে';

  @override
  String get adminRequestForward => 'পাঠিয়ে দিন';

  @override
  String get adminRequestForwardTo => 'কোথায় পাঠাবেন?';

  @override
  String get adminRequestForwardPerson => 'একজন নির্দিষ্ট মানুষকে';

  @override
  String adminRequestForwardTitle(String to) {
    return '$to-এর কাছে পাঠাবেন?';
  }

  @override
  String get adminRequestForwarded => 'অনুরোধটি পাঠানো হয়েছে';

  @override
  String get adminRequestResolve => 'সমাধান করুন';

  @override
  String get adminRequestResolveTitle => 'অনুরোধটি সমাধান হয়েছে বলবেন?';

  @override
  String get adminRequestResolveHelp =>
      'কী করা হয়েছে লিখুন। যিনি পাঠিয়েছেন তিনি এটি দেখবেন।';

  @override
  String get adminRequestResolved => 'অনুরোধটি সমাধান হয়েছে';

  @override
  String get adminRequestClose => 'বন্ধ করুন';

  @override
  String get adminRequestCloseTitle => 'অনুরোধটি বন্ধ করবেন?';

  @override
  String get adminRequestCloseHelp =>
      'বন্ধ অনুরোধে আর মন্তব্য করা যায় না। দরকার হলে আবার খোলা যায়।';

  @override
  String get adminRequestClosed => 'অনুরোধটি বন্ধ হয়েছে';

  @override
  String get adminRequestReopenHelp =>
      'কেন আবার খুলছেন লিখুন। আগে যার কাছে ছিল, তার কাছেই ফিরে যাবে।';

  @override
  String get adminRequestNote => 'নোট';

  @override
  String get adminRequestNoteRequired => 'একটি নোট লিখুন (সর্বোচ্চ ১০০০ অক্ষর)';

  @override
  String get adminRequestCommented => 'মন্তব্য পাঠানো হয়েছে';

  @override
  String get adminRequestPickPerson => 'কাকে দেবেন, বেছে নিন';

  @override
  String get adminRequestNoPeople => 'কাউকে পাওয়া যায়নি';

  @override
  String get adminRuleRequestClosed => 'অনুরোধটি বন্ধ হয়ে গেছে।';

  @override
  String get adminRuleRequestResolved => 'অনুরোধটি আগেই সমাধান হয়েছে।';

  @override
  String get adminRuleRequestOpen =>
      'অনুরোধটি এখনো খোলা, আবার খোলার দরকার নেই।';

  @override
  String get adminRuleRequestTarget =>
      'এই মানুষকে অনুরোধ দেওয়া যায় না: নিষ্ক্রিয়, বা অনুরোধ নিয়ে কাজ করেন না।';

  @override
  String get adminAttSumTitle => 'মাসের হাজিরার হিসাব';

  @override
  String get adminAttSumOpen => 'মাসের হিসাব';

  @override
  String get adminAttSumSortAbsent => 'বেশি অনুপস্থিত আগে';

  @override
  String get adminAttSumSortLate => 'বেশি দেরি আগে';

  @override
  String get adminAttSumSortName => 'নাম অনুযায়ী';

  @override
  String adminAttSumTotals(
    String people,
    String absent,
    String late,
    String leave,
  ) {
    return '$people জন · মোট অনুপস্থিত $absent দিন · দেরি $late দিন · ছুটি $leave দিন';
  }

  @override
  String adminAttSumSoFar(String date) {
    return '$date পর্যন্ত হিসাব';
  }

  @override
  String get adminAttSumNote =>
      'সার্ভারের হিসাব। দেরির জন্য কাটা দিন অনুপস্থিতের মধ্যে ধরা নেই।';

  @override
  String adminAttSumLine(String present, String late, String leave) {
    return 'উপস্থিত $present দিন · দেরি $late দিন · ছুটি $leave দিন';
  }

  @override
  String adminAttSumHalfDays(String n) {
    return 'অর্ধেক দিন $n';
  }

  @override
  String adminAttSumLateCut(String n) {
    return 'দেরির জন্য কাটা $n দিন';
  }

  @override
  String adminAttSumLateTime(String time) {
    return 'মোট দেরি $time';
  }

  @override
  String adminAttSumOvertime(String time) {
    return 'বাড়তি কাজ $time';
  }

  @override
  String adminAttSumOffWorked(String n) {
    return 'ছুটির দিনে কাজ $n দিন';
  }

  @override
  String adminAttSumAbsent(String n) {
    return 'অনুপস্থিত $n দিন';
  }

  @override
  String get adminAttSumNoAbsent => 'কোনো দিন অনুপস্থিত নয়';

  @override
  String get adminMoveTitle => 'গ্রাহক অন্যকে দিন';

  @override
  String get adminMoveOpen => 'গ্রাহক অন্য কর্মীকে দিন';

  @override
  String adminMoveFrom(String name, String n) {
    return '$name-এর গ্রাহক: $n জন';
  }

  @override
  String get adminMoveReceiver => 'যিনি গ্রাহক পাবেন';

  @override
  String get adminMovePickReceiver => 'কার কাছে যাবে, বাছুন';

  @override
  String get adminMoveSamePerson =>
      'একই কর্মীকে দেওয়া যায় না। অন্য কাউকে বাছুন।';

  @override
  String get adminMovePickCustomers => 'অন্তত একজন গ্রাহক বাছুন';

  @override
  String adminMoveTooMany(String n) {
    return 'একবারে $n জনের বেশি গ্রাহক সরানো যায় না';
  }

  @override
  String get adminMoveReason => 'কারণ';

  @override
  String get adminMoveReasonError => 'কমপক্ষে ৩ অক্ষরের কারণ লিখুন।';

  @override
  String get adminMoveNoCustomers => 'এই কর্মীর কাছে কোনো গ্রাহক নেই';

  @override
  String get adminMoveFilterHint => 'নাম বা কোড দিয়ে খুঁজুন';

  @override
  String adminMoveSelectAll(String n) {
    return 'সব বাছুন ($n জন)';
  }

  @override
  String adminMoveDue(String amount) {
    return 'বাকি $amount';
  }

  @override
  String adminMovePicked(String n) {
    return '$n জন গ্রাহক বাছা হয়েছে';
  }

  @override
  String get adminMoveSend => 'গ্রাহক সরান';

  @override
  String get adminMoveConfirmTitle => 'গ্রাহক সরাবেন?';

  @override
  String adminMoveConfirmLine(String n, String from, String to) {
    return '$n জন গ্রাহক $from থেকে $to-এর কাছে যাবে';
  }

  @override
  String adminMoveReasonLine(String reason) {
    return 'কারণ: $reason';
  }

  @override
  String get adminMoveSent => 'গ্রাহক সরানো হয়েছে';

  @override
  String adminMoveResultAll(String n) {
    return '$n জন গ্রাহক সরানো হয়েছে।';
  }

  @override
  String adminMoveResult(String n, String skipped) {
    return '$n জন গ্রাহক সরানো হয়েছে। $skipped জন সরানো হয়নি: তাঁরা আগেই ওই কর্মীর ছিলেন, বা আপনার এলাকার বাইরে।';
  }

  @override
  String get adminMoveNoReceiver => 'গ্রাহক দেওয়ার মতো অন্য মাঠকর্মী নেই';

  @override
  String get adminRuleAssignmentChanged =>
      'এর মধ্যে এই গ্রাহকদের দায়িত্ব বদলে গেছে। তালিকা আবার দেখে নিন।';

  @override
  String get adminUTargetTitle => 'দৈনিক লক্ষ্য';

  @override
  String adminUTargetLine(String amount, String visits) {
    return '$amount · $visitsটি ভিজিট';
  }

  @override
  String get adminUTargetToday => 'আজকের লক্ষ্য';

  @override
  String get adminUTargetSource => 'কোন লক্ষ্য';

  @override
  String adminUTargetBranchDefault(String line) {
    return 'শাখার লক্ষ্য: $line';
  }

  @override
  String adminUTargetAheadSet(String date, String line) {
    return '$date থেকে নতুন লক্ষ্য: $line';
  }

  @override
  String adminUTargetAheadCleared(String date) {
    return '$date থেকে শাখার লক্ষ্যে ফিরবে';
  }

  @override
  String get adminUTargetSet => 'লক্ষ্য ঠিক করুন';

  @override
  String get adminUTargetClear => 'শাখার লক্ষ্যে ফেরান';

  @override
  String get adminUTargetClearTitle => 'শাখার লক্ষ্যে ফেরাবেন?';

  @override
  String get adminUTargetCleared => 'শাখার লক্ষ্যে ফেরানো হয়েছে';

  @override
  String get adminUTargetHistory => 'লক্ষ্য বদলের ইতিহাস';

  @override
  String get adminUTargetNoHistory => 'এখনো কোনো ব্যক্তিগত লক্ষ্য দেওয়া হয়নি';

  @override
  String get adminUTargetHistCleared => 'শাখার লক্ষ্যে ফেরানো';

  @override
  String adminUTargetFromDate(String date) {
    return '$date থেকে';
  }

  @override
  String get adminUTargetLater => 'সামনে চালু হবে';

  @override
  String adminUTargetSetTitle(String name) {
    return '$name-এর দৈনিক লক্ষ্য ঠিক করবেন?';
  }

  @override
  String adminUTargetConfirmLine(String amount, String visits) {
    return 'প্রতিদিন $amount আদায় ও $visitsটি ভিজিট';
  }

  @override
  String get adminUTargetSaved => 'লক্ষ্য সেভ হয়েছে';

  @override
  String get adminUTargetAmount => 'দৈনিক আদায়ের লক্ষ্য';

  @override
  String get adminUTargetAmountError => 'টাকার অঙ্ক ঠিকমতো লিখুন (০ বা বেশি)';

  @override
  String get adminUTargetVisits => 'দৈনিক ভিজিট';

  @override
  String adminUTargetVisitsError(String max) {
    return '০ থেকে $max এর মধ্যে ভিজিটের সংখ্যা লিখুন';
  }

  @override
  String get adminUTargetFromLabel => 'কবে থেকে চালু';

  @override
  String adminUTargetFromToday(String date) {
    return 'আজ, $date';
  }

  @override
  String get adminUTargetFromPast => 'আজকের আগের দিন থেকে দেওয়া যায় না';

  @override
  String get adminUTargetReason => 'কারণ';

  @override
  String get adminUTargetReasonError => '৩ থেকে ৩০০ অক্ষরের কারণ লিখুন।';

  @override
  String get adminRuleTargetPast =>
      'আজকের আগের দিনের লক্ষ্য বদলানো যায় না। আজ বা পরের কোনো দিন থেকে দিন।';

  @override
  String get adminRuleTargetNoStaff =>
      'এই কর্মী আপনার এলাকার সক্রিয় মাঠকর্মী নন।';

  @override
  String get syncEntityHandover => 'হস্তান্তর';

  @override
  String get syncEntityCashClosing => 'দিনের নগদ হিসাব';

  @override
  String get syncEntityContact => 'যোগাযোগের চেষ্টা';

  @override
  String get syncEntityNoticeRead => 'নোটিশ পড়া';

  @override
  String get syncEntityTaskDone => 'কাজ শেষের খবর';

  @override
  String get syncEntitySelfie => 'হাজিরার ছবি';

  @override
  String get syncEntityPhone => 'ফোন নম্বর';

  @override
  String get syncEntityProspect => 'সম্ভাব্য গ্রাহক';

  @override
  String get syncEntityRequest => 'অনুরোধ';

  @override
  String get syncEntityRequestComment => 'অনুরোধে মন্তব্য';

  @override
  String get errorLocalReadBody =>
      'ফোনের তথ্য পড়া যায়নি। আবার চেষ্টা করুন; কিছুই মুছে যায়নি।';

  @override
  String get trackingPausedBreak =>
      'বিরতি — লোকেশন বন্ধ। বিরতি শেষ হলে আবার চালু হবে।';

  @override
  String trackBufWaiting(String n) {
    return 'ফোনে পাঠানোর অপেক্ষায় আছে $nটি লোকেশন';
  }

  @override
  String trackBufSetAside(String n) {
    return 'আজ সার্ভার $nটি লোকেশন নেয়নি — সেগুলো ফোনে আলাদা করে রাখা আছে';
  }

  @override
  String trackBufDropped(String n) {
    return 'আজ না-পাঠানো লোকেশন খুব বেশি জমে যাওয়ায় সবচেয়ে পুরোনো $nটি বাদ গেছে';
  }

  @override
  String get oemGuideTranssionName => 'Tecno / Infinix / itel (HiOS, XOS)';

  @override
  String get oemGuideTranssionStep1 =>
      'Phone Master অ্যাপ → Auto-start management (অটো-স্টার্ট) → এই অ্যাপ চালু করুন';

  @override
  String get oemGuideTranssionStep2 =>
      'সেটিংস → Apps → [এই অ্যাপ] → Battery → No restrictions (বা Allow background activity)';

  @override
  String get oemGuideTranssionStep3 =>
      'সাম্প্রতিক অ্যাপ (Recent) খুলুন → এই অ্যাপের কার্ড নিচে টেনে লক (তালা) করুন';

  @override
  String get mapFallbackNotice =>
      'মানচিত্র সেবা পাওয়া যাচ্ছে না, বিকল্প মানচিত্র দেখানো হচ্ছে';

  @override
  String mapClusterA11y(String n) {
    return '$n জন কাস্টমার এখানে; কাছে যেতে চাপুন';
  }

  @override
  String get offlineMapTitle => 'অফলাইন মানচিত্র';

  @override
  String get offlineMapHint => 'ফোনে রাখা মানচিত্রের ছবি; নেট ছাড়াও দেখা যায়';

  @override
  String offlineMapUsed(String size) {
    return '$size MB ব্যবহৃত';
  }

  @override
  String offlineMapCap(String size) {
    return 'সর্বোচ্চ $size MB; পুরোনো ছবি নিজে থেকে মুছে যায়';
  }

  @override
  String get offlineMapClear => 'মানচিত্রের ক্যাশ মুছুন';

  @override
  String get offlineMapClearHint =>
      'শুধু মানচিত্রের ছবি মোছে; আপনার কোনো কাজ বা তথ্য মোছে না';

  @override
  String get offlineMapCleared => 'মানচিত্রের ক্যাশ মোছা হয়েছে';

  @override
  String get offlineMapDownload => 'আমার এলাকা ডাউনলোড করুন';

  @override
  String get offlineMapDownloadHint =>
      'আপনার কাস্টমারদের এলাকা, নেট ছাড়া দেখার জন্য';

  @override
  String offlineMapEstimate(String tiles, String size, String area) {
    return '$tilesটি ছবি, প্রায় $size MB, $area বর্গকিমি';
  }

  @override
  String offlineMapProgress(String done, String total) {
    return '$done / $total ছবি';
  }

  @override
  String get offlineMapDone => 'এলাকা ডাউনলোড হয়েছে';

  @override
  String get offlineMapCancelled => 'ডাউনলোড বাতিল হয়েছে';

  @override
  String get offlineMapFailed => 'ডাউনলোড থেমে গেছে; নেট দেখে আবার চেষ্টা করুন';

  @override
  String offlineMapTooBig(String area, String max) {
    return 'এলাকা $area বর্গকিমি; সর্বোচ্চ $max বর্গকিমি নামানো যায়';
  }

  @override
  String get offlineMapTooMany => 'এত ছবি ফোনের মানচিত্র ক্যাশে ধরবে না';

  @override
  String get offlineMapNoPins =>
      'কোনো কাস্টমারের লোকেশন নেই, তাই নামানোর এলাকা নেই';

  @override
  String get offlineMapNotAllowed =>
      'এই মানচিত্র সেবা অফলাইনে রাখার অনুমতি দেয় না; দেখা মানচিত্রটুকুই ফোনে থাকে';

  @override
  String fixGood(String accuracy) {
    return 'অবস্থান নির্ভুল ±$accuracy';
  }

  @override
  String fixWeak(String accuracy) {
    return 'অবস্থান মোটামুটি ±$accuracy';
  }

  @override
  String fixPoor(String accuracy) {
    return 'অবস্থান অস্পষ্ট ±$accuracy';
  }

  @override
  String get fixAccuracyUnknown => 'নির্ভুলতা অজানা';

  @override
  String get fixStillSaves => 'তবুও সেভ করা যাবে';

  @override
  String get pinCheckNear => 'গ্রাহকের পিনের কাছে';

  @override
  String get pinCheckFar => 'পিন থেকে দূরে';

  @override
  String get pinCheckUncertain => 'পিনের কাছে কি না নিশ্চিত নয়';

  @override
  String get pinCheckNoPin => 'গ্রাহকের পিন নেই';

  @override
  String get pinCheckNoLocation => 'অবস্থান নেই';

  @override
  String pinUncertainNear(String distance) {
    return 'পিনের কাছে কি না নিশ্চিত নয় (পিন থেকে প্রায় $distance)';
  }

  @override
  String farBodyRough(String distance, String accuracy) {
    return 'আপনি গ্রাহকের পিন থেকে প্রায় $distance দূরে আছেন (অবস্থান ±$accuracy)। তবুও রেকর্ড করা যাবে; অফিস দূরত্বটি দেখতে পাবে।';
  }

  @override
  String farBodyUnknown(String distance) {
    return 'আপনি গ্রাহকের পিন থেকে প্রায় $distance দূরে আছেন (নির্ভুলতা অজানা)। তবুও রেকর্ড করা যাবে; অফিস দূরত্বটি দেখতে পাবে।';
  }

  @override
  String adminVisitUncertain(String distance, String accuracy) {
    return 'দূরত্ব $distance, অবস্থান ±$accuracy: নিশ্চিত নয়';
  }

  @override
  String get distanceOffDutyHint => 'ডিউটি শুরু করলে দূরত্ব দেখাবে';

  @override
  String get locationGateStepPrecise => 'সঠিক লোকেশন (Precise) চালু করুন';

  @override
  String get locationGateStepPreciseHint =>
      'এখন ফোন শুধু আনুমানিক লোকেশন দিচ্ছে, তাই আপনার অবস্থান কয়েক কিলোমিটার ভুল হতে পারে। বোতাম চাপুন এবং \"সঠিক\" (Precise) বেছে নিন। সেটিংস খুললে: অনুমতি → লোকেশন → \"সঠিক লোকেশন ব্যবহার করুন\" চালু করুন, তারপর অ্যাপে ফিরে আসুন।';

  @override
  String get locationGateAllowPrecise => 'সঠিক লোকেশন চালু করুন';

  @override
  String todayDoneSection(String n) {
    return 'হয়ে গেছে ($n)';
  }

  @override
  String get todayDoneShow => 'দেখতে চাপুন';

  @override
  String get todayDoneHide => 'লুকাতে চাপুন';

  @override
  String homeDayProgress(String done, String total) {
    return 'আজ $done/$total জন গ্রাহক হয়ে গেছে';
  }

  @override
  String get homeNextCustomer => 'পরের গ্রাহক (সবচেয়ে কাছে)';

  @override
  String trackBufStatesSetAside(String n) {
    return 'আজ সার্ভার $nটি অবস্থার খবর (GPS, অনুমতি) নেয়নি — সেগুলো ফোনে আলাদা করে রাখা আছে';
  }

  @override
  String get syncConflictHintManagerReview =>
      'ম্যানেজার গ্রাহকের সাথে যাচাই করে সিদ্ধান্ত নেবেন।';

  @override
  String get syncConflictHintOfficeFix =>
      'ইআরপির দিকে একটি সমস্যা আছে; অফিস ঠিক করবে।';

  @override
  String get syncConflictHintSentForApproval =>
      'আপনার পরিবর্তন ম্যানেজারের অনুমোদনের অপেক্ষায়।';

  @override
  String get syncConflictKeepReceipt => 'রসিদ রেখে দিন। আবার টাকা নেবেন না।';

  @override
  String syncConflictNotifiedAt(String time) {
    return 'অফিসকে জানানো হয়েছে: $time';
  }

  @override
  String syncOnPhone(String count) {
    return 'ফোনে $countটি';
  }

  @override
  String syncConflictCallManager(String name) {
    return 'ম্যানেজারকে কল করুন ($name)';
  }

  @override
  String syncConflictAskManager(String name) {
    return 'ম্যানেজারকে জানান ($name)';
  }

  @override
  String adminStageFigure(String label, String money, String count) {
    return '$label: $money ($countটি)';
  }

  @override
  String adminStageFigureShort(String label, String money) {
    return '$label $money';
  }

  @override
  String adminGroupProblems(String n) {
    return '$nটি সমস্যা';
  }

  @override
  String adminWaitingFor(String time) {
    return '$time ধরে অপেক্ষায়';
  }

  @override
  String adminLeaveTakenThisYear(String n) {
    return 'এ বছর আগে $n দিন ছুটি নিয়েছেন';
  }

  @override
  String adminLeaveOverlap(String name, String from, String to, String state) {
    return 'একই সময়ে ছুটিতে: $name ($from–$to, $state)';
  }

  @override
  String get adminLeaveOverlapApproved => 'মঞ্জুর';

  @override
  String get adminLeaveOverlapPending => 'অপেক্ষায়';

  @override
  String get invoicePaymentsTitle => 'এই চালানের টাকা';

  @override
  String get invoicePaymentsErp => 'ERP তে জমা';

  @override
  String get invoicePaymentsPending => 'ERP তে বাকি (মাঠে নেওয়া)';

  @override
  String get invoicePaymentReversed => 'ERP তে বাতিল';

  @override
  String get invoicePaymentNoAllocation => 'কোন কিস্তিতে গেছে ERP জানায়নি';

  @override
  String invoicePaymentWentTo(String lines) {
    return 'কিস্তিতে গেছে: $lines';
  }

  @override
  String invoiceInstallmentShare(String seq, String money) {
    return '$seq নং ($money)';
  }

  @override
  String get invoicePendingAllocation =>
      'কোন কিস্তিতে যাবে, ERP তে উঠলে জানা যাবে';

  @override
  String get scheduleNextDue => 'পরের কিস্তি';

  @override
  String get adminNowTitle => 'এখনই দেখুন';

  @override
  String adminNowChip(String name, String n) {
    return '$name · $n';
  }

  @override
  String get teamTodayTitle => 'দল আজ';

  @override
  String get teamTodayAll => 'সবাই';

  @override
  String teamTodayVisits(String n) {
    return '$nটি ভিজিট';
  }

  @override
  String teamTodayPosted(String money) {
    return 'ERP তে জমা $money';
  }

  @override
  String teamTodayPending(String money) {
    return 'ERP তে বাকি $money';
  }

  @override
  String pinAddressSuggestion(String line) {
    return 'এখানকার ঠিকানা (প্রস্তাব): $line';
  }

  @override
  String adminPromiseMadeBy(String name) {
    return 'Promise করেছেন $name';
  }

  @override
  String adminPromiseFollowUpBy(String name) {
    return 'দেখবেন $name';
  }

  @override
  String get adminPromiseMakerLabel => 'Promise করেছেন';

  @override
  String get adminPromiseFollowUpLabel => 'যিনি দেখবেন';
}
