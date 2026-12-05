import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/time/clock.dart';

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

/// Cash handed in today (Dhaka business date) by deposits that still count: a deposit that failed or that the
/// office rejected or deleted is not money handed in.
int depositedTodayPoisha(Iterable<({DateTime at, int amountPoisha, String status, String syncState})> deposits, String today) {
  var sum = 0;
  for (final d in deposits) {
    if (d.syncState == 'failed' || d.status == 'rejected' || d.status == 'deleted') continue;
    if (businessDateOf(d.at.toUtc()) != today) continue;
    sum += d.amountPoisha;
  }
  return sum;
}

/// Today's deposits from the local copy, re-read when a deposit is saved or answered.
final todayDepositedProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  final clock = ref.watch(clockProvider);
  return db.select(db.deposits).watch().map((rows) => depositedTodayPoisha(
        [for (final r in rows) (at: r.depositedAt, amountPoisha: r.amountPoisha, status: r.status, syncState: r.syncState)],
        clock.businessDate(),
      ));
});
