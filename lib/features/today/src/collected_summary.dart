// Today's deposits moved to the cash feature with the Deposit screen (owner request 2026-12-09).
export '../../cash/cash.dart' show depositedTodayPoisha, todayDepositedProvider;

/// What the Home "Collected today" card shows, all from this phone's database (offline-first).
class CollectedSummary {
  const CollectedSummary({this.cash = 0, this.nonCash = 0, this.count = 0, this.deposited = 0, this.cashInHand = 0});

  /// Cash collected today, in poisha.
  final int cash;

  /// Mobile banking, bank and card collected today, in poisha.
  final int nonCash;

  /// Collections made today.
  final int count;

  /// Cash handed in with today's deposits, in poisha.
  final int deposited;

  /// Cash still in hand (not yet deposited), in poisha; never below 0.
  final int cashInHand;

  int get total => cash + nonCash;
}
