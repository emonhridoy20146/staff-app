import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/admin/src/admin_ops_domain.dart';

/// FR-M-154 (UX audit item 21): the server's stage figures and the page's rows by collector, posted and waiting apart.
void main() {
  AdminCollection row(String id, String who, int poisha, String status) => AdminCollection(
        id: id, customerId: 'c', customerName: 'C', customerCode: 'C', collectorName: who, collectorId: 'u-$who', //
        amountPoisha: poisha, method: 'cash', receiptNo: 'R', status: status,
      );

  test('stage of a collection as totalsByStage counts it; voided in none', () {
    expect([for (final s in ['posted', 'resolved_posted', 'received', 'posting', 'conflict', 'posting_failed', 'voided', 'resolved_refund']) collectionStage(s)],
        ['posted', 'posted', 'waiting', 'waiting', 'problem', 'problem', null, null]);
  });

  test('groups: more money first, posted and waiting apart, problems counted', () {
    final g = groupByCollector([row('1', 'a', 100, 'posted'), row('2', 'b', 500, 'received'), row('3', 'a', 200, 'received'), row('4', 'a', 50, 'conflict')]);
    expect([for (final x in g) x.collectorId], ['u-b', 'u-a']);
    expect([g[1].postedPoisha, g[1].waitingPoisha, g[1].problemCount], [100, 200, 1]);
    expect([for (final r in g[1].rows) r.id], ['1', '3', '4'], reason: 'rows keep their order');
  });

  test('totalsByStage parsed; an older server sends none', () {
    final st = stageTotalsOf({'posted': {'poisha': 9, 'count': 1}, 'waiting': {'poisha': 5, 'count': 2}, 'problem': {'poisha': 0, 'count': 0}})!;
    expect([st.posted.poisha, st.waiting.count, st.problem.count], [9, 2, 0]);
    expect(stageTotalsOf(null), isNull);
  });
}
