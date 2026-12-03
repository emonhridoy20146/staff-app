import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';
import '../../../core/db/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/time/clock.dart';
import '../../auth/auth.dart';

/// One promise in a customer's history (FR-M-086, contract 1.54.0 `GET /promises?customerId=`): from the server's
/// page, or from this phone (my own promises, a colleague's that came with the change feed, one not sent yet).
class PromiseHistoryItem {
  const PromiseHistoryItem({
    required this.id,
    required this.status,
    required this.promisedDate,
    required this.amountPoisha,
    required this.sortKey,
    this.clientId,
    this.createdDate,
    this.paidTowardsPoisha = 0,
    this.createdByName,
    this.createdBy,
    this.mine = false,
    this.attempt = 1,
    this.followUpOf,
    this.note,
    this.queued = false,
  });

  /// The server id, or the clientId of one not on the server yet.
  final String id;
  final String? clientId;
  final String status;
  final String? createdDate;
  final String promisedDate;
  final int amountPoisha;
  final int paidTowardsPoisha;
  final String? createdByName;

  /// The maker's user id (the server's `createdBy`), when sent.
  final String? createdBy;

  /// Made on this phone by the signed-in user.
  final bool mine;
  final int attempt;
  final String? followUpOf;
  final String? note;

  /// Saved on this phone, not on the server yet.
  final bool queued;

  /// Newest first: when it was made (instant when known, else its Dhaka date).
  final String sortKey;

  static PromiseHistoryItem fromServer(Json j) {
    final created = j['createdAt'] as String?;
    final createdDate = (j['createdDate'] as String?) ?? (created == null ? null : businessDateOf(DateTime.parse(created).toUtc()));
    return PromiseHistoryItem(
      id: j['id'] as String,
      clientId: j['clientId'] as String?,
      status: (j['status'] as String?) ?? 'open',
      createdDate: createdDate,
      promisedDate: (j['promisedDate'] as String?) ?? '',
      amountPoisha: (j['promisedAmountPoisha'] as num?)?.toInt() ?? 0,
      paidTowardsPoisha: (j['paidTowardsPoisha'] as num?)?.toInt() ?? 0,
      createdByName: j['createdByName'] as String?,
      createdBy: j['createdBy'] as String?,
      attempt: (j['attempt'] as num?)?.toInt() ?? 1,
      followUpOf: j['followUpOf'] as String?,
      note: j['note'] as String?,
      sortKey: created ?? createdDate ?? '',
    );
  }

  static PromiseHistoryItem fromRow(PromiseRow p, {String? myName}) => PromiseHistoryItem(
        id: p.serverId ?? p.clientId,
        clientId: p.clientId,
        status: p.status,
        createdDate: businessDateOf(p.createdAt),
        promisedDate: p.promisedDate,
        amountPoisha: p.promisedAmountPoisha,
        paidTowardsPoisha: p.paidTowardsPoisha,
        createdByName: p.createdByName ?? myName,
        // A row without a maker's name is the user's own (a colleague's keeps their name, contract 1.31.0).
        mine: p.createdByName == null,
        attempt: p.attempt,
        followUpOf: p.followUpOf,
        note: p.note,
        queued: p.serverId == null || p.syncState == 'queued',
        sortKey: p.createdAt.toIso8601String(),
      );

  static PromiseHistoryItem fromColleague(ColleagueActivityRow a) => PromiseHistoryItem(
        id: a.id.startsWith('promise:') ? a.id.substring('promise:'.length) : a.id,
        status: a.status ?? 'open',
        createdDate: businessDateOf(a.at),
        promisedDate: a.promisedDate ?? '',
        amountPoisha: a.amountPoisha ?? 0,
        createdByName: a.staffName,
        createdBy: a.staffId,
        note: a.note,
        sortKey: a.at.toIso8601String(),
      );
}

/// The server's history and what this phone knows, as one list, newest first. The server's row wins for a promise
/// both have; a promise only on the phone (not sent yet, or the server's page does not reach it) is kept.
List<PromiseHistoryItem> mergeHistory(List<PromiseHistoryItem> server, List<PromiseHistoryItem> local) {
  final known = {for (final s in server) ...[s.id, ?s.clientId]};
  final out = [
    ...server,
    for (final l in local)
      if (!known.contains(l.id) && !(l.clientId != null && known.contains(l.clientId))) l,
  ];
  out.sort((a, b) => b.sortKey.compareTo(a.sortKey));
  return out;
}

/// What the phone knows of one customer's promises, offline: my own and a colleague's from the change feed. One
/// drift stream that fires on a change to either table, then reads both once (two combined streams would leave
/// drift's close timers behind the screen).
final localPromiseHistoryProvider = StreamProvider.family<List<PromiseHistoryItem>, String>((ref, customerId) {
  final db = ref.watch(databaseProvider);
  final lang = ref.watch(languageCodeProvider);
  final myName = ref.watch(sessionProvider.select((s) => s.user?.name.of(lang)));
  final trigger = db.customSelect('SELECT 1', readsFrom: {db.promises, db.colleagueActivities}).watch();
  return trigger.asyncMap((_) async {
    final rows = await (db.select(db.promises)..where((t) => t.customerId.equals(customerId))).get();
    final others = await (db.select(db.colleagueActivities)..where((t) => t.customerId.equals(customerId) & t.kind.equals('promise'))).get();
    final out = [for (final p in rows) PromiseHistoryItem.fromRow(p, myName: myName), for (final o in others) PromiseHistoryItem.fromColleague(o)];
    out.sort((a, b) => b.sortKey.compareTo(a.sortKey));
    return out;
  });
});

enum HistoryError { offline, notFound, failed }

/// One page of the server's history (online read, ADR-M08 exception: the full history is not kept on the phone).
class PromiseHistoryPage {
  const PromiseHistoryPage(this.items, this.nextCursor);
  final List<PromiseHistoryItem> items;
  final String? nextCursor;
}

class PromiseHistoryService {
  PromiseHistoryService(this._ref);
  final Ref _ref;

  Future<(PromiseHistoryPage?, HistoryError?)> page(String customerId, {String? cursor}) async {
    try {
      final j = await _ref.read(fieldApiProvider).promiseHistory(customerId, cursor: cursor);
      final items = [for (final x in ((j['items'] as List?) ?? const []).whereType<Json>()) if (x['id'] is String) PromiseHistoryItem.fromServer(x)];
      return (PromiseHistoryPage(items, j['nextCursor'] as String?), null);
    } on ApiException catch (e) {
      return (null, e.isNetwork ? HistoryError.offline : (e.statusCode == 404 ? HistoryError.notFound : HistoryError.failed));
    }
  }
}

final promiseHistoryServiceProvider = Provider<PromiseHistoryService>(PromiseHistoryService.new);
