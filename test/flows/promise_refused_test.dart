import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/promises/promises.dart';

import 'helpers.dart';

/// A customer of the seed with no promise at all.
Future<String> customerWithoutPromises(Harness h) async {
  final db = h.read(databaseProvider);
  final withPromises = {for (final p in await db.select(db.promises).get()) p.customerId};
  return (await db.select(db.customers).get()).map((c) => c.serverId).firstWhere((id) => !withPromises.contains(id));
}

/// FR-M-125: a promise the server refuses is kept and marked, and what its save did on the phone is undone.
void main() {
  test('refused: marked "not accepted", the earlier open promise is open again, the customer follows', () async {
    final h = Harness();
    await h.signIn();
    final svc = h.read(promiseServiceProvider);
    final cid = await customerWithoutPromises(h);
    await svc.record(customerId: cid, date: '2026-11-20', amountPoisha: 50000, reminderTitle: 'r', reminderBody: 'r');
    await h.read(syncEngineProvider).syncNow();
    final db = h.read(databaseProvider);
    final first = (await (db.select(db.promises)..where((t) => t.customerId.equals(cid) & t.status.equals('open'))).get()).single;

    h.api.refuseEntities.add('promise');
    await svc.record(customerId: cid, date: '2026-11-22', amountPoisha: 70000, reminderTitle: 'r', reminderBody: 'r');
    await h.read(syncEngineProvider).syncNow();

    final rows = {for (final p in await (db.select(db.promises)..where((t) => t.customerId.equals(cid))).get()) p.clientId: p};
    final refused = rows.values.singleWhere((p) => p.clientId != first.clientId);
    expect([refused.status, refused.syncState], ['rejected', 'failed'], reason: 'kept, never deleted');
    expect(rows[first.clientId]!.status, 'open', reason: 'the server still has it open');
    final c = await (db.select(db.customers)..where((t) => t.serverId.equals(cid))).getSingle();
    expect([c.openPromiseDate, c.openPromisePoisha], ['2026-11-20', 50000]);
    expect(await h.read(outboxReaderProvider).watchFailedCount().first, 1, reason: 'it is under Problems with its reason');
    // Its reminder is cancelled. The earlier promise lost its own when it was superseded (FR-M-127): it is set again,
    // once.
    expect(h.reminders.scheduled.containsKey(reminderIdFor(refused.clientId)), isTrue, reason: 'scheduled when it was saved');
    expect(h.reminders.scheduled.containsKey(reminderIdFor(first.clientId)), isFalse, reason: 'cancelled when superseded');
    var asked = 0;
    ({String title, String body}) text(p, c) {
      asked++;
      return (title: 't', body: 'b');
    }

    expect(await cancelRefusedPromiseReminders(db, h.reminders, reminderText: text), 1);
    expect(h.reminders.scheduled.containsKey(reminderIdFor(refused.clientId)), isFalse);
    expect(h.reminders.scheduled[reminderIdFor(first.clientId)], '2026-11-20');
    await cancelRefusedPromiseReminders(db, h.reminders, reminderText: text);
    expect(asked, 1, reason: 'set once, not after every sync');
    await h.dispose();
  });

  test('refused with no earlier promise: nothing is open and the customer has no open promise', () async {
    final h = Harness();
    await h.signIn();
    final cid = await customerWithoutPromises(h);
    h.api.refuseEntities.add('promise');
    await h.read(promiseServiceProvider).record(customerId: cid, date: '2026-11-20', amountPoisha: 50000, reminderTitle: 'r', reminderBody: 'r');
    await h.read(syncEngineProvider).syncNow();
    final db = h.read(databaseProvider);
    expect((await (db.select(db.promises)..where((t) => t.customerId.equals(cid) & t.status.equals('open'))).get()), isEmpty);
    final c = await (db.select(db.customers)..where((t) => t.serverId.equals(cid))).getSingle();
    expect(c.openPromiseId, isNull);
    await h.dispose();
  });
}
