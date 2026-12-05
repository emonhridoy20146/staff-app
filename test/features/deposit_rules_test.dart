import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/api/api_models.dart';
import 'package:staff_app/features/cash/src/deposit_rules.dart';
import 'package:staff_app/features/collections/collections.dart';

/// FR-M-059 (field-api FR-CASH-010, ADR-049, contract 1.35.0): one deposit hands in everything in
/// hand; a collection is locked once a deposit has it.
void main() {
  group('deposit everything', () {
    test('all the cash and every mobile / bank collection go together; the cash amount is fixed', () {
      final p = planDeposit(cashOnHandPoisha: 820000, inHand: const [
        (method: 'cash', amountPoisha: 450000),
        (method: 'bkash', amountPoisha: 120000),
        (method: 'bank_transfer', amountPoisha: 300000),
        (method: 'cash', amountPoisha: 370000),
      ]);
      expect([p.cashPoisha, p.cashCount, p.nonCashPoisha, p.nonCashCount, p.collectionCount, p.isEmpty], [820000, 2, 420000, 2, 4, false]);
    });

    test('only mobile money in hand: a deposit of ৳0 cash is still a deposit', () {
      final p = planDeposit(cashOnHandPoisha: 0, inHand: const [(method: 'nagad', amountPoisha: 50000)]);
      expect([p.cashPoisha, p.nonCashCount, p.isEmpty], [0, 1, false]);
    });

    test('nothing in hand: nothing to deposit (the server would answer NOTHING_TO_DEPOSIT)', () {
      expect(planDeposit(cashOnHandPoisha: 0, inHand: const []).isEmpty, isTrue);
    });

    test('a negative estimate on the phone never becomes a negative deposit', () {
      expect(planDeposit(cashOnHandPoisha: -500, inHand: const []).cashPoisha, 0);
    });

    test('two plans of the same money are equal (what was confirmed is what is saved)', () {
      const a = DepositPlan(cashPoisha: 1, cashCount: 1, nonCashPoisha: 2, nonCashCount: 1);
      expect(a, const DepositPlan(cashPoisha: 1, cashCount: 1, nonCashPoisha: 2, nonCashCount: 1));
      expect(a == const DepositPlan(cashPoisha: 2, cashCount: 1, nonCashPoisha: 2, nonCashCount: 1), isFalse);
    });
  });

  group('partial deposit (contract 1.69.0)', () {
    const inHand = [
      (method: 'cash', amountPoisha: 300000),
      (method: 'bkash', amountPoisha: 120000),
      (method: 'cash', amountPoisha: 200000),
      (method: 'cash', amountPoisha: 400000),
    ];

    test('the amount is all the cash by default; a lower amount covers the oldest collections whole', () {
      final all = planDeposit(cashOnHandPoisha: 900000, inHand: inHand);
      expect([all.cashPoisha, all.onHandPoisha, all.cashCount], [900000, 900000, 3]);
      // ৳6,000: the first two cash collections whole, ৳1,000 of the third (it stays in hand)
      final p = planDeposit(cashOnHandPoisha: 900000, inHand: inHand, amountPoisha: 600000);
      expect([p.cashPoisha, p.onHandPoisha, p.cashCount, p.nonCashPoisha, p.nonCashCount, p.collectionCount, p.isEmpty], [600000, 900000, 2, 120000, 1, 3, false]);
    });

    test('an amount inside the first collection locks no cash collection, but the mobile one still goes', () {
      final p = planDeposit(cashOnHandPoisha: 900000, inHand: inHand, amountPoisha: 100000);
      expect([p.cashPoisha, p.cashCount, p.collectionCount, p.isEmpty], [100000, 0, 1, false]);
    });

    test('cash on hand the phone does not hold is older and is covered first', () {
      // ৳8,200 older on the server + ৳1,500 on this phone
      final cash = [(method: 'cash', amountPoisha: 150000)];
      expect(planDeposit(cashOnHandPoisha: 970000, inHand: cash, amountPoisha: 900000).cashCount, 0);
      expect(planDeposit(cashOnHandPoisha: 970000, inHand: cash, amountPoisha: 970000).cashCount, 1);
    });

    test('withAmount clamps to 0..in hand and keeps the cash on hand', () {
      final all = planDeposit(cashOnHandPoisha: 500000, inHand: const [(method: 'cash', amountPoisha: 500000)]);
      expect(all.withAmount(900000).cashPoisha, 500000);
      expect(all.withAmount(-5).cashPoisha, 0);
      expect(all.withAmount(200000), isNot(all));
      expect(all.withAmount(200000).onHandPoisha, 500000);
      expect(all.withAmount(500000), all);
    });
  });

  group('lock', () {
    test('a collection of any method is in hand until a deposit has it', () {
      expect(isInHand(status: 'queued', depositId: null), isTrue);
      expect(isInHand(status: 'received', depositId: null), isTrue);
      expect(isInHand(status: 'received', depositId: 'dep-local'), isFalse);
      expect(isInHand(status: 'posted', depositId: null), isFalse);
      expect(isInHand(status: 'voided', depositId: null), isFalse);
      expect(isLockedByDeposit('dep-1'), isTrue);
      expect(isLockedByDeposit(null), isFalse);
    });
  });

  group('refused deposits', () {
    Problem rule(String r) => Problem(status: 422, code: 'BUSINESS_RULE', title: 'x', details: {'rule': r, 'onHandPoisha': 5});
    test('the rule or reason of the refusal is kept, else the code', () {
      expect(depositFailureCode(rule('DEPOSIT_MUST_BE_ALL')), 'DEPOSIT_MUST_BE_ALL');
      expect(depositFailureCode(const Problem(status: 409, code: 'INVALID_STATE', title: 'x', details: {'reason': 'STATUS_CHANGED'})), 'STATUS_CHANGED');
      expect(depositFailureCode(const Problem(status: 400, code: 'VALIDATION_FAILED', title: 'x')), 'VALIDATION_FAILED');
      expect(depositFailureCode(null), isNull);
    });
    test('each known refusal has its own message', () {
      expect(depositFailureOf('DEPOSIT_MUST_BE_ALL'), DepositFailure.mustBeAll);
      expect(depositFailureOf('DEPOSIT_EXCEEDS_ON_HAND'), DepositFailure.exceedsOnHand);
      expect(depositFailureOf('NOTHING_TO_DEPOSIT'), DepositFailure.nothing);
      expect(depositFailureOf('SLIP_REQUIRED'), DepositFailure.slipRequired);
      expect(depositFailureOf('STATUS_CHANGED'), DepositFailure.changed);
      expect(depositFailureOf('SOMETHING_NEW'), DepositFailure.other);
      expect(depositFailureOf(null), DepositFailure.other);
    });
  });

  group('history', () {
    test('submitted is final and reads "deposited"; old deposits keep their state', () {
      expect(depositStateOf(status: 'submitted', syncState: 'synced'), DepositState.deposited);
      expect(depositStateOf(status: 'pending', syncState: 'synced'), DepositState.deposited);
      expect(depositStateOf(status: 'verified', syncState: 'synced'), DepositState.verified);
      expect(depositStateOf(status: 'rejected', syncState: 'synced'), DepositState.rejected);
      expect(depositStateOf(status: 'deleted', syncState: 'synced'), DepositState.deleted);
      expect(depositStateOf(status: 'submitted', syncState: 'queued'), DepositState.onPhone);
      expect(depositStateOf(status: 'submitted', syncState: 'failed'), DepositState.failed);
    });
  });
}
