import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/collections/src/domain/collection_rules.dart';

/// FR-M-105: the receipt's "due after this payment" is field-calculated at save time from the cached invoice.
void main() {
  group('invoiceDueBefore', () {
    test('the ERP outstanding when nothing of mine is waiting for the ERP', () {
      expect(invoiceDueBefore(erpOutstandingPoisha: 900000), 900000);
    });

    test('minus my other collections on the invoice the ERP does not have yet', () {
      expect(invoiceDueBefore(erpOutstandingPoisha: 900000, pendingLocalPoisha: [100000, 50000]), 750000);
    });

    test('never below 0', () {
      expect(invoiceDueBefore(erpOutstandingPoisha: 100000, pendingLocalPoisha: [150000]), 0);
    });
  });

  group('invoiceRemainingAfter', () {
    test('due before minus this payment', () {
      expect(invoiceRemainingAfter(dueBeforePoisha: 750000, paidNowPoisha: 150000), 600000);
    });

    test('paying the whole due leaves 0', () {
      expect(invoiceRemainingAfter(dueBeforePoisha: 150000, paidNowPoisha: 150000), 0);
    });

    test('paying more than the due leaves 0, never a negative balance', () {
      expect(invoiceRemainingAfter(dueBeforePoisha: 100000, paidNowPoisha: 150000), 0);
    });
  });

  test('pending-in-ERP statuses are the ones before posting only', () {
    expect(pendingInErpStatuses, {'queued', 'received', 'posting'});
    for (final s in ['posted', 'resolved_posted', 'voided', 'rejected', 'conflict', 'posting_failed']) {
      expect(pendingInErpStatuses.contains(s), isFalse, reason: s);
    }
  });
}
