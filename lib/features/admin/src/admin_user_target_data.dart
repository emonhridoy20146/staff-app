import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_models.dart';
import '../../../core/providers.dart';
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_ops_data.dart' show adminTargetsProvider;
import 'admin_ops_domain.dart' show TargetRow;
import 'admin_user_target_domain.dart';

/// One staff member's daily field target (FR-M-139): read and set online only like the rest of the Admin tab
/// (ADR-M55, an ADR-M08 exception). Nothing is queued or optimistic; the screen shows the server's answer.

/// Today's target of the person (from the branch's list of today, `GET /targets`), the branch default and every
/// personal change (`GET /targets/users/{id}/history`). The branch is the one picked in the top bar, else the
/// person's own (from their newest change), else the server's default.
final adminUserTargetProvider = StreamProvider.autoDispose.family<AdminResult<UserTargetView>, String>((ref, userId) {
  final branch = ref.watch(adminBranchProvider);
  final today = ref.read(clockProvider).businessDate();
  return adminStream<UserTargetView>(
    ref,
    'utarget.$branch.$userId.$today',
    (api, p) async {
      p(0, 2);
      final history = await api.userTargetHistory(userId);
      p(1, 2);
      final own = targetHistoryOf(history).map((c) => c.branchId).nonNulls.firstOrNull;
      final targets = await api.branchTargets(branchId: branch ?? own, date: today);
      return {'history': history, 'targets': targets};
    },
    (raw) {
      final m = raw as Json;
      final t = (m['targets'] as Json?) ?? const {};
      final row = [for (final j in (t['items'] as List?) ?? const []) if (j is Json && j['userId'] == userId) TargetRow.fromJson(j)].firstOrNull;
      final d = t['defaults'] as Map?;
      return UserTargetView(
        today: row,
        defaultAmountPoisha: (d?['amountPoisha'] as num?)?.toInt(),
        defaultVisits: (d?['visits'] as num?)?.toDouble(),
        history: targetHistoryOf(m['history']),
      );
    },
  );
});

/// Set a personal target or go back to the branch default. Never throws: the target as the server now has it on
/// the start day, or why it was refused.
class AdminUserTargetService {
  AdminUserTargetService(this._ref);
  final Ref _ref;

  Future<(TargetRow?, AdminFailure?)> _run(String userId, Future<Json> Function() send) async {
    final svc = _ref.read(adminServiceProvider);
    try {
      final row = TargetRow.fromJson(await send());
      svc.report(null);
      _ref.invalidate(adminUserTargetProvider(userId));
      // The daily tab's list of every person.
      _ref.invalidate(adminTargetsProvider);
      return (row, null);
    } catch (e) {
      svc.report(e);
      final f = adminFailureOf(e);
      // 404 here: the person is not active field staff in the caller's scope (any more).
      if (f.error == AdminError.notFound) return (null, const AdminFailure(AdminError.refused, rule: 'TARGET_NO_STAFF'));
      return (null, f);
    }
  }

  Future<(TargetRow?, AdminFailure?)> set(String userId, {required int amountPoisha, required double visits, String? effectiveFrom, required String reason}) {
    final api = _ref.read(fieldApiProvider);
    return _run(userId, () => api.setUserTarget(userId, amountPoisha: amountPoisha, visits: visits, effectiveFrom: effectiveFrom, reason: reason.trim()));
  }

  Future<(TargetRow?, AdminFailure?)> clear(String userId, {String? effectiveFrom, required String reason}) {
    final api = _ref.read(fieldApiProvider);
    return _run(userId, () => api.clearUserTarget(userId, effectiveFrom: effectiveFrom, reason: reason.trim()));
  }
}

final adminUserTargetServiceProvider = Provider<AdminUserTargetService>(AdminUserTargetService.new);
