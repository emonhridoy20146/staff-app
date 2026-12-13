import '../../../core/api/api_models.dart';
import '../../requests/requests.dart' show RequestEvent, closedRequestStatuses, requestNoteMax;

/// Staff requests in the Admin tab (FR-M-136, contract 1.48.0): the office's view of `Request`, read online only.
/// Pure parsing and rules; no I/O. The timeline steps are the staff feature's [RequestEvent].

String _str(Object? v) => v == null ? '' : '$v';
String? _strOrNull(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;
int _int(Object? v) => v is num ? v.toInt() : 0;

/// The four lists of the requests screen, in display order: what waits for the office first.
enum RequestTab { action, mine, resolved, closed }

/// The statuses (1.48.0 `RequestStatus`) that still wait for someone to act.
const activeRequestStatuses = ['open', 'reopened', 'forwarded', 'in_progress'];

/// The `status` filter a tab sends (comma list).
String requestTabStatus(RequestTab t) => switch (t) {
      RequestTab.action || RequestTab.mine => activeRequestStatuses.join(','),
      RequestTab.resolved => 'resolved',
      RequestTab.closed => 'closed',
    };

/// `assigneeId` of a tab: `me` for "assigned to me", else none.
String? requestTabAssignee(RequestTab t) => t == RequestTab.mine ? 'me' : null;

RequestTab? requestTabOf(String? name) => RequestTab.values.where((t) => t.name == name).firstOrNull;

/// `RequestPage.counts`: rows per status for the same filters without `status`; [mine] is how many still-open
/// requests are with me (a second, one-row read with `assigneeId=me`).
class RequestCounts {
  const RequestCounts({this.byStatus = const {}, this.mine = 0});
  factory RequestCounts.fromJson(Object? raw, {int mine = 0}) {
    final j = raw is Map ? raw : const {};
    return RequestCounts(byStatus: {for (final e in j.entries) '${e.key}': _int(e.value)}, mine: mine);
  }

  final Map<String, int> byStatus;
  final int mine;

  int status(String s) => byStatus[s] ?? 0;

  int of(RequestTab t) => switch (t) {
        RequestTab.action => activeRequestStatuses.fold(0, (sum, s) => sum + status(s)),
        RequestTab.mine => mine,
        RequestTab.resolved => status('resolved'),
        RequestTab.closed => status('closed'),
      };
}

/// A person on a request (`RequestPerson`).
typedef RequestPersonRef = ({String id, String name});

RequestPersonRef? _person(Object? raw) {
  if (raw is! Map) return null;
  final id = _str(raw['id']);
  if (id.isEmpty) return null;
  final n = raw['name'];
  final name = n is Map ? _str(n['bn'] ?? n['en']) : _str(n);
  return (id: id, name: name);
}

/// A request as the office sees it (`Request`).
class AdminRequest {
  const AdminRequest({
    required this.id,
    required this.title,
    required this.status,
    this.clientId = '',
    this.type = '',
    this.priority = 'normal',
    this.body = '',
    this.branchId = '',
    this.createdBy,
    this.createdAt,
    this.queue = '',
    this.level = 'area_manager',
    this.assignee,
    this.resolutionNote,
    this.customerId,
    this.photoCount = 0,
    this.timeline = const [],
    this.updatedAt,
    this.version = 0,
  });

  factory AdminRequest.fromJson(Json j) => AdminRequest(
        id: _str(j['id']),
        clientId: _str(j['clientId']),
        title: _str(j['title']),
        status: _str(j['status']),
        type: _str(j['type']),
        priority: _strOrNull(j['priority']) ?? 'normal',
        body: _str(j['body']),
        branchId: _str(j['branchId']),
        createdBy: _person(j['createdBy']),
        createdAt: _time(j['createdAt']),
        queue: _str(j['currentQueue']),
        level: _strOrNull(j['level']) ?? 'area_manager',
        assignee: _person(j['assignee']),
        resolutionNote: _strOrNull(j['resolutionNote']),
        customerId: _strOrNull(j['customerId']),
        photoCount: ((j['photoMediaIds'] as List?) ?? const []).length,
        timeline: [for (final e in (j['timeline'] as List?) ?? const []) ?RequestEvent.fromJson(e)]..sort((a, b) => a.at.compareTo(b.at)),
        updatedAt: _time(j['updatedAt']),
        version: _int(j['version']),
      );

  final String id;
  final String clientId;
  final String title;

  /// open, in_progress, forwarded, resolved, closed, reopened (unknown kept as sent).
  final String status;

  /// request, report, inform, complaint.
  final String type;

  /// normal, important.
  final String priority;
  final String body;
  final String branchId;
  final RequestPersonRef? createdBy;
  final DateTime? createdAt;

  /// Where it waits now: area_manager, super_admin, assignee.
  final String queue;

  /// The queue responsible for it, also while it is with a person: area_manager or super_admin.
  final String level;
  final RequestPersonRef? assignee;
  final String? resolutionNote;
  final String? customerId;
  final int photoCount;

  /// Oldest first.
  final List<RequestEvent> timeline;
  final DateTime? updatedAt;
  final int version;

  bool get important => priority == 'important';
  bool get finished => closedRequestStatuses.contains(status);
  bool get isClosed => status == 'closed';

  /// How long it has waited since it was made.
  Duration age(DateTime nowUtc) {
    final c = createdAt;
    if (c == null || nowUtc.isBefore(c)) return Duration.zero;
    return nowUtc.difference(c);
  }
}

/// What the signed-in office user may do with one request (FR-REQ-004), as the server decides it. Hidden ≠ secure:
/// the server checks every action and a 403 is said in words.
class RequestRights {
  const RequestRights({required this.comment, required this.assign, required this.forward, required this.resolve, required this.close, required this.reopen});

  factory RequestRights.of(AdminRequest r, {required String? me, required bool manage, required bool important}) {
    // At super admin level only request.important.manage moves, resolves or closes it.
    final managesIt = manage && (r.level != 'super_admin' || important);
    final assignee = me != null && r.assignee?.id == me;
    final creator = me != null && r.createdBy?.id == me;
    final going = !r.finished;
    return RequestRights(
      comment: !r.isClosed,
      assign: managesIt && going,
      forward: managesIt && going,
      resolve: (managesIt || assignee) && going,
      close: (managesIt || creator) && !r.isClosed,
      reopen: (managesIt || creator) && r.finished,
    );
  }

  final bool comment;
  final bool assign;
  final bool forward;
  final bool resolve;
  final bool close;
  final bool reopen;

  bool get anyAction => assign || forward || resolve || close || reopen;
}

/// Where a forward sends the request: a queue, or a person.
sealed class ForwardTarget {
  const ForwardTarget();
}

class ForwardToQueue extends ForwardTarget {
  const ForwardToQueue(this.queue);

  /// `area_manager` or `super_admin`.
  final String queue;
}

class ForwardToPerson extends ForwardTarget {
  const ForwardToPerson(this.id, this.name);
  final String id;
  final String name;
}

/// A note the server requires (forward, resolve, reopen: 1–1000 after trimming), or null when it is not valid.
String? requiredRequestNote(String raw) {
  final t = raw.trim();
  return t.isEmpty || t.length > requestNoteMax ? null : t;
}

/// An optional note (assign, close): null when empty.
String? optionalRequestNote(String raw) {
  final t = raw.trim();
  return t.isEmpty ? null : t;
}

/// Of two answers about the same request, the later one (the action's own answer, or a read after it).
AdminRequest newerRequest(AdminRequest a, AdminRequest? b) {
  if (b == null || b.id != a.id) return a;
  if (b.version != a.version) return b.version > a.version ? b : a;
  final at = a.updatedAt, bt = b.updatedAt;
  if (at == null) return b;
  if (bt == null) return a;
  return bt.isAfter(at) ? b : a;
}
