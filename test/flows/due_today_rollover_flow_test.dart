import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/time/clock.dart';
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/features/today/today.dart';

import 'helpers.dart';

/// FR-M-162 (production bug 2026-12-16): after Dhaka midnight a sync / Home pull-to-refresh brings no new row for a
/// customer whose installment became due only because the date moved on, so the server's old "due today" badge stayed
/// and the customer was missing from Home until someone opened it. Home must show it after a normal sync.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 6}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('the next morning a customer due today is on Home after a sync that changed nothing', (t) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(1000, 6400) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final db = h.read(databaseProvider);
    final day1 = h.read(todayProvider);
    final day2 = shiftBusinessDate(day1, 1);
    // What the server sent on day 1 for a customer of mine whose next installment falls due on day 2: no badge.
    final id = (await t.runAsync(() async {
      final rows = await (db.select(db.customers)
            ..where((c) => c.assigneeId.equals('u-fs-014') & c.dueToday.equals(false) & c.daysOverdue.equals(0) & c.totalOutstandingPoisha.isBiggerThanValue(0) & c.openPromiseDate.isNull()))
          .get();
      expect(rows, isNotEmpty);
      await (db.update(db.customers)..where((c) => c.serverId.equals(rows.first.serverId))).write(CustomersCompanion(nextDueDate: Value(day2)));
      return rows.first.serverId;
    }))!;
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t, rounds: 12);
    Finder row() => find.byKey(ValueKey('home-row-$id'));
    expect(row(), findsNothing, reason: 'day 1: not due yet');

    // Next morning, 09:00 Dhaka; the app syncs and the server has nothing new for this customer.
    h.clock.now = businessDayStartUtc(day2).add(const Duration(hours: 9));
    expect(h.read(businessDateProvider.notifier).check(), isTrue);
    // The owner's path: pull to refresh on Home (a sync from the server; nothing new for this customer).
    final indicator = find.byType(RefreshIndicator).hitTestable();
    var done = false;
    unawaited(t.widget<RefreshIndicator>(indicator.first).onRefresh().whenComplete(() => done = true));
    for (var i = 0; i < 60 && !done; i++) {
      await settle(t, rounds: 1);
    }
    expect(done, isTrue, reason: 'the refresh finishes');
    await settle(t, rounds: 4);
    final stored = (await t.runAsync(() => (db.select(db.customers)..where((c) => c.serverId.equals(id))).getSingle()))!;
    expect(stored.dueToday, isFalse, reason: 'the pull did not re-send the row: the stored badge is still day 1');

    expect(h.read(homeWorkProvider).value!.priorities.due.map((c) => c.id), contains(id));
    expect(row(), findsOneWidget, reason: 'on Home without opening the customer');

    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 5));
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });
}
