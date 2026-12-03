import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../auth/auth.dart';
import '../../customers/customers.dart' show selectedBranchIdProvider;
import 'admin_domain.dart';

/// Admin in the app (FR-M-098, ADR-M55). Every read and action here is **online only** (an ADR-M08 exception:
/// the office works on the server's live figures, and an office decision must not wait in a queue). Nothing is
/// written to the local database or the outbox; the last good answer of each screen is kept in memory while the
/// app runs, so a lost network shows it with its time and an "offline" line instead of an empty screen.

/// The office keys that open the Admin tab (any one is enough). Checked from the server snapshot, never a role
/// name (CLAUDE.md §2.8); the server re-checks every call.
const adminKeys = [
  Perm.reportView, Perm.locationView, Perm.attendanceView, Perm.attendanceOverride, //
  // Phase 2 (FR-M-099): office-only keys; keys field staff also hold (collection.view, cash.view, promise.view,
  // customer.view) never open the tab on their own.
  Perm.userView, Perm.inboxView, Perm.collectionVoid, Perm.collectionResolve, Perm.tagApprove, Perm.deviceManage,
  Perm.targetView, Perm.attendanceManage,
  // Phase 3 (FR-M-100).
  Perm.payrollView, Perm.settingsManage, Perm.notificationBroadcast, Perm.auditView, Perm.userManage,
  Perm.erpSync,
];

/// Whether the Admin tab and its Me entry exist for this user.
final adminVisibleProvider = Provider<bool>((ref) {
  final a = ref.watch(accessProvider);
  return adminKeys.any(a.can);
});

/// Whether the server can be reached, as the admin screens last learned it: the latest of the last admin call (a
/// success, a 4xx or a 5xx all mean reachable; only a missing connection means not) and a change of the sync
/// engine's state (no network on the phone, network back). Mobile data that is slow or a server that fails is
/// therefore never shown as "no internet" (owner report 2026-12-03).
class AdminReachability extends Notifier<bool> {
  @override
  bool build() {
    ref.listen(syncStatusProvider, (prev, next) {
      final now = next.value?.online;
      if (now != null && now != prev?.value?.online) state = now;
    });
    return ref.read(syncEngineProvider).current.online;
  }

  /// One admin call ended; [error] is what it threw (null = it worked).
  void report(Object? error) {
    final offline = error is ApiException && error.isOffline;
    if (state == offline) state = !offline;
  }
}

final adminReachabilityProvider = NotifierProvider<AdminReachability, bool>(AdminReachability.new);

/// The reads and actions of the admin screens. Rebuilt (and its memory cleared) when another user signs in.
class AdminService {
  AdminService(this._ref);
  final Ref _ref;
  final _memory = <String, (Object, DateTime)>{};

  FieldApi get _api => _ref.read(fieldApiProvider);
  DateTime _now() => _ref.read(clockProvider).nowUtc();

  /// Tells [adminReachabilityProvider] how a call went.
  void report(Object? error) => _ref.read(adminReachabilityProvider.notifier).report(error);

  /// Runs [fetch]; on success remembers the answer under [key]; on failure answers the remembered one with why.
  /// Never throws.
  Future<AdminResult<T>> read<T extends Object>(String key, Future<T> Function(FieldApi api) fetch) async {
    try {
      final data = await fetch(_api);
      final at = _now();
      _memory[key] = (data, at);
      report(null);
      return AdminResult(data: data, at: at);
    } catch (e) {
      report(e);
      final failure = adminFailureOf(e);
      final kept = _memory[key];
      // A 403 means the user lost the key: the remembered answer is not shown any more.
      if (kept == null || failure.error == AdminError.forbidden) return AdminResult(failure: failure);
      return AdminResult(data: kept.$1 as T, at: kept.$2, failure: failure);
    }
  }

  /// userId → name of every user in scope (`listUsers`, user.view), up to 10 pages; an empty map without the key
  /// or on failure (the board then shows ids).
  Future<Map<String, String>> userNames({String? branchId}) async {
    if (!_ref.read(accessProvider).can(Perm.userView)) return const {};
    final lang = _ref.read(languageCodeProvider);
    final key = 'names.$branchId.$lang';
    final r = await read<Map<String, String>>(key, (api) async {
      final out = <String, String>{};
      String? cursor;
      for (var page = 0; page < 10; page++) {
        final p = await api.listUsers(branchId: branchId, cursor: cursor);
        for (final u in (p['items'] as List?) ?? const []) {
          if (u is Json && u['id'] is String) out[u['id'] as String] = userName(u, lang);
        }
        cursor = p['nextCursor'] as String?;
        if (cursor == null) break;
      }
      return out;
    });
    return r.data ?? const {};
  }

  /// Sets (or with [OverrideStatus.auto] removes) the override of one day (FR-ATT-017). Not optimistic: the
  /// screen shows the server's day only after it answered.
  Future<(AdminDay?, AdminFailure?)> overrideDay({required String userId, required String date, required OverrideStatus status, required String reason}) async {
    try {
      final j = await _api.overrideAttendanceDay(userId: userId, date: date, status: overrideStatusKey(status), reason: reason.trim());
      report(null);
      return (AdminDay.fromJson(j), null);
    } catch (e) {
      report(e);
      return (null, adminFailureOf(e));
    }
  }
}

final adminServiceProvider = Provider<AdminService>((ref) {
  ref.watch(sessionProvider.select((s) => s.user?.id));
  return AdminService(ref);
});

/// The branch picked in the top bar (null = all in scope).
final adminBranchProvider = Provider<String?>((ref) => ref.watch(selectedBranchIdProvider));

// ── Monitoring (phase 1) ─────────────────────────────────────────────────────

/// The dashboard figures of today for the picked branch.
final adminDashboardProvider = FutureProvider.autoDispose<AdminResult<DashboardKpis>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final svc = ref.watch(adminServiceProvider);
  return svc.read('dashboard.$branch', (api) async => DashboardKpis.fromJson(await api.dashboardOverview(branchId: branch)));
});

/// The live staff screen: last positions (location.view) and tracking health (location.view or attendance.view).
typedef LiveStaff = ({List<StaffLocation> locations, List<TrackingRow> tracking});

final adminLiveProvider = FutureProvider.autoDispose<AdminResult<LiveStaff>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final access = ref.watch(accessProvider);
  final svc = ref.watch(adminServiceProvider);
  return svc.read<LiveStaff>('live.$branch', (api) async {
    final canMap = access.can(Perm.locationView);
    final locations = canMap ? api.latestLocations(branchId: branch) : Future.value(const <Json>[]);
    final tracking = api.trackingStatus(branchId: branch);
    // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
    await Future.wait<Object?>([locations, tracking]);
    return (
      locations: [for (final j in await locations) StaffLocation.fromJson(j)],
      tracking: sortTracking([for (final j in await tracking) TrackingRow.fromJson(j)]),
    );
  });
});

/// The attendance board of one Dhaka date: every day in scope with the staff names.
typedef Board = ({List<AdminDay> days, Map<String, String> names});

final adminBoardProvider = FutureProvider.autoDispose.family<AdminResult<Board>, String>((ref, date) async {
  final branch = ref.watch(adminBranchProvider);
  final svc = ref.watch(adminServiceProvider);
  final names = svc.userNames(branchId: branch);
  return svc.read<Board>('board.$branch.$date', (api) async {
    final days = [for (final j in await api.attendanceDays(from: date, to: date, branchId: branch)) AdminDay.fromJson(j)];
    return (days: days, names: await names);
  });
});

/// One staff member's day, for the day screen and the override.
typedef DayAsk = ({String userId, String date});

final adminDayProvider = FutureProvider.autoDispose.family<AdminResult<AdminDay>, DayAsk>((ref, ask) {
  final svc = ref.watch(adminServiceProvider);
  return svc.read<AdminDay>('day.${ask.userId}.${ask.date}', (api) async {
    final days = await api.attendanceDays(from: ask.date, to: ask.date, userId: ask.userId);
    final j = days.where((d) => d['userId'] == ask.userId).firstOrNull;
    // No row: the server has no day for this person yet (not started); the override still applies to it.
    return j == null ? AdminDay(userId: ask.userId, date: ask.date, status: 'not_started') : AdminDay.fromJson(j);
  });
});
