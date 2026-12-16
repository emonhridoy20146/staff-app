import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/providers.dart';

import 'helpers.dart';

/// FR-M-163 (production bug 2026-12-16): a sync run sent the queue first and stopped at the first push error, so a
/// phone whose queue the server kept refusing as a whole (a 5xx, a request it cannot read) never pulled again: Home
/// refresh "ran" and stayed old, while the customer page (its own request) was fresh. The pull now runs anyway; the
/// queue keeps its items with their backoff and the error is still shown.
void main() {
  late Harness h;
  setUp(() => h = Harness());
  tearDown(() => h.dispose());

  test('a push error does not stop the pull; the queue is kept and the error still shows', () async {
    await h.signIn();
    final db = h.read(databaseProvider);
    await h.read(outboxWriterProvider).enqueue(mutationId: 'm-stuck', entity: 'collection', payload: {'clientId': 'm-stuck', 'customerId': 'c-1001', 'amountPoisha': 10000});
    h.api.pushFailsWith = 500;
    // A change on the server meanwhile (the ERP or the 10-minute recompute).
    h.api.touchCustomer('c-1002');
    final before = (await db.select(db.syncMeta).getSingle()).pullCursor;
    await h.read(syncEngineProvider).syncNow();

    final meta = await (db.select(db.syncMeta)).getSingle();
    expect(meta.pullCursor, isNot(before), reason: 'the pull ran although the push failed: the new change was read');
    final ob = await (db.select(db.outbox)..where((t) => t.mutationId.equals('m-stuck'))).getSingle();
    expect(ob.state, 'pending', reason: 'nothing unsynced is lost');
    expect(h.read(syncEngineProvider).current.lastErrorCode, isNotNull, reason: 'the push error is still shown');
  });

  test('a record the pull cannot store is remembered and fetched on its own; it does not stay old', () async {
    await h.signIn();
    final db = h.read(databaseProvider);
    final engine = h.read(syncEngineProvider);
    // The feed carries a row this phone cannot read; the customer's own request answers it properly.
    final before = (await (db.select(db.customers)..where((t) => t.serverId.equals('c-1003'))).getSingle()).nameBn;
    h.api.sendUnreadableCustomer('c-1003');
    await engine.syncNow();
    expect(engine.skippedRecords, greaterThan(0), reason: 'the bad row was skipped, the rest of the page stored');
    expect(await engine.skippedNow(), isEmpty, reason: 'fetched again on its own and stored');
    final row = await (db.select(db.customers)..where((t) => t.serverId.equals('c-1003'))).getSingle();
    expect(row.nameBn, before);

    // The customer request fails too: it stays listed (visible) and is tried again next time.
    h.api.sendUnreadableCustomer('c-1004');
    h.api.customerFails = true;
    await engine.syncNow();
    expect(await engine.skippedNow(), ['customer:c-1004']);
    expect(await engine.watchSkippedCount().first, 1);
    h.api.customerFails = false;
    await engine.syncNow();
    expect(await engine.skippedNow(), isEmpty);
  });
}
