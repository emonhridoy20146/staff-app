import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/providers.dart';

import 'helpers.dart';

/// FR-M-128: a full resync (410) also removes the customers the server no longer sends, the deletes this phone
/// missed. One with unsent work stays (marked leaving) until that work is sent; the outbox is never touched.
void main() {
  test('410: customers left out of the snapshot are removed; one with unsent work stays', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    final ids = [for (final c in await db.select(db.customers).get()) c.serverId];
    final gone = ids[0], goneWithWork = ids[1], stays = ids[2];
    await db.into(db.outbox).insert(OutboxCompanion.insert(
          mutationId: 'm-note', entity: 'note', op: 'create', payloadJson: '{"customerId":"$goneWithWork","text":"x"}', createdAt: h.clock.nowUtc(), state: const Value('held')));

    h.api
      ..outOfScope.addAll([gone, goneWithWork])
      ..expireCursor = true;
    await h.read(syncEngineProvider).syncNow();

    Future<CustomerRow?> row(String id) => (db.select(db.customers)..where((t) => t.serverId.equals(id))).getSingleOrNull();
    expect(await row(gone), isNull);
    expect(await (db.select(db.plans)..where((t) => t.customerId.equals(gone))).get(), isEmpty);
    expect((await row(goneWithWork))?.assigneeId, '__leaving__', reason: 'a note about it is unsent');
    expect(await row(stays), isNotNull);
    expect(await db.select(db.customers).get(), hasLength(ids.length - 1));
    expect(await (db.select(db.outbox)..where((t) => t.mutationId.equals('m-note'))).getSingleOrNull(), isNotNull);
    await h.dispose();
  });

  test('a 410 snapshot stopped part-way removes nothing; resumed and complete, it removes only what it never sent', () async {
    final h = Harness(extra: [snapshotRetryDelaysProvider.overrideWithValue(const [Duration.zero])]);
    await h.signIn();
    final db = h.read(databaseProvider);
    final ids = [for (final c in await db.select(db.customers).get()) c.serverId];
    final gone = ids.last;
    h.api
      ..outOfScope.add(gone)
      ..bootstrapPageSize = 20
      ..bootstrapFailFrom = 20
      ..bootstrapFailures = 99
      ..expireCursor = true;
    try {
      await h.read(syncEngineProvider).syncNow();
    } catch (_) {}
    expect(h.api.bootstrapQueries, isNotEmpty, reason: 'the snapshot started');
    expect(await db.select(db.customers).get(), hasLength(ids.length), reason: 'nothing removed by a partial snapshot');

    h.api.bootstrapFailures = 0;
    await h.read(syncEngineProvider).syncNow();
    expect(await (db.select(db.customers)..where((t) => t.serverId.equals(gone))).getSingleOrNull(), isNull);
    expect(await db.select(db.customers).get(), hasLength(ids.length - 1), reason: 'customers of the pages before the stop were seen');
    await h.dispose();
  });

  test('a first-login snapshot (no 410) removes nothing', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    final before = (await db.select(db.customers).get()).length;
    h.api.outOfScope.add((await db.select(db.customers).get()).first.serverId);
    await h.read(syncEngineProvider).bootstrap();
    expect(await db.select(db.customers).get(), hasLength(before));
    await h.dispose();
  });
}
