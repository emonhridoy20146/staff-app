import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';
import 'package:staff_app/features/customers/customers.dart';

import 'helpers.dart';

CollectionInput _cash(String customerId, int poisha) =>
    CollectionInput(customerId: customerId, customerName: 'Test', customerCode: 'T-1', amountPoisha: poisha, method: PaymentMethod.cash);

/// FR-M-117 (owner decision 2026-12-12, display only; contract 1.83.0).
void main() {
  late Harness h;
  setUp(() => h = Harness());
  tearDown(() => h.dispose());

  Future<int> pending(String id) async => (await h.read(customerRepositoryProvider).getOne(id))!.row.pendingFieldPoisha;

  test('"pending in ERP" = the server\'s figure + what this phone has not sent; it goes down when the server says so', () async {
    await h.signIn();
    final before = await pending('c-1001');
    h.api.offline = true;
    await h.read(recordCollectionProvider).call(_cash('c-1001', 50000));
    expect(await pending('c-1001'), before + 50000, reason: 'saved here: pending at once, offline');

    // The server re-sends the customer (still offline for the push): the unsent money stays in the figure.
    h.api.offline = false;
    h.api.serverChange('customer', 'c-1001', {...h.api.customerJson('c-1001'), 'pendingFieldPoisha': 0});
    await h.read(syncEngineProvider).pullAll();
    expect(await pending('c-1001'), 50000, reason: 'server 0 + 50,000 not sent');

    // Sent, then posted in the ERP: the server says 0 and so does the phone.
    await h.read(syncEngineProvider).syncNow();
    h.api.serverChange('customer', 'c-1001', {...h.api.customerJson('c-1001'), 'pendingFieldPoisha': 0});
    await h.read(syncEngineProvider).syncNow();
    expect(await pending('c-1001'), 0, reason: 'it used to stay at 50,000 for ever');
  });

  test('cash in hand takes the server\'s figure from the push answer: right even when the pull after it fails', () async {
    await h.signIn();
    final start = h.read(serverCashProvider)!.onHandPoisha;
    await h.read(recordCollectionProvider).call(_cash('c-1002', 30000));
    h.api.pullsFail = 1;
    await h.read(syncEngineProvider).syncNow();
    expect(h.read(syncEngineProvider).current.lastErrorCode, isNotNull, reason: 'the pull failed');
    final db = h.read(databaseProvider);
    expect(h.read(serverCashProvider)!.onHandPoisha, start + 30000, reason: 'from the push answer');
    expect(await readCashOnHand(db, h.read(serverCashProvider)!.onHandPoisha), start + 30000, reason: 'counted once, not twice and not lost');
  });

  test('an older server (no cash in the push answer): the figure waits for the pull as before', () async {
    await h.signIn();
    h.api.pushSendsCash = false;
    final start = h.read(serverCashProvider)!.onHandPoisha;
    await h.read(recordCollectionProvider).call(_cash('c-1002', 30000));
    h.api.pullsFail = 1;
    await h.read(syncEngineProvider).syncNow();
    expect(h.read(serverCashProvider)!.onHandPoisha, start);
  });
}
