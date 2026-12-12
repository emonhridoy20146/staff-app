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
}
