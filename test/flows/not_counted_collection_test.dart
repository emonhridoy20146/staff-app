import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/cash/src/cash.dart' show depositsNotCountedProvider, notCountedOfDeposit;
import 'package:staff_app/features/cash/src/record_deposit.dart';
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';
import 'package:staff_app/features/collections/src/domain/collection_rules.dart';
import 'package:staff_app/features/collections/src/presentation/collect_success_screen.dart' show notCountedReasonOfRow;

import 'helpers.dart';

CollectionInput _cash(String customerId, int poisha) =>
    CollectionInput(customerId: customerId, customerName: 'Test', customerCode: 'T-1', amountPoisha: poisha, method: PaymentMethod.cash);

/// FR-M-116 (owner report 2026-12-12, contract 1.82.0): a payment the office deleted or the ERP removed stayed in
/// the app's totals and showed nothing. It is kept, marked with its reason and left out of every total.
void main() {
  late Harness h;
  setUp(() => h = Harness());
  tearDown(() => h.dispose());

  test('the rule: the server\'s reason wins; without one the status decides', () {
    expect(countsAsMoney(status: 'posted', notCountedReason: null), isTrue);
    expect(countsAsMoney(status: 'posted', notCountedReason: 'reversed_in_erp'), isFalse);
    expect(countsAsMoney(status: 'received', notCountedReason: null), isTrue);
    for (final s in ['voided', 'resolved_voided', 'resolved_refund', 'rejected']) {
      expect(countsAsMoney(status: s, notCountedReason: null), isFalse, reason: s);
    }
    expect(notCountedReasonOf({'counted': true}), isNull);
    expect(notCountedReasonOf({'counted': false, 'notCountedReason': 'refunded'}), 'refunded');
    expect(notCountedReasonOf({'counted': false}), 'voided');
    expect(notCountedReasonOf({'erpReversed': true}), 'reversed_in_erp', reason: 'an older server sends no `counted`');
    expect(notCountedReasonOf({'status': 'posted'}), isNull);
  });

  test('a posted payment the office removed in the ERP: kept and marked, out of collected today and Today\'s Work', () async {
    await h.signIn();
    final kept = await h.read(recordCollectionProvider).call(_cash('c-1001', 150000));
    final gone = await h.read(recordCollectionProvider).call(_cash('c-1002', 50000));
    await h.read(syncEngineProvider).syncNow();
    final repo = h.read(collectionRepositoryProvider);
    expect((await repo.watchTodayTotals().first).cash, 200000);

    final db = h.read(databaseProvider);
    final row = await (db.select(db.collections)..where((t) => t.clientId.equals(gone.clientId))).getSingle();
    h.api.serverChange('collection', row.serverId!, {
      'id': row.serverId, 'clientId': gone.clientId, 'status': 'posted', 'amountPoisha': 50000, 'method': 'cash', //
      'counted': false, 'notCountedReason': 'reversed_in_erp', 'erpReversed': true, 'erpReversedAt': '2026-11-15T05:00:00Z',
    });
    await h.read(syncEngineProvider).syncNow();

    final after = await (db.select(db.collections)..where((t) => t.clientId.equals(gone.clientId))).getSingle();
    expect([after.status, after.notCountedReason, after.amountPoisha], ['posted', 'reversed_in_erp', 50000], reason: 'the record stays as it was, with the reason');
    expect(after.erpReversedAt!.toUtc(), DateTime.utc(2026, 11, 15, 5));
    expect(notCountedReasonOfRow(after), 'reversed_in_erp');
    final totals = await repo.watchTodayTotals().first;
    expect([totals.cash, totals.count], [150000, 1], reason: 'left out of collected today');
    expect((await repo.watchToday().first).map((r) => r.clientId), [kept.clientId]);
    expect((await repo.watchForCustomer('c-1002').first).map((r) => r.clientId), [gone.clientId], reason: 'still listed on the customer');

    // The office puts it back (counted again): it counts again.
    h.api.serverChange('collection', row.serverId!, {'id': row.serverId, 'clientId': gone.clientId, 'status': 'posted', 'counted': true, 'notCountedReason': null});
    await h.read(syncEngineProvider).syncNow();
    expect((await repo.watchTodayTotals().first).cash, 200000);
  });

  test('a refund and an office void say their own reason; an older server (no `counted`) still works by status', () async {
    await h.signIn();
    final a = await h.read(recordCollectionProvider).call(_cash('c-1001', 10000));
    final b = await h.read(recordCollectionProvider).call(_cash('c-1002', 20000));
    await h.read(syncEngineProvider).syncNow();
    final db = h.read(databaseProvider);
    Future<String> sid(String clientId) async => (await (db.select(db.collections)..where((t) => t.clientId.equals(clientId))).getSingle()).serverId!;
    h.api.serverChange('collection', await sid(a.clientId), {'id': await sid(a.clientId), 'clientId': a.clientId, 'status': 'resolved_refund', 'counted': false, 'notCountedReason': 'refunded'});
    h.api.serverChange('collection', await sid(b.clientId), {'id': await sid(b.clientId), 'clientId': b.clientId, 'status': 'voided', 'voided': {'kind': 'admin', 'byName': 'Office', 'reason': 'wrong customer'}});
    await h.read(syncEngineProvider).syncNow();
    final rows = {for (final r in await db.select(db.collections).get()) r.clientId: r};
    expect(notCountedReasonOfRow(rows[a.clientId]!), 'refunded');
    expect(notCountedReasonOfRow(rows[b.clientId]!), 'voided');
    expect((await h.read(collectionRepositoryProvider).watchTodayTotals().first).count, 0);
  });

  test('a deposit says how much of what it handed in no longer counts; the deposit itself is unchanged', () async {
    await h.signIn();
    final a = await h.read(recordCollectionProvider).call(_cash('c-1001', 40000));
    await h.read(recordCollectionProvider).call(_cash('c-1002', 60000));
    await h.read(syncEngineProvider).syncNow();
    final rd = h.read(recordDepositProvider);
    expect(await rd.call(shown: await rd.plan(), destination: 'branch_cashier'), DepositSaveResult.saved);
    await h.read(syncEngineProvider).syncNow();
    final db = h.read(databaseProvider);
    final dep = (await db.select(db.deposits).get()).single;
    // Read through a listener: a provider nobody listens to is paused.
    final seen = <({int poisha, int count})?>[];
    h.container.listen(depositsNotCountedProvider, (_, v) {
      if (v.value case final m?) seen.add(notCountedOfDeposit(m, dep.clientId, dep.serverId));
    }, fireImmediately: true);
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    await settle();
    expect(seen.last, isNull);

    final row = await (db.select(db.collections)..where((t) => t.clientId.equals(a.clientId))).getSingle();
    h.api.serverChange('collection', row.serverId!, {
      'id': row.serverId, 'clientId': a.clientId, 'status': 'posted', 'amountPoisha': 40000, 'method': 'cash',
      'depositId': row.depositId, 'counted': false, 'notCountedReason': 'reversed_in_erp',
    });
    await h.read(syncEngineProvider).syncNow();
    await settle();
    expect(seen.last, (poisha: 40000, count: 1));
    final after = (await db.select(db.deposits).get()).single;
    expect([after.amountPoisha, after.status], [dep.amountPoisha, dep.status], reason: 'the deposit records what was handed over');
  });

  test('the notice "removed in the ERP" pulls at once and opens that receipt', () {
    expect(collectionChangedRoute({'type': 'collection.reversed', 'collectionId': 'col-9', 'receiptNo': 'R-1'}), '/receipt/col-9');
    expect(collectionChangedRoute({'type': 'collection.voided', 'collectionId': 'col-8'}), '/receipt/col-8');
    expect(collectionChangedRoute({'type': 'promise.due'}), isNull);
    expect(collectionChangedRoute({'type': 'collection.reversed'}), isNull);
  });
}
