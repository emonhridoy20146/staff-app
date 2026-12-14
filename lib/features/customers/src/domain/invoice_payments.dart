import '../../../../core/db/app_database.dart';
import 'customer.dart' show decodeLinePayments;

/// FR-M-157 (owner request 2026-12-14): the installments an ERP payment went to, as the ERP itself reported them on
/// each schedule line (`paymentsJson`, contract 1.14.0). Nothing is worked out by the app: a payment the ERP did not
/// list on any line has no allocation (the screen says so).
typedef LineShare = ({int seq, int amountPoisha});

/// The key a line payment and an ERP payment share: the receipt number; without one, the date and the amount.
String paymentKey({required String? receiptNo, required String date, required int amountPoisha}) =>
    (receiptNo != null && receiptNo.isNotEmpty) ? 'r:$receiptNo' : 'd:$date:$amountPoisha';

/// Payment key → the lines it went to (seq order), from the ERP's per-line payments of one invoice.
Map<String, List<LineShare>> allocationByPayment(Iterable<ScheduleLineRow> lines) {
  final out = <String, List<LineShare>>{};
  for (final line in [...lines]..sort((a, b) => a.seq.compareTo(b.seq))) {
    for (final p in decodeLinePayments(line.paymentsJson)) {
      (out[paymentKey(receiptNo: p.receiptNo, date: p.date, amountPoisha: p.amountPoisha)] ??= []).add((seq: line.seq, amountPoisha: p.amountPoisha));
    }
  }
  return out;
}

/// The lines [p] went to, by its receipt number (or date and amount without one); empty when the ERP listed it on
/// no line.
List<LineShare> sharesOf(ErpPaymentRow p, Map<String, List<LineShare>> byPayment) =>
    byPayment[paymentKey(receiptNo: p.receiptNo, date: p.date, amountPoisha: p.amountPoisha)] ?? const [];

/// The invoice's ERP payments, newest first; reversed and returned ones stay listed (marked) but are not counted.
List<ErpPaymentRow> invoiceErpPayments(Iterable<ErpPaymentRow> all, String erpPlanId) =>
    [for (final p in all) if (p.planId == erpPlanId) p]..sort((a, b) => b.date.compareTo(a.date));

/// Field collections on this invoice that the ERP has not posted yet (counted ones only): shown as "pending in ERP",
/// never added to the ERP's figures (CLAUDE.md §2.4).
bool isPendingInErp(CollectionRow c) => const {'queued', 'received', 'posting', 'conflict', 'posting_failed'}.contains(c.status) && c.notCountedReason == null;
