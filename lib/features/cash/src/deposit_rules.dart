/// Pure deposit rules (FR-M-059, field-api FR-CASH-010 / ADR-049, contract 1.35.0). No Flutter, no DB.
library;

import '../../../core/api/api_models.dart';

/// What one deposit hands in (contract 1.69.0): an amount of the cash in hand (default all of it)
/// and every mobile banking, bank or card collection not handed in yet. Cash is covered
/// oldest-first; a collection goes in (is locked) only when the amount covers all of it, one
/// covered in part stays in hand.
class DepositPlan {
  const DepositPlan({
    required this.cashPoisha,
    required this.cashCount,
    required this.nonCashPoisha,
    required this.nonCashCount,
    int? onHandPoisha,
    this.cashAmounts = const [],
  }) : _onHand = onHandPoisha;

  /// The cash this deposit hands in (all the cash in hand unless the amount was lowered).
  final int cashPoisha;

  final int? _onHand;

  /// All the cash in hand, as this phone counts it (server position + unsent cash − unsent deposits).
  int get onHandPoisha => _onHand ?? cashPoisha;

  /// Amounts of the cash collections this phone holds in hand, oldest first.
  final List<int> cashAmounts;

  /// Cash collections this deposit covers whole, oldest first (these are locked; the server may know of older ones too).
  final int cashCount;

  /// The same plan for another cash [amount] (clamped to 0..in hand).
  DepositPlan withAmount(int amount) {
    final hand = onHandPoisha;
    final a = amount < 0 ? 0 : (amount > hand ? hand : amount);
    return DepositPlan(
      cashPoisha: a,
      cashCount: coveredCashCount(amountPoisha: a, onHandPoisha: hand, cashAmounts: cashAmounts),
      nonCashPoisha: nonCashPoisha,
      nonCashCount: nonCashCount,
      onHandPoisha: hand,
      cashAmounts: cashAmounts,
    );
  }
  final int nonCashPoisha;
  final int nonCashCount;

  int get collectionCount => cashCount + nonCashCount;

  /// The server answers `NOTHING_TO_DEPOSIT` for this, so the app does not offer it.
  bool get isEmpty => cashPoisha <= 0 && nonCashCount == 0;

  @override
  bool operator ==(Object other) =>
      other is DepositPlan && other.onHandPoisha == onHandPoisha && other.cashPoisha == cashPoisha && other.cashCount == cashCount && other.nonCashPoisha == nonCashPoisha && other.nonCashCount == nonCashCount;

  @override
  int get hashCode => Object.hash(cashPoisha, onHandPoisha, cashCount, nonCashPoisha, nonCashCount);
}

/// How many of my cash collections (oldest first) a deposit of [amountPoisha] covers whole. Cash on
/// hand beyond what this phone holds is older, so it is covered first. All the cash covers all of them.
int coveredCashCount({required int amountPoisha, required int onHandPoisha, required List<int> cashAmounts}) {
  if (amountPoisha >= onHandPoisha) return cashAmounts.length;
  final held = cashAmounts.fold<int>(0, (n, a) => n + a);
  var budget = amountPoisha - (onHandPoisha > held ? onHandPoisha - held : 0);
  var count = 0;
  for (final a in cashAmounts) {
    if (budget < a) break;
    budget -= a;
    count++;
  }
  return count;
}

/// Builds the plan from the cash in hand and my collections still in hand, oldest first (any
/// method). [amountPoisha] is the cash to deposit; without it, all the cash in hand.
DepositPlan planDeposit({required int cashOnHandPoisha, required Iterable<({String method, int amountPoisha})> inHand, int? amountPoisha}) {
  var nonCash = 0, nonCashCount = 0;
  final cashAmounts = <int>[];
  for (final c in inHand) {
    if (c.method == 'cash') {
      cashAmounts.add(c.amountPoisha);
    } else {
      nonCash += c.amountPoisha;
      nonCashCount++;
    }
  }
  final hand = cashOnHandPoisha < 0 ? 0 : cashOnHandPoisha;
  final all = DepositPlan(cashPoisha: hand, cashCount: cashAmounts.length, nonCashPoisha: nonCash, nonCashCount: nonCashCount, onHandPoisha: hand, cashAmounts: cashAmounts);
  return amountPoisha == null ? all : all.withAmount(amountPoisha);
}

/// A bank deposit needs a photo of the slip (field-api `SLIP_REQUIRED`); other destinations do not.
bool depositNeedsSlip(String destination) => destination == 'bank';

/// Why the server refused a deposit; each has its own message in Problems.
enum DepositFailure { mustBeAll, exceedsOnHand, nothing, slipRequired, changed, other }

/// The code kept on the failed deposit: `details.rule` (422 BUSINESS_RULE) or `details.reason`
/// (409 INVALID_STATE), else the error code.
String? depositFailureCode(Problem? p) {
  final d = p?.details;
  return (d?['rule'] as String?) ?? (d?['reason'] as String?) ?? p?.code;
}

DepositFailure depositFailureOf(String? code) => switch (code) {
      'DEPOSIT_MUST_BE_ALL' => DepositFailure.mustBeAll,
      'DEPOSIT_EXCEEDS_ON_HAND' => DepositFailure.exceedsOnHand,
      'NOTHING_TO_DEPOSIT' => DepositFailure.nothing,
      'SLIP_REQUIRED' => DepositFailure.slipRequired,
      'STATUS_CHANGED' => DepositFailure.changed,
      _ => DepositFailure.other,
    };

/// How a deposit row reads in the history (contract 1.35.0: `submitted` is final).
enum DepositState { onPhone, failed, deposited, verified, rejected, deleted }

DepositState depositStateOf({required String status, required String syncState}) {
  if (syncState == 'failed') return DepositState.failed;
  if (syncState != 'synced') return DepositState.onPhone;
  return switch (status) {
    'verified' => DepositState.verified,
    'rejected' => DepositState.rejected,
    'deleted' => DepositState.deleted,
    // `submitted` (1.35.0) and `pending` from before it: nobody verifies a deposit any more.
    _ => DepositState.deposited,
  };
}
