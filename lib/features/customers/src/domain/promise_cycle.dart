/// Where a customer stands with promises (FR-M-086, master FR-PRM-007, contract 1.54.0 `CustomerPromiseCycle`,
/// field-api `docs/05-api-contract.md` §3.9p). Pure rules, no I/O.
///
/// The server works the state out from the customer's latest promise that is not cancelled or superseded, in any
/// month, and sends it with every customer (list, detail, sync). The phone keeps it as sent
/// (`customers.promise_cycle_json`, schema 22) and reads everything from it offline: the broken list, its counts,
/// the row marker and the customer page's month summary. Two things move on the phone until the server sends the
/// customer again: a new promise makes the customer `open` ([PromiseCycle.withLocalPromise]), and a collection
/// can resolve a broken or partial one ([PromiseCycle.withLocalPayment]).
library;

import 'dart:convert';

import '../../../../core/time/clock.dart';

/// `none` (no promise) · `open` (not judged yet) · `broken` (nothing paid) · `partial` (part paid, still short) ·
/// `resolved` (kept, or paid after it broke). Any other value from a newer server is read as `none`.
enum PromiseState { none, open, broken, partial, resolved }

PromiseState promiseStateOf(Object? wire) => switch (wire) {
      'open' => PromiseState.open,
      'broken' => PromiseState.broken,
      'partial' => PromiseState.partial,
      'resolved' => PromiseState.resolved,
      _ => PromiseState.none,
    };

/// The latest promise the state comes from (`promiseCycle.latest`).
/// A user as one line, "Karim · BRL01" (contract 1.64.0 `PersonRef`): id, display name, home branch code.
class PersonRef {
  const PersonRef({required this.id, required this.name, this.branchCode});
  final String id;
  final String name;
  final String? branchCode;

  static PersonRef? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String) return null;
    final code = j['branchCode'];
    return PersonRef(id: id, name: (j['name'] as String?)?.trim() ?? '', branchCode: code is String && code.trim().isNotEmpty ? code.trim() : null);
  }

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'branchCode': branchCode};
}

class PromiseCycleLatest {
  const PromiseCycleLatest({
    required this.id,
    required this.status,
    required this.createdDate,
    required this.promisedDate,
    required this.promisedAmountPoisha,
    required this.paidTowardsPoisha,
    this.createdBy,
    this.createdByName,
    this.maker,
    this.owner,
  });

  final String id;

  /// `PromiseStatus` as sent: open | kept | partially_kept | broken | …
  final String status;

  /// Asia/Dhaka date the promise was made (`YYYY-MM-DD`).
  final String createdDate;
  final String promisedDate;
  final int promisedAmountPoisha;

  /// ERP money counted towards it.
  final int paidTowardsPoisha;
  final String? createdBy;

  /// Who made the promise; null when the server did not say (an older payload) or it was made on this phone.
  final String? createdByName;

  /// Who made the latest promise, with their branch code (1.64.0): "promised by" for the customer.
  final PersonRef? maker;

  /// The customer's assignee when it was made (1.64.0); shown when it differs from [maker].
  final PersonRef? owner;

  static PromiseCycleLatest? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], promised = j['promisedDate'];
    if (id is! String || promised is! String) return null;
    return PromiseCycleLatest(
      id: id,
      status: (j['status'] as String?) ?? 'open',
      createdDate: (j['createdDate'] as String?) ?? promised,
      promisedDate: promised,
      promisedAmountPoisha: (j['promisedAmountPoisha'] as num?)?.toInt() ?? 0,
      paidTowardsPoisha: (j['paidTowardsPoisha'] as num?)?.toInt() ?? 0,
      createdBy: j['createdBy'] as String?,
      createdByName: j['createdByName'] as String?,
      maker: PersonRef.fromJson(j['maker']),
      owner: PersonRef.fromJson(j['owner']),
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'status': status,
        'createdDate': createdDate,
        'promisedDate': promisedDate,
        'promisedAmountPoisha': promisedAmountPoisha,
        'paidTowardsPoisha': paidTowardsPoisha,
        'createdBy': ?createdBy,
        'createdByName': ?createdByName,
        'maker': ?maker?.toJson(),
        'owner': ?owner?.toJson(),
      };
}

/// This Dhaka month's promises of the customer (`promiseCycle.month`): kept and partly kept apart.
class PromiseMonth {
  const PromiseMonth({required this.month, this.made = 0, this.kept = 0, this.partial = 0, this.broken = 0});
  static const empty = PromiseMonth(month: '');

  /// `YYYY-MM`.
  final String month;
  final int made;
  final int kept;
  final int partial;
  final int broken;

  bool get isEmpty => made == 0 && kept == 0 && partial == 0 && broken == 0;

  static PromiseMonth fromJson(Object? j) {
    if (j is! Map) return empty;
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    return PromiseMonth(month: (j['month'] as String?) ?? '', made: n('made'), kept: n('kept'), partial: n('partial'), broken: n('broken'));
  }

  Map<String, Object?> toJson() => {'month': month, 'made': made, 'kept': kept, 'partial': partial, 'broken': broken};
}

class PromiseCycle {
  const PromiseCycle({
    required this.state,
    this.resolvedBy,
    this.brokenDate,
    this.daysSinceBroken,
    this.breakCount = 0,
    this.paidAfterLatestPromise = false,
    this.latest,
    this.month = PromiseMonth.empty,
  });

  /// An older server sends no `promiseCycle`: treat as `{ state: none }` (contract 1.54.0).
  static const none = PromiseCycle(state: PromiseState.none);

  final PromiseState state;

  /// `kept` | `paid` when [state] is resolved.
  final String? resolvedBy;

  /// Promised date of the latest promise while it is broken or partial; the broken list sorts by it.
  final String? brokenDate;

  /// Dhaka days from [brokenDate] to the server's today when it was sent. Read [daysSinceBrokenOn] instead.
  final int? daysSinceBroken;

  /// How many of the customer's promises were judged broken or partly kept (all time).
  final int breakCount;

  /// A payment is dated on or after the day the latest promise was made.
  final bool paidAfterLatestPromise;
  final PromiseCycleLatest? latest;
  final PromiseMonth month;

  /// In the broken list (owner rule 2026-11-30): the latest promise was broken (nothing paid) or partly kept, and
  /// the customer has not paid since. Stays across months until they pay or promise again.
  bool get inBrokenList => state == PromiseState.broken || state == PromiseState.partial;

  /// Days since it broke, counted on the phone's Dhaka [today], so it grows offline (contract: "add the Dhaka
  /// days passed since the item was stored"; `brokenDate` + days is the same thing). Never below what the
  /// server said. Null when it is not broken or partial.
  int? daysSinceBrokenOn(String today) {
    final d = brokenDate;
    if (d == null || !inBrokenList) return null;
    final local = daysBetween(d, today);
    final server = daysSinceBroken ?? 0;
    return local > server ? local : server;
  }

  /// The month counters for [today]'s month; zeros when the phone stored the customer in an earlier month.
  PromiseMonth monthOn(String today) {
    final ym = today.substring(0, 7);
    return month.month == ym ? month : PromiseMonth(month: ym);
  }

  /// `promiseCycle` as the contract sends it; a missing or unreadable value is [none].
  static PromiseCycle fromJson(Object? j) {
    if (j is! Map) return none;
    final state = promiseStateOf(j['state']);
    return PromiseCycle(
      state: state,
      resolvedBy: j['resolvedBy'] as String?,
      brokenDate: j['brokenDate'] as String?,
      daysSinceBroken: (j['daysSinceBroken'] as num?)?.toInt(),
      breakCount: (j['breakCount'] as num?)?.toInt() ?? 0,
      paidAfterLatestPromise: j['paidAfterLatestPromise'] == true,
      latest: PromiseCycleLatest.fromJson(j['latest']),
      month: PromiseMonth.fromJson(j['month']),
    );
  }

  /// Reads `customers.promise_cycle_json`; null or bad JSON is [none].
  static PromiseCycle parse(String? json) {
    if (json == null || json.isEmpty) return none;
    try {
      return fromJson(jsonDecode(json));
    } on FormatException {
      return none;
    }
  }

  Map<String, Object?> toJson() => {
        'state': state.name,
        'resolvedBy': resolvedBy,
        'brokenDate': brokenDate,
        'daysSinceBroken': daysSinceBroken,
        'breakCount': breakCount,
        'paidAfterLatestPromise': paidAfterLatestPromise,
        'latest': latest?.toJson(),
        'month': month.toJson(),
      };

  String encode() => jsonEncode(toJson());

  /// A promise saved on this phone ([createdDate] is today in Dhaka): the customer is `open` again at once, offline,
  /// and leaves the broken list (owner rule: a new promise → open). This month's `made` counts it. The server's
  /// answer replaces all of this on the next pull.
  PromiseCycle withLocalPromise({
    required String id,
    required String createdDate,
    required String promisedDate,
    required int amountPoisha,
    String? createdByName,
  }) {
    final ym = createdDate.substring(0, 7);
    final m = month.month == ym ? month : PromiseMonth(month: ym);
    return PromiseCycle(
      state: PromiseState.open,
      breakCount: breakCount,
      latest: PromiseCycleLatest(
        id: id,
        status: 'open',
        createdDate: createdDate,
        promisedDate: promisedDate,
        promisedAmountPoisha: amountPoisha,
        paidTowardsPoisha: 0,
        createdByName: createdByName,
      ),
      month: PromiseMonth(month: ym, made: m.made + 1, kept: m.kept, partial: m.partial, broken: m.broken),
    );
  }

  /// A collection of [amountPoisha] taken on this phone today. Contract 1.54.0: a payment dated on or after the
  /// promised date resolves `broken`; `partial` is resolved once the promised amount is reached by what was paid
  /// towards it plus this money. An `open` promise now has a payment after it was made. Other states stay.
  PromiseCycle withLocalPayment(int amountPoisha) {
    if (amountPoisha <= 0) return this;
    final l = latest;
    switch (state) {
      case PromiseState.broken:
        return _resolved(l);
      case PromiseState.partial:
        if (l != null && l.paidTowardsPoisha + amountPoisha >= l.promisedAmountPoisha) return _resolved(l);
        return this;
      case PromiseState.open:
        return PromiseCycle(
          state: state,
          breakCount: breakCount,
          paidAfterLatestPromise: true,
          latest: latest,
          month: month,
        );
      case PromiseState.none:
      case PromiseState.resolved:
        return this;
    }
  }

  PromiseCycle _resolved(PromiseCycleLatest? l) => PromiseCycle(
        state: PromiseState.resolved,
        resolvedBy: 'paid',
        breakCount: breakCount,
        paidAfterLatestPromise: true,
        latest: l,
        month: month,
      );
}

/// The promise marker of a customer row (contract 1.54.0 §3.9p rendering table, owner rule 2026-11-30).
enum PromiseMarker {
  /// No promise marker (none, resolved).
  none,

  /// An open promise and nothing paid this month: "Promise open {date}".
  open,

  /// An open promise and a payment since it was made: "Paid · promise open" (tick + clock).
  paidPromiseOpen,

  /// Paid earlier this month, then a new promise: the paid mark muted, the open promise leads
  /// ("আবার promise {date}"). Never "kept".
  paidEarlierPromiseOpen,

  /// Red "Promise broken ×N · N d".
  broken,

  /// Amber "Partly kept · N d".
  partial,
}

/// [paidThisMonth] = ERP money dated this month or field money waiting for the ERP (the money mark's rule).
/// [hasOpenPromise] = the customer row's open promise (an older server without `promiseCycle` still has one).
PromiseMarker promiseMarkerOf(PromiseCycle c, {required bool paidThisMonth, required bool hasOpenPromise}) => switch (c.state) {
      PromiseState.broken => PromiseMarker.broken,
      PromiseState.partial => PromiseMarker.partial,
      PromiseState.open => c.paidAfterLatestPromise
          ? PromiseMarker.paidPromiseOpen
          : (paidThisMonth ? PromiseMarker.paidEarlierPromiseOpen : PromiseMarker.open),
      PromiseState.none || PromiseState.resolved => hasOpenPromise
          ? (paidThisMonth ? PromiseMarker.paidEarlierPromiseOpen : PromiseMarker.open)
          : PromiseMarker.none,
    };

/// The money mark is shown muted (not the green "paid") when this month's money was not for the current promise:
/// paid earlier and a new promise open, or the latest promise broken or only partly kept. No misleading green.
bool moneyMarkMuted(PromiseMarker m) =>
    m == PromiseMarker.paidEarlierPromiseOpen || m == PromiseMarker.broken || m == PromiseMarker.partial;

/// The broken list (owner rule 2026-11-30): broken and partly kept customers, newest break first, then the most
/// breaks, then by name. [cycleOf] reads a customer's cycle.
List<T> brokenListOf<T>(Iterable<T> customers, PromiseCycle Function(T) cycleOf, {required String Function(T) nameOf}) {
  final out = [for (final c in customers) if (cycleOf(c).inBrokenList) c];
  out.sort((a, b) {
    final ca = cycleOf(a), cb = cycleOf(b);
    final d = (cb.brokenDate ?? '').compareTo(ca.brokenDate ?? '');
    if (d != 0) return d;
    final n = cb.breakCount.compareTo(ca.breakCount);
    return n != 0 ? n : nameOf(a).compareTo(nameOf(b));
  });
  return out;
}
