import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/customers/customers.dart';

import 'helpers.dart';

/// FR-M-124: a customer that leaves my scope while this phone has unsent work about it is kept until that work is
/// sent, then removed (it used to stay for ever: the tombstone does not come again).
void main() {
  test('kept while a note about it is unsent; removed after a good sync once nothing unsent names it', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    final id = (await db.select(db.customers).get()).first.serverId;
    await db.into(db.outbox).insert(OutboxCompanion.insert(
          mutationId: 'm-note', entity: 'note', op: 'create', payloadJson: '{"customerId":"$id","text":"x"}', createdAt: h.clock.nowUtc(), state: const Value('held')));
    await h.read(syncHandlerRegistryProvider).pullFor('customer')!.delete(db, id);
    final kept = await (db.select(db.customers)..where((t) => t.serverId.equals(id))).getSingle();
    expect(kept.assigneeId, '__leaving__');

    expect(await finishLeavingCustomers(db), 0, reason: 'the note is still unsent');
    await (db.update(db.outbox)..where((t) => t.mutationId.equals('m-note'))).write(const OutboxCompanion(state: Value('done')));
    expect(await finishLeavingCustomers(db), 1);
    expect(await (db.select(db.customers)..where((t) => t.serverId.equals(id))).getSingleOrNull(), isNull);
    expect(await (db.select(db.plans)..where((t) => t.customerId.equals(id))).get(), isEmpty);
    expect(await (db.select(db.outbox)..where((t) => t.mutationId.equals('m-note'))).getSingleOrNull(), isNotNull, reason: 'the outbox is never touched');
    await h.dispose();
  });
}
