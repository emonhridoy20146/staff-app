import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';
import '../../../core/providers.dart';
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_ops_data.dart' show allPages;
import 'admin_requests_domain.dart';

/// Staff requests in the Admin tab (FR-M-136, contract 1.48.0, ADR-M55): reads and actions online only, like the
/// rest of the tab. Nothing is queued or optimistic; every action shows the server's answer. The staff side
/// (feature `requests`) keeps its own offline-first flow and is not touched by these calls.

/// One list of requests (every page) and the counts of all four lists.
typedef RequestsView = ({List<AdminRequest> rows, RequestCounts counts});

final adminRequestsProvider = StreamProvider.autoDispose.family<AdminResult<RequestsView>, RequestTab>((ref, tab) {
  final branch = ref.watch(adminBranchProvider);
  return adminStream<RequestsView>(
    ref,
    'requests.$branch.${tab.name}',
    (api, _) async {
      final list = allPages((c) => api.listRequests(status: requestTabStatus(tab), assigneeId: requestTabAssignee(tab), branchId: branch, cursor: c));
      // `counts` are for the same filters without `status`: the "assigned to me" list counts only mine, the others
      // every request. The other number comes from a one-row read.
      final other = tab == RequestTab.mine
          ? api.listRequests(branchId: branch, limit: 1)
          : api.listRequests(status: requestTabStatus(RequestTab.mine), assigneeId: 'me', branchId: branch, limit: 1);
      // Wait for both together: awaiting them one by one leaves a later failure unhandled.
      await Future.wait<Object?>([list, other]);
      final l = await list, o = await other;
      final mine = tab == RequestTab.mine ? (l['total'] ?? (l['items'] as List?)?.length) : o['total'];
      return {'items': l['items'], 'counts': tab == RequestTab.mine ? o['counts'] : l['counts'], 'mine': mine};
    },
    (raw) {
      final m = raw as Json;
      return (
        rows: [for (final j in (m['items'] as List?) ?? const []) if (j is Json) AdminRequest.fromJson(j)],
        counts: RequestCounts.fromJson(m['counts'], mine: (m['mine'] as num?)?.toInt() ?? 0),
      );
    },
  );
});

final adminRequestProvider = StreamProvider.autoDispose.family<AdminResult<AdminRequest>, String>((ref, id) {
  return adminStream<AdminRequest>(ref, 'request.$id', (api, _) => api.getRequest(id), (raw) => AdminRequest.fromJson(raw as Json));
});

/// The office's request actions. Each answers the request as the server now has it, or why it was refused. Never
/// throws.
class AdminRequestsService {
  AdminRequestsService(this._ref);
  final Ref _ref;

  Future<(AdminRequest?, AdminFailure?)> _run(Future<Json> Function(FieldApi api) f) async {
    final svc = _ref.read(adminServiceProvider);
    try {
      final r = AdminRequest.fromJson(await f(_ref.read(fieldApiProvider)));
      svc.report(null);
      _refreshLists();
      return (r, null);
    } catch (e) {
      svc.report(e);
      return (null, adminFailureOf(e));
    }
  }

  void _refreshLists() {
    for (final t in RequestTab.values) {
      _ref.invalidate(adminRequestsProvider(t));
    }
  }

  /// The idempotency key of one comment draft: made once when it is first sent and sent again on every retry.
  String newClientId() => const Uuid().v7();

  Future<(AdminRequest?, AdminFailure?)> comment(String id, {required String clientId, required String text}) =>
      _run((api) => api.commentRequest(id, clientId: clientId, text: text.trim()));

  Future<(AdminRequest?, AdminFailure?)> assign(String id, {required String userId, String? note}) =>
      _run((api) => api.assignRequest(id, userId: userId, note: optionalRequestNote(note ?? '')));

  Future<(AdminRequest?, AdminFailure?)> forward(String id, ForwardTarget to, {required String note}) => _run(
        (api) => switch (to) {
          ForwardToQueue(:final queue) => api.forwardRequest(id, queue: queue, note: note.trim()),
          ForwardToPerson(id: final userId) => api.forwardRequest(id, userId: userId, note: note.trim()),
        },
      );

  Future<(AdminRequest?, AdminFailure?)> resolve(String id, {required String note}) => _run((api) => api.resolveRequest(id, note: note.trim()));

  Future<(AdminRequest?, AdminFailure?)> close(String id, {String? note}) => _run((api) => api.closeRequest(id, note: optionalRequestNote(note ?? '')));

  Future<(AdminRequest?, AdminFailure?)> reopen(String id, {required String note}) => _run((api) => api.reopenRequest(id, note: note.trim()));
}

final adminRequestsServiceProvider = Provider<AdminRequestsService>(AdminRequestsService.new);
