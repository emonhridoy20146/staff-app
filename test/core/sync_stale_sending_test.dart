import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/providers.dart';

import '../flows/helpers.dart';

/// Owner report 2026-12-12: work saved before the API moved stayed "waiting to upload" on some phones. A row the
/// outbox had marked "sending" when the app was closed (or updated) mid-request was never picked up again.
void main() {
  test('a row left "sending" by an earlier run goes up on the next run, same id', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    await db.into(db.outbox).insert(OutboxCompanion.insert(
          mutationId: 'm-stuck',
          entity: 'note',
          op: 'create',
          payloadJson: '{}',
          createdAt: DateTime.utc(2026, 12, 11),
          state: const Value('sending'),
        ));
    h.api.requestLog.clear();
    await h.read(syncEngineProvider).kick();
    final row = await (db.select(db.outbox)..where((t) => t.mutationId.equals('m-stuck'))).getSingle();
    expect(row.state, isNot('sending'));
    expect(row.attempts, greaterThan(0), reason: 'it was sent');
    expect(h.api.requestLog, contains('POST /sync/push'));
    await h.dispose();
  });

  test('saved while a run is under way, and that run then fails: it still goes up at once (FR-M-114)', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    h.api.latency = const Duration(milliseconds: 40);
    h.api.pullsFail = 1;
    final run = h.read(syncEngineProvider).kick(); // nothing to push; the pull will answer 503
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await db.into(db.outbox).insert(OutboxCompanion.insert(mutationId: 'm-late', entity: 'note', op: 'create', payloadJson: '{}', createdAt: DateTime.utc(2026, 12, 12)));
    await h.read(syncEngineProvider).kick(); // joins the run under way
    await run;
    expect(h.read(syncEngineProvider).current.lastErrorCode, isNotNull, reason: 'the run itself failed');
    final row = await (db.select(db.outbox)..where((t) => t.mutationId.equals('m-late'))).getSingle();
    expect(row.attempts, greaterThan(0), reason: 'it used to wait for some later sync');
    expect(row.state, isNot('pending'));
    await h.dispose();
  });

  test('sent rows older than 7 days are purged; nothing unsent or refused is touched (FR-M-119)', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    final old = h.clock.nowUtc().subtract(const Duration(days: 8));
    for (final (id, state) in [('m-done-old', 'done'), ('m-pending', 'pending'), ('m-failed', 'failed'), ('m-held', 'held'), ('m-discarded', 'discarded')]) {
      await db.into(db.outbox).insert(OutboxCompanion.insert(
            mutationId: id, entity: 'note', op: 'create', payloadJson: '{}', createdAt: old, state: Value(state), doneAt: Value(old)));
    }
    await db.into(db.outbox).insert(OutboxCompanion.insert(
          mutationId: 'm-done-new', entity: 'note', op: 'create', payloadJson: '{}', createdAt: old, state: const Value('done'), doneAt: Value(h.clock.nowUtc())));
    // Only the rows above: what the sign-in itself left is not part of this check.
    await h.read(syncEngineProvider).purgeDone();
    final left = {for (final r in await db.select(db.outbox).get()) r.mutationId};
    expect(left.contains('m-done-old'), isFalse);
    expect(left, containsAll(['m-pending', 'm-failed', 'm-held', 'm-discarded', 'm-done-new']));
    await h.dispose();
  });

  test('an item whose dependency was refused still goes up (one task never waits for another for ever)', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    await db.into(db.outbox).insert(OutboxCompanion.insert(
          mutationId: 'm-refused',
          entity: 'note',
          op: 'create',
          payloadJson: '{}',
          createdAt: DateTime.utc(2026, 12, 10),
          state: const Value('failed'),
        ));
    await db.into(db.outbox).insert(OutboxCompanion.insert(
          mutationId: 'm-after',
          entity: 'note',
          op: 'create',
          payloadJson: '{}',
          dependsOnJson: const Value('["m-refused"]'),
          createdAt: DateTime.utc(2026, 12, 11),
        ));
    await h.read(syncEngineProvider).kick();
    final after = await (db.select(db.outbox)..where((t) => t.mutationId.equals('m-after'))).getSingle();
    expect(after.state, isNot('pending'), reason: 'sent although the item before it was refused');
    expect(after.attempts, greaterThan(0));
    await h.dispose();
  });

  test('many items waiting on an unsent one never keep a later, independent item back', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    await db.into(db.outbox).insert(OutboxCompanion.insert(
          mutationId: 'm-held',
          entity: 'note',
          op: 'create',
          payloadJson: '{}',
          createdAt: DateTime.utc(2026, 12, 1),
          state: const Value('held'),
        ));
    for (var i = 0; i < 250; i++) {
      await db.into(db.outbox).insert(OutboxCompanion.insert(
            mutationId: 'm-wait-${i.toString().padLeft(3, '0')}',
            entity: 'note',
            op: 'create',
            payloadJson: '{}',
            dependsOnJson: const Value('["m-held"]'),
            createdAt: DateTime.utc(2026, 12, 2),
          ));
    }
    await db.into(db.outbox).insert(OutboxCompanion.insert(
          mutationId: 'm-free',
          entity: 'note',
          op: 'create',
          payloadJson: '{}',
          createdAt: DateTime.utc(2026, 12, 3),
        ));
    await h.read(syncEngineProvider).kick();
    final free = await (db.select(db.outbox)..where((t) => t.mutationId.equals('m-free'))).getSingle();
    expect(free.attempts, greaterThan(0), reason: 'sent although 250 older items were waiting');
    final waiting = await (db.select(db.outbox)..where((t) => t.mutationId.equals('m-wait-000'))).getSingle();
    expect(waiting.state, 'pending', reason: 'still waits while its dependency is held');
    await h.dispose();
  });
}
