import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart' show fmtProvider;
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';
import 'package:staff_app/features/cash/src/cash_in_hand.dart' show cashInHandView;
import 'package:staff_app/features/cash/src/cash_in_hand_data.dart' show cashInHandServiceProvider;
import 'package:staff_app/features/cash/src/record_deposit.dart';

import 'helpers.dart';

/// FR-M-049, offline-first (owner report 2026-12-03): cash collected with no network is in "cash on hand" the
/// moment it is saved, on the screen too; only a deposit waits for the network.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 10}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  CollectionInput cash(String customerId, int poisha) => CollectionInput(
        customerId: customerId,
        customerName: 'অফলাইন গ্রাহক',
        customerCode: 'T-1',
        amountPoisha: poisha,
        method: PaymentMethod.cash,
      );

  /// The phone's figure, as [cashOnHandProvider] computes it, read once (no stream to wait on).
  Future<CashOnHand> localCash(Harness h) async {
    final server = h.read(serverCashProvider)?.onHandPoisha ?? 0;
    return CashOnHand(onHand: await readCashOnHand(h.read(databaseProvider), server), limit: 0, serverOnHand: server);
  }

  testWidgets('offline: a cash collection shows in the total and the list at once, no "needs internet" wall', (t) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    final before = h.read(serverCashProvider)?.onHandPoisha ?? 0;
    h.api.offline = true;
    await t.runAsync(() => h.read(recordCollectionProvider).call(cash('c-1001', 150000)));

    t.view.physicalSize = const Size(412, 1400) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    unawaited(h.read(routerProvider).push('/cash/in-hand'));
    await settle(t);

    final money = h.read(fmtProvider).money(before + 150000);
    expect((t.widget<Text>(find.byKey(const Key('cash-in-hand-total')))).data, money);
    expect(find.text('অফলাইন গ্রাহক'), findsOneWidget, reason: 'the collection saved here is listed');
    expect(find.byKey(const Key('cash-in-hand-offline')), findsOneWidget, reason: 'a note, not an empty screen');
    expect(find.text('এই তালিকার জন্য ইন্টারনেট লাগবে'), findsNothing);

    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });

  testWidgets('FR-M-149 (UX audit item 13): a line from the server shows the customer\'s own name and the whole receipt number', (t) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    final r = (await t.runAsync(() => h.read(recordCollectionProvider).call(cash('c-1001', 150000))))!;
    await t.runAsync(() => h.read(syncEngineProvider).kick());
    final db = h.read(databaseProvider);
    final own = (await t.runAsync(() => (db.select(db.customers)..where((c) => c.serverId.equals('c-1001'))).getSingle()))!;

    t.view.physicalSize = const Size(360, 1400) * 2;
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    unawaited(h.read(routerProvider).push('/cash/in-hand'));
    await settle(t);

    final names = [for (final w in t.widgetList<Text>(find.byKey(const Key('cash-item-name')))) w.data];
    expect(names, contains(own.nameBn), reason: 'the name this phone holds for c-1001');
    expect(find.text('গ্রাহক c-1001'), findsNothing, reason: 'not the server\'s placeholder');
    final receipts = [for (final w in t.widgetList<Text>(find.byKey(const Key('cash-item-receipt')))) w];
    final mine = receipts.firstWhere((w) => w.data == r.receiptNo);
    expect(mine.overflow, isNull, reason: 'never cut with "…"');
    expect(t.takeException(), isNull);

    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });

  testWidgets('a deposit of everything: the headline says ৳0 and stays ৳0 after the deposit is sent', (t) async {
    // The headline is the server's figure of the moment the screen loaded plus what this phone has not sent.
    // Once the deposit was sent, "not sent" went back to 0 and the old server figure was on the screen again,
    // while Home said ৳0 (study 2026-12-12).
    final h = Harness();
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 1400) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    unawaited(h.read(routerProvider).push('/cash/in-hand'));
    await settle(t);
    String headline() => t.widget<Text>(find.byKey(const Key('cash-in-hand-total'))).data!;
    final f = h.read(fmtProvider);
    final before = h.read(serverCashProvider)!.onHandPoisha;
    expect(before, greaterThan(0));
    expect(headline(), f.money(before));

    final rd = h.read(recordDepositProvider);
    h.api.offline = true;
    final plan = await t.runAsync(rd.plan);
    expect(await t.runAsync(() => rd.call(shown: plan!, destination: 'branch_cashier')), DepositSaveResult.saved);
    await settle(t);
    expect(headline(), f.money(0), reason: 'saved on the phone: nothing in hand');

    h.api.offline = false;
    // A run the app started lives in the test's fake time, so it is driven by the pumps below, not awaited.
    unawaited(h.read(syncEngineProvider).syncNow());
    await settle(t, rounds: 30);
    expect(h.read(serverCashProvider)!.onHandPoisha, 0);
    expect(headline(), f.money(0), reason: 'sent and counted by the server: still nothing in hand');

    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });

  test('back online: the collection sent, the server list has it once and the total is the server\'s', () async {
    final h = Harness();
    await h.signIn();
    h.api.offline = true;
    final r = await h.read(recordCollectionProvider).call(cash('c-1001', 150000));
    // Offline: no server list, the phone's row is listed and counted.
    final rowsOffline = await h.read(collectionRepositoryProvider).watchCashInHand().first;
    final local0 = await localCash(h);
    var view = cashInHandView(server: null, local: local0, localCash: rowsOffline);
    expect(view.localRows.map((x) => x.clientId), contains(r.clientId));
    expect(view.onHandPoisha, local0.onHand);

    // Back online: "Sync now" sends it; the server's list now carries it.
    h.api.offline = false;
    await h.read(syncEngineProvider).syncNow();
    final (server, err) = await h.read(cashInHandServiceProvider).load();
    expect(err, isNull);
    final rows = await h.read(collectionRepositoryProvider).watchCashInHand().first;
    final sent = rows.firstWhere((x) => x.clientId == r.clientId);
    expect(sent.serverId, isNotNull);
    expect(server!.items.map((i) => i.collectionId), contains(sent.serverId));
    final local = await localCash(h);
    view = cashInHandView(server: server, local: local, localCash: rows);
    expect(view.localRows.where((x) => x.clientId == r.clientId), isEmpty, reason: 'shown once, as the server row');
    expect(view.unsentLocal, isEmpty);
    expect(view.onHandPoisha, server.onHandPoisha + local.onHand - local.serverOnHand);
    await h.dispose();
  });

  test('the cash-on-hand figure counts an offline cash collection as soon as it is saved', () async {
    final h = Harness();
    await h.signIn();
    final before = h.read(serverCashProvider)?.onHandPoisha ?? 0;
    h.api.offline = true;
    await h.read(recordCollectionProvider).call(cash('c-1002', 50000));
    final now = await readCashOnHand(h.read(databaseProvider), before);
    expect(now, before + 50000);
    await h.dispose();
  });
}
