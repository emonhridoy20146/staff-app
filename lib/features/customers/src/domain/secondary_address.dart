import 'dart:convert';

import 'promise_cycle.dart' show PersonRef;

/// A customer's secondary address (FR-CUS-025, FR-M-101, contract 1.65.0, ADR-081): one text address kept in the
/// field system next to the ERP `address`, which is never changed. Staff add it once while there is none; changing
/// or removing it is a request with a reason that an approver decides; the office sets it directly.
///
/// Stored on the customer row as the server sent it (`secondaryAddressJson`, `secondaryAddressPendingJson`). An add
/// or request saved on this phone and not yet answered is stored the same way with `local: true`, so it shows at
/// once (marked as waiting) and a pull does not drop it before the server has answered.

/// Most characters the server keeps (contract: 1–500).
const secondaryAddressMax = 500;

/// Shortest and longest reason for a change or removal request (contract: 5–500).
const addressReasonMin = 5;
const addressReasonMax = 500;

/// The text as the server stores it: trimmed, runs of spaces and line breaks made one space.
String normalizeAddressText(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

enum AddressTextError { empty, tooLong }

AddressTextError? checkAddressText(String s) {
  final t = normalizeAddressText(s);
  if (t.isEmpty) return AddressTextError.empty;
  if (t.length > secondaryAddressMax) return AddressTextError.tooLong;
  return null;
}

enum AddressReasonError { tooShort, tooLong }

AddressReasonError? checkAddressReason(String s) {
  final t = s.trim();
  if (t.length < addressReasonMin) return AddressReasonError.tooShort;
  if (t.length > addressReasonMax) return AddressReasonError.tooLong;
  return null;
}

/// Contract `CustomerSecondaryAddress`.
class SecondaryAddress {
  const SecondaryAddress({required this.text, this.addedBy, this.addedAt, this.updatedBy, this.updatedAt, this.source = 'field', this.local = false});

  final String text;
  final PersonRef? addedBy;
  final DateTime? addedAt;
  final PersonRef? updatedBy;
  final DateTime? updatedAt;

  /// field = typed by staff; office = set directly by the office.
  final String source;

  /// Saved on this phone and not yet answered by the server.
  final bool local;

  bool get fromOffice => source == 'office';

  /// Who typed the text now shown: the last changer, else who added it.
  PersonRef? get by => updatedBy ?? addedBy;
  DateTime? get at => updatedAt ?? addedAt;

  static SecondaryAddress? fromJson(Object? j) {
    if (j is! Map) return null;
    // A removal made on this phone and not yet sent: no address to show (the stored marker keeps it from a pull).
    if (j['removed'] == true) return null;
    final text = j['text'];
    if (text is! String || text.trim().isEmpty) return null;
    return SecondaryAddress(
      text: text.trim(),
      addedBy: PersonRef.fromJson(j['addedBy']),
      addedAt: _date(j['addedAt']),
      updatedBy: PersonRef.fromJson(j['updatedBy']),
      updatedAt: _date(j['updatedAt']),
      source: j['source'] == 'office' ? 'office' : 'field',
      local: j['local'] == true,
    );
  }

  Map<String, Object?> toJson() => {
        'text': text,
        'addedBy': addedBy?.toJson(),
        'addedAt': addedAt?.toUtc().toIso8601String(),
        'updatedBy': updatedBy?.toJson(),
        'updatedAt': updatedAt?.toUtc().toIso8601String(),
        'source': source,
        if (local) 'local': true,
      };

  String encode() => jsonEncode(toJson());
  static SecondaryAddress? decode(String? s) => s == null ? null : fromJson(jsonDecode(s));
}

/// Contract `CustomerSecondaryAddressPending`: the open request to change or remove the address. The current
/// address keeps showing until it is decided.
class SecondaryAddressPending {
  const SecondaryAddressPending({
    this.requestId,
    required this.kind,
    this.text,
    required this.reason,
    this.requestedBy,
    this.requestedAt,
    this.offlineConflict = false,
    this.local = false,
  });

  final String? requestId;

  /// edit | remove
  final String kind;
  final String? text;
  final String reason;
  final PersonRef? requestedBy;
  final DateTime? requestedAt;

  /// An add made after another user had added an address; it became this edit request.
  final bool offlineConflict;

  /// Asked on this phone and not yet answered by the server.
  final bool local;

  bool get remove => kind == 'remove';

  static SecondaryAddressPending? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = j['kind'] == 'remove' ? 'remove' : (j['kind'] == 'edit' ? 'edit' : null);
    if (kind == null) return null;
    return SecondaryAddressPending(
      requestId: j['requestId'] as String?,
      kind: kind,
      text: (j['text'] as String?)?.trim(),
      reason: (j['reason'] as String?)?.trim() ?? '',
      requestedBy: PersonRef.fromJson(j['requestedBy']),
      requestedAt: _date(j['requestedAt']),
      offlineConflict: j['offlineConflict'] == true,
      local: j['local'] == true,
    );
  }

  Map<String, Object?> toJson() => {
        'requestId': requestId,
        'kind': kind,
        'text': text,
        'reason': reason,
        'requestedBy': requestedBy?.toJson(),
        'requestedAt': requestedAt?.toUtc().toIso8601String(),
        'offlineConflict': offlineConflict,
        if (local) 'local': true,
      };

  String encode() => jsonEncode(toJson());
  static SecondaryAddressPending? decode(String? s) => s == null ? null : fromJson(jsonDecode(s));
}

/// What a pull writes: the server's value, unless this phone holds a local one the server has not answered yet
/// ([localWaiting]: its mutation is still in the outbox). Then the local one stays, so an add or request made
/// offline does not vanish on the next pull (CLAUDE.md §2.3).
String? mergeAddressJson({required Object? server, required bool serverHasKey, required String? stored, required bool localWaiting, required bool isPending}) {
  final storedLocal = stored != null && (jsonDecode(stored) as Map)['local'] == true;
  if (storedLocal && localWaiting) return stored;
  if (!serverHasKey) return storedLocal ? null : stored; // an older server: keep what we had
  if (isPending) return SecondaryAddressPending.fromJson(server)?.encode();
  return SecondaryAddress.fromJson(server)?.encode();
}

/// What the staff member may do with the address now (FR-M-101).
enum AddressAction { add, requestEdit, requestRemove }

/// The actions offered to a staff member with `customer.address.request`: add while there is none; ask to change
/// or remove while there is one and no request is open.
Set<AddressAction> addressActions({required SecondaryAddress? current, required SecondaryAddressPending? pending, required bool canRequest}) {
  if (!canRequest) return const {};
  if (current == null) return pending == null ? const {AddressAction.add} : const {};
  if (pending != null) return const {};
  return const {AddressAction.requestEdit, AddressAction.requestRemove};
}

/// Contract `SecondaryAddressChange`: one row of the history and of the approvals list.
class AddressChange {
  const AddressChange({
    required this.id,
    required this.customerId,
    required this.kind,
    required this.mode,
    this.text,
    this.previousText,
    this.reason,
    this.offlineConflict = false,
    this.source = 'field',
    required this.status,
    this.requestedBy,
    this.requestedAt,
    this.decidedBy,
    this.decidedAt,
    this.decisionReason,
    this.customerName,
    this.customerCode,
    this.customerErpAddress,
    this.customerSecondary,
  });

  final String id;
  final String customerId;

  /// set | edit | remove
  final String kind;

  /// add | request | direct
  final String mode;
  final String? text;
  final String? previousText;
  final String? reason;
  final bool offlineConflict;
  final String source;

  /// applied | pending | approved | rejected | superseded
  final String status;
  final PersonRef? requestedBy;
  final DateTime? requestedAt;
  final PersonRef? decidedBy;
  final DateTime? decidedAt;
  final String? decisionReason;

  /// Only on approval-list items (`SecondaryAddressRequestItem.customer`).
  final ({String bn, String? en})? customerName;
  final String? customerCode;
  final String? customerErpAddress;
  final String? customerSecondary;

  bool get pending => status == 'pending';

  static AddressChange? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String) return null;
    final c = j['customer'] is Map ? j['customer'] as Map : null;
    final name = c?['name'];
    return AddressChange(
      id: id,
      customerId: (j['customerId'] as String?) ?? (c?['id'] as String?) ?? '',
      kind: (j['kind'] as String?) ?? 'edit',
      mode: (j['mode'] as String?) ?? 'request',
      text: j['text'] as String?,
      previousText: j['previousText'] as String?,
      reason: j['reason'] as String?,
      offlineConflict: j['offlineConflict'] == true,
      source: j['source'] == 'office' ? 'office' : 'field',
      status: (j['status'] as String?) ?? 'pending',
      requestedBy: PersonRef.fromJson(j['requestedBy']),
      requestedAt: _date(j['requestedAt']),
      decidedBy: PersonRef.fromJson(j['decidedBy']),
      decidedAt: _date(j['decidedAt']),
      decisionReason: j['decisionReason'] as String?,
      customerName: name is Map ? (bn: (name['bn'] as String?) ?? '', en: name['en'] as String?) : (name is String ? (bn: name, en: null) : null),
      customerCode: c?['code'] as String?,
      customerErpAddress: c?['address'] as String?,
      customerSecondary: c?['secondaryAddress'] as String?,
    );
  }

  static List<AddressChange> listOf(Object? raw) => [
        for (final i in ((raw is Map ? raw['items'] : null) as List?) ?? const []) ?AddressChange.fromJson(i),
      ];
}

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;
