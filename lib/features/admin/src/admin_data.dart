import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../auth/auth.dart';
import '../../customers/customers.dart' show selectedBranchIdProvider, branchListProvider, allCustomersProvider;
import 'admin_domain.dart';
import 'admin_month_domain.dart';

/// Admin in the app (FR-M-098, ADR-M55). Every read and action here is **online only** (an ADR-M08 exception:
/// the office works on the server's live figures, and an office decision must not wait in a queue); nothing is
/// queued. Amended 2026-12-03: each screen's last answer (the server's raw JSON) is kept in the `admin_cache`
/// table for the signed-in user, so a screen opens at once with "as of <time>" and asks the server again in the
/// background (stale-while-revalidate). The cache holds read-only server copies only, never outbox, collection or
/// media data, and `wipeAll` empties it on sign-out and when another user signs in.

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
  // 1.65.0 (FR-M-101): approvers of secondary-address requests (SA/AM/BM).
  Perm.customerAddressApprove,
  // 1.20.0 (FR-M-135): an office user who only sees or gives tasks.
  Perm.taskView,
  // 1.48.0 (FR-M-136): an office user who sees and works staff requests.
  Perm.requestView,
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

/// Reports how far a fetch made of several requests has got.
typedef AdminProgressSink = void Function(int done, int total);

/// One admin fetch: the server's raw JSON (a map or list, or a map of several answers), reported as it goes.
typedef AdminFetch = Future<Object?> Function(FieldApi api, AdminProgressSink progress);

/// The reads and actions of the admin screens. Rebuilt when another user signs in.
class AdminService {
  AdminService(this._ref);
  final Ref _ref;

  FieldApi get _api => _ref.read(fieldApiProvider);
  DateTime _now() => _ref.read(clockProvider).nowUtc();
  String? get _userId => _ref.read(sessionProvider).user?.id;

  /// Tells [adminReachabilityProvider] how a call went.
  void report(Object? error) => _ref.read(adminReachabilityProvider.notifier).report(error);

  /// The ETag the server sent with the cached answer of [key], if any.
  Future<String?> cachedEtag(String key) async {
    final user = _userId;
    if (user == null) return null;
    try {
      return (await _ref.read(databaseProvider).adminCacheGet(user, key))?.etag;
    } catch (_) {
      return null;
    }
  }

  Future<(Object?, DateTime)?> _cached(String key) async {
    final user = _userId;
    if (user == null) return null;
    try {
      final row = await _ref.read(databaseProvider).adminCacheGet(user, key);
      return row == null ? null : (jsonDecode(row.json) as Object?, row.fetchedAt.toUtc());
    } catch (_) {
      return null; // an unreadable row is treated as nothing cached
    }
  }

  Future<void> _store(String key, Object? raw, DateTime at, {String? etag}) async {
    final user = _userId;
    if (user == null) return;
    await _ref.read(databaseProvider).adminCachePut(user, key, jsonEncode(raw), at, etag: etag);
  }

  /// The cached answer of [key], parsed, or null.
  Future<AdminResult<T>?> cachedResult<T extends Object>(String key, T Function(Object? raw) parse) async {
    final c = await _cached(key);
    if (c == null) return null;
    try {
      return AdminResult(data: parse(c.$1), at: c.$2);
    } catch (_) {
      return null;
    }
  }

  /// Fetches [key] from the server and stores its raw answer; on failure answers the cached one with why. A 403
  /// drops the cached answer (the user lost the key). Never throws.
  Future<AdminResult<T>> read<T extends Object>(String key, AdminFetch fetch, T Function(Object? raw) parse, {AdminProgressSink? progress}) async {
    try {
      var raw = await fetch(_api, progress ?? (_, _) {});
      String? etag;
      if (raw is EtagAnswer) {
        // Owner request 2026-12-03 (contract 1.63.0): 304 = the cached answer is still the server's.
        etag = raw.etag;
        if (raw.notModified) {
          final kept = await _cached(key);
          if (kept == null) throw StateError('304 without a cached answer');
          raw = kept.$1;
        } else {
          raw = raw.data;
        }
      }
      final at = _now();
      final data = parse(raw);
      await _store(key, raw, at, etag: etag);
      report(null);
      return AdminResult(data: data, at: at);
    } catch (e) {
      report(e);
      final failure = adminFailureOf(e);
      if (failure.error == AdminError.forbidden) {
        final user = _userId;
        if (user != null) await _ref.read(databaseProvider).adminCacheDrop(user, key);
        return AdminResult(failure: failure);
      }
      final kept = await cachedResult(key, parse);
      return AdminResult(data: kept?.data, at: kept?.at, failure: failure);
    }
  }

  /// Stale-while-revalidate: the cached answer at once (marked refreshing), progress while the fetch runs, then
  /// the server's answer (or the cached one with why it failed).
  Stream<AdminResult<T>> watch<T extends Object>(String key, AdminFetch fetch, T Function(Object? raw) parse) {
    final out = StreamController<AdminResult<T>>();
    Future<void> run() async {
      final cached = await cachedResult(key, parse);
      if (out.isClosed) return;
      out.add(AdminResult(data: cached?.data, at: cached?.at, refreshing: true));
      final result = await read(key, fetch, parse, progress: (done, total) {
        if (!out.isClosed) out.add(AdminResult(data: cached?.data, at: cached?.at, refreshing: true, progress: AdminProgress(done, total)));
      });
      if (!out.isClosed) out.add(result);
      await out.close();
    }

    unawaited(run());
    return out.stream;
  }

  /// userId → name (raw `I18nText`) of every user in scope (`listUsers`, user.view). Without a picked branch, the
  /// branches the phone knows are fetched in parallel (each paged), so a large organisation loads in one round
  /// trip per page instead of one long chain. Empty without the key or on failure (the board then shows ids).
  Future<Map<String, Object?>> userNamesRaw({String? branchId, AdminProgressSink? progress}) async {
    if (!_ref.read(accessProvider).can(Perm.userView)) return const {};
    final r = await read<Map<String, Object?>>(
      'names.$branchId',
      (api, p) => fetchUsersRaw(api, branchId: branchId, branches: _ref.read(adminKnownBranchesProvider), progress: progress ?? p),
      (raw) => {for (final e in ((raw as Map?) ?? const {}).entries) '${e.key}': (e.value as Map?)?['name']},
    );
    return r.data ?? const {};
  }

  /// The staff directory (contract 1.61.0 `GET /users/directory`, user.view), kept in `admin_cache` per user: the
  /// kept rows at once, then only the users changed since the last answer's `serverTime`, merged by id. Without
  /// the key, or before anything was ever fetched and the call fails, it is empty (labels then show the name as
  /// sent). Never throws.
  Stream<Map<String, StaffDirEntry>> directory() async* {
    const key = 'directory';
    Map<String, StaffDirEntry> parse(Map<String, Json> rows) => {for (final e in rows.entries) e.key: StaffDirEntry.fromJson(e.value)};
    if (!_ref.read(accessProvider).can(Perm.userView)) {
      yield const {};
      return;
    }
    final kept = await _cached(key);
    var rows = <String, Json>{};
    String? since;
    if (kept?.$1 case final Json m) {
      rows = {for (final e in ((m['rows'] as Map?) ?? const {}).entries) if (e.value is Json) '${e.key}': e.value as Json};
      since = m['serverTime'] as String?;
      yield parse(rows);
    }
    try {
      final answer = await _api.userDirectory(since: since);
      rows = mergeDirectory(rows, answer);
      await _store(key, {'rows': rows, 'serverTime': answer['serverTime']}, _now());
      report(null);
      yield parse(rows);
    } catch (e) {
      report(e);
      if (adminFailureOf(e).error == AdminError.forbidden) {
        final user = _userId;
        if (user != null) await _ref.read(databaseProvider).adminCacheDrop(user, key);
        yield const {};
      } else if (kept == null) {
        yield const {};
      }
    }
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

/// Every user in scope, keyed by id (raw `User` JSON). With [branchId] null and more than one known branch, each
/// branch is paged in parallel and the answers are merged (a user of two branches appears once). [progress]
/// counts branches (or pages, for one branch).
Future<Map<String, Object?>> fetchUsersRaw(FieldApi api, {String? branchId, List<String> branches = const [], AdminProgressSink? progress}) async {
  Future<List<Json>> pages(String? branch, {void Function(int page)? onPage}) async {
    final out = <Json>[];
    String? cursor;
    for (var page = 0; page < 20; page++) {
      final p = await api.listUsers(branchId: branch, cursor: cursor);
      out.addAll([for (final u in (p['items'] as List?) ?? const []) if (u is Json) u]);
      onPage?.call(page + 1);
      cursor = p['nextCursor'] as String?;
      if (cursor == null) break;
    }
    return out;
  }

  final List<List<Json>> parts;
  if (branchId == null && branches.length > 1) {
    var done = 0;
    progress?.call(0, branches.length);
    final futures = [
      for (final b in branches)
        pages(b).then((v) {
          progress?.call(++done, branches.length);
          return v;
        }),
    ];
    parts = await Future.wait(futures);
  } else {
    parts = [await pages(branchId, onPage: (n) => progress?.call(n, n + 1))];
  }
  return {
    for (final part in parts)
      for (final u in part)
        if (u['id'] is String) u['id'] as String: u,
  };
}

final adminServiceProvider = Provider<AdminService>((ref) {
  ref.watch(sessionProvider.select((s) => s.user?.id));
  return AdminService(ref);
});

/// The staff directory by user id (cached; see [AdminService.directory]). Lives until sign-out or user switch.
final adminDirectoryProvider = StreamProvider<Map<String, StaffDirEntry>>((ref) {
  ref.watch(accessProvider.select((a) => a.can(Perm.userView)));
  return ref.watch(adminServiceProvider).directory();
});

/// Labels a staff member everywhere in Admin: "Karim · B-03" (owner request 2026-12-03). [name] and [code] are what
/// the row itself sent, used when the directory does not know the person (or the user lacks `user.view`).
typedef StaffLabeler = String Function(String? userId, String? name, {String? code});

final adminStaffLabelProvider = Provider<StaffLabeler>((ref) {
  final dir = ref.watch(adminDirectoryProvider).value ?? const <String, StaffDirEntry>{};
  final lang = ref.watch(languageCodeProvider);
  return (id, name, {code}) => staffLabel(id == null ? null : dir[id], name, code: code, lang: lang, id: id);
});

/// The branch picked in the top bar (null = all in scope).
final adminBranchProvider = Provider<String?>((ref) => ref.watch(selectedBranchIdProvider));

/// The branches the phone knows (from the synced customers): the units the staff list is fetched by in parallel.
final adminKnownBranchesProvider = Provider<List<String>>((ref) => ref.watch(branchListProvider).keys.toList()..sort());

/// How long an admin answer stays after its screen closes (owner request 2026-12-03, ~60 s).
final adminKeepAliveProvider = Provider<Duration>((ref) => const Duration(seconds: 60));

/// Keeps an admin answer for [adminKeepAliveProvider] after its screen closes, so going back and forth does not
/// ask the server again.
void keepAdminAlive(Ref ref) {
  final d = ref.read(adminKeepAliveProvider);
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() => timer = Timer(d, link.close));
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
}

/// A screen's stream of answers from [AdminService.watch], kept alive briefly.
Stream<AdminResult<T>> adminStream<T extends Object>(Ref ref, String key, AdminFetch fetch, T Function(Object? raw) parse) {
  keepAdminAlive(ref);
  return ref.watch(adminServiceProvider).watch(key, fetch, parse);
}

/// [adminStream] for a route with an ETag: the cached answer's ETag goes out as `If-None-Match`, and a 304 keeps the
/// cached answer (marked fresh) without sending it again.
Stream<AdminResult<T>> adminStreamEtag<T extends Object>(Ref ref, String key, Future<EtagAnswer> Function(FieldApi api, String? etag) fetch, T Function(Object? raw) parse) {
  final svc = ref.watch(adminServiceProvider);
  return adminStream<T>(ref, key, (api, _) async => fetch(api, await svc.cachedEtag(key)), parse);
}

// ── Monitoring (phase 1) ─────────────────────────────────────────────────────

/// The hub's counts (`GET /admin/summary`, 1.63.0, report.view, ETag): asked with If-None-Match, so an unchanged
/// answer costs a 304. An older server answers 404 and the hub shows no counts.
final adminSummaryProvider = StreamProvider.autoDispose<AdminResult<AdminSummary>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  return adminStreamEtag<AdminSummary>(
    ref,
    'summary.$branch',
    (api, etag) => api.getEtag('/admin/summary', query: {'branchId': ?branch}, ifNoneMatch: etag),
    (raw) => AdminSummary.fromJson(raw as Json),
  );
});

/// The dashboard figures of today for the picked branch.
final adminDashboardProvider = StreamProvider.autoDispose<AdminResult<DashboardKpis>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  return adminStreamEtag(ref, 'dashboard.$branch', (api, etag) => api.getEtag('/dashboard/overview', query: {'branchId': ?branch}, ifNoneMatch: etag), (raw) => DashboardKpis.fromJson(raw as Json));
});

/// The live staff screen: last positions (location.view) and tracking health (location.view or attendance.view).
typedef LiveStaff = ({List<StaffLocation> locations, List<TrackingRow> tracking});

final adminLiveProvider = StreamProvider.autoDispose<AdminResult<LiveStaff>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final canMap = ref.watch(accessProvider).can(Perm.locationView);
  return adminStream<LiveStaff>(
    ref,
    'live.$branch.$canMap',
    (api, p) async {
      final locations = canMap ? api.latestLocations(branchId: branch) : Future.value(const <Json>[]);
      final tracking = api.trackingStatus(branchId: branch);
      // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
      await Future.wait<Object?>([locations, tracking]);
      return {'locations': await locations, 'tracking': await tracking};
    },
    (raw) {
      final m = raw as Json;
      return (
        locations: [for (final j in (m['locations'] as List?) ?? const []) if (j is Json) StaffLocation.fromJson(j)],
        tracking: sortTracking([for (final j in (m['tracking'] as List?) ?? const []) if (j is Json) TrackingRow.fromJson(j)]),
      );
    },
  );
});

/// The attendance board of one Dhaka date: every day in scope with the staff names.
typedef Board = ({List<AdminDay> days, Map<String, String> names});

final adminBoardProvider = StreamProvider.autoDispose.family<AdminResult<Board>, String>((ref, date) {
  final branch = ref.watch(adminBranchProvider);
  final lang = ref.watch(languageCodeProvider);
  final svc = ref.watch(adminServiceProvider);
  return adminStream<Board>(
    ref,
    'board.$branch.$date',
    (api, p) async {
      var steps = 0;
      p(0, 2);
      final names = svc.userNamesRaw(branchId: branch).whenComplete(() => p(++steps, 2));
      final days = api.attendanceDays(from: date, to: date, branchId: branch).whenComplete(() => p(++steps, 2));
      await Future.wait<Object?>([names, days]);
      return {'days': await days, 'names': await names};
    },
    (raw) {
      final m = raw as Json;
      return (
        days: [for (final j in (m['days'] as List?) ?? const []) if (j is Json) AdminDay.fromJson(j)],
        names: {for (final e in ((m['names'] as Map?) ?? const {}).entries) '${e.key}': userName({'name': e.value, 'id': e.key}, lang)},
      );
    },
  );
});

/// One staff member's day, for the day screen and the override.
typedef DayAsk = ({String userId, String date});

final adminDayProvider = StreamProvider.autoDispose.family<AdminResult<AdminDay>, DayAsk>((ref, ask) {
  return adminStreamEtag<AdminDay>(
    ref,
    'day.${ask.userId}.${ask.date}',
    (api, etag) => api.getEtag('/attendance/days', query: {'from': ask.date, 'to': ask.date, 'userId': ask.userId}, ifNoneMatch: etag),
    (raw) {
      final j = [for (final d in (raw as List?) ?? const []) if (d is Json && d['userId'] == ask.userId) d].firstOrNull;
      // No row: the server has no day for this person yet (not started); the override still applies to it.
      return j == null ? AdminDay(userId: ask.userId, date: ask.date, status: 'not_started') : AdminDay.fromJson(j);
    },
  );
});

typedef MonthAsk = ({String userId, String month});

/// One staff member's days of a month, by date (FR-M-098 amendment): `GET /attendance/days?userId&from&to`, up to
/// today. A day the server has no row for is left out (the calendar shows it as "no record").
final adminStaffMonthProvider = StreamProvider.autoDispose.family<AdminResult<Map<String, AdminDay>>, MonthAsk>((ref, ask) {
  final today = ref.read(clockProvider).businessDate();
  final (from, end) = monthRange(ask.month);
  final to = end.compareTo(today) > 0 ? today : end;
  return adminStreamEtag<Map<String, AdminDay>>(
    ref,
    'month.${ask.userId}.${ask.month}',
    (api, etag) async => from.compareTo(to) > 0
        ? const EtagAnswer(data: <Json>[])
        : await api.getEtag('/attendance/days', query: {'from': from, 'to': to, 'userId': ask.userId}, ifNoneMatch: etag),
    (raw) => {
      for (final d in (raw as List?) ?? const [])
        if (d is Json && d['userId'] == ask.userId && d['businessDate'] is String) d['businessDate'] as String: AdminDay.fromJson(d),
    },
  );
});

typedef OverrideLog = List<({String date, OverrideChange change})>;

/// One staff member's override changes of a month, FOS admins' and (imported) ERP users' (`GET /attendance/overrides`,
/// 1.63.0, attendance.view, ETag). An older server answers 404; the month screen then reads the days' own history.
final adminOverrideLogProvider = StreamProvider.autoDispose.family<AdminResult<OverrideLog>, MonthAsk>((ref, ask) {
  final (from, to) = monthRange(ask.month);
  return adminStreamEtag<OverrideLog>(
    ref,
    'overrides.${ask.userId}.${ask.month}',
    (api, etag) => api.getEtag('/attendance/overrides', query: {'userId': ask.userId, 'from': from, 'to': to}, ifNoneMatch: etag),
    overrideLogOf,
  );
});

/// branch id → its short code (e.g. `BRL01`) from the synced customers, for the "Name · code" labels on the map.
final adminBranchCodesProvider = Provider<Map<String, String>>((ref) {
  final out = <String, String>{};
  final all = ref.watch(allCustomersProvider).value;
  if (all == null) return out;
  for (final c in all) {
    final id = c.row.branchId;
    final code = c.row.branchCode;
    if (id != null && code != null && code.isNotEmpty) out.putIfAbsent(id, () => code);
  }
  return out;
});

/// One staff member's route and stops of a Dhaka date (location.history.view).
typedef RouteAsk = ({String userId, String date});

final adminRouteProvider = StreamProvider.autoDispose.family<AdminResult<StaffRoute>, RouteAsk>((ref, ask) {
  return adminStream<StaffRoute>(
    ref,
    'route.${ask.userId}.${ask.date}',
    (api, p) async {
      final history = api.locationHistory(userId: ask.userId, date: ask.date);
      final stops = api.locationStops(userId: ask.userId, date: ask.date);
      // FR-M-134: the day's GPS-off and silent times. Never fails the route: without the key or on an older
      // server the section is simply not shown.
      final gaps = api.trackingGaps(userId: ask.userId, date: ask.date).then<Json?>((v) => v, onError: (Object _) => null);
      // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
      await Future.wait<Object?>([history, stops, gaps]);
      return {'history': await history, 'stops': await stops, 'gaps': await gaps};
    },
    (raw) {
      final m = raw as Json;
      return StaffRoute.fromJson((m['history'] as Json?) ?? const {}, [for (final s in (m['stops'] as List?) ?? const []) if (s is Json) s], gaps: m['gaps'] as Json?);
    },
  );
});

