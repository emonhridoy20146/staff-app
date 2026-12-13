import '../../../core/api/api_models.dart';
import 'admin_ops_domain.dart' show StaffUser;

/// Moving customers from one staff member to another in the Admin tab (FR-M-138, `POST /assignments/bulk`,
/// assignment.manage): the person's customers (`GET /customers?assignedTo=`, the list rows with names; the contract's
/// `Assignment` carries only ids), the pick, the receiver and the reason. Pure parsing and rules; no I/O.

String _str(Object? v) => v == null ? '' : '$v';
int _int(Object? v) => v is num ? v.toInt() : 0;

/// The most customers one `POST /assignments/bulk` takes (`customerIds` maxItems).
const maxMoveCustomers = 1000;

/// The shortest reason the screen accepts (after trimming).
const minMoveReason = 3;

/// The longest reason the screen accepts.
const maxMoveReason = 300;

String _text(Object? v, String lang) {
  if (v is Map) return _str(v[lang] ?? v['bn'] ?? v['en']);
  return _str(v);
}

/// One customer of the person, as the office picks them (`CustomerListItem`).
class MoveCustomer {
  const MoveCustomer({required this.id, required this.name, this.code = '', this.outstandingPoisha = 0, this.areaName = ''});
  factory MoveCustomer.fromJson(Json j, String lang) => MoveCustomer(
        id: _str(j['id']),
        name: _text(j['name'], lang),
        code: _str(j['code']),
        outstandingPoisha: _int(j['totalOutstandingPoisha']),
        areaName: _text(j['areaName'], lang),
      );

  final String id;
  final String name;
  final String code;

  /// The ERP balance as the server last had it (poisha).
  final int outstandingPoisha;
  final String areaName;
}

/// The customers whose name or code holds [q] (case does not matter); all of them for an empty filter.
List<MoveCustomer> filterMoveCustomers(List<MoveCustomer> all, String q) {
  final t = q.trim().toLowerCase();
  if (t.isEmpty) return all;
  return [for (final c in all) if (c.name.toLowerCase().contains(t) || c.code.toLowerCase().contains(t)) c];
}

/// Who can receive the customers: active field staff, never the person they come from.
List<StaffUser> moveReceivers(List<StaffUser> all, String fromUserId) => [for (final u in all) if (u.role == 'field_staff' && u.active && u.id != fromUserId) u];

/// Why a move cannot be sent yet.
enum MoveFormError { noCustomers, tooMany, noReceiver, sameReceiver, reasonShort }

/// The checks of the move, as the server makes them: at least one customer and at most [maxMoveCustomers], a
/// receiver who is not the same person, and a reason of [minMoveReason]–[maxMoveReason] characters after trimming.
MoveFormError? checkMoveForm({required int count, required String fromUserId, required String? toUserId, required String reason}) {
  if (count == 0) return MoveFormError.noCustomers;
  if (count > maxMoveCustomers) return MoveFormError.tooMany;
  if (toUserId == null || toUserId.isEmpty) return MoveFormError.noReceiver;
  if (toUserId == fromUserId) return MoveFormError.sameReceiver;
  final r = reason.trim();
  if (r.length < minMoveReason || r.length > maxMoveReason) return MoveFormError.reasonShort;
  return null;
}

/// The server's answer to a move: how many it gave to the receiver and how many it left as they were (already the
/// receiver's, or out of scope).
class MoveResult {
  const MoveResult({required this.assigned, required this.skipped});
  factory MoveResult.fromJson(Object? raw) {
    final j = raw is Map ? raw : const {};
    return MoveResult(assigned: _int(j['assigned']), skipped: _int(j['skipped']));
  }
  final int assigned;
  final int skipped;
}

/// The picked ids in the order of the list (what is sent), leaving out any id no longer listed.
List<String> pickedInOrder(List<MoveCustomer> all, Set<String> picked) => [for (final c in all) if (picked.contains(c.id)) c.id];
