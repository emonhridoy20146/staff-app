import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/features/customers/src/domain/invoice_payments.dart';

/// FR-M-157 (owner request 2026-12-14): which installments a payment went to comes only from the ERP's per-line
/// payments; pending field money is kept apart.
void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  ScheduleLineRow line(int seq, String? payments) => ScheduleLineRow(
        erpPlanId: 'p1', seq: seq, dueDate: '2026-0$seq-01', amountPoisha: 1000, paidPoisha: 0, status: 'due', //
        estimated: false, lateFeePoisha: 0, rolled: false, daysLate: 0, missed: false, paymentsJson: payments,
      );
  ErpPaymentRow pay(String id, String date, int poisha, {String? receipt, String plan = 'p1'}) => ErpPaymentRow(
        erpPaymentId: id, customerId: 'c', planId: plan, date: date, amountPoisha: poisha, method: 'cash', source: 'erp', //
        receiptNo: receipt, reversed: false, advance: false, discountPoisha: 0, returned: false,
      );

  test('one payment over two installments, as the ERP listed it; a payment on no line has no allocation', () {
    final lines = [
      line(2, '[{"date":"2026-02-03","amountPoisha":400,"receiptNo":"R-9"}]'),
      line(1, '[{"date":"2026-02-03","amountPoisha":1000,"receiptNo":"R-9"}]'),
      line(3, null),
    ];
    final by = allocationByPayment(lines);
    expect(sharesOf(pay('e1', '2026-02-03', 1400, receipt: 'R-9'), by), [(seq: 1, amountPoisha: 1000), (seq: 2, amountPoisha: 400)]);
    expect(sharesOf(pay('e2', '2026-03-01', 500, receipt: 'R-10'), by), isEmpty);
  });

  test('without a receipt: matched by date and amount only', () {
    final by = allocationByPayment([line(1, '[{"date":"2026-01-05","amountPoisha":1000}]')]);
    expect(sharesOf(pay('e1', '2026-01-05', 1000), by), [(seq: 1, amountPoisha: 1000)]);
    expect(sharesOf(pay('e2', '2026-01-05', 900), by), isEmpty, reason: 'never guessed');
  });

  test('the invoice\'s ERP payments only, newest first', () {
    final l = invoiceErpPayments([pay('a', '2026-01-01', 1), pay('b', '2026-03-01', 1), pay('c', '2026-02-01', 1, plan: 'p2')], 'p1');
    expect([for (final p in l) p.erpPaymentId], ['b', 'a']);
  });

  test('pending in ERP: on the way or stopped, and counted; posted and voided are not', () async {
    Future<CollectionRow> c(String id, String status, {String? notCounted}) async {
      await db.into(db.collections).insert(CollectionsCompanion.insert(
            clientId: id, customerId: 'c', customerName: 'C', customerCode: 'C', amountPoisha: 100, method: 'cash', receiptNo: 'R-$id', //
            recordedAt: DateTime.utc(2026), deviceTime: DateTime.utc(2026), businessDate: '2026-01-01', status: Value(status), notCountedReason: Value(notCounted),
          ));
      return (db.select(db.collections)..where((t) => t.clientId.equals(id))).getSingle();
    }

    expect(isPendingInErp(await c('1', 'received')), isTrue);
    expect(isPendingInErp(await c('2', 'queued')), isTrue);
    expect(isPendingInErp(await c('3', 'posted')), isFalse);
    expect(isPendingInErp(await c('4', 'voided')), isFalse);
    expect(isPendingInErp(await c('5', 'received', notCounted: 'erp_removed')), isFalse);
  });
}
