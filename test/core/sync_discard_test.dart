import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/format/digits.dart' show DigitStyle;
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/features/sync/src/sync_item_detail.dart' show flattenPayload;

import '../flows/helpers.dart';

/// Owner request 2026-12-12 (FR-M-111, ADR-M62): a refused item that is not money can be deleted by hand;
/// money and anything still waiting never can.
void main() {
  Future<void> put(AppDatabase db, String id, String entity, String state) => db.into(db.outbox).insert(OutboxCompanion.insert(
        mutationId: id,
        entity: entity,
        op: 'create',
        payloadJson: '{"customerId":"c1"}',
        createdAt: DateTime.utc(2026, 12, 11),
        state: Value(state),
      ));

  Future<String> stateOf(AppDatabase db, String id) async =>
      (await (db.select(db.outbox)..where((t) => t.mutationId.equals(id))).getSingle()).state;

  test('a refused visit is discarded, kept on the phone, and no longer counts as unsent', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    await put(db, 'm-visit', 'visit', 'failed');
    final engine = h.read(syncEngineProvider);
    expect(await engine.discardFailed('m-visit'), isTrue);
    expect(await stateOf(db, 'm-visit'), 'discarded');
    final unsent = await h.read(outboxReaderProvider).watchUnsentRows().first;
    expect(unsent.where((r) => r.mutationId == 'm-visit'), isEmpty);
    expect(await h.read(outboxReaderProvider).watchFailedCount().first, 0);
    await h.dispose();
  });

  test('money and items still waiting are never discarded', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    await put(db, 'm-money', 'collection', 'failed');
    await put(db, 'm-deposit', 'deposit', 'failed');
    await put(db, 'm-wait', 'note', 'held');
    final engine = h.read(syncEngineProvider);
    expect(await engine.discardFailed('m-money'), isFalse);
    expect(await engine.discardFailed('m-deposit'), isFalse);
    expect(await engine.discardFailed('m-wait'), isFalse);
    expect(await stateOf(db, 'm-money'), 'failed');
    expect(await stateOf(db, 'm-deposit'), 'failed');
    expect(await stateOf(db, 'm-wait'), 'held');
    await h.dispose();
  });

  test('details show every saved field, money and times in words', () {
    const f = Fmt('en', DigitStyle.latin);
    final lines = flattenPayload({
      'customerId': 'c1',
      'amountPoisha': 150000,
      'geo': {'lat': 23.8, 'lng': 90.4},
      'photos': ['p1'],
      'at': '2026-12-11T10:00:00Z',
    }, f);
    final m = {for (final (k, v) in lines) k: v};
    expect(m['customerId'], 'c1');
    expect(m['amountPoisha'], f.money(150000));
    expect(m['geo.lat'], '23.8');
    expect(m['photos[1]'], 'p1');
    expect(m['at'], f.dateTime(DateTime.utc(2026, 12, 11, 10)));
  });

  test('a refused item is a problem, not "waiting" (FR-M-120): the waiting counts and list leave it out', () async {
    final h = Harness();
    await h.signIn();
    final db = h.read(databaseProvider);
    await put(db, 'm-refused', 'visit', 'failed');
    await put(db, 'm-held', 'note', 'held');
    final reader = h.read(outboxReaderProvider);
    expect(await reader.watchPendingByEntity().first, {'note': 1});
    expect((await reader.watchUnsentRows().first).map((r) => r.mutationId), ['m-held']);
    expect(await reader.watchFailedCount().first, 1);
    await h.dispose();
  });
}
