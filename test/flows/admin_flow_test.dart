import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/core/ui/common.dart';
import 'package:staff_app/features/admin/src/admin_data.dart';

import 'helpers.dart';

/// Admin in the app (FR-M-098, phase 1 monitoring): the Admin tab for holders of office keys, the dashboard with
/// "as of" and "pending in ERP", live staff with GPS health, the attendance board and the override with a reason.
/// Online only: offline shows the last answer with its time, or that internet is needed.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> open(WidgetTester t, String route, {bool admin = true, void Function(Harness h)? before, String lang = 'bn'}) async {
    final h = Harness();
    h.api.admin.enabled = admin;
    before?.call(h);
    await t.runAsync(() async {
      await h.signIn();
      if (lang != 'bn') await h.read(uiPrefsProvider.notifier).update(UiPrefs(language: lang));
    });
    t.view.physicalSize = const Size(412, 1800) * 2;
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

  testWidgets('field staff: no Admin tab, and the admin route says there is no access', (t) async {
    final h = await open(t, '/today', admin: false);
    expect(h.read(adminVisibleProvider), isFalse);
    expect(find.byKey(const Key('nav-admin')), findsNothing);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    h.read(routerProvider).go('/admin');
    await settle(t);
    expect(find.byKey(const Key('admin-no-access')), findsOneWidget);
    h.read(routerProvider).go('/admin/dashboard');
    await settle(t);
    expect(find.byKey(const Key('admin-error-forbidden')), findsOneWidget);
    expect(h.api.requestLog.where((r) => r.contains('/dashboard/overview')), isEmpty, reason: 'nothing asked without the key');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('super admin: the Admin tab with the monitoring entries and today\'s headline', (t) async {
    final h = await open(t, '/today');
    expect(find.byKey(const Key('nav-admin')), findsOneWidget);
    await t.tap(find.byKey(const Key('nav-admin')));
    await settle(t);
    expect(find.text('অ্যাডমিন'), findsWidgets);
    for (final id in ['dashboard', 'live', 'attendance']) {
      expect(find.byKey(Key('admin-entry-$id')), findsOneWidget);
    }
    expect(find.text('আজ কালেকশন'), findsOneWidget);
    expect(find.text('৳1,85,000'), findsOneWidget);
    expect(find.text('ERP তে বাকি ৳29,000'), findsOneWidget);
    expect(find.byKey(const Key('admin-as-of')), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('a holder of only some keys sees only those entries', (t) async {
    final h = await open(t, '/admin', before: (h) => h.api.admin.denied.addAll(['report.view', 'location.view']));
    expect(find.byKey(const Key('admin-entry-dashboard')), findsNothing);
    expect(find.byKey(const Key('admin-entry-live')), findsOneWidget, reason: 'attendance.view also opens tracking health');
    expect(find.byKey(const Key('admin-entry-attendance')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('FR-M-158 (UX audit item 17): a dashboard figure opens its list', (t) async {
    final h = await open(t, '/admin/dashboard');
    final tile = find.text('উপস্থিত');
    await t.ensureVisible(tile);
    await t.tap(tile);
    await settle(t);
    expect(h.read(routerProvider).routerDelegate.currentConfiguration.last.matchedLocation, '/admin/attendance');
    await close(t, h);
  });

  testWidgets('dashboard: money with pending in ERP, attendance, cash and the ERP line, as of the fetch', (t) async {
    final h = await open(t, '/admin/dashboard');
    expect(find.byKey(const Key('admin-money-card')), findsOneWidget);
    expect(find.text('৳1,85,000'), findsOneWidget);
    expect(find.text('ERP তে বাকি'), findsOneWidget, reason: 'the chip');
    expect(find.text('৳29,000'), findsOneWidget);
    expect(find.textContaining('অফিসিয়াল হিসাব নয়'), findsOneWidget);
    expect(find.text('স্টাফের হাতে ক্যাশ'), findsOneWidget);
    expect(find.byKey(const Key('admin-erp-line')), findsOneWidget);
    expect(find.text('সকাল 10:00 পর্যন্ত'), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('live staff: tracking problems first, then the last locations with freshness and battery', (t) async {
    final h = await open(t, '/admin/live');
    final lost = t.getTopLeft(find.byKey(const Key('admin-track-u-fs-024'))).dy;
    final gps = t.getTopLeft(find.byKey(const Key('admin-track-u-fs-022'))).dy;
    final ok = t.getTopLeft(find.byKey(const Key('admin-track-u-fs-021'))).dy;
    expect(gps < ok && lost < ok, isTrue, reason: 'problems on top');
    expect(find.textContaining('GPS বন্ধ'), findsWidgets);
    expect(find.textContaining('সিগন্যাল নেই'), findsWidgets);
    expect(find.byKey(const Key('admin-loc-u-fs-021')), findsOneWidget);
    expect(find.textContaining('ব্যাটারি 81%'), findsOneWidget);
    expect(find.textContaining('হাজিরা থেকে'), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('live staff without location.view: tracking health only, no map', (t) async {
    final h = await open(t, '/admin/live', before: (h) => h.api.admin.denied.add('location.view'));
    expect(find.byKey(const Key('admin-track-u-fs-022')), findsOneWidget);
    expect(find.byKey(const Key('admin-loc-u-fs-021')), findsNothing);
    expect(h.api.requestLog.where((r) => r.contains('/location/latest')), isEmpty);
    await close(t, h);
  });

  testWidgets('attendance board: grouped, named, and a tap opens the day', (t) async {
    final h = await open(t, '/admin/attendance');
    expect(find.text('আজ, 15 নভেম্বর'), findsOneWidget);
    expect(find.byKey(const Key('admin-board-u-fs-021')), findsOneWidget);
    expect(find.text('সজীব আহমেদ · BRL01'), findsOneWidget, reason: 'name · branch code from the directory');
    expect(find.text('শুরু করেননি'), findsOneWidget, reason: 'the not-started group');
    expect(find.text('দেরি'), findsOneWidget, reason: 'the late group');
    // The next day is never in the future.
    expect(t.widget<IconButton>(find.byKey(const Key('admin-day-next'))).onPressed, isNull);
    await t.tap(find.byKey(const Key('admin-board-u-fs-023')));
    await settle(t);
    expect(find.text('নাঈম ইসলাম · BRL01'), findsOneWidget, reason: 'the day screen title');
    expect(find.byKey(const Key('admin-day-card')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('override: a reason is required, the confirmation names who and what, and the server decides', (t) async {
    final h = await open(t, '/admin/attendance/u-fs-023/2026-11-15?name=নাঈম ইসলাম');
    final save = find.byKey(const Key('admin-override-save'));
    await t.ensureVisible(save);
    expect(t.widget<FilledButton>(save).onPressed, isNull, reason: 'no status chosen yet');

    await t.tap(find.byKey(const Key('admin-override-absent')));
    await t.enterText(find.byKey(const Key('admin-override-reason')), 'না');
    await t.pump();
    await t.tap(save);
    await settle(t, rounds: 3);
    expect(find.text('কমপক্ষে ৫ অক্ষরের কারণ লিখুন।'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);

    await t.enterText(find.byKey(const Key('admin-override-reason')), 'অফিসে আসেনি, ফোনে জানিয়েছে');
    await t.pump();
    await t.tap(save);
    await settle(t, rounds: 3);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('নাঈম ইসলাম'), findsWidgets);
    expect(find.textContaining('নতুন অবস্থা: অনুপস্থিত'), findsOneWidget);
    expect(h.api.admin.overridePuts, isEmpty, reason: 'nothing sent before the confirmation');

    await t.tap(find.byKey(const Key('admin-override-confirm')));
    await settle(t);
    expect(h.api.admin.overridePuts, [('u-fs-023', '2026-11-15', 'absent', 'অফিসে আসেনি, ফোনে জানিয়েছে')]);
    expect(find.text('দিন পরিবর্তন হয়েছে।'), findsOneWidget);
    expect(find.byKey(const Key('admin-override-card')), findsOneWidget);
    expect(find.text('অ্যাডমিন পরিবর্তন করেছেন: অনুপস্থিত'), findsOneWidget);
    expect(find.byKey(const Key('admin-override-auto')), findsOneWidget, reason: 'the change can now be removed');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('override refused by the server: the reason is shown and nothing changes', (t) async {
    final h = await open(t, '/admin/attendance/u-fs-021/2026-11-15?name=সজীব আহমেদ', before: (h) => h.api.admin.overrideRefusal = (status: 409, rule: 'LOCKED'));
    await t.tap(find.byKey(const Key('admin-override-leave')));
    await t.enterText(find.byKey(const Key('admin-override-reason')), 'ছুটির আবেদন মঞ্জুর');
    await t.pump();
    final save = find.byKey(const Key('admin-override-save'));
    await t.ensureVisible(save);
    await t.tap(save);
    await settle(t, rounds: 3);
    await t.tap(find.byKey(const Key('admin-override-confirm')));
    await settle(t);
    expect(find.textContaining('বেতন ERP তে চূড়ান্ত'), findsOneWidget);
    expect(find.byKey(const Key('admin-override-card')), findsNothing);
    await close(t, h);
  });

  testWidgets('override offline: nothing is queued, the admin is told to try online', (t) async {
    final h = await open(t, '/admin/attendance/u-fs-021/2026-11-15?name=সজীব আহমেদ');
    await t.tap(find.byKey(const Key('admin-override-present')));
    await t.enterText(find.byKey(const Key('admin-override-reason')), 'মাঠে ছিল, ফোন বন্ধ');
    await t.pump();
    h.api.offline = true;
    final save = find.byKey(const Key('admin-override-save'));
    await t.ensureVisible(save);
    await t.tap(save);
    await settle(t, rounds: 3);
    await t.tap(find.byKey(const Key('admin-override-confirm')));
    await settle(t);
    expect(find.textContaining('কিছুই সেভ হয়নি'), findsOneWidget);
    expect(h.api.admin.overridePuts, isEmpty);
    await close(t, h);
  });

  testWidgets('offline: the last answer stays with its time; with none, "needs internet"', (t) async {
    final h = await open(t, '/admin/dashboard');
    expect(find.text('৳1,85,000'), findsOneWidget);
    h.api.offline = true;
    h.container.invalidate(adminDashboardProvider);
    await settle(t);
    expect(find.byKey(const Key('admin-stale')), findsOneWidget);
    expect(find.text('৳1,85,000'), findsOneWidget, reason: 'kept in memory');

    h.read(routerProvider).go('/admin/attendance');
    await settle(t);
    expect(find.byKey(const Key('admin-error-offline')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('mobile data with a failing server or ERP: "server problem" with the last data, never "no internet"', (t) async {
    final h = await open(t, '/admin/dashboard');
    expect(find.text('৳1,85,000'), findsOneWidget);
    h.api.serverDown = true;
    h.container.invalidate(adminDashboardProvider);
    await settle(t);
    expect(find.byKey(const Key('admin-stale')), findsOneWidget);
    expect(find.textContaining('সার্ভার বা ERP তে সমস্যা'), findsOneWidget);
    expect(find.textContaining('ইন্টারনেট নেই'), findsNothing);
    expect(find.text('৳1,85,000'), findsOneWidget, reason: 'the last answer stays');

    // A screen never loaded: the server problem, with a retry, and still not "no internet".
    h.read(routerProvider).go('/admin/attendance');
    await settle(t);
    expect(find.byKey(const Key('admin-error-server')), findsOneWidget);
    expect(find.text('সার্ভারে সমস্যা'), findsOneWidget);

    // The hub shows no offline banner: the phone is online.
    h.read(routerProvider).go('/admin');
    await settle(t);
    expect(find.byKey(const Key('admin-offline')), findsNothing);
    await close(t, h);
  });

  testWidgets('slow mobile data (timeouts) is a server problem too; real offline shows the banner', (t) async {
    final h = await open(t, '/admin');
    h.api.slow = true;
    h.read(routerProvider).go('/admin/live');
    await settle(t);
    expect(find.byKey(const Key('admin-error-server')), findsOneWidget);
    h.read(routerProvider).go('/admin');
    await settle(t);
    expect(find.byKey(const Key('admin-offline')), findsNothing);

    h.api.slow = false;
    h.api.offline = true;
    h.read(routerProvider).go('/admin/attendance');
    await settle(t);
    expect(find.byKey(const Key('admin-error-offline')), findsOneWidget);
    h.read(routerProvider).go('/admin');
    await settle(t);
    expect(find.byKey(const Key('admin-offline')), findsOneWidget);

    // Back online: the next admin answer clears the banner.
    h.api.offline = false;
    h.container.invalidate(adminDashboardProvider);
    await settle(t);
    expect(find.byKey(const Key('admin-offline')), findsNothing);
    await close(t, h);
  });

  testWidgets('the hub is grouped: Today, Approvals, Staff, Money, Office, Office · technical; no feature flags', (t) async {
    final h = await open(t, '/admin');
    final titles = ['আজ', 'অনুমোদন', 'স্টাফ', 'টাকা', 'অফিস', 'অফিস · টেকনিক্যাল'];
    double y(String s) => t.getTopLeft(find.descendant(of: find.byType(SectionHeader), matching: find.text(s))).dy;
    for (var i = 0; i < titles.length; i++) {
      await t.scrollUntilVisible(find.descendant(of: find.byType(SectionHeader), matching: find.text(titles[i])), 200, scrollable: find.byType(Scrollable).last);
      if (i > 0) {
        await t.scrollUntilVisible(find.descendant(of: find.byType(SectionHeader), matching: find.text(titles[i - 1])), -200, scrollable: find.byType(Scrollable).last);
        await t.scrollUntilVisible(find.descendant(of: find.byType(SectionHeader), matching: find.text(titles[i])), 200, scrollable: find.byType(Scrollable).last);
        expect(y(titles[i - 1]) < y(titles[i]), isTrue, reason: '${titles[i - 1]} before ${titles[i]}');
      }
    }
    expect(find.byKey(const Key('admin-entry-flags')), findsNothing);
    await close(t, h);
  });

  testWidgets('a key the server took away after the snapshot: 403 is shown as no permission', (t) async {
    final h = await open(t, '/today');
    h.api.admin.denied.add('attendance.view');
    h.read(routerProvider).go('/admin/attendance');
    await settle(t);
    expect(find.byKey(const Key('admin-error-forbidden')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('English: the hub and the dashboard in the other language', (t) async {
    final h = await open(t, '/admin/dashboard', lang: 'en');
    expect(find.text('Collected today'), findsOneWidget);
    expect(find.text('Pending in ERP'), findsOneWidget);
    h.read(routerProvider).go('/admin');
    await settle(t);
    expect(find.descendant(of: find.byType(SectionHeader), matching: find.text('Today')), findsOneWidget);
    expect(find.text('Live staff'), findsOneWidget);
    await close(t, h);
  });
}
