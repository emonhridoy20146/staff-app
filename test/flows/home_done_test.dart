import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/location/location_engine.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/core/time/clock.dart';
import 'package:staff_app/features/attendance/attendance.dart';
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/features/today/today.dart';

import 'helpers.dart';

/// FR-M-145 (UX audit item 1, ADR-M68): a customer handled today (money taken, a visit, a promise) leaves Home's
/// to-do groups for a folded "হয়ে গেছে (N)", one tap away, with every action of a work row; the counts are what is
/// left. A local fact only: nothing about the ERP figures changes.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 6}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  /// Signs in, then lets [seed] write today's work before the app starts (a write during the start-up sync would
  /// wait for the database). Returns the harness and the customer the seed handled.
  Future<(Harness, String)> start(WidgetTester t, Future<String> Function(AppDatabase db, String today) seed, {String lang = 'en', double scale = 1.0, bool dark = false}) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    await t.runAsync(() => h.read(uiPrefsProvider.notifier).update(UiPrefs(language: lang, themeMode: dark ? ThemeMode.dark : ThemeMode.light)));
    t.view.physicalSize = const Size(1000, 6400) * 2;
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final id = (await t.runAsync(() => seed(h.read(databaseProvider), h.read(todayProvider))))!;
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t, rounds: 12);
    return (h, id);
  }

  /// A customer of mine (or unassigned) that is due today on the demo day.
  Future<String> dueCustomer(AppDatabase db) async {
    final rows = await (db.select(db.customers)..where((c) => c.dueToday.equals(true) & c.assigneeId.equals('u-fs-014'))).get();
    expect(rows, isNotEmpty, reason: 'the demo day has my customers due today');
    return rows.first.serverId;
  }

  Finder toggle() => find.byKey(const Key('today-done-toggle'));
  Finder row(String id) => find.byKey(ValueKey('home-row-$id'));

  testWidgets('a visit today folds the customer away; one tap shows the row with its Collect button', (t) async {
    final (h, id) = await start(t, (db, today) async {
      final id = await dueCustomer(db);
      await db.into(db.visits).insert(VisitsCompanion.insert(
            clientId: 'v-done-1',
            customerId: id,
            checkInAt: businessDayStartUtc(today).add(const Duration(hours: 4)),
            outcome: 'not_home',
          ));
      return id;
    });
    final w = h.read(homeWorkProvider).value!;
    expect([for (final c in w.listOf(HomeFilter.all)) c.id], isNot(contains(id)));
    expect([for (final c in w.doneOf(HomeFilter.all)) c.id], [id]);
    // The due count (chip) says what is left.
    expect(w.count(HomeFilter.due), w.listOf(HomeFilter.due).length);

    expect(row(id), findsNothing, reason: 'folded');
    expect(toggle(), findsOneWidget);
    expect(find.text('Done today (1)'), findsOneWidget);
    expect(t.getSize(toggle()).height, greaterThanOrEqualTo(48));

    await t.ensureVisible(toggle());
    await t.tap(toggle());
    await settle(t);
    expect(row(id), findsOneWidget);
    expect(find.byKey(ValueKey('collect-$id')), findsOneWidget, reason: 'every action stays: Collect');

    await t.tap(toggle());
    await settle(t);
    expect(row(id), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('money taken today counts too; a voided collection does not', (t) async {
    final (h, id) = await start(t, (db, today) async {
      final id = await dueCustomer(db);
      final now = businessDayStartUtc(today).add(const Duration(hours: 5));
      await db.into(db.collections).insert(CollectionsCompanion.insert(
            clientId: 'ck-done-1',
            customerId: id,
            customerName: 'A',
            customerCode: id,
            amountPoisha: 50000,
            method: 'cash',
            receiptNo: 'R-done-1',
            recordedAt: now,
            deviceTime: now,
            businessDate: today,
          ));
      return id;
    });
    expect([for (final c in h.read(homeWorkProvider).value!.doneOf(HomeFilter.all)) c.id], [id]);
    expect(find.text('Done today (1)'), findsOneWidget);

    await t.runAsync(() async {
      final db = h.read(databaseProvider);
      await (db.update(db.collections)..where((c) => c.clientId.equals('ck-done-1'))).write(const CollectionsCompanion(status: Value('voided')));
    });
    await settle(t);
    expect(h.read(homeWorkProvider).value!.doneOf(HomeFilter.all), isEmpty, reason: 'a voided collection is not work done');
    expect(toggle(), findsNothing);
    expect(row(id), findsOneWidget, reason: 'back in its group');
    expect(t.takeException(), isNull);
  });

  testWidgets('Bangla, dark, text 1.3: the fold reads "হয়ে গেছে" and says open or closed to TalkBack', (t) async {
    final sem = t.ensureSemantics();
    final (_, id) = await start(t, (db, today) async {
      final id = await dueCustomer(db);
      await db.into(db.promises).insert(PromisesCompanion.insert(
            clientId: 'pr-done-1',
            customerId: id,
            promisedDate: today,
            promisedAmountPoisha: 10000,
            createdAt: businessDayStartUtc(today).add(const Duration(hours: 3)),
          ));
      return id;
    }, lang: 'bn', scale: 1.3, dark: true);
    expect(find.descendant(of: toggle(), matching: find.textContaining('হয়ে গেছে')), findsOneWidget);
    expect(t.getSemantics(toggle()), isSemantics(hasExpandedState: true, isExpanded: false, isButton: true));
    await t.ensureVisible(toggle());
    await t.tap(toggle());
    await settle(t);
    expect(t.getSemantics(toggle()), isSemantics(hasExpandedState: true, isExpanded: true));
    expect(row(id), findsOneWidget);
    expect(t.takeException(), isNull);
    sem.dispose();
  });
  testWidgets('FR-M-146: the day line says done of total, and the collected panel keeps ERP-posted and waiting apart', (t) async {
    final (h, id) = await start(t, (db, today) async {
      final id = await dueCustomer(db);
      final at = businessDayStartUtc(today).add(const Duration(hours: 5));
      Future<void> collect(String clientId, int poisha, String status) => db.into(db.collections).insert(CollectionsCompanion.insert(
            clientId: clientId,
            customerId: id,
            customerName: 'A',
            customerCode: id,
            amountPoisha: poisha,
            method: 'cash',
            receiptNo: 'R-$clientId',
            recordedAt: at,
            deviceTime: at,
            businessDate: today,
            status: Value(status),
          ));
      await collect('ck-posted', 30000, 'posted');
      await collect('ck-pending', 12000, 'pending');
      return id;
    });
    final w = h.read(homeWorkProvider).value!;
    final total = 1 + w.count(HomeFilter.all);
    expect(find.byKey(const Key('home-day-progress')), findsOneWidget);
    expect(find.text('Today 1 of $total customers done'), findsOneWidget);

    await t.ensureVisible(find.byKey(const Key('overview-collected')));
    await t.tap(find.byKey(const Key('overview-collected')));
    await settle(t);
    final f = h.read(fmtProvider);
    final posted = t.widget<Text>(find.byKey(const Key('collected-erp-posted'))).data!;
    final pending = t.widget<Text>(find.byKey(const Key('collected-erp-pending'))).data!;
    expect(posted, contains(f.money(30000)));
    expect(pending, contains(f.money(12000)));
    // Two numbers, never one sum (CLAUDE.md §2.4). (The cash tile above is all money taken today, as before.)
    expect([posted, pending].any((x) => x.contains(f.money(42000))), isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('FR-M-147: the next-customer card shows only on duty: the nearest open customer, with Collect and Navigate', (t) async {
    late CustomerRow near;
    final (h, _) = await start(t, (db, today) async {
      final rows = await (db.select(db.customers)..where((c) => c.dueToday.equals(true) & c.assigneeId.equals('u-fs-014') & c.lat.isNotNull() & c.lng.isNotNull())).get();
      expect(rows, isNotEmpty, reason: 'the demo has a pinned customer of mine due today');
      near = rows.first;
      return near.serverId;
    });
    (h.read(locationEngineProvider) as FakeLocationEngine).fix = GeoFix(lat: near.lat!, lng: near.lng!, accuracyM: 10, fixAt: testNow);
    await settle(t);
    expect(find.byKey(const Key('home-next-customer')), findsNothing, reason: 'off duty: no location, no card');

    await t.runAsync(() async => h.read(attendanceServiceProvider).record(AttendanceEventType.workIn, fix: await h.read(locationEngineProvider).currentFix(), selfie: testJpeg()));
    await settle(t, rounds: 10);
    final card = find.byKey(const Key('home-next-customer'));
    expect(card, findsOneWidget);
    final next = nextCustomerOf(h.read(homeWorkProvider).value!, onDuty: true)!;
    expect(next.distanceM, lessThanOrEqualTo(1), reason: 'the phone stands at a pin of an open customer');
    expect(find.descendant(of: card, matching: find.byKey(ValueKey('collect-${next.id}'))), findsOneWidget);
    if (next.hasPin) expect(find.descendant(of: card, matching: find.byKey(const Key('home-next-navigate'))), findsOneWidget);
    for (final b in [...t.widgetList(find.descendant(of: card, matching: find.byType(FilledButton))), ...t.widgetList(find.descendant(of: card, matching: find.byType(OutlinedButton)))]) {
      expect(t.getSize(find.byWidget(b)).height, greaterThanOrEqualTo(48));
    }
    expect(t.takeException(), isNull);
    // On duty the tracking timers run: close the app and the container before the test ends.
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 5));
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });
}
