import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_models.dart';
import '../../../core/providers.dart';
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_ops_data.dart' show allPages;
import 'admin_reassign_domain.dart';

/// Moving customers to another staff member (FR-M-138): read and sent online only like the rest of the Admin tab
/// (ADR-M55, an ADR-M08 exception). Nothing is queued or optimistic; the screen shows the server's answer.

/// The customers one staff member holds (every page, by name).
final adminAssignedCustomersProvider = StreamProvider.autoDispose.family<AdminResult<List<MoveCustomer>>, String>((ref, userId) {
  final lang = ref.watch(languageCodeProvider);
  return adminStream<List<MoveCustomer>>(
    ref,
    'assigned.$userId',
    (api, _) => allPages((c) => api.customersAssignedTo(userId, cursor: c)),
    (raw) => [for (final j in ((raw as Json?)?['items'] as List?) ?? const []) if (j is Json) MoveCustomer.fromJson(j, lang)],
  );
});

/// The move. Never throws: the server's answer, or why it was refused.
class AdminReassignService {
  AdminReassignService(this._ref);
  final Ref _ref;

  Future<(MoveResult?, AdminFailure?)> move({required String fromUserId, required String toUserId, required List<String> customerIds, required String reason}) async {
    final svc = _ref.read(adminServiceProvider);
    try {
      final answer = await _ref.read(fieldApiProvider).bulkAssign(userId: toUserId, customerIds: customerIds, reason: reason.trim());
      svc.report(null);
      // Both people's lists changed.
      _ref.invalidate(adminAssignedCustomersProvider(fromUserId));
      _ref.invalidate(adminAssignedCustomersProvider(toUserId));
      return (MoveResult.fromJson(answer), null);
    } catch (e) {
      svc.report(e);
      final f = adminFailureOf(e);
      // Refused: the person's list is asked again, so the screen shows who they hold now (the pick is kept by id).
      if (f.error == AdminError.refused || f.error == AdminError.notFound) _ref.invalidate(adminAssignedCustomersProvider(fromUserId));
      // A 409 without a rule of its own: someone changed these customers' assignments meanwhile.
      if (f.error == AdminError.refused && (f.rule == 'CONFLICT' || f.rule == 'INVALID_STATE')) return (null, AdminFailure(AdminError.refused, rule: 'ASSIGNMENT_CHANGED', message: f.message));
      return (null, f);
    }
  }
}

final adminReassignServiceProvider = Provider<AdminReassignService>(AdminReassignService.new);
