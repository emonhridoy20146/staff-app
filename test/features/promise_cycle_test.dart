import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/sync/sync_handlers.dart';
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/features/customers/src/data/customer_repository.dart' show CustomerPullHandler;
import 'package:staff_app/features/customers/src/domain/promise_cycle.dart';
import 'package:staff_app/features/customers/src/domain/work_marks.dart';
import 'package:staff_app/features/promises/promises.dart';

/// FR-M-086 (master FR-PRM-007, contract 1.54.0 §3.9p): the promise cycle as the phone keeps and reads it, the
/// broken list, the row marker, the money mark that is never a misleading green, and the local moves of a promise
/// or a collection saved offline.
void main() {
  const today = '2026-11-30';

  Map<String, Object?> cycle(String state,
          {String? broke, int days = 0, int breaks = 0, bool paidAfter = false, int paid = 0, int amount = 150000, String month = '2026-11', Map<String, int>? counts}) =>
      {
        'state': state,
        'resolvedBy': state == 'resolved' ? 'kept' : null,
        'brokenDate': broke,
        'daysSinceBroken': broke == null ? null : days,
        'breakCount': breaks,
        'paidAfterLatestPromise': paidAfter,
        'latest': state == 'none'
            ? null
            : {
                'id': 'pr-1',
                'status': switch (state) { 'broken' => 'broken', 'partial' => 'partially_kept', 'resolved' => 'kept', _ => 'open' },
                'createdDate': '2026-11-20',
                'promisedDate': broke ?? '2026-12-02',
                'promisedAmountPoisha': amount,
                'paidTowardsPoisha': paid,
                'createdBy': 'u-1',
                'createdByName': 'Rakib Hasan',
              },
        'month': {'month': month, 'made': 3, 'kept': 0, 'partial': 1, 'broken': 1, ...?counts},
      };

  group('reading promiseCycle', () {
    test('a missing or unknown cycle is none (older server, newer state)', () {
      expect(PromiseCycle.fromJson(null).state, PromiseState.none);
      expect(PromiseCycle.parse(null).state, PromiseState.none);
      expect(PromiseCycle.parse('not json').state, PromiseState.none);
      expect(PromiseCycle.fromJson({'state': 'judging', 'breakCount': 1, 'paidAfterLatestPromise': false, 'month': {}}).state, PromiseState.none);
    });

    test('all fields survive a round trip through the stored JSON', () {
      final c = PromiseCycle.fromJson(cycle('partial', broke: '2026-11-27', days: 3, breaks: 2, paid: 50000));
      final back = PromiseCycle.parse(c.encode());
      expect([back.state, back.brokenDate, back.daysSinceBroken, back.breakCount, back.latest!.paidTowardsPoisha, back.latest!.createdByName, back.month.partial],
          [PromiseState.partial, '2026-11-27', 3, 2, 50000, 'Rakib Hasan', 1]);
      expect(back.inBrokenList, isTrue);
    });

    test('days since broken grow offline with the Dhaka date, never below the server; null unless broken or partial', () {
      final c = PromiseCycle.fromJson(cycle('broken', broke: '2026-11-27', days: 3));
      expect(c.daysSinceBrokenOn('2026-11-30'), 3);
      expect(c.daysSinceBrokenOn('2026-12-02'), 5, reason: 'two days later on the phone, offline');
      // Across the Dhaka midnight into a new month, still counted from the promised date.
      expect(c.daysSinceBrokenOn('2026-12-01'), 4);
      // A phone clock behind the server never shows fewer days than the server said.
      expect(c.daysSinceBrokenOn('2026-11-28'), 3);
      expect(PromiseCycle.fromJson(cycle('open')).daysSinceBrokenOn(today), isNull);
    });

    test('the month counters are zeros once the stored month is not the current one', () {
      final c = PromiseCycle.fromJson(cycle('broken', broke: '2026-11-27', month: '2026-11'));
      expect([c.monthOn('2026-11-30').made, c.monthOn('2026-11-30').broken], [3, 1]);
      final dec = c.monthOn('2026-12-01');
      expect([dec.month, dec.made, dec.kept, dec.partial, dec.broken, dec.isEmpty], ['2026-12', 0, 0, 0, 0, true]);
    });
  });

  group('the broken list (owner rule 2026-11-30)', () {
    test('broken and partial are in it, from any month; open, resolved and none are not; newest break first', () {
      final rows = {
        'old': PromiseCycle.fromJson(cycle('broken', broke: '2026-10-20', breaks: 3)), // last month, still unpaid
        'part': PromiseCycle.fromJson(cycle('partial', broke: '2026-11-27', paid: 50000)),
        'new': PromiseCycle.fromJson(cycle('broken', broke: '2026-11-28')),
        'open': PromiseCycle.fromJson(cycle('open')),
        'kept': PromiseCycle.fromJson(cycle('resolved')),
        'none': PromiseCycle.none,
      };
      expect(brokenListOf(rows.keys, (k) => rows[k]!, nameOf: (k) => k), ['new', 'part', 'old']);
    });

    test('a new promise makes the customer open (out of the list); breaking it again brings them back', () {
      final broken = PromiseCycle.fromJson(cycle('broken', broke: '2026-11-27', breaks: 1));
      final again = broken.withLocalPromise(id: 'pr-2', createdDate: today, promisedDate: '2026-12-03', amountPoisha: 100000);
      expect([again.state, again.inBrokenList, again.breakCount, again.latest!.promisedDate, again.month.made], [PromiseState.open, false, 1, '2026-12-03', 4]);
      // The server judges it broken: the next customer pull says so.
      final rebroken = PromiseCycle.fromJson(cycle('broken', broke: '2026-12-03', breaks: 2));
      expect(rebroken.inBrokenList, isTrue);
    });

    test('a promise saved in a new month counts in that month only', () {
      final c = PromiseCycle.fromJson(cycle('broken', broke: '2026-11-27', month: '2026-11'));
      final m = c.withLocalPromise(id: 'x', createdDate: '2026-12-01', promisedDate: '2026-12-04', amountPoisha: 1).month;
      expect([m.month, m.made, m.broken], ['2026-12', 1, 0]);
    });

    test('money collected on the phone: broken is resolved, partial only once the promised amount is reached', () {
      final broken = PromiseCycle.fromJson(cycle('broken', broke: '2026-11-27'));
      final paid = broken.withLocalPayment(10000);
      expect([paid.state, paid.resolvedBy, paid.inBrokenList, paid.paidAfterLatestPromise], [PromiseState.resolved, 'paid', false, true]);

      final partial = PromiseCycle.fromJson(cycle('partial', broke: '2026-11-27', paid: 50000, amount: 150000));
      expect(partial.withLocalPayment(50000).state, PromiseState.partial, reason: '100 000 of 150 000: still short');
      expect(partial.withLocalPayment(100000).state, PromiseState.resolved);

      final open = PromiseCycle.fromJson(cycle('open'));
      expect(open.withLocalPayment(5000).paidAfterLatestPromise, isTrue);
      expect(identical(PromiseCycle.none.withLocalPayment(5000), PromiseCycle.none), isTrue);
      expect(identical(open.withLocalPayment(0), open), isTrue);
    });
  });

  group('row marker (contract 1.54.0 §3.9p)', () {
    PromiseMarker m(Map<String, Object?> j, {bool paid = false, bool open = false}) => promiseMarkerOf(PromiseCycle.fromJson(j), paidThisMonth: paid, hasOpenPromise: open);

    test('every row of the rendering table', () {
      expect(m(cycle('open', paidAfter: true), paid: true, open: true), PromiseMarker.paidPromiseOpen);
      expect(m(cycle('open'), paid: true, open: true), PromiseMarker.paidEarlierPromiseOpen, reason: 'paid earlier this month: never "kept"');
      expect(m(cycle('open'), open: true), PromiseMarker.open);
      expect(m(cycle('broken', broke: '2026-11-27')), PromiseMarker.broken);
      expect(m(cycle('broken', broke: '2026-11-27'), paid: true), PromiseMarker.broken);
      expect(m(cycle('partial', broke: '2026-11-27')), PromiseMarker.partial);
      expect(m(cycle('resolved'), paid: true), PromiseMarker.none);
      expect(m(cycle('none')), PromiseMarker.none);
      // An older server without promiseCycle: the open promise of the row still shows.
      expect(m(cycle('none'), open: true), PromiseMarker.open);
    });

    test('no misleading green: the paid mark is muted unless the money came after the open promise', () {
      WorkMarks marks(Map<String, Object?> j, {int paid = 0, int pending = 0, bool open = false}) => workMarksOf(
            today: today,
            lastVisitAt: null,
            erpPaidThisMonthPoisha: paid,
            pendingFieldPoisha: pending,
            hasOpenPromise: open,
            hasPin: true,
            cycle: PromiseCycle.fromJson(j),
          );
      final again = marks(cycle('open'), paid: 50000, open: true);
      expect([again.money, again.moneyMuted, again.promise, again.marker], [MoneyMark.paid, true, PromiseMark.open, PromiseMarker.paidEarlierPromiseOpen]);
      final after = marks(cycle('open', paidAfter: true), paid: 50000, open: true);
      expect([after.moneyMuted, after.marker], [false, PromiseMarker.paidPromiseOpen]);
      final broken = marks(cycle('broken', broke: '2026-11-27'), pending: 2000);
      expect([broken.money, broken.moneyMuted, broken.promise], [MoneyMark.pending, true, PromiseMark.broken]);
      expect(marks(cycle('partial', broke: '2026-11-27')).promise, PromiseMark.partial);
      final kept = marks(cycle('resolved'), paid: 50000);
      expect([kept.moneyMuted, kept.promise], [false, PromiseMark.none]);
    });
  });

  group('the customer row in the database (schema 22)', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    final registry = SyncHandlerRegistry(pull: const [], push: const []);
    Future<CustomerRow> row(String id) => (db.select(db.customers)..where((t) => t.serverId.equals(id))).getSingle();
    Map<String, Object?> customer(String id, {Map<String, Object?>? promiseCycle}) => {
          'id': id,
          'code': id,
          'name': {'bn': 'করিম', 'en': 'Karim'},
          'totalOutstandingPoisha': 300000,
          'promiseCycle': ?promiseCycle,
        };

    test('the pull stores the cycle and its state; an older server that sends none means none', () async {
      final h = CustomerPullHandler(() => registry);
      await h.upsert(db, 'c-1', customer('c-1', promiseCycle: cycle('partial', broke: '2026-11-27', paid: 50000)));
      var r = await row('c-1');
      expect([r.promiseState, PromiseCycle.parse(r.promiseCycleJson).latest!.paidTowardsPoisha], ['partial', 50000]);
      expect(Customer(r).promiseBroken, isTrue);
      await h.upsert(db, 'c-1', customer('c-1'));
      r = await row('c-1');
      expect([r.promiseState, r.promiseCycleJson], ['none', null]);
      expect(Customer(r).promiseBroken, isFalse);
    });

    test('a promise saved offline makes the customer open; a cancel leaves the cycle to the server', () async {
      await CustomerPullHandler(() => registry).upsert(db, 'c-2', customer('c-2', promiseCycle: cycle('broken', broke: '2026-11-27', breaks: 2)));
      final repo = CustomerRepository(db);
      await repo.applyLocalPromise('c-2', id: 'pr-9', date: '2026-12-02', amountPoisha: 80000, createdDate: today);
      var r = await row('c-2');
      expect([r.promiseState, r.openPromiseId, r.openPromiseDate], ['open', 'pr-9', '2026-12-02']);
      final c = PromiseCycle.parse(r.promiseCycleJson);
      expect([c.breakCount, c.latest!.id, c.latest!.createdDate, c.latest!.promisedAmountPoisha], [2, 'pr-9', today, 80000]);
      await repo.applyLocalPromise('c-2', id: null, date: null, amountPoisha: null);
      r = await row('c-2');
      expect([r.promiseState, r.openPromiseId], ['open', null]);
    });

    test('a collection saved offline takes a broken customer out of the list at once', () async {
      await CustomerPullHandler(() => registry).upsert(db, 'c-3', customer('c-3', promiseCycle: cycle('broken', broke: '2026-11-27')));
      await CustomerRepository(db).applyLocalCollection('c-3', 20000, DateTime.utc(2026, 11, 30, 5));
      final r = await row('c-3');
      expect([r.promiseState, r.pendingFieldPoisha], ['resolved', 20000]);
    });
  });

  group('promise history', () {
    PromiseHistoryItem item(String id, String at, {String? clientId, bool queued = false}) =>
        PromiseHistoryItem(id: id, clientId: clientId, status: 'open', promisedDate: '2026-12-01', amountPoisha: 1, sortKey: at, queued: queued);

    test("the server's rows win; a promise only on the phone (unsent) stays; newest first", () {
      final server = [item('promise-a', '2026-11-20T05:00:00Z', clientId: 'a'), item('promise-b', '2026-11-10T05:00:00Z', clientId: 'b')];
      final local = [
        item('promise-a', '2026-11-20T05:00:00Z', clientId: 'a'), // the same promise, known by both
        item('b', '2026-11-10T05:00:00Z', clientId: 'b'), // the phone still names it by its clientId: matched by it
        item('c', '2026-11-29T05:00:00Z', clientId: 'c', queued: true), // not sent yet
      ];
      final merged = mergeHistory(server, local);
      expect([for (final x in merged) x.id], ['c', 'promise-a', 'promise-b']);
      expect(merged.first.queued, isTrue);
    });

    test('a server row read from the contract shape', () {
      final p = PromiseHistoryItem.fromServer({
        'id': 'p-7',
        'status': 'broken',
        'createdDate': '2026-11-24',
        'promisedDate': '2026-11-27',
        'promisedAmountPoisha': 150000,
        'paidTowardsPoisha': 0,
        'createdByName': 'Rakib Hasan',
        'attempt': 2,
        'followUpOf': 'p-6',
        'createdAt': '2026-11-24T06:00:00.000Z',
        'note': 'After harvest',
      });
      expect([p.status, p.createdDate, p.attempt, p.followUpOf, p.createdByName, p.note], ['broken', '2026-11-24', 2, 'p-6', 'Rakib Hasan', 'After harvest']);
    });
  });
}
