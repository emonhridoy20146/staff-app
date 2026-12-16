import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/api/api_models.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/sync/sync_engine.dart';
import 'package:staff_app/features/visits/src/visits.dart';

import '../flows/helpers.dart';

/// FR-M-032 (2026-11-19): GET /sync/bootstrap answers `items` + a snapshot `nextCursor` + `pullCursor`
/// (contract SyncBootstrapResponse). Until 0.12.4 the app read it like a pull page and stored none of the
/// snapshot, so staff saw only customers that changed later (an assignment, a pin).
void main() {
  test('a bootstrap page is read in the contract shape', () {
    final mid = SyncPullResponse.fromBootstrapJson({
      'items': [
        {'entity': 'customer', 'op': 'upsert', 'id': 'c1', 'data': {'id': 'c1'}},
      ],
      'nextCursor': 'eyJpIjoyfQ',
    });
    expect(mid.changes.single.id, 'c1');
    expect(mid.hasMore, isTrue);
    expect(mid.bootstrapCursor, 'eyJpIjoyfQ');
    expect(mid.nextCursor, isEmpty, reason: 'a snapshot cursor is never a pull cursor');

    final last = SyncPullResponse.fromBootstrapJson({'items': const [], 'nextCursor': null, 'pullCursor': 's_96'});
    expect(last.hasMore, isFalse);
    expect(last.nextCursor, 's_96');
  });

  test('one change the phone cannot read is left out; the rest of the page is kept (FR-M-124)', () {
    final before = unreadableChanges;
    final page = SyncPullResponse.fromJson({
      'changes': [
        {'seq': 1, 'entity': 'customer', 'op': 'upsert', 'id': 'c1', 'data': {'id': 'c1'}},
        {'seq': 2, 'entity': 'customer', 'op': 'upsert', 'id': null, 'data': {'id': '?'}},
        'not a change',
        {'seq': 3, 'entity': 'customer', 'op': 'delete', 'id': 'c2'},
      ],
      'nextCursor': 's_3',
      'hasMore': false,
      'flags': {'module.visits': true, 'module.odd': 'yes'},
      'target': {'amountPoisha': 100},
    });
    expect(page.changes.map((c) => c.id), ['c1', 'c2']);
    expect(unreadableChanges - before, 2);
    expect(page.flags, {'module.visits': true}, reason: 'a flag that is not true/false is left out');
    expect(page.target, isNull, reason: 'a target without its date is left out, not the page');
  });

  test('one push result the phone cannot read: that item stays queued, the others keep their answers (FR-M-124)', () {
    final res = SyncPushResponse.fromJson({
      'results': [
        {'mutationId': 'm1', 'result': 'applied', 'entityId': 'e1'},
        {'mutationId': null, 'result': 'applied'},
        {'mutationId': 'm3', 'result': 'rejected', 'error': {'code': 'VALIDATION_FAILED', 'status': 400, 'title': 'x'}},
      ],
    });
    expect(res.results.map((r) => r.mutationId), ['m1', 'm3']);
  });

  test('first login over several snapshot pages stores every customer and the pull cursor', () async {
    final h = Harness();
    h.api.bootstrapPageSize = 2;
    await h.signIn();
    final db = h.read(databaseProvider);
    expect((await db.select(db.customers).get()).length, greaterThan(2));
    final meta = (await db.select(db.syncMeta).get()).single;
    expect(int.tryParse(meta.pullCursor ?? ''), isNotNull, reason: 'pull starts at the pullCursor of the last page');
    await h.dispose();
  });

  test('a phone that bootstrapped with an older app takes one fresh snapshot, keeping the outbox', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    final all = (await db.select(db.customers).get()).length;
    // What 0.12.3 left behind: snapshot "done", a pull cursor, but customers missing, and no format mark.
    await db.delete(db.customers).go();
    await (db.delete(db.kvSettings)..where((t) => t.key.equals('sync.snapshotFormat'))).go();
    await db.into(db.outbox).insert(OutboxCompanion.insert(mutationId: 'm-keep', entity: 'note', op: 'create', payloadJson: '{}', createdAt: DateTime.utc(2026, 11, 19), state: const Value('failed')));
    await h.read(syncEngineProvider).kick();
    expect((await db.select(db.customers).get()).length, all);
    expect((await db.select(db.outbox).get()).map((o) => o.mutationId), contains('m-keep'));
    // Only once: a later run does not take another snapshot.
    expect(await db.kvGet('sync.snapshotFormat'), isNotNull);
    await h.dispose();
  });

  test('FR-M-163: a phone on snapshot format "2" takes one full snapshot after the update, even with a refused queue', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    final good = await (db.select(db.customers)..where((t) => t.serverId.equals('c-1005'))).getSingle();
    // Left by a stalled pull: an old figure the change feed will not send again, and a queue the server refuses.
    await (db.update(db.customers)..where((t) => t.serverId.equals('c-1005'))).write(const CustomersCompanion(totalOutstandingPoisha: Value(1), dueToday: Value(false)));
    await db.kvSet('sync.snapshotFormat', '"2"');
    await db.into(db.outbox).insert(OutboxCompanion.insert(mutationId: 'm-held', entity: 'note', op: 'create', payloadJson: '{}', createdAt: DateTime.utc(2026, 11, 19)));
    h.api.pushFailsWith = 500;
    await h.read(syncEngineProvider).kick();
    final now = await (db.select(db.customers)..where((t) => t.serverId.equals('c-1005'))).getSingle();
    expect(now.totalOutstandingPoisha, good.totalOutstandingPoisha, reason: 'as the server has it now');
    expect(now.dueToday, good.dueToday);
    expect(await db.kvGet('sync.snapshotFormat'), '"3"');
    final held = await (db.select(db.outbox)..where((t) => t.mutationId.equals('m-held'))).getSingle();
    expect(held.state, 'pending', reason: 'the unsent item stays');
    await h.dispose();
  });

  test('the outbox goes up even when a fresh snapshot fails on its first page (owner report 2026-12-03)', () async {
    final h = Harness(extra: [snapshotRetryDelaysProvider.overrideWithValue(const [Duration.zero, Duration.zero, Duration.zero])]);
    await h.signIn();
    final db = h.read(databaseProvider);
    // An app update asks for a fresh snapshot; a collection is waiting in the outbox; the server is slow.
    await (db.delete(db.kvSettings)..where((t) => t.key.equals('sync.snapshotFormat'))).go();
    await db.into(db.outbox).insert(OutboxCompanion.insert(mutationId: 'm-money', entity: 'note', op: 'create', payloadJson: '{}', createdAt: DateTime.utc(2026, 12, 3)));
    h.api.bootstrapFailures = 99;
    h.api.requestLog.clear();
    await h.read(syncEngineProvider).kick();
    final push = h.api.requestLog.indexOf('POST /sync/push');
    final snap = h.api.requestLog.indexOf('GET /sync/bootstrap');
    expect(push, greaterThanOrEqualTo(0), reason: 'sent although the download failed');
    expect(push < snap, isTrue, reason: 'before the download');
    h.api.bootstrapFailures = 0;
    await h.dispose();
  });

  test('a record the phone cannot store is skipped; the first download still finishes (owner report 2026-12-05)', () async {
    final h = Harness();
    h.api.bootstrapBadItem = true;
    await h.signIn();
    final engine = h.read(syncEngineProvider);
    final db = h.read(databaseProvider);
    expect((await db.select(db.syncMeta).get()).single.bootstrapDone, isTrue);
    expect(engine.skippedRecords, greaterThan(0));
    expect((await db.select(db.customers).get()).map((c) => c.serverId), isNot(contains('bad-1')));
    expect((await db.select(db.customers).get()), isNotEmpty, reason: 'the good records are stored');
    expect(engine.current.phase, SyncPhase.idle);
    await h.dispose();
  });

  test('an answer the phone cannot read ends the run with an error, not "connecting 0%" for ever', () async {
    final h = Harness();
    h.api.bootstrapGarbage = true;
    await h.signIn();
    final engine = h.read(syncEngineProvider);
    expect(engine.current.phase, SyncPhase.idle, reason: 'no longer left at bootstrapping');
    expect(engine.current.lastErrorCode, SyncEngine.clientErrorCode);
    // "আবার চেষ্টা" after the server answers properly finishes the download.
    h.api.bootstrapGarbage = false;
    await engine.kick();
    final db = h.read(databaseProvider);
    expect((await db.select(db.syncMeta).get()).single.bootstrapDone, isTrue);
    expect(engine.current.lastErrorCode, isNull);
    await h.dispose();
  });

  test('same-day visits: count and latest check-in since the start of the business day', () {
    final start = DateTime.utc(2026, 11, 18, 18); // Dhaka midnight
    VisitRow v(String id, DateTime at) => VisitRow(clientId: id, customerId: 'c1', outcome: 'not_home', checkInAt: at, syncState: 'synced', mock: false, photoMediaClientIdsJson: '[]', source: 'manual');
    expect(sameDayVisits([v('a', DateTime.utc(2026, 11, 18, 17, 59))], start), isNull);
    final r = sameDayVisits([v('a', DateTime.utc(2026, 11, 18, 18)), v('b', DateTime.utc(2026, 11, 19, 5)), v('c', DateTime.utc(2026, 11, 18, 10))], start)!;
    expect(r.count, 2);
    expect(r.checkInAt, DateTime.utc(2026, 11, 19, 5));
  });
}
