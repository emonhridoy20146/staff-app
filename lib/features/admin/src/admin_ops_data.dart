import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../customers/customers.dart' show AddressChange, applyAddressAnswer;
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_ops_domain.dart';
import 'admin_stats_domain.dart';
import 'admin_targets_domain.dart';

/// Admin phase 2, operations (FR-M-099, ADR-M55): reads and office decisions, online only like phase 1. Every
/// action answers the server's result; nothing is optimistic or queued. A money action (void, resolve) is only
/// sent after a confirmation that names the amount and the customer.

/// What a list of the office screens shows: the rows of the first page (the newest; a phone shows the top of each
/// list and leaves deep history to admin-web).
typedef Rows<T> = List<T>;

String _lang(Ref ref) => ref.watch(languageCodeProvider);

List<Json> _items(Object? page) => [for (final j in ((page as Map?)?['items'] as List?) ?? const []) if (j is Json) j];
/// FR-M-129: every page of a list, up to [maxPages], read as one page. The visits of a day (100 a page), the
/// promises and the inbox (50 a page) used to show the first page only, with no sign that more existed, and the
/// screens counted only those. `nextCursor` stays set when [maxPages] was not enough.
Future<Json> allPages(Future<Json> Function(String? cursor) fetch, {int maxPages = 20}) async {
  final items = <Object?>[];
  String? cursor;
  Json last = const {};
  for (var page = 0; page < maxPages; page++) {
    last = await fetch(cursor);
    items.addAll((last['items'] as List?) ?? const []);
    cursor = last['nextCursor'] as String?;
    if (cursor == null) break;
  }
  return {...last, 'items': items, 'nextCursor': cursor};
}

List<Json> _list(Object? raw) => [for (final j in (raw as List?) ?? const []) if (j is Json) j];

/// Which collections the review shows.
enum CollectionFilter { today, pendingInErp, conflicts }

/// One page of collections (FR-M-123): the rows, whether the server has more than this page, and the server's total
/// of the whole query (`totals`, poisha by method; null from a list without totals, e.g. conflicts).
typedef CollectionsPage = ({Rows<AdminCollection> rows, bool more, int? totalPoisha, StageTotals? stages});

/// The server's `totals` (poisha by method) summed; null when it sent none.
int? totalOfTotals(Object? totals) {
  if (totals is! Map || totals.isEmpty) return null;
  var sum = 0;
  for (final v in totals.values) {
    if (v is num) sum += v.toInt();
  }
  return sum;
}

final adminCollectionsProvider = StreamProvider.autoDispose.family<AdminResult<CollectionsPage>, CollectionFilter>((ref, filter) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  final today = ref.read(clockProvider).businessDate();
  return adminStream<CollectionsPage>(
    ref,
    'collections.$branch.${filter.name}.${filter == CollectionFilter.today ? today : ''}',
    (api, _) => switch (filter) {
      CollectionFilter.today => api.listCollections(branchId: branch, from: today, to: today),
      CollectionFilter.pendingInErp => api.listCollections(branchId: branch, status: 'received'),
      CollectionFilter.conflicts => api.listConflicts(branchId: branch),
    },
    (raw) => (
      rows: [for (final j in _items(raw)) AdminCollection.fromJson(j, lang)],
      more: (raw as Map?)?['nextCursor'] != null,
      totalPoisha: totalOfTotals((raw)?['totals']),
      // 1.98.0 (FR-M-154): the whole filter by ERP stage; null from an older server or a list without it.
      stages: stageTotalsOf((raw)?['totalsByStage']),
    ),
  );
});

typedef CashView = ({Rows<CashPositionRow> positions, Rows<DepositRow> deposits});

final adminCashProvider = StreamProvider.autoDispose<AdminResult<CashView>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  return adminStream<CashView>(
    ref,
    'cash.$branch',
    (api, _) async {
      final positions = api.cashPositions(branchId: branch);
      final deposits = api.listDeposits(branchId: branch, limit: 20);
      // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
      await Future.wait<Object?>([positions, deposits]);
      return {'positions': await positions, 'deposits': await deposits};
    },
    (raw) {
      final m = raw as Json;
      return (
        positions: sortCash([for (final j in _list(m['positions'])) CashPositionRow.fromJson(j)]),
        deposits: [for (final j in _items(m['deposits'])) DepositRow.fromJson(j)],
      );
    },
  );
});

/// One Dhaka day of visits, of one staff member when [userId] is set (FR-M-108, contract 1.81.0).
typedef VisitsAsk = ({String? userId, String date});

final adminVisitsProvider = StreamProvider.autoDispose.family<AdminResult<Rows<AdminVisit>>, VisitsAsk>((ref, ask) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return adminStream<Rows<AdminVisit>>(
    ref,
    'visits.$branch.${ask.userId ?? ''}.${ask.date}',
    (api, _) => allPages((c) => api.listVisits(branchId: branch, userId: ask.userId, date: ask.date, cursor: c)),
    (raw) => [for (final j in _items(raw)) AdminVisit.fromJson(j, lang)],
  );
});

typedef PromisesView = ({Rows<PromiseRow> dueToday, Rows<PromiseRow> brokenNoFollowUp});

/// Promises due today and the broken ones nobody followed up.
final adminPromisesProvider = StreamProvider.autoDispose<AdminResult<PromisesView>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  final today = ref.read(clockProvider).businessDate();
  return adminStream<PromisesView>(
    ref,
    'promises.$branch.$today',
    (api, _) async {
      final due = allPages((c) => api.listPromises(branchId: branch, from: today, to: today, status: 'open', cursor: c));
      final broken = allPages((c) => api.listPromises(branchId: branch, brokenWithoutFollowUp: true, cursor: c));
      // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
      await Future.wait<Object?>([due, broken]);
      return {'due': await due, 'broken': await broken};
    },
    (raw) {
      final m = raw as Json;
      return (
        dueToday: [for (final j in _items(m['due'])) PromiseRow.fromJson(j, lang)],
        brokenNoFollowUp: [for (final j in _items(m['broken'])) PromiseRow.fromJson(j, lang)],
      );
    },
  );
});

/// "Needs attention", open or snoozed (`GET /inbox?status=`), most severe first, each with its context (1.62.0).
final adminInboxProvider = StreamProvider.autoDispose.family<AdminResult<Rows<InboxRow>>, String>((ref, status) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return adminStream<Rows<InboxRow>>(
    ref,
    'inbox.$branch.$status',
    (api, _) => allPages((c) => api.listInbox(branchId: branch, status: status, cursor: c)),
    (raw) => sortInbox([for (final j in _items(raw)) InboxRow.fromJson(j, lang)]),
  );
});

/// Customers who broke promises in the last 30 days (`GET /reports/broken-promises?groupBy=customer`, report.view).
final adminBrokenByCustomerProvider = StreamProvider.autoDispose<AdminResult<BrokenReport>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  final today = ref.read(clockProvider).businessDate();
  final from = shiftDate(today, -29);
  return adminStreamEtag<BrokenReport>(
    ref,
    'broken.$branch.$today',
    (api, etag) => api.getEtag('/reports/broken-promises', query: {'branchId': ?branch, 'from': from, 'to': today, 'groupBy': 'customer'}, ifNoneMatch: etag),
    (raw) => brokenReportOf(raw as Json, lang),
  );
});

/// Search hits for a query of at least two characters (customers and users). Not cached: a search is asked fresh.
final adminSearchProvider = FutureProvider.autoDispose.family<AdminResult<Rows<SearchHit>>, String>((ref, q) async {
  final svc = ref.watch(adminServiceProvider);
  try {
    final hits = [for (final j in await ref.read(fieldApiProvider).search(q.trim(), types: 'customer,user')) SearchHit.fromJson(j)];
    svc.report(null);
    return AdminResult(data: hits, at: ref.read(clockProvider).nowUtc());
  } catch (e) {
    svc.report(e);
    return AdminResult(failure: adminFailureOf(e));
  }
});

final adminPinsProvider = StreamProvider.autoDispose<AdminResult<Rows<PinProposal>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return adminStream<Rows<PinProposal>>(ref, 'pins.$branch', (api, _) => api.locationProposals(branchId: branch), (raw) => [for (final j in _list(raw)) PinProposal.fromJson(j, lang)]);
});

final adminLeaveProvider = StreamProvider.autoDispose<AdminResult<Rows<LeaveRow>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  return adminStream<Rows<LeaveRow>>(ref, 'leave.$branch', (api, _) => api.leaveRequests(branchId: branch), (raw) => [for (final j in _list(raw)) LeaveRow.fromJson(j)]);
});

final adminTagReviewProvider = StreamProvider.autoDispose<AdminResult<Rows<TagReview>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return adminStream<Rows<TagReview>>(ref, 'tags.$branch', (api, _) => api.tagReviewQueue(branchId: branch), (raw) => [for (final j in _list(raw)) TagReview.fromJson(j, lang)]);
});

/// Staff requests to change or remove a customer's secondary address, waiting (contract 1.65.0, FR-M-101).
final adminAddressRequestsProvider = StreamProvider.autoDispose<AdminResult<Rows<AddressChange>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  return adminStream<Rows<AddressChange>>(ref, 'address-requests.$branch', (api, _) => api.addressRequests(branchId: branch), AddressChange.listOf);
});

typedef DevicesView = ({Rows<DeviceRow> pending, Map<String, String> names});

/// Phones waiting for approval, with their owners' names.
final adminDevicesProvider = StreamProvider.autoDispose<AdminResult<DevicesView>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  final svc = ref.watch(adminServiceProvider);
  return adminStream<DevicesView>(
    ref,
    'devices.$branch',
    (api, _) async {
      final names = svc.userNamesRaw(branchId: branch);
      final devices = api.devices(branchId: branch);
      await Future.wait<Object?>([names, devices]);
      return {'devices': await devices, 'names': await names};
    },
    (raw) {
      final m = raw as Json;
      final all = [for (final j in _list(m['devices'])) DeviceRow.fromJson(j)];
      return (
        pending: [for (final d in all) if (d.pending) d],
        names: {for (final e in ((m['names'] as Map?) ?? const {}).entries) '${e.key}': userName({'name': e.value, 'id': e.key}, lang)},
      );
    },
  );
});

/// The staff list, filtered on the phone by name, phone or code. Without a picked branch, the known branches are
/// fetched in parallel and the progress is shown ("লোড হচ্ছে 3/7").
final adminStaffProvider = StreamProvider.autoDispose<AdminResult<Rows<StaffUser>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  final branches = ref.watch(adminKnownBranchesProvider);
  return adminStream<Rows<StaffUser>>(
    ref,
    'staff.$branch',
    (api, p) => fetchUsersRaw(api, branchId: branch, branches: branches, progress: p),
    (raw) => [for (final u in ((raw as Map?) ?? const {}).values) if (u is Json) StaffUser.fromJson(u, lang)]..sort((a, b) => a.name.compareTo(b.name)),
  );
});

List<StaffUser> filterStaff(List<StaffUser> all, String q) {
  final t = q.trim().toLowerCase();
  if (t.isEmpty) return all;
  return [for (final u in all) if (u.name.toLowerCase().contains(t) || (u.phone ?? '').contains(t) || (u.employeeCode ?? '').toLowerCase().contains(t)) u];
}

/// One staff member: the user, and (when the keys allow) the phone's health and devices.
typedef StaffDetail = ({StaffUser user, DeviceHealthInfo? health, Rows<DeviceRow> devices});

final adminStaffDetailProvider = StreamProvider.autoDispose.family<AdminResult<StaffDetail>, String>((ref, id) {
  final lang = _lang(ref);
  final access = ref.watch(accessProvider);
  final canHealth = access.can(Perm.attendanceView);
  final canDevices = access.can(Perm.deviceManage);
  return adminStream<StaffDetail>(
    ref,
    'staff.$id.$canHealth.$canDevices',
    (api, p) async {
      // Optional parts: a refusal there leaves the part out, never the screen.
      Future<Object?> soft(bool allowed, Future<Object?> Function() f) async {
        if (!allowed) return null;
        try {
          return await f();
        } on ApiException catch (e) {
          if (e.isOffline) rethrow; // a 5xx or timeout (e.g. 503 ERP_UNAVAILABLE) leaves only this part out
          return null;
        }
      }

      final user = api.getUser(id);
      final health = soft(canHealth, () => api.userDeviceHealth(id));
      final devices = soft(canDevices, () => api.devices(userId: id));
      // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
      await Future.wait<Object?>([user, health, devices]);
      return {'user': await user, 'health': await health, 'devices': await devices};
    },
    (raw) {
      final m = raw as Json;
      return (
        user: StaffUser.fromJson(m['user'] as Json, lang),
        health: switch (m['health']) { final Json h => DeviceHealthInfo.fromJson(h), _ => null },
        devices: [for (final j in _list(m['devices'])) DeviceRow.fromJson(j)],
      );
    },
  );
});

final adminTargetsProvider = StreamProvider.autoDispose.family<AdminResult<Rows<TargetRow>>, String>((ref, date) {
  final branch = ref.watch(adminBranchProvider);
  return adminStream<Rows<TargetRow>>(
    ref,
    'targets.$branch.$date',
    (api, _) => api.branchTargets(branchId: branch, date: date),
    (raw) => [for (final t in _items(raw)) TargetRow.fromJson(t)]..sort((a, b) => a.name.compareTo(b.name)),
  );
});

/// The monthly ERP targets and achievement of everyone in scope, with the field month (`GET /hr/performance`).
final adminTeamPerfProvider = StreamProvider.autoDispose.family<AdminResult<TeamPerf>, String>((ref, month) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return adminStreamEtag<TeamPerf>(
    ref,
    'teamperf.$branch.$month',
    (api, etag) => api.getEtag('/hr/performance', query: {'branchId': ?branch, 'month': month}, ifNoneMatch: etag),
    (raw) => TeamPerf.fromJson(raw as Json, lang),
  );
});

typedef StatsAsk = ({StatsPeriod period, String date});

/// Everyone's work in a day or a month (`GET /reports/staff-activity`, report.view): one call gives the person's
/// figures and where they stand.
final adminStaffActivityProvider = StreamProvider.autoDispose.family<AdminResult<StaffActivityReport>, StatsAsk>((ref, ask) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return adminStreamEtag<StaffActivityReport>(
    ref,
    'activity.$branch.${ask.period.name}.${ask.date}',
    (api, etag) => api.getEtag('/reports/staff-activity', query: {'branchId': ?branch, 'period': ask.period.name, 'date': ask.date}, ifNoneMatch: etag),
    (raw) => StaffActivityReport.fromJson(raw as Json, lang),
  );
});

typedef StatsItemsAsk = ({String userId, StatsPeriod period, String date, StatsKind kind});

/// The rows behind one counter (`GET /reports/staff-activity/items`), first page.
final adminStatsItemsProvider = StreamProvider.autoDispose.family<AdminResult<List<StatsItem>>, StatsItemsAsk>((ref, ask) {
  final lang = _lang(ref);
  return adminStream<List<StatsItem>>(
    ref,
    'activity.items.${ask.userId}.${ask.period.name}.${ask.date}.${statsKindKey(ask.kind)}',
    (api, _) => api.staffActivityItems(userId: ask.userId, period: ask.period.name, date: ask.date, kind: statsKindKey(ask.kind)),
    (raw) => [for (final j in _items(raw)) StatsItem.fromJson(j, lang)],
  );
});

/// The office decisions of phase 2. Each returns null when the server accepted it, else why not. Never throws.
class AdminOpsService {
  AdminOpsService(this._ref);
  final Ref _ref;
  FieldApi get _api => _ref.read(fieldApiProvider);

  Future<AdminFailure?> _run(Future<void> Function(FieldApi api) f) async {
    final svc = _ref.read(adminServiceProvider);
    try {
      await f(_api);
      svc.report(null);
      return null;
    } catch (e) {
      svc.report(e);
      return adminFailureOf(e);
    }
  }

  /// A new idempotency key for one resolve decision: made when the admin opens the decision, reused on its retries.
  String newDecisionKey() => const Uuid().v7();

  Future<AdminFailure?> voidCollection(String id, String reason) => _run((api) => api.voidCollection(id, reason: reason.trim()));

  Future<AdminFailure?> resolveCollection(String id, ResolveAction action, String reason, {required String key}) =>
      _run((api) => api.resolveCollection(id, action: resolveActionKey(action), reason: reason.trim(), idempotencyKey: key));

  /// Sets (or with both null removes) one person's monthly ERP target (`PUT /hr/targets`, target.manage). Answers
  /// the person's result (`saved`, `not_linked`, `not_found`) or why the call failed. Not optimistic.
  Future<(String?, AdminFailure?)> setMonthlyTarget({required String month, required String userId, int? salesPoisha, int? collectionPoisha, String? notes}) async {
    final svc = _ref.read(adminServiceProvider);
    try {
      final answer = await _api.hrSetTargets(month: month, items: [targetItem(userId, salesPoisha: salesPoisha, collectionPoisha: collectionPoisha, notes: notes)]);
      svc.report(null);
      return (targetResultOf(answer, userId) ?? 'saved', null);
    } catch (e) {
      svc.report(e);
      return (null, adminFailureOf(e));
    }
  }

  Future<AdminFailure?> resolveInbox(String id) => _run((api) => api.resolveInbox(id));

  Future<AdminFailure?> snoozeInbox(String id, DateTime until) => _run((api) => api.snoozeInbox(id, until));

  Future<AdminFailure?> decidePin(String id, {required bool approve, String? reason}) => _run((api) => api.decideLocationProposal(id, approve: approve, reason: reason?.trim()));

  Future<AdminFailure?> decideLeave(String id, {required bool approve, String? reason}) => _run((api) => api.decideLeave(id, approve: approve, reason: reason?.trim()));

  Future<AdminFailure?> decideTag(String eventId, {required bool approve, String? reason}) => _run((api) => api.decideTagReview(eventId, approve: approve, reason: reason?.trim()));

  Future<AdminFailure?> approveDevice(String id) => _run((api) => api.approveDevice(id));

  /// Approves or rejects a secondary-address request (1.65.0); the customer on this phone takes the answer.
  Future<AdminFailure?> decideAddress(AddressChange r, {required bool approve, String? reason}) => _run((api) async {
        final answer = approve ? await api.approveAddressRequest(r.id) : await api.rejectAddressRequest(r.id, reason: reason!.trim());
        await applyAddressAnswer(_ref.read(databaseProvider), r.customerId, answer);
      });
}

final adminOpsServiceProvider = Provider<AdminOpsService>(AdminOpsService.new);
