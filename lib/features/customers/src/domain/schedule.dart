/// Installment line money (FR-M-030). Pure rules, no I/O.
///
/// `amountPoisha` of a schedule line already includes its late fee
/// (field-api contract, `Plan.schedule[].amountPoisha`), so what is left on a
/// line is `amount − paid` and the late fee is never added a second time.
library;

/// What was paid on one installment line and what is still left on it.
class LineMoney {
  const LineMoney({required this.paidPoisha, required this.leftPoisha});
  final int paidPoisha;
  final int leftPoisha;

  /// Nothing left to pay on this line.
  bool get settled => leftPoisha == 0;

  /// Some money came in, but not all of it.
  bool get partlyPaid => paidPoisha > 0 && leftPoisha > 0;
}

LineMoney lineMoney({required int amountPoisha, required int paidPoisha}) {
  final paid = paidPoisha < 0 ? 0 : (paidPoisha > amountPoisha ? amountPoisha : paidPoisha);
  return LineMoney(paidPoisha: paid, leftPoisha: amountPoisha - paid);
}

/// The state shown for a line: `paid | overdue | due | partial | upcoming`.
///
/// The server's status is kept, so a line past its date stays **overdue** when
/// only part of it was paid (the paid and left amounts are shown next to it).
/// A line with nothing left is always `paid`, whatever an older row says.
String lineState({required String status, required int amountPoisha, required int paidPoisha}) {
  final m = lineMoney(amountPoisha: amountPoisha, paidPoisha: paidPoisha);
  if (m.settled) return 'paid';
  return switch (status) {
    'overdue' || 'due' || 'partial' => status,
    // A stale "paid" on a line that still has money left: show what is true.
    _ => m.partlyPaid ? 'partial' : 'upcoming',
  };
}

/// What is still open on one invoice, from its visible lines.
class PlanDues {
  const PlanDues({required this.remainingCount, required this.overdueCount, required this.overduePoisha});

  /// Installments with money left on them (partly paid ones included).
  final int remainingCount;

  /// Of those, the ones past their date.
  final int overdueCount;

  /// Money left on the lines past their date: only the unpaid part of a partly paid line.
  final int overduePoisha;
}

PlanDues planDues(Iterable<({String status, int amountPoisha, int paidPoisha})> lines) {
  var remaining = 0, overdueCount = 0, overdue = 0;
  for (final l in lines) {
    final m = lineMoney(amountPoisha: l.amountPoisha, paidPoisha: l.paidPoisha);
    if (m.settled) continue;
    remaining++;
    if (l.status == 'overdue') {
      overdueCount++;
      overdue += m.leftPoisha;
    }
  }
  return PlanDues(remainingCount: remaining, overdueCount: overdueCount, overduePoisha: overdue);
}

/// The next installment to collect on an invoice (FR-M-103).
class NextInstallment {
  const NextInstallment({required this.dueDate, required this.leftPoisha});
  final String dueDate;

  /// What is still unpaid on that line (a partly paid line shows only the rest).
  final int leftPoisha;
}

/// What the invoice card shows at a glance: the next installment and the missed ones (FR-M-103).
class PlanGlance {
  const PlanGlance({required this.next, required this.missedCount, required this.missedPoisha});

  /// The earliest line with money left that is due today or later; null when none.
  final NextInstallment? next;

  /// Lines with money left that are past their date.
  final int missedCount;

  /// The unpaid part of those lines.
  final int missedPoisha;
}

/// [today] is the Dhaka business date (`Clock.businessDate()`), passed in so this stays pure.
///
/// A line counts as missed when the server says `overdue` **or** its date is before [today] with money
/// left: the stored status can lag behind Dhaka midnight until the next pull, and the card must not show
/// a line due yesterday as "next". Dates are `YYYY-MM-DD`, so string order is date order.
PlanGlance planGlance(Iterable<({String dueDate, String status, int amountPoisha, int paidPoisha})> lines, String today) {
  NextInstallment? next;
  var missed = 0, missedPoisha = 0;
  for (final l in lines) {
    final left = lineMoney(amountPoisha: l.amountPoisha, paidPoisha: l.paidPoisha).leftPoisha;
    if (left == 0) continue;
    if (l.status == 'overdue' || l.dueDate.compareTo(today) < 0) {
      missed++;
      missedPoisha += left;
    } else if (next == null || l.dueDate.compareTo(next.dueDate) < 0) {
      next = NextInstallment(dueDate: l.dueDate, leftPoisha: left);
    }
  }
  return PlanGlance(next: next, missedCount: missed, missedPoisha: missedPoisha);
}
