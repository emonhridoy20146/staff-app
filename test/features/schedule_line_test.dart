import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/time/clock.dart';
import 'package:staff_app/features/customers/src/domain/schedule.dart';

/// FR-M-030: installment lines. `amountPoisha` includes the late fee, so the
/// fee is never added again, and a partly paid line keeps its overdue state.
void main() {
  group('line money', () {
    test('left = amount − paid; the late fee inside the amount is not added twice', () {
      // 5,000 due incl. 200 late fee, 2,000 paid → 3,000 left (not 3,200).
      final m = lineMoney(amountPoisha: 500000, paidPoisha: 200000);
      expect(m.leftPoisha, 300000);
      expect(m.partlyPaid, isTrue);
      expect(m.settled, isFalse);
    });

    test('paid in full, over-paid and negative values stay inside the line', () {
      expect(lineMoney(amountPoisha: 500000, paidPoisha: 500000).settled, isTrue);
      expect(lineMoney(amountPoisha: 500000, paidPoisha: 900000).leftPoisha, 0);
      final none = lineMoney(amountPoisha: 500000, paidPoisha: -5);
      expect(none.paidPoisha, 0);
      expect(none.partlyPaid, isFalse);
    });
  });

  group('line state', () {
    test('a partly paid line past its date stays overdue', () {
      expect(lineState(status: 'overdue', amountPoisha: 500000, paidPoisha: 200000), 'overdue');
    });

    test('a partly paid line of today stays due, a future one is partial', () {
      expect(lineState(status: 'due', amountPoisha: 500000, paidPoisha: 200000), 'due');
      expect(lineState(status: 'partial', amountPoisha: 500000, paidPoisha: 200000), 'partial');
      expect(lineState(status: 'upcoming', amountPoisha: 500000, paidPoisha: 200000), 'partial');
    });

    test('nothing left is paid whatever the stored status says; unknown values are upcoming', () {
      expect(lineState(status: 'overdue', amountPoisha: 500000, paidPoisha: 500000), 'paid');
      expect(lineState(status: 'paid', amountPoisha: 500000, paidPoisha: 0), 'upcoming');
      expect(lineState(status: 'something', amountPoisha: 500000, paidPoisha: 0), 'upcoming');
    });
  });

  test('invoice dues count open lines and only the unpaid part of overdue lines', () {
    final d = planDues([
      (status: 'paid', amountPoisha: 500000, paidPoisha: 500000),
      (status: 'overdue', amountPoisha: 500000, paidPoisha: 200000), // 3,000 left
      (status: 'overdue', amountPoisha: 500000, paidPoisha: 0), // 5,000 left
      (status: 'due', amountPoisha: 500000, paidPoisha: 0),
      (status: 'upcoming', amountPoisha: 500000, paidPoisha: 100000),
    ]);
    expect(d.remainingCount, 4);
    expect(d.overdueCount, 2);
    expect(d.overduePoisha, 800000);

    final clear = planDues([(status: 'paid', amountPoisha: 1, paidPoisha: 1)]);
    expect(clear.remainingCount, 0);
    expect(clear.overduePoisha, 0);
  });

  group('plan glance (FR-M-103)', () {
    ({String dueDate, String status, int amountPoisha, int paidPoisha}) line(String d, String st, int amt, [int paid = 0]) =>
        (dueDate: d, status: st, amountPoisha: amt, paidPoisha: paid);

    test('next = earliest unpaid line from today on (amount left); missed = unpaid past lines', () {
      final g = planGlance([
        line('2026-09-10', 'paid', 500000, 500000),
        line('2026-10-10', 'overdue', 500000, 200000), // 3,000 left, missed
        line('2026-11-10', 'overdue', 500000), // 5,000 left, missed
        line('2026-12-10', 'partial', 500000, 100000), // 4,000 left, next
        line('2027-01-10', 'upcoming', 500000),
      ], '2026-12-09');
      expect(g.missedCount, 2);
      expect(g.missedPoisha, 800000);
      expect(g.next!.dueDate, '2026-12-10');
      expect(g.next!.leftPoisha, 400000);
    });

    test('a line due today is the next one, not missed', () {
      final g = planGlance([line('2026-12-09', 'due', 500000), line('2027-01-09', 'upcoming', 500000)], '2026-12-09');
      expect(g.missedCount, 0);
      expect(g.next!.dueDate, '2026-12-09');
    });

    test('Dhaka midnight: 17:59 UTC is still the 9th, 18:00 UTC is the 10th and the line becomes missed', () {
      final lines = [line('2026-12-09', 'due', 500000), line('2027-01-09', 'upcoming', 500000)];
      final before = planGlance(lines, businessDateOf(DateTime.utc(2026, 12, 9, 17, 59)));
      expect(before.missedCount, 0);
      expect(before.next!.dueDate, '2026-12-09');
      // The stored status still says "due" (no pull yet); the date alone makes it missed.
      final after = planGlance(lines, businessDateOf(DateTime.utc(2026, 12, 9, 18, 0)));
      expect(after.missedCount, 1);
      expect(after.missedPoisha, 500000);
      expect(after.next!.dueDate, '2027-01-09');
    });

    test('nothing left: no next and no missed; unordered lines still give the earliest next', () {
      expect(planGlance([line('2026-01-01', 'paid', 1, 1)], '2026-12-09').next, isNull);
      final g = planGlance([line('2027-02-01', 'upcoming', 3), line('2027-01-01', 'upcoming', 2)], '2026-12-09');
      expect(g.next!.dueDate, '2027-01-01');
      expect(g.next!.leftPoisha, 2);
    });
  });
}
