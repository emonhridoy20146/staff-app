import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_ops_domain.dart';

/// Admin phase 2, operations (FR-M-099, ADR-M55): reads and office decisions, online only like phase 1. Every
/// action answers the server's result; nothing is optimistic or queued. A money action (void, resolve) is only
/// sent after a confirmation that names the amount and the customer.

/// What a list of the office screens shows: the rows of the first page (the newest; a phone shows the top of each
/// list and leaves deep history to admin-web).
typedef Rows<T> = List<T>;

String _lang(Ref ref) => ref.watch(languageCodeProvider);

/// Which collections the review shows.
enum CollectionFilter { today, pendingInErp, conflicts }

final adminCollectionsProvider = FutureProvider.autoDispose.family<AdminResult<Rows<AdminCollection>>, CollectionFilter>((ref, filter) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  final today = ref.read(clockProvider).businessDate();
  return ref.watch(adminServiceProvider).read<Rows<AdminCollection>>('collections.$branch.${filter.name}.$lang', (api) async {
    final Json page = switch (filter) {
      CollectionFilter.today => await api.listCollections(branchId: branch, from: today, to: today),
      CollectionFilter.pendingInErp => await api.listCollections(branchId: branch, status: 'received'),
      CollectionFilter.conflicts => await api.listConflicts(branchId: branch),
    };
    return [for (final j in (page['items'] as List?) ?? const []) if (j is Json) AdminCollection.fromJson(j, lang)];
  });
});

final adminCashProvider = FutureProvider.autoDispose<AdminResult<({Rows<CashPositionRow> positions, Rows<DepositRow> deposits})>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  return ref.watch(adminServiceProvider).read('cash.$branch', (api) async {
    final positions = api.cashPositions(branchId: branch);
    final deposits = api.listDeposits(branchId: branch, limit: 20);
    // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
    await Future.wait<Object?>([positions, deposits]);
    return (
      positions: sortCash([for (final j in await positions) CashPositionRow.fromJson(j)]),
      deposits: [for (final j in ((await deposits)['items'] as List?) ?? const []) if (j is Json) DepositRow.fromJson(j)],
    );
  });
});

/// Promises due today and the broken ones nobody followed up.
final adminPromisesProvider = FutureProvider.autoDispose<AdminResult<({Rows<PromiseRow> dueToday, Rows<PromiseRow> brokenNoFollowUp})>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  final today = ref.read(clockProvider).businessDate();
  return ref.watch(adminServiceProvider).read('promises.$branch.$lang', (api) async {
    final due = api.listPromises(branchId: branch, from: today, to: today, status: 'open');
    final broken = api.listPromises(branchId: branch, brokenWithoutFollowUp: true);
    // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
    await Future.wait<Object?>([due, broken]);
    List<PromiseRow> rows(Json p) => [for (final j in (p['items'] as List?) ?? const []) if (j is Json) PromiseRow.fromJson(j, lang)];
    return (dueToday: rows(await due), brokenNoFollowUp: rows(await broken));
  });
});

final adminInboxProvider = FutureProvider.autoDispose<AdminResult<Rows<InboxRow>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return ref.watch(adminServiceProvider).read('inbox.$branch.$lang', (api) async {
    final p = await api.listInbox(branchId: branch);
    return sortInbox([for (final j in (p['items'] as List?) ?? const []) if (j is Json) InboxRow.fromJson(j, lang)]);
  });
});

/// Search hits for a query of at least two characters (customers and users).
final adminSearchProvider = FutureProvider.autoDispose.family<AdminResult<Rows<SearchHit>>, String>((ref, q) {
  return ref.watch(adminServiceProvider).read('search.$q', (api) async => [for (final j in await api.search(q.trim(), types: 'customer,user')) SearchHit.fromJson(j)]);
});

final adminPinsProvider = FutureProvider.autoDispose<AdminResult<Rows<PinProposal>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return ref.watch(adminServiceProvider).read('pins.$branch.$lang', (api) async => [for (final j in await api.locationProposals(branchId: branch)) PinProposal.fromJson(j, lang)]);
});

final adminLeaveProvider = FutureProvider.autoDispose<AdminResult<Rows<LeaveRow>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  return ref.watch(adminServiceProvider).read('leave.$branch', (api) async => [for (final j in await api.leaveRequests(branchId: branch)) LeaveRow.fromJson(j)]);
});

final adminTagReviewProvider = FutureProvider.autoDispose<AdminResult<Rows<TagReview>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return ref.watch(adminServiceProvider).read('tags.$branch.$lang', (api) async => [for (final j in await api.tagReviewQueue(branchId: branch)) TagReview.fromJson(j, lang)]);
});

/// Phones waiting for approval, with their owners' names.
final adminDevicesProvider = FutureProvider.autoDispose<AdminResult<({Rows<DeviceRow> pending, Map<String, String> names})>>((ref) async {
  final branch = ref.watch(adminBranchProvider);
  final svc = ref.watch(adminServiceProvider);
  final names = svc.userNames(branchId: branch);
  return svc.read('devices.$branch', (api) async {
    final all = [for (final j in await api.devices(branchId: branch)) DeviceRow.fromJson(j)];
    return (pending: [for (final d in all) if (d.pending) d], names: await names);
  });
});

/// The staff list, filtered on the phone by name, phone or code.
final adminStaffProvider = FutureProvider.autoDispose<AdminResult<Rows<StaffUser>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return ref.watch(adminServiceProvider).read('staff.$branch.$lang', (api) async {
    final out = <StaffUser>[];
    String? cursor;
    for (var page = 0; page < 10; page++) {
      final p = await api.listUsers(branchId: branch, cursor: cursor);
      out.addAll([for (final j in (p['items'] as List?) ?? const []) if (j is Json) StaffUser.fromJson(j, lang)]);
      cursor = p['nextCursor'] as String?;
      if (cursor == null) break;
    }
    return out..sort((a, b) => a.name.compareTo(b.name));
  });
});

List<StaffUser> filterStaff(List<StaffUser> all, String q) {
  final t = q.trim().toLowerCase();
  if (t.isEmpty) return all;
  return [for (final u in all) if (u.name.toLowerCase().contains(t) || (u.phone ?? '').contains(t) || (u.employeeCode ?? '').toLowerCase().contains(t)) u];
}

/// One staff member: the user, and (when the keys allow) the phone's health and devices.
typedef StaffDetail = ({StaffUser user, DeviceHealthInfo? health, Rows<DeviceRow> devices});

final adminStaffDetailProvider = FutureProvider.autoDispose.family<AdminResult<StaffDetail>, String>((ref, id) {
  final lang = _lang(ref);
  final access = ref.watch(accessProvider);
  return ref.watch(adminServiceProvider).read('staff.$id.$lang', (api) async {
    final user = api.getUser(id);
    // Optional parts: a refusal there leaves the part out, never the screen.
    Future<T?> soft<T>(bool allowed, Future<T> Function() f) async {
      if (!allowed) return null;
      try {
        return await f();
      } on ApiException catch (e) {
        if (e.isOffline) rethrow; // a 5xx or timeout (e.g. 503 ERP_UNAVAILABLE) leaves only this part out
        return null;
      }
    }

    final health = soft(access.can(Perm.attendanceView), () => api.userDeviceHealth(id));
    final devices = soft(access.can(Perm.deviceManage), () => api.devices(userId: id));
    // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
    await Future.wait<Object?>([user, health, devices]);
    return (
      user: StaffUser.fromJson(await user, lang),
      health: switch (await health) { final Json h => DeviceHealthInfo.fromJson(h), _ => null },
      devices: [for (final j in (await devices) ?? const <Json>[]) DeviceRow.fromJson(j)],
    );
  });
});

final adminTargetsProvider = FutureProvider.autoDispose.family<AdminResult<Rows<TargetRow>>, String>((ref, date) {
  final branch = ref.watch(adminBranchProvider);
  return ref.watch(adminServiceProvider).read('targets.$branch.$date', (api) async {
    final j = await api.branchTargets(branchId: branch, date: date);
    return [for (final t in (j['items'] as List?) ?? const []) if (t is Json) TargetRow.fromJson(t)]..sort((a, b) => a.name.compareTo(b.name));
  });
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

  Future<AdminFailure?> resolveInbox(String id) => _run((api) => api.resolveInbox(id));

  Future<AdminFailure?> decidePin(String id, {required bool approve, String? reason}) => _run((api) => api.decideLocationProposal(id, approve: approve, reason: reason?.trim()));

  Future<AdminFailure?> decideLeave(String id, {required bool approve, String? reason}) => _run((api) => api.decideLeave(id, approve: approve, reason: reason?.trim()));

  Future<AdminFailure?> decideTag(String eventId, {required bool approve, String? reason}) => _run((api) => api.decideTagReview(eventId, approve: approve, reason: reason?.trim()));

  Future<AdminFailure?> approveDevice(String id) => _run((api) => api.approveDevice(id));
}

final adminOpsServiceProvider = Provider<AdminOpsService>(AdminOpsService.new);
