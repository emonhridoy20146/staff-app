import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_models.dart';
import '../../../core/db/app_database.dart';
import '../../../core/notifications/push_sync.dart';
import '../../../core/providers.dart';
import '../../../core/sync/sync_handlers.dart';
import '../../../core/text/search_text.dart';
import '../../auth/auth.dart' show sessionProvider;
import 'domain/promise_cycle.dart' show PersonRef;
import 'domain/secondary_address.dart';

/// The customer's secondary address (FR-CUS-025, FR-M-101, contract 1.65.0, ADR-081).
///
/// Staff actions are offline-first: the address (or the request) is written to the customer row at once, marked
/// `local`, and the `customer_secondary_address` mutation goes to the outbox with a UUIDv7 made once here (the same
/// id is the payload's `clientId` and is sent on every retry). An office user's change goes the same way and the
/// server applies it at once. Decisions on requests are online only (Admin → Approvals, ADR-M08 exception).
final secondaryAddressServiceProvider = Provider<SecondaryAddressService>(SecondaryAddressService.new);

class SecondaryAddressService {
  SecondaryAddressService(this._ref);
  final Ref _ref;

  AppDatabase get _db => _ref.read(databaseProvider);

  PersonRef? get _me {
    final u = _ref.read(sessionProvider).user;
    return u == null ? null : PersonRef(id: u.id, name: u.name.bn);
  }

  /// Adds the address while the customer has none (action `set`). False when one exists or a request is open.
  Future<bool> add({required String customerId, required String text}) async {
    final t = normalizeAddressText(text);
    if (checkAddressText(t) != null) return false;
    final id = const Uuid().v7(); // made once; never regenerated on retry, edit or restart
    var saved = false;
    await _db.transaction(() async {
      final row = await _row(customerId);
      if (row == null || row.secondaryAddressJson != null || row.secondaryAddressPendingJson != null) return;
      final now = _ref.read(clockProvider).nowUtc();
      final local = SecondaryAddress(text: t, addedBy: _me, addedAt: now, local: true);
      await (_db.update(_db.customers)..where((x) => x.serverId.equals(customerId))).write(CustomersCompanion(
        secondaryAddressJson: Value(local.encode()),
        // so the customer is found by the new address before the next pull
        searchText: Value(addToSearchText(row.searchText, t)),
      ));
      await _ref.read(outboxWriterProvider).enqueue(
        mutationId: id,
        entity: 'customer_secondary_address',
        payload: {'customerId': customerId, 'clientId': id, 'action': 'set', 'text': t},
      );
      saved = true;
    });
    if (saved) unawaited(_ref.read(syncEngineProvider).kick(reason: 'address'));
    return saved;
  }

  /// Asks to change ([text] given) or remove ([text] null) the address, with a reason (actions `edit` / `remove`).
  /// The current address keeps showing until the request is decided.
  Future<bool> request({required String customerId, String? text, required String reason}) async {
    final remove = text == null;
    final t = remove ? null : normalizeAddressText(text);
    final why = reason.trim();
    if ((t != null && checkAddressText(t) != null) || checkAddressReason(why) != null) return false;
    final id = const Uuid().v7();
    var saved = false;
    await _db.transaction(() async {
      final row = await _row(customerId);
      if (row == null || row.secondaryAddressJson == null || row.secondaryAddressPendingJson != null) return;
      final pending = SecondaryAddressPending(
        kind: remove ? 'remove' : 'edit',
        text: t,
        reason: why,
        requestedBy: _me,
        requestedAt: _ref.read(clockProvider).nowUtc(),
        local: true,
      );
      await (_db.update(_db.customers)..where((x) => x.serverId.equals(customerId))).write(CustomersCompanion(secondaryAddressPendingJson: Value(pending.encode())));
      await _ref.read(outboxWriterProvider).enqueue(
        mutationId: id,
        entity: 'customer_secondary_address',
        op: 'update',
        payload: {'customerId': customerId, 'clientId': id, 'action': remove ? 'remove' : 'edit', 'text': ?t, 'reason': why},
      );
      saved = true;
    });
    if (saved) unawaited(_ref.read(syncEngineProvider).kick(reason: 'address'));
    return saved;
  }

  /// An office user (`customer.address.manage`) adds, changes ([text]) or removes ([text] null) the address at once,
  /// offline-first: the change shows now as saved (only "waiting to send" until it is sent) and the server applies
  /// it without approval (`edit` / `remove` answer `applied`; an add while there is none answers `added`). A reason
  /// is needed when an address exists. The value it replaced is kept with it, so a refusal puts it back.
  Future<bool> manage({required String customerId, String? text, String? reason}) async {
    final remove = text == null;
    final t = remove ? null : normalizeAddressText(text);
    final why = reason?.trim();
    if (t != null && checkAddressText(t) != null) return false;
    final id = const Uuid().v7();
    var saved = false;
    await _db.transaction(() async {
      final row = await _row(customerId);
      if (row == null) return;
      final current = SecondaryAddress.decode(row.secondaryAddressJson);
      if (current == null && remove) return;
      if (current != null && (why == null || checkAddressReason(why) != null)) return;
      if (current != null && current.text == t) return;
      final now = _ref.read(clockProvider).nowUtc();
      final me = _me;
      final Map<String, Object?> local = remove
          ? {'removed': true}
          : current == null
              ? SecondaryAddress(text: t!, addedBy: me, addedAt: now, source: 'office').toJson()
              : SecondaryAddress(text: t!, addedBy: current.addedBy, addedAt: current.addedAt, updatedBy: me, updatedAt: now, source: 'office').toJson();
      local
        ..['local'] = true
        ..['managed'] = true
        ..['previous'] = row.secondaryAddressJson;
      await (_db.update(_db.customers)..where((x) => x.serverId.equals(customerId))).write(CustomersCompanion(
        secondaryAddressJson: Value(jsonEncode(local)),
        // The office's change closes an open request (the server supersedes it).
        secondaryAddressPendingJson: const Value(null),
        searchText: Value(t == null ? row.searchText : addToSearchText(row.searchText, t)),
      ));
      await _ref.read(outboxWriterProvider).enqueue(
        mutationId: id,
        entity: 'customer_secondary_address',
        op: current == null ? 'create' : 'update',
        payload: {
          'customerId': customerId,
          'clientId': id,
          'action': current == null ? 'set' : (remove ? 'remove' : 'edit'),
          'text': ?t,
          if (current != null) 'reason': why,
        },
      );
      saved = true;
    });
    if (saved) unawaited(_ref.read(syncEngineProvider).kick(reason: 'address'));
    return saved;
  }

  Future<CustomerRow?> _row(String id) => (_db.select(_db.customers)..where((t) => t.serverId.equals(id))).getSingleOrNull();
}

/// Writes the two fields of a `SecondaryAddressResult` / `SecondaryAddressDecisionResult` to the customer row, when
/// the phone holds it.
Future<void> applyAddressAnswer(AppDatabase db, String customerId, Json answer) async {
  if (!answer.containsKey('secondaryAddress') && !answer.containsKey('secondaryAddressPending')) return;
  final row = await (db.select(db.customers)..where((t) => t.serverId.equals(customerId))).getSingleOrNull();
  if (row == null) return;
  final current = SecondaryAddress.fromJson(answer['secondaryAddress']);
  await (db.update(db.customers)..where((t) => t.serverId.equals(customerId))).write(CustomersCompanion(
    secondaryAddressJson: Value(current?.encode()),
    secondaryAddressPendingJson: Value(SecondaryAddressPending.fromJson(answer['secondaryAddressPending'])?.encode()),
    searchText: Value(current == null ? row.searchText : addToSearchText(row.searchText, current.text)),
  ));
}

/// After the server answered a `customer_secondary_address` mutation (contract 1.65.0):
/// - added / applied / unchanged / requested: the local value stops being "waiting"; an office user's change
///   (manage) stays as saved, a removal leaves none. The next pull brings the server's full value.
/// - conflict SECONDARY_ADDRESS_EXISTS: someone else added first; this add became an edit request (offline conflict).
///   The local address goes; the request shows. Nothing to retry.
/// - rejected (not retryable): the local value goes (an office change puts back what it replaced); the refusal stays
///   in Problems (CLAUDE.md §2.3).
class SecondaryAddressPushHandler implements PushResultHandler {
  @override
  Set<String> get mutationTypes => const {'customer_secondary_address'};

  @override
  Future<void> onResult(AppDatabase db, OutboxRow m, SyncPushResult r) async {
    if (r.result == 'rejected' && r.retryable) return; // still queued
    final p = jsonDecode(m.payloadJson) as Json;
    final customerId = p['customerId'] as String?;
    if (customerId == null) return;
    final row = await (db.select(db.customers)..where((t) => t.serverId.equals(customerId))).getSingleOrNull();
    if (row == null) return;
    final current = SecondaryAddress.decode(row.secondaryAddressJson);
    final pending = SecondaryAddressPending.decode(row.secondaryAddressPendingJson);
    final raw = row.secondaryAddressJson == null ? null : jsonDecode(row.secondaryAddressJson!) as Map<String, Object?>;
    final local = raw?['local'] == true;
    // An office user's change saved on this phone (manage): applied at once by the server.
    final managed = local && raw?['managed'] == true;
    String? curJson = row.secondaryAddressJson;
    String? penJson = row.secondaryAddressPendingJson;

    if (r.result == 'rejected') {
      if (managed) {
        curJson = raw?['previous'] as String?; // what it replaced comes back
      } else if (local) {
        curJson = null;
      }
      if (pending?.local ?? false) penJson = null;
    } else if (r.result == 'conflict' && r.conflictCode == 'SECONDARY_ADDRESS_EXISTS') {
      if (local) curJson = managed ? (raw?['previous'] as String?) : null;
      penJson = SecondaryAddressPending(
        requestId: r.requestId,
        kind: 'edit',
        text: p['text'] as String?,
        reason: '', // the server's reason is in English; the app shows its own line for an offline conflict
        requestedBy: current?.addedBy,
        requestedAt: current?.addedAt,
        offlineConflict: true,
      ).encode();
    } else if (managed) {
      curJson = raw?['removed'] == true ? null : _settled(curJson);
      penJson = null;
    } else {
      final outcome = r.outcome ?? r.status;
      if (outcome == 'unchanged') {
        if (local) curJson = _settled(row.secondaryAddressJson);
        if (pending?.local ?? false) penJson = null;
      } else {
        curJson = _settled(curJson);
        if (pending != null && pending.local) {
          penJson = SecondaryAddressPending(
            requestId: r.requestId ?? pending.requestId,
            kind: pending.kind,
            text: pending.text,
            reason: pending.reason,
            requestedBy: pending.requestedBy,
            requestedAt: pending.requestedAt,
          ).encode();
        }
      }
    }
    await (db.update(db.customers)..where((t) => t.serverId.equals(customerId)))
        .write(CustomersCompanion(secondaryAddressJson: Value(curJson), secondaryAddressPendingJson: Value(penJson)));
  }

  /// The same value without the `local` mark.
  static String? _settled(String? json) {
    if (json == null) return null;
    final m = Map<String, Object?>.of(jsonDecode(json) as Map<String, Object?>)
      ..remove('local')
      ..remove('managed')
      ..remove('previous');
    return jsonEncode(m);
  }
}

/// A customer's address history (online; `GET /customers/{id}/secondary-address/history`).
final addressHistoryProvider = FutureProvider.autoDispose.family<List<AddressChange>, String>((ref, customerId) async {
  final raw = await ref.read(fieldApiProvider).secondaryAddressHistory(customerId);
  return AddressChange.listOf(raw);
});

/// The notification an approver's decision sends the requester (1.65.0): `customer.address_request.decided` with
/// `customerId`, `requestId` and `decision` (approve | reject | superseded).
const addressDecidedType = 'customer.address_request.decided';

/// A decision arrived: pull now so the customer shows the decided address.
bool handleAddressDecidedPush(Ref ref, Map<String, dynamic> data) {
  if (data['type'] != addressDecidedType) return false;
  ref.read(pushSyncTriggerProvider).handle(const {'type': 'sync'});
  return true;
}

/// A tap opens the customer.
String? addressDecidedRoute(Map<String, dynamic> data) {
  if (data['type'] != addressDecidedType) return null;
  final id = data['customerId'];
  return id is String && id.isNotEmpty ? '/customers/$id' : null;
}
