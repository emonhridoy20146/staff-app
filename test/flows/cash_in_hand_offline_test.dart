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
