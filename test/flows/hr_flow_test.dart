import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/api/api_models.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/features/hr/src/hr_data.dart';
import 'package:staff_app/features/hr/src/hr_domain.dart';
import 'package:staff_app/features/hr/src/hr_offday_screen.dart' show HrOffDayTodayCard;
import 'package:staff_app/l10n/app_localizations.dart';

import 'helpers.dart';

/// ERP HR on the phone (FR-M-092, contract 1.59.0): my ERP attendance month, my weekly off with the work / off
/// choice, my payslip, my advance and my ERP target. Every figure is the ERP's; the phone shows, explains and
/// caches it.

/// The ERP's November for a staff member: one big late (half day), one off-day duty, one absent day.
Json novemberErpMonth() => {
      'days': [
        {
          'businessDate': '2026-11-13', 'status': 'half_day', 'dayKind': 'working', 'shiftStart': '09:00', 'shiftEnd': '18:00', //
          'firstIn': '2026-11-13T05:30:00.000Z', 'lastOut': '2026-11-13T12:00:00.000Z', 'lateMin': 150, 'lateKind': 'big',
          'halfDay': true, 'offDayDuty': false, 'overtimeMin': 0, 'planChoice': null, 'source': 'app', 'corrected': false,
          'correction': null, 'locked': false,
        },
        {
          'businessDate': '2026-11-14', 'status': 'off_day_duty', 'dayKind': 'weekly_off', 'firstIn': '2026-11-14T03:10:00.000Z', //
          'lastOut': '2026-11-14T15:00:00.000Z', 'lateMin': 0, 'lateKind': 'none', 'halfDay': false, 'offDayDuty': true,
          'overtimeMin': 120, 'planChoice': 'work', 'source': 'app', 'corrected': false, 'correction': null, 'locked': false,
        },
        {
          'businessDate': '2026-11-12', 'status': 'absent', 'dayKind': 'working', 'lateMin': 0, 'lateKind': 'none', //
          'halfDay': false, 'offDayDuty': false, 'overtimeMin': 0, 'corrected': true,
          'correction': {'reason': 'ছুটি দেওয়া হয়েছে', 'byName': 'মোস্তফা কামাল', 'at': '2026-11-15T04:00:00.000Z'}, 'locked': false,
        },
      ],
      'summary': {
        'presentDays': 10, 'absentDays': 1, 'halfDays': 1, 'manualHalfDays': 0, 'holidays': 1, 'weeklyOffs': 2, //
        'offDayDuties': 1, 'pendingDays': 0, 'smallLates': 2, 'bigLates': 1, 'lateDeductionDays': 0.5,
        'overtimeNormalMin': 0, 'overtimeOffDayMin': 120, 'overtimeDays': 1, 'payableDays': 27.5,
        'offDayDutyRate': '1.50', 'offDayDutyPayPoisha': 30000, 'locked': false,
      },
    };

/// October's payslip as the ERP made it (the contract's own example, rounded for the test).
Json octoberPayslip() => {
      'items': [
        {
          'month': '2026-10', 'status': 'finalized', 'finalizedAt': '2026-11-02T04:00:00.000Z',
          'components': [
            {'key': 'basic_salary', 'amountPoisha': 1200000},
            {'key': 'mobile_allowance', 'amountPoisha': 50000},
          ],
          'grossPoisha': 1500000,
          'perDayRatePoisha': 50000,
          'attendance': {
            'daysInMonth': 31, 'notEmployedDays': 0, 'absentDays': 3, 'halfDays': 1, 'smallLates': 3, //
            'smallLateDeductionDays': 1, 'holidays': 1, 'weeklyOffs': 4, 'offDayDuties': 1, 'pendingDays': 0,
          },
          'deductions': {'absentPoisha': 150000, 'halfDayPoisha': 25000, 'latePoisha': 50000, 'notEmployedPoisha': 0, 'totalPoisha': 225000, 'appliedPoisha': 225000, 'capped': false},
          'additions': {'offDayPayPoisha': 30000, 'performanceBonusPoisha': 50000, 'overtimeBonusPoisha': 0, 'totalPoisha': 80000},
          'advance': {'outstandingPoisha': 350000, 'plannedPoisha': 100000, 'deductionPoisha': 100000, 'carriedForwardPoisha': 250000},
          'netPoisha': 1255000, 'paidPoisha': 1000000, 'unpaidPoisha': 255000, 'updatedAt': '2026-11-02T04:00:00.000Z',
        },
      ],
      'advances': {
        'outstandingPoisha': 350000, 'advancedPoisha': 650000, 'recoveredPoisha': 300000, 'plannedNextDeductionPoisha': 100000, //
        'items': [
          {'id': '41', 'date': '2026-09-10', 'amountPoisha': 500000, 'plannedMonthlyDeductionPoisha': 100000, 'notes': 'পরিবারের জন্য'},
        ],
      },
    };

Json novemberTarget() => {
      'salesTargetPoisha': 50000000,
      'collectionTargetPoisha': 30000000,
      'notes': 'উৎসবের মাস',
      'salesPoisha': 12500000,
      'collectionsPoisha': 15000000,
      'salesAchievementPct': 25,
      'collectionAchievementPct': 50,
      'branches': [
        {'branchId': 'b-1', 'erpBranchId': '3', 'name': {'bn': 'বরিশাল', 'en': 'Barishal'}, 'erpBranchName': 'Barishal', 'salesPoisha': 10000000, 'salesCount': 4, 'collectionsPoisha': 12000000},
        {'branchId': null, 'erpBranchId': '9', 'name': null, 'erpBranchName': 'Pirojpur', 'salesPoisha': 2500000, 'salesCount': 1, 'collectionsPoisha': 3000000},
      ],
    };

/// Fridays and Saturdays off, so 2026-11-20 and 2026-11-21 are the next off days after the 15th.
Json novemberSchedule() => {
      'shift': {'scope': 'employee', 'start': '09:00', 'end': '18:00', 'graceMin': 15},
      'weeklyOffs': [5, 6],
      'weeklyOffsScope': 'employee',
      'holidays': [
        {'date': '2026-11-25', 'name': 'স্থানীয় মেলা'},
      ],
    };

void main() {
  group('data', () {
    late Harness h;
    setUp(() => h = Harness());
    // The container goes first: these tests watch providers that read the database through a stream, and the
    // database cannot close while one is still subscribed.
    tearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final db = h.container.read(databaseProvider);
      h.container.dispose();
      await db.close();
    });

    /// Keeps a provider alive for the test and always lets go at the end (a stream left open would hold the
    /// database open and the test would time out instead of failing).
    void watch<T>(ProviderListenable<T> p) {
      final sub = h.container.listen(p, (_, _) {});
      addTearDown(sub.close);
    }

    test('the month is fetched, read and kept on the phone; offline it is still there', () async {
      await h.signIn();
      h.api.hrSync = true;
      h.api.hrMonths['2026-11'] = novemberErpMonth();
      watch(hrMonthViewProvider('2026-11'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      var view = h.read(hrMonthViewProvider('2026-11'));
      expect(view.error, isNull);
      expect(view.data!.source, HrSource.erp);
      expect(view.data!.summary!.payableDays, 27.5);
      expect(view.data!.days.length, 3);

      // Offline: the fetch fails and the phone's own copy is shown, marked as such.
      h.api.offline = true;
      h.container.invalidate(hrRefreshProvider((what: HrWhat.month, month: '2026-11')));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      view = h.read(hrMonthViewProvider('2026-11'));
      expect(view.error, HrError.offline);
      expect(view.fromCache, isTrue);
      expect(view.data!.summary!.payableDays, 27.5, reason: 'the stored answer is still readable');
    });

    test('the office has not turned the ERP link on: the feature hides itself', () async {
      await h.signIn();
      h.api.hrSync = false;
      watch(hrAvailabilityProvider);
      watch(hrPayslipsViewProvider('2026-10'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(h.read(hrPayslipsViewProvider('2026-10')).error, HrError.featureOff);
      expect(h.read(hrAvailabilityProvider).value, HrAvailability.off);
      expect(h.read(hrShownProvider), isFalse);
    });

    test('the attendance route does not refuse while the link is off, but its reason hides the feature too', () async {
      await h.signIn();
      h.api.hrSync = false;
      watch(hrAvailabilityProvider);
      watch(hrMonthViewProvider('2026-11'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final view = h.read(hrMonthViewProvider('2026-11'));
      expect(view.error, isNull, reason: 'a 200 with the app\'s own figures');
      expect(view.data!.source, HrSource.local);
      expect(view.data!.reason, HrLocalReason.hrSyncOff);
      expect(h.read(hrShownProvider), isFalse);
    });

    // ── Owner report 2026-12-03: the screens stayed hidden after the office turned `erp.hrSync` on. ──

    int scheduleCalls() => h.api.requestLog.where((r) => r == 'GET /hr/me/schedule').length;

    test('a stored "off" older than an hour is asked again, and the screens come back once the office turned the link on', () async {
      await h.signIn();
      final db = h.read(databaseProvider);
      await db.kvSet('hr.feature', HrFeatureState.encode(HrAvailability.off, h.clock.nowUtc().subtract(const Duration(hours: 2))));
      h.api.hrSync = true;
      watch(hrShownProvider);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(scheduleCalls(), 1, reason: 'one cheap re-check');
      expect(h.read(hrAvailabilityProvider).value, HrAvailability.on);
      expect(h.read(hrShownProvider), isTrue);
    });

    test('an older app\'s bare "off" (no time) is asked again at once', () async {
      await h.signIn();
      await h.read(databaseProvider).kvSet('hr.feature', '"off"');
      h.api.hrSync = true;
      watch(hrShownProvider);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(h.read(hrShownProvider), isTrue);
    });

    test('a fresh "off" is trusted for an hour; after it, the next successful sync asks again', () async {
      await h.signIn();
      h.api.hrSync = false;
      watch(hrShownProvider);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(h.read(hrShownProvider), isFalse);
      final asked = scheduleCalls();

      // Within the hour: a sync does not ask again.
      h.clock.advance(const Duration(minutes: 30));
      await h.read(syncEngineProvider).syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(scheduleCalls(), asked);

      // The office turns the link on; after the hour the next sync finds it.
      h.api.hrSync = true;
      h.clock.advance(const Duration(minutes: 31));
      await h.read(syncEngineProvider).syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(scheduleCalls(), asked + 1);
      expect(h.read(hrShownProvider), isTrue);
    });

    test('a known "on" is never re-checked in the background', () async {
      await h.signIn();
      await h.read(databaseProvider).kvSet('hr.feature', HrFeatureState.encode(HrAvailability.on, DateTime.utc(2020)));
      watch(hrShownProvider);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(scheduleCalls(), 0);
    });

    test('an HR change on the sync feed turns a stored "off" on at once', () async {
      await h.signIn();
      await h.read(databaseProvider).kvSet('hr.feature', HrFeatureState.encode(HrAvailability.off, h.clock.nowUtc()));
      watch(hrShownProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(h.read(hrShownProvider), isFalse);
      h.api.serverChange('hr_month', 'u-fs-014:2026-11', {'month': '2026-11', ...novemberErpMonth()});
      await h.read(syncEngineProvider).syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(h.read(hrShownProvider), isTrue);
    });

    test('"HR off in the ERP" keeps the screens, with its reason, instead of hiding them', () async {
      await h.signIn();
      h.api.hrSync = true;
      h.api.hrMonths['2026-11'] = {...novemberErpMonth(), 'source': 'local', 'reason': 'erp_hr_off'};
      watch(hrMonthViewProvider('2026-11'));
      watch(hrShownProvider);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(h.read(hrMonthViewProvider('2026-11')).data!.reason, HrLocalReason.erpHrOff);
      expect(h.read(hrShownProvider), isTrue);
    });

    test('the re-check rule: off or unknown and an hour old', () {
      final now = DateTime.utc(2026, 12, 3, 6);
      expect(hrNeedsRecheck(HrFeatureState.unknown, now), isTrue);
      expect(hrNeedsRecheck(HrFeatureState(HrAvailability.off, now.subtract(const Duration(minutes: 59))), now), isFalse);
      expect(hrNeedsRecheck(HrFeatureState(HrAvailability.off, now.subtract(const Duration(hours: 1))), now), isTrue);
      expect(hrNeedsRecheck(const HrFeatureState(HrAvailability.on, null), now), isFalse);
      expect(HrFeatureState.decode('"on"').availability, HrAvailability.on);
      expect(HrFeatureState.decode('{"v":"off","at":"2026-12-03T05:00:00Z"}').checkedAt, DateTime.utc(2026, 12, 3, 5));
      expect(HrFeatureState.decode('garbage').availability, HrAvailability.unknown);
    });

    test('an account not joined to an ERP employee keeps the feature, with the message', () async {
      await h.signIn();
      h.api.hrSync = true;
      h.api.hrLinked = false;
      watch(hrAvailabilityProvider);
      watch(hrPerformanceViewProvider('2026-11'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(h.read(hrPerformanceViewProvider('2026-11')).error, HrError.notLinked);
      expect(h.read(hrShownProvider), isTrue, reason: 'the office can still join the account');
    });

    test('the ERP itself is down: the screen says so and keeps what the phone has', () async {
      await h.signIn();
      h.api.hrSync = true;
      h.api.hrPayslips['2026-10'] = octoberPayslip();
      watch(hrPayslipsViewProvider('2026-10'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(h.read(hrPayslipsViewProvider('2026-10')).data!.first!.netPoisha, 1255000);

      h.api.hrPayslips.clear();
      h.api.hrErpDown = true;
      h.container.invalidate(hrRefreshProvider((what: HrWhat.payslips, month: '2026-10')));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final view = h.read(hrPayslipsViewProvider('2026-10'));
      expect(view.error, HrError.erpUnavailable);
      expect(view.data!.first!.netPoisha, 1255000, reason: 'never thrown away');
    });

    test('an ERP change on the sync feed replaces the stored month without a fetch', () async {
      await h.signIn();
      h.api.hrSync = true;
      h.api.hrMonths['2026-11'] = novemberErpMonth();
      watch(hrMonthViewProvider('2026-11'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(h.read(hrMonthViewProvider('2026-11')).data!.summary!.absentDays, 1);

      // The office corrected a day in the ERP; the webhook put the new answer on the change feed.
      final corrected = {
        'month': '2026-11', 'source': 'erp', 'reason': null, 'erpFetchedAt': '2026-11-15T06:00:00.000Z', 'stale': false, //
        'days': novemberErpMonth()['days'],
        'summary': {...(novemberErpMonth()['summary']! as Json), 'absentDays': 0, 'payableDays': 28.5},
      };
      h.api.serverChange('hr_month', 'u-1:2026-11', corrected);
      await h.read(syncEngineProvider).syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final view = h.read(hrMonthViewProvider('2026-11'));
      expect(view.data!.summary!.absentDays, 0);
      expect(view.data!.summary!.payableDays, 28.5);
    });

    test('a payslip the office took back leaves nothing behind', () async {
      await h.signIn();
      h.api.hrSync = true;
      h.api.hrPayslips['2026-10'] = octoberPayslip();
      watch(hrPayslipsViewProvider('2026-10'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(h.read(hrPayslipsViewProvider('2026-10')).data, isNotNull);

      h.api.serverChange('payslip', 'u-1:2026-10', const {}, op: 'delete');
      await h.read(syncEngineProvider).syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(h.read(hrPayslipsViewProvider('2026-10')).data, isNull);
    });

    test('choosing to work on an off day goes to the ERP and is kept on the phone', () async {
      await h.signIn();
      h.api.hrSync = true;
      h.api.hrOffDayPlans['2026-11'] = [];
      watch(hrOffDayPlansViewProvider('2026-11'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // 15 Nov 10:00 Dhaka; the off day of the 16th can be chosen until noon on the 16th.
      final (plan, err, rule) = await h.read(hrServiceProvider).setOffDayPlan(date: '2026-11-16', work: true);
      expect(err, isNull);
      expect(rule, isNull);
      expect(plan!.willWork, isTrue);
      expect(h.api.hrPlanPuts, [('2026-11-16', 'work')]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final plans = h.read(hrOffDayPlansViewProvider('2026-11')).data!;
      expect(plans.single.date, '2026-11-16');
      expect(plans.single.willWork, isTrue, reason: 'the stored list was patched, so it is right offline too');
    });

    test('too late: the window has closed and the choice is refused', () async {
      await h.signIn();
      h.api.hrSync = true;
      // The 13th is past: its window closed at noon on the 13th.
      final (plan, err, rule) = await h.read(hrServiceProvider).setOffDayPlan(date: '2026-11-13', work: true);
      expect(plan, isNull);
      expect(err, HrError.failed, reason: 'a 422 is not a network or feature problem');
      expect(rule, 'OFF_DAY_PLAN_WINDOW');
    });

    test('the ERP refuses the day itself (not an off day)', () async {
      await h.signIn();
      h.api.hrSync = true;
      h.api.hrPlanRefusal = (status: 422, rule: 'ERP_REJECTED');
      final (_, _, rule) = await h.read(hrServiceProvider).setOffDayPlan(date: '2026-11-16', work: true);
      expect(rule, 'ERP_REJECTED');
    });

    test('offline the choice is not queued: the user is told to try again', () async {
      await h.signIn();
      h.api.hrSync = true;
      h.api.offline = true;
      final (plan, err, _) = await h.read(hrServiceProvider).setOffDayPlan(date: '2026-11-16', work: true);
      expect(plan, isNull);
      expect(err, HrError.offline);
      expect(h.api.hrPlanPuts, isEmpty);
      // Nothing was written to the outbox: the contract has no mutation for it (ADR-M53).
      final db = h.read(databaseProvider);
      final pending = await db.select(db.outbox).get();
      expect(pending.where((o) => o.entity.startsWith('hr')), isEmpty);
    });
  });

  group('screens', () {
    Future<void> settle(WidgetTester t, {int rounds = 12}) async {
      for (var i = 0; i < rounds; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    Future<Harness> open(WidgetTester t, String route, {Future<void> Function(Harness h)? setup, String lang = 'bn'}) async {
      final h = Harness();
      await t.runAsync(() async {
        await h.signIn();
        if (lang != 'bn') await h.read(uiPrefsProvider.notifier).update(UiPrefs(language: lang));
        h.api.hrSync = true;
        if (setup != null) await setup(h);
      });
      t.view.physicalSize = const Size(412, 1600) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
      await settle(t);
      h.read(routerProvider).go(route);
      await settle(t);
      return h;
    }

    Future<void> close(WidgetTester t, Harness h) async {
      await t.pumpWidget(const SizedBox.shrink());
      h.container.dispose();
      await t.pump(const Duration(milliseconds: 50));
    }

    testWidgets('my attendance (ERP): the month, the days with their marks, and the rules', (t) async {
      final h = await open(t, '/hr/attendance', setup: (h) async => h.api.hrMonths['2026-11'] = novemberErpMonth());
      // The month as the office counts it.
      expect(find.byKey(const Key('hr-month-summary')), findsOneWidget);
      expect(find.text('27.5 দিন'), findsOneWidget, reason: 'payable days');
      expect(find.text('2 দিন'), findsOneWidget, reason: '1 absent + half of one half day + 0.5 late');
      expect(find.text('ERP অনুযায়ী'), findsOneWidget);
      // The days, newest first, with their marks.
      expect(find.byKey(const Key('hr-day-2026-11-14')), findsOneWidget);
      expect(find.byKey(const Key('hr-half-day')), findsOneWidget);
      expect(find.byKey(const Key('hr-off-day-duty')), findsOneWidget);
      expect(find.text('2 ঘণ্টা 30 মিনিট late'), findsOneWidget);
      expect(find.text('অফিস ঠিক করেছে: ছুটি দেওয়া হয়েছে'), findsOneWidget);
      // The owner's rules, with this month's own off-day pay.
      expect(find.textContaining('এক দিনের বেতন = মাসের মোট বেতন ÷ ৩০'), findsOneWidget);
      expect(find.textContaining('৩টি ছোট late = এক দিনের বেতন কাটা'), findsOneWidget);
      expect(find.textContaining('off-day duty; এ মাসে'), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('my weekly off: the choice inside the window, the countdown and the ৩০০ টাকা line', (t) async {
      final h = await open(t, '/hr/off-days', setup: (h) async {
        h.api.hrSchedules['2026-11'] = novemberSchedule();
        h.api.hrOffDayPlans['2026-11'] = [];
      });
      // The owner's own words about off-day duty.
      expect(find.text('৪টার আগে হাজিরা দিলে ৩০০ টাকা off-day duty'), findsOneWidget);
      // Friday the 20th and Saturday the 21st are off days; the 20th is more than two days away, so its window
      // has not opened yet, and the 25th is the holiday.
      expect(find.byKey(const Key('hr-off-day-2026-11-20')), findsOneWidget);
      expect(find.byKey(const Key('hr-off-day-2026-11-21')), findsOneWidget);
      expect(find.byKey(const Key('hr-off-day-2026-11-25')), findsOneWidget, reason: 'the holiday is an off day too');
      expect(find.textContaining('থেকে বাছতে পারবেন'), findsWidgets);
      expect(find.byKey(const Key('hr-off-day-work-2026-11-20')), findsNothing, reason: 'the window opens on the 18th');

      // Move the clock to the 19th: now the 20th can be chosen.
      await t.runAsync(() async => h.clock.now = DateTime.utc(2026, 11, 19, 4));
      h.container.invalidate(hrRefreshProvider((what: HrWhat.offDays, month: '2026-11')));
      await settle(t);
      expect(find.text('দুপুর ১২টা পর্যন্ত বাছতে পারবেন'), findsWidgets);
      expect(find.byKey(const Key('hr-off-day-work-2026-11-20')), findsOneWidget);
      // More than a day to go: no countdown yet (it would read "আর 26 ঘ বাকি").
      expect(find.textContaining('বাকি'), findsNothing);

      // Inside the last day it counts down to noon.
      await t.runAsync(() async => h.clock.now = DateTime.utc(2026, 11, 20, 3));
      h.container.invalidate(hrRefreshProvider((what: HrWhat.offDays, month: '2026-11')));
      await settle(t);
      expect(find.text('আর 3 ঘ 0 মি বাকি'), findsOneWidget);

      await t.tap(find.byKey(const Key('hr-off-day-work-2026-11-20')));
      await settle(t);
      expect(h.api.hrPlanPuts, [('2026-11-20', 'work')]);
      expect(find.text('লেখা হয়েছে: কাজ করবেন'), findsOneWidget);
      expect(find.text('কাজ করবেন'), findsWidgets, reason: 'the day now shows its choice');
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('my weekly off: after noon on the day the choice is gone', (t) async {
      final h = await open(t, '/hr/off-days', setup: (h) async {
        h.api.hrSchedules['2026-11'] = novemberSchedule();
        h.api.hrOffDayPlans['2026-11'] = [];
        // 20 Nov 13:00 Dhaka: past noon on the off day itself.
        h.clock.now = DateTime.utc(2026, 11, 20, 7);
      });
      expect(find.byKey(const Key('hr-off-day-2026-11-20')), findsOneWidget);
      expect(find.text('সময় শেষ — আর বদলানো যাবে না'), findsOneWidget);
      expect(find.byKey(const Key('hr-off-day-work-2026-11-20')), findsNothing);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('my salary: components, the deduction explained in days, additions, advance and net', (t) async {
      final h = await open(t, '/hr/payslip?month=2026-10', setup: (h) async => h.api.hrPayslips['2026-10'] = octoberPayslip());
      expect(find.byKey(const Key('hr-payslip-net')), findsOneWidget);
      expect(find.byKey(const Key('hr-pay-final')), findsOneWidget);
      expect(find.text('মোবাইল'), findsOneWidget, reason: 'the mobile allowance is shown by name');
      expect(find.textContaining('এক দিনের হিসাব'), findsOneWidget);
      // "৫০০ × ৩ দিন" for three absent days at 500 taka a day (the owner's style).
      expect(find.text('৳500 × 3 দিন'), findsOneWidget);
      expect(find.text('৳500 × 0.5 দিন'), findsOneWidget, reason: 'one half day costs half a day');
      expect(find.text('৳500 × 1 দিন'), findsOneWidget, reason: 'three small lates make one day');
      expect(find.text('off-day duty'), findsWidgets);
      expect(find.textContaining('1 দিন off day-তে কাজ'), findsOneWidget);
      expect(find.byKey(const Key('hr-payslip-advance')), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('my salary: a month the office has not made yet, and a draft that can still change', (t) async {
      final h = await open(t, '/hr/payslip?month=2026-11');
      expect(find.byKey(const Key('hr-no-payslip')), findsOneWidget);

      // The same month, now a draft.
      await t.runAsync(() async {
        final slip = octoberPayslip();
        final items = [
          {...(slip['items']! as List).first as Json, 'month': '2026-11', 'status': 'draft', 'finalizedAt': null},
        ];
        h.api.hrPayslips['2026-11'] = {...slip, 'items': items};
      });
      h.container.invalidate(hrRefreshProvider((what: HrWhat.payslips, month: '2026-11')));
      await settle(t);
      expect(find.byKey(const Key('hr-pay-draft')), findsOneWidget);
      expect(find.text('অফিস এখনও চূড়ান্ত করেনি, বদলাতে পারে।'), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('my advance: what is owed, what the next salary takes, and each advance', (t) async {
      final h = await open(t, '/hr/advances', setup: (h) async => h.api.hrPayslips['2026-11'] = octoberPayslip());
      expect(find.byKey(const Key('hr-advance-summary')), findsOneWidget);
      expect(find.text('পরের বেতনে কাটা যাবে'), findsOneWidget);
      expect(find.text('পরিবারের জন্য'), findsOneWidget);
      expect(find.textContaining('মাসে ৳1,000 করে কাটা'), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('my target: achieved, the ERP percentage, what is left per working day, and the branches', (t) async {
      final h = await open(t, '/hr/target', setup: (h) async {
        h.api.hrPerformance['2026-11'] = novemberTarget();
        h.api.hrSchedules['2026-11'] = novemberSchedule();
      });
      expect(find.byKey(const Key('hr-target-collection')), findsOneWidget);
      expect(find.byKey(const Key('hr-target-sales')), findsOneWidget);
      expect(find.text('50%'), findsOneWidget, reason: "the ERP's own percentage");
      expect(find.text('25%'), findsOneWidget);
      // 15 Nov with Fri/Sat off and the 25th a holiday: 10 working days left, 150 000 ৳ of collection to go.
      expect(find.textContaining('দিনে দরকার'), findsWidgets);
      // 15–30 Nov is 16 days, less four Fri/Sat and the holiday on the 25th.
      expect(find.textContaining('(11 কাজের দিন বাকি)'), findsWidgets);
      expect(find.text('বরিশাল'), findsOneWidget);
      expect(find.text('Pirojpur'), findsOneWidget, reason: 'a branch the app does not know keeps the ERP name');
      expect(find.text('উৎসবের মাস'), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('my target: nothing set this month', (t) async {
      final h = await open(t, '/hr/target');
      expect(find.byKey(const Key('hr-no-target')), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('the Me tab leads to all five, and loses them once the office says the link is off', (t) async {
      final h = await open(t, '/me', setup: (h) async => h.api.hrPayslips['2026-10'] = octoberPayslip());
      expect(find.byKey(const Key('hr-me-/hr/attendance')), findsOneWidget);
      expect(find.byKey(const Key('hr-me-/hr/payslip')), findsOneWidget);
      expect(find.byKey(const Key('hr-me-/hr/target')), findsOneWidget);

      await t.ensureVisible(find.byKey(const Key('hr-me-/hr/payslip')));
      await settle(t);
      await t.tap(find.byKey(const Key('hr-me-/hr/payslip')));
      await settle(t);
      expect(find.byKey(const Key('hr-payslip-net')), findsOneWidget);

      // The office turns the link off: the next answer refuses and the whole card goes.
      await t.runAsync(() async => h.api.hrSync = false);
      h.container.invalidate(hrRefreshProvider((what: HrWhat.payslips, month: '2026-10')));
      await settle(t);
      h.read(routerProvider).go('/me');
      await settle(t);
      expect(find.byKey(const Key('hr-me-/hr/attendance')), findsNothing);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('the Home card asks about the next off day, and goes once it is answered', (t) async {
      // The card is pumped on its own: on Home it sits below the quick-action grid, out of the first screen.
      final h = Harness();
      await t.runAsync(() async {
        await h.signIn();
        h.api.hrSync = true;
        h.api.hrSchedules['2026-11'] = novemberSchedule();
        h.api.hrOffDayPlans['2026-11'] = [];
        // 19 Nov: the window of Friday the 20th is open and nothing is chosen yet.
        h.clock.now = DateTime.utc(2026, 11, 19, 4);
        // The phone has seen the link work (a screen was opened before), which is what lets Home ask at all.
        await h.read(hrServiceProvider).refresh(HrWhat.schedule, '2026-11');
      });
      t.view.physicalSize = const Size(412, 892) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(
        container: h.container,
        child: const MaterialApp(
          locale: Locale('bn'),
          localizationsDelegates: [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: HrOffDayTodayCard())),
        ),
      ));
      await settle(t);
      expect(find.byKey(const Key('hr-off-day-home-card')), findsOneWidget);
      expect(find.text('দুপুর ১২টা পর্যন্ত বাছতে পারবেন'), findsOneWidget);

      expect(find.textContaining('20 নভেম্বর'), findsOneWidget, reason: 'the nearest off day still to answer');

      // Friday answered: the card moves to Saturday the 21st, whose window is open as well.
      await t.runAsync(() async => h.read(hrServiceProvider).setOffDayPlan(date: '2026-11-20', work: true));
      h.container.invalidate(hrRefreshProvider((what: HrWhat.offDays, month: '2026-11')));
      await settle(t);
      expect(find.textContaining('21 নভেম্বর'), findsOneWidget);

      // Both answered, and the holiday on the 25th cannot be chosen before the 23rd: nothing left to ask.
      await t.runAsync(() async => h.read(hrServiceProvider).setOffDayPlan(date: '2026-11-21', work: false));
      h.container.invalidate(hrRefreshProvider((what: HrWhat.offDays, month: '2026-11')));
      await settle(t);
      expect(find.byKey(const Key('hr-off-day-home-card')), findsNothing);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('Home registers the card and reaches it by scrolling', (t) async {
      final h = await open(t, '/today', setup: (h) async {
        h.api.hrSchedules['2026-11'] = novemberSchedule();
        h.api.hrOffDayPlans['2026-11'] = [];
        h.clock.now = DateTime.utc(2026, 11, 19, 4);
        await h.read(hrServiceProvider).refresh(HrWhat.schedule, '2026-11');
      });
      await t.scrollUntilVisible(find.byKey(const Key('hr-off-day-home-card')), 400, scrollable: find.byType(Scrollable).first);
      await settle(t);
      expect(find.byKey(const Key('hr-off-day-home-card')), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('English: the same screens in the other language', (t) async {
      final h = await open(t, '/hr/payslip?month=2026-10', lang: 'en', setup: (h) async => h.api.hrPayslips['2026-10'] = octoberPayslip());
      expect(find.text('My salary'), findsOneWidget);
      expect(find.text('Mobile allowance'), findsOneWidget);
      expect(find.text('What was taken off'), findsOneWidget);
      expect(find.text('৳500 × 3 days'), findsOneWidget);
      expect(find.textContaining("One day's pay = the month's gross ÷ 30"), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });
  });
}
