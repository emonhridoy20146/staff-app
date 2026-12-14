import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';

/// Admin in the app (FR-M-098, ADR-M55): pure models and rules of the office screens. Every figure is the
/// server's; the phone only reads, groups and shows it. Money stays in poisha and is formatted by `core/format`.

/// Why an admin screen has no fresh answer.
enum AdminError {
  /// No connection at all: admin screens are online only.
  offline,

  /// The server (or the ERP behind it) answered 5xx or did not answer in time: reachable, but not now. Never
  /// shown as "no internet" (owner report 2026-12-03).
  server,

  /// 403: the server says this user may not (hidden ≠ secure; the snapshot can be older than the server).
  forbidden,

  /// 404: not in this user's scope any more.
  notFound,

  /// 422 / 409: the server refused the action for a business reason; see [AdminFailure.rule].
  refused,
  failed,
}

/// One failure with the server's rule code, if any (`FUTURE_DATE`, `CANNOT_OVERRIDE_OWN_ATTENDANCE`, `LOCKED`).
class AdminFailure {
  const AdminFailure(this.error, {this.rule, this.message});
  final AdminError error;
  final String? rule;
  final String? message;
}

AdminFailure adminFailureOf(Object e) {
  if (e is! ApiException) return const AdminFailure(AdminError.failed);
  switch (e.kind) {
    case ApiFailureKind.offline:
      return const AdminFailure(AdminError.offline);
    case ApiFailureKind.timeout || ApiFailureKind.server:
      return AdminFailure(AdminError.server, rule: e.problem?.code);
    case ApiFailureKind.client:
  }
  final status = e.statusCode ?? 0;
  final details = e.problem?.details;
  final rule = (details?['rule'] ?? details?['reason']) as String?;
  return switch (status) {
    401 || 403 => AdminFailure(AdminError.forbidden, rule: e.problem?.code),
    404 => const AdminFailure(AdminError.notFound),
    409 || 422 => AdminFailure(AdminError.refused, rule: rule ?? e.problem?.code, message: e.problem?.detail),
    _ => const AdminFailure(AdminError.failed),
  };
}

/// Progress of a fetch made of several requests or pages (shown as "লোড হচ্ছে 3/7 · 42 %").
class AdminProgress {
  const AdminProgress(this.done, this.total);
  final int done;
  final int total;

  /// 0..1; 0 when nothing is known yet.
  double get ratio => total <= 0 ? 0 : (done / total).clamp(0, 1).toDouble();
}

/// What a screen shows: the last good answer (from the phone's admin cache, ADR-M55 amended 2026-12-03), when the
/// server gave it, why the latest fetch failed (null = it worked), and whether a fetch is running now.
class AdminResult<T> {
  const AdminResult({this.data, this.at, this.failure, this.refreshing = false, this.progress});
  final T? data;
  final DateTime? at;
  final AdminFailure? failure;

  /// A fetch is running; [data] (if any) is the cached answer shown meanwhile.
  final bool refreshing;

  /// How far the running fetch is, when it is made of several requests.
  final AdminProgress? progress;

  AdminError? get error => failure?.error;
  bool get stale => data != null && failure != null;
}

int _int(Object? v) => (v as num?)?.toInt() ?? 0;
int? _intOrNull(Object? v) => (v as num?)?.toInt();
Json _obj(Object? v) => v is Json ? v : const {};
DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;

/// An amount and how many rows are behind it (`DashboardAmount`).
class AmountCount {
  const AmountCount(this.poisha, this.count);
  factory AmountCount.fromJson(Object? v) => AmountCount(_int(_obj(v)['amountPoisha']), _int(_obj(v)['count']));
  final int poisha;
  final int count;
}

/// The admin home figures (`DashboardOverview`, report.view). Nothing here is an official ERP balance.
class DashboardKpis {
  const DashboardKpis({
    required this.date,
    required this.collectedToday,
    required this.targetPoisha,
    required this.erpPosted,
    required this.pendingInField,
    required this.thisMonth,
    required this.visitsToday,
    required this.visitTarget,
    required this.promisesDueToday,
    required this.promisesKeptToday,
    required this.present,
    required this.late,
    required this.absent,
    required this.onLeave,
    required this.onDutyNow,
    required this.halfDay,
    required this.cashInHand,
    required this.overLimitStaff,
    required this.pendingDeposits,
    required this.overdue,
    required this.pinApprovals,
    required this.erpMode,
    required this.erpLastSuccessAt,
    required this.erpOutboxFailed,
  });

  factory DashboardKpis.fromJson(Json j) {
    final collections = _obj(j['collections']);
    final collected = _obj(j['collected']);
    final today = collections['today'] != null ? AmountCount.fromJson(collections['today']) : AmountCount(_int(collected['totalPoisha']), _int(collected['count']));
    final att = _obj(j['attendanceToday']);
    final attOld = _obj(j['attendance']);
    int count(String k, String old) => att[k] != null ? _int(_obj(att[k])['count']) : _int(attOld[old]);
    final cash = _obj(j['cash']);
    final cashInHand = j['cashInHand'] != null ? AmountCount.fromJson(j['cashInHand']) : AmountCount(_int(cash['onHandPoisha']), 0);
    final overdue = j['overdueCustomers'] != null
        ? AmountCount.fromJson(j['overdueCustomers'])
        : AmountCount(_int(_obj(j['overdue'])['amountPoisha']), _int(_obj(j['overdue'])['customers']));
    final promises = _obj(j['promises']);
    final promiseStats = _obj(j['promiseStats']);
    final visits = _obj(j['visits']);
    final erp = _obj(j['erp']);
    return DashboardKpis(
      date: (j['date'] as String?) ?? '',
      collectedToday: today,
      targetPoisha: _intOrNull(collected['targetPoisha']),
      erpPosted: AmountCount.fromJson(collections['erpPosted']),
      pendingInField: AmountCount.fromJson(collections['pendingInField']),
      thisMonth: AmountCount.fromJson(collections['thisMonth']),
      visitsToday: _int(visits['count']),
      visitTarget: (visits['target'] as num?)?.toDouble(),
      promisesDueToday: promiseStats['dueToday'] != null ? AmountCount.fromJson(promiseStats['dueToday']) : AmountCount(0, _int(promises['dueToday'])),
      promisesKeptToday: _int(promises['keptToday']),
      present: count('present', 'present'),
      late: count('late', 'late'),
      absent: count('absent', 'absent'),
      onLeave: count('onLeave', 'onLeave'),
      onDutyNow: count('onDutyNow', 'onDutyNow'),
      halfDay: count('halfDay', 'halfDay'),
      cashInHand: cashInHand,
      overLimitStaff: _int(cash['overLimitStaff']),
      pendingDeposits: _int(cash['pendingDeposits']),
      overdue: overdue,
      pinApprovals: _int(_obj(j['pinApprovals'])['count']),
      erpMode: erp['mode'] as String?,
      erpLastSuccessAt: _time(erp['lastSuccessAt']),
      erpOutboxFailed: _int(erp['outboxFailed']),
    );
  }

  final String date;
  final AmountCount collectedToday;
  final int? targetPoisha;
  final AmountCount erpPosted;

  /// In range, not yet in the ERP: shown as "pending in ERP", never as official.
  final AmountCount pendingInField;
  final AmountCount thisMonth;
  final int visitsToday;
  final double? visitTarget;
  final AmountCount promisesDueToday;
  final int promisesKeptToday;
  final int present;
  final int late;
  final int absent;
  final int onLeave;
  final int onDutyNow;
  final int halfDay;
  final AmountCount cashInHand;
  final int overLimitStaff;
  final int pendingDeposits;
  final AmountCount overdue;
  final int pinApprovals;
  final String? erpMode;
  final DateTime? erpLastSuccessAt;
  final int erpOutboxFailed;
}

/// How fresh a staff member's last position is (`LatestLocation.freshness`); unknown values show as stale.
enum Freshness { fresh, stale, lost }

Freshness freshnessOf(String? v) => switch (v) {
      'fresh' => Freshness.fresh,
      'lost' => Freshness.lost,
      _ => Freshness.stale,
    };

/// One staff member on the live map (`LatestLocation`, location.view).
class StaffLocation {
  const StaffLocation({
    required this.userId,
    required this.name,
    this.branchCode,
    required this.lat,
    required this.lng,
    required this.recordedAt,
    required this.freshness,
    this.accuracyM,
    this.battery,
    this.onBreak = false,
    this.mock = false,
    this.lowAccuracy = false,
    this.fromAttendance = false,
    this.todayVisits = 0,
    this.todayCollectedPoisha = 0,
  });

  factory StaffLocation.fromJson(Json j) => StaffLocation(
        userId: (j['userId'] as String?) ?? '',
        name: (j['name'] as String?) ?? '',
        branchCode: j['branchCode'] as String?,
        lat: (j['lat'] as num?)?.toDouble() ?? 0,
        lng: (j['lng'] as num?)?.toDouble() ?? 0,
        recordedAt: _time(j['recordedAt']),
        freshness: freshnessOf(j['freshness'] as String?),
        accuracyM: (j['accuracyM'] as num?)?.toDouble(),
        battery: (j['battery'] as num?)?.toDouble(),
        onBreak: j['onBreak'] == true,
        mock: j['mock'] == true,
        lowAccuracy: j['lowAccuracy'] == true,
        fromAttendance: j['source'] == 'attendance',
        todayVisits: _int(j['todayVisits']),
        todayCollectedPoisha: _int(j['todayCollectedPoisha']),
      );

  final String userId;
  final String name;

  /// The home branch code (contract 1.61.0), shown as "Karim · B-03".
  final String? branchCode;
  final double lat;
  final double lng;
  final DateTime? recordedAt;
  final Freshness freshness;
  final double? accuracyM;

  /// 0–1 or 0–100 as the phone reported it; see [batteryPercent].
  final double? battery;
  final bool onBreak;
  final bool mock;
  final bool lowAccuracy;
  final bool fromAttendance;
  final int todayVisits;
  final int todayCollectedPoisha;

  int? get batteryPercent {
    final b = battery;
    if (b == null) return null;
    return (b <= 1 ? b * 100 : b).round().clamp(0, 100);
  }
}

/// Tracking health (`TrackingState`, 1.58.0); [unknown] keeps the raw key on screen.
enum TrackingState { ok, gpsOff, permissionDenied, trackingLost, batteryOptimized, oldApp, unknown }

TrackingState trackingStateOf(String? v) => switch (v) {
      'ok' => TrackingState.ok,
      'gps_off' => TrackingState.gpsOff,
      'permission_denied' => TrackingState.permissionDenied,
      'tracking_lost' => TrackingState.trackingLost,
      'battery_optimized' => TrackingState.batteryOptimized,
      'old_app' => TrackingState.oldApp,
      _ => TrackingState.unknown,
    };

/// One staff member on duty now (`TrackingStatusRow`).
class TrackingRow {
  const TrackingRow({
    required this.userId,
    required this.name,
    required this.state,
    required this.rawState,
    this.onBreak = false,
    this.branchId,
    this.branchCode,
    this.lastSignalAt,
    this.gpsOn,
    this.permission,
    this.batteryOptimized,
    this.appVersion,
    this.incidentSince,
  });

  factory TrackingRow.fromJson(Json j) => TrackingRow(
        userId: (j['userId'] as String?) ?? '',
        name: (j['name'] as String?) ?? '',
        state: trackingStateOf(j['state'] as String?),
        rawState: (j['state'] as String?) ?? '',
        onBreak: j['onBreak'] == true,
        branchId: j['branchId'] as String?,
        branchCode: j['branchCode'] as String?,
        lastSignalAt: _time(j['lastSignalAt']),
        gpsOn: j['gpsOn'] as bool?,
        permission: j['permission'] as String?,
        batteryOptimized: j['batteryOptimized'] as bool?,
        appVersion: j['appVersion'] as String?,
        incidentSince: _time(_obj(j['incident'])['since']),
      );

  final String userId;
  final String name;
  final TrackingState state;
  final String rawState;
  final bool onBreak;
  final String? branchId;
  final String? branchCode;
  final DateTime? lastSignalAt;
  final bool? gpsOn;
  final String? permission;
  final bool? batteryOptimized;
  final String? appVersion;
  final DateTime? incidentSince;

  bool get healthy => state == TrackingState.ok;
}

/// Problems first, then by name: the rows an admin must act on are on top.
List<TrackingRow> sortTracking(Iterable<TrackingRow> rows) => [...rows]..sort((a, b) {
    final h = (a.healthy ? 1 : 0).compareTo(b.healthy ? 1 : 0);
    return h != 0 ? h : a.name.compareTo(b.name);
  });

/// FR-M-155 (UX audit item 19): one row per person on the live screen: their tracking health (on duty) and their
/// last location, which the server sent as two lists. People with a tracking problem first (as [sortTracking]),
/// then the healthy, then anyone the server located without a tracking row, by name.
typedef LivePerson = ({String userId, String name, String? branchCode, TrackingRow? tracking, StaffLocation? location});

List<LivePerson> mergeLive(List<TrackingRow> tracking, List<StaffLocation> locations) {
  final at = {for (final s in locations) s.userId: s};
  final out = <LivePerson>[
    for (final r in sortTracking(tracking)) (userId: r.userId, name: r.name, branchCode: r.branchCode ?? at[r.userId]?.branchCode, tracking: r, location: at[r.userId]),
  ];
  final seen = {for (final r in tracking) r.userId};
  final rest = [for (final s in locations) if (!seen.contains(s.userId)) s]..sort((a, b) => a.name.compareTo(b.name));
  out.addAll([for (final s in rest) (userId: s.userId, name: s.name, branchCode: s.branchCode, tracking: null, location: s)]);
  return out;
}

/// What an admin may set a day to (`AttendanceOverrideRequest.status`); [auto] removes the override.
enum OverrideStatus { absent, present, halfDay, leave, holiday, weeklyOff, auto }

String overrideStatusKey(OverrideStatus s) => switch (s) {
      OverrideStatus.absent => 'absent',
      OverrideStatus.present => 'present',
      OverrideStatus.halfDay => 'half_day',
      OverrideStatus.leave => 'leave',
      OverrideStatus.holiday => 'holiday',
      OverrideStatus.weeklyOff => 'weekly_off',
      OverrideStatus.auto => 'auto',
    };

OverrideStatus? overrideStatusOf(String? v) => switch (v) {
      'absent' => OverrideStatus.absent,
      'present' => OverrideStatus.present,
      'half_day' => OverrideStatus.halfDay,
      'leave' => OverrideStatus.leave,
      'holiday' => OverrideStatus.holiday,
      'weekly_off' => OverrideStatus.weeklyOff,
      'auto' => OverrideStatus.auto,
      _ => null,
    };

/// The contract's reason rule (5–500 characters, after trimming).
const overrideReasonMin = 5;
const overrideReasonMax = 500;

bool overrideReasonValid(String reason) {
  final r = reason.trim();
  return r.length >= overrideReasonMin && r.length <= overrideReasonMax;
}

/// A date the override may be set for: today or earlier (Dhaka business dates `YYYY-MM-DD` compare as text).
bool overrideDateAllowed(String date, String today) => date.compareTo(today) <= 0;

/// The admin override in force on a day.
class DayOverride {
  const DayOverride({required this.status, required this.rawStatus, required this.reason, required this.byName, this.at, this.fromErp = false});
  factory DayOverride.fromJson(Json j) => DayOverride(
        status: overrideStatusOf(j['status'] as String?),
        rawStatus: (j['status'] as String?) ?? '',
        reason: (j['reason'] as String?) ?? '',
        byName: (j['byName'] as String?) ?? '',
        at: _time(j['at']),
        fromErp: j['source'] == 'erp',
      );

  /// Set by an ERP user in the ERP and imported (1.63.0 `source: erp`); [byName] is then the ERP user.
  final OverrideStatus? status;
  final String rawStatus;
  final String reason;
  final String byName;
  final DateTime? at;
  final bool fromErp;
}

/// What an ERP user corrected on a day in the ERP (1.63.0 `AttendanceErpCorrection`): the status FOS made of it
/// (null = only the times), the ERP's times, the reason, who and when.
class ErpCorrection {
  const ErpCorrection({required this.byName, required this.reason, this.status, this.firstIn, this.lastOut, this.at});
  static ErpCorrection? fromJson(Object? j) {
    if (j is! Map) return null;
    return ErpCorrection(
      status: j['status'] as String?,
      firstIn: _time(j['firstIn']),
      lastOut: _time(j['lastOut']),
      reason: (j['reason'] as String?) ?? '',
      byName: (j['byName'] as String?) ?? '',
      at: _time(j['at']),
    );
  }

  final String? status;
  final DateTime? firstIn;
  final DateTime? lastOut;
  final String reason;
  final String byName;
  final DateTime? at;
}

/// One change of a day's override (oldest first in the history).
class OverrideChange {
  const OverrideChange({required this.at, required this.byName, required this.from, required this.to, required this.reason, this.fromErp = false});
  factory OverrideChange.fromJson(Json j) => OverrideChange(
        at: _time(j['at']),
        byName: (j['byName'] as String?) ?? '',
        from: j['from'] as String?,
        to: (j['to'] as String?) ?? '',
        reason: (j['reason'] as String?) ?? '',
        fromErp: j['source'] == 'erp',
      );

  /// Made by an ERP user in the ERP (1.63.0 `source: erp`).
  final bool fromErp;
  final DateTime? at;
  final String byName;
  final String? from;
  final String to;
  final String reason;
}

/// Where the last override change stands in the ERP (`AttendanceErpSync`), when `erp.hrSync` forwarded it.
class ErpSyncState {
  const ErpSyncState({required this.state, this.code, this.message});
  static ErpSyncState? fromJson(Object? v) => v is Json ? ErpSyncState(state: (v['state'] as String?) ?? '', code: v['code'] as String?, message: v['message'] as String?) : null;
  final String state;
  final String? code;
  final String? message;
}

/// A staff member's day as the office sees it (`AttendanceDay`, attendance.view).
class AdminDay {
  const AdminDay({
    required this.userId,
    required this.date,
    required this.status,
    this.firstIn,
    this.lastOut,
    this.lateMin = 0,
    this.lateKind = 'none',
    this.halfDay = false,
    this.dutyMin = 0,
    this.breakMin = 0,
    this.overtimeMin = 0,
    this.gpsOffMin,
    this.silentMin,
    this.countedPresent,
    this.override,
    this.history = const [],
    this.erpSync,
    this.flags = const [],
    this.erpCorrection,
  });

  factory AdminDay.fromJson(Json j) => AdminDay(
        userId: (j['userId'] as String?) ?? '',
        date: (j['businessDate'] as String?) ?? '',
        status: (j['status'] as String?) ?? '',
        firstIn: _time(j['firstIn']),
        lastOut: _time(j['lastOut']),
        lateMin: _int(j['lateMin']),
        lateKind: (j['lateKind'] as String?) ?? 'none',
        halfDay: j['halfDay'] == true,
        dutyMin: _int(j['dutyMin']),
        breakMin: _int(j['breakMin']),
        overtimeMin: _int(j['overtimeMin']),
        gpsOffMin: _intOrNull(j['gpsOffMin']),
        silentMin: _intOrNull(j['silentMin']),
        countedPresent: j['countedPresent'] as bool?,
        override: j['override'] is Json ? DayOverride.fromJson(j['override'] as Json) : null,
        history: [for (final c in (j['overrideHistory'] as List?) ?? const []) if (c is Json) OverrideChange.fromJson(c)],
        erpSync: ErpSyncState.fromJson(j['erpSync']),
        flags: [for (final f in (j['flags'] as List?) ?? const []) '$f'],
        erpCorrection: ErpCorrection.fromJson(j['erpCorrection']),
      );

  final String userId;
  final String date;

  /// `AttendanceDay.status` as sent (`on_duty`, `late`, …).
  final String status;
  final DateTime? firstIn;
  final DateTime? lastOut;
  final int lateMin;
  final String lateKind;
  final bool halfDay;
  final int dutyMin;
  final int breakMin;
  final int overtimeMin;
  final int? gpsOffMin;
  final int? silentMin;
  final bool? countedPresent;
  final DayOverride? override;
  final List<OverrideChange> history;
  final ErpSyncState? erpSync;
  final List<String> flags;

  /// The latest correction an ERP user made to this day in the ERP (1.63.0); null when none.
  final ErpCorrection? erpCorrection;

  bool get isLate => lateMin > 0 && lateKind != 'none';
}

/// The groups of the attendance board, in display order.
enum BoardGroup { onDuty, onBreak, late, notStarted, absent, leave, off, done }

BoardGroup boardGroupOf(AdminDay d) {
  // An override decides the day (FR-ATT-017).
  switch (d.override?.status) {
    case OverrideStatus.absent:
      return BoardGroup.absent;
    case OverrideStatus.leave:
      return BoardGroup.leave;
    case OverrideStatus.holiday || OverrideStatus.weeklyOff:
      return BoardGroup.off;
    default:
  }
  return switch (d.status) {
    'on_duty' => d.isLate ? BoardGroup.late : BoardGroup.onDuty,
    'on_break' => BoardGroup.onBreak,
    'late' => BoardGroup.late,
    'not_started' => BoardGroup.notStarted,
    'absent' => BoardGroup.absent,
    'leave' => BoardGroup.leave,
    'holiday' || 'weekly_off' => BoardGroup.off,
    _ => BoardGroup.done,
  };
}

/// The board: the days grouped, each group by name ([names] userId → name; unknown ids sort last by id).
Map<BoardGroup, List<AdminDay>> groupBoard(Iterable<AdminDay> days, Map<String, String> names) {
  final out = <BoardGroup, List<AdminDay>>{};
  for (final d in days) {
    (out[boardGroupOf(d)] ??= []).add(d);
  }
  for (final l in out.values) {
    l.sort((a, b) => (names[a.userId] ?? '\u{FFFF}${a.userId}').compareTo(names[b.userId] ?? '\u{FFFF}${b.userId}'));
  }
  return {for (final g in BoardGroup.values) if (out[g] != null) g: out[g]!};
}

/// A user's display name from `I18nText` in the app's language, falling back to the other one.
String userName(Json user, String lang) {
  final n = user['name'];
  if (n is String) return n;
  if (n is Json) return ((n[lang] as String?)?.trim().isNotEmpty ?? false) ? n[lang] as String : ((n['bn'] ?? n['en'] ?? '') as String);
  return (user['username'] as String?) ?? (user['id'] as String?) ?? '';
}

/// One person of the staff directory (contract 1.61.0 `UserDirectoryRow`).
class StaffDirEntry {
  const StaffDirEntry({required this.id, required this.name, this.employeeCode, this.branchCode, this.active = true});
  factory StaffDirEntry.fromJson(Json j) {
    final home = j['homeBranch'] as Json?;
    final codes = [for (final c in (j['branchCodes'] as List?) ?? const []) if (c is String && c.isNotEmpty) c];
    return StaffDirEntry(
      id: (j['id'] as String?) ?? '',
      name: j['name'],
      employeeCode: j['employeeCode'] as String?,
      branchCode: (home?['code'] as String?) ?? codes.firstOrNull,
      active: j['active'] != false,
    );
  }

  final String id;

  /// `I18nText` as sent.
  final Object? name;
  final String? employeeCode;

  /// The home branch code ("B-03"), else the first of the user's branches.
  final String? branchCode;
  final bool active;
}

/// Merges a directory answer into what was kept: rows by id, a later row replacing an earlier one.
Map<String, Json> mergeDirectory(Map<String, Json> kept, Object? answer) {
  final out = {...kept};
  for (final r in ((answer as Json?)?['items'] as List?) ?? const []) {
    if (r is Json && r['id'] is String) out[r['id'] as String] = r;
  }
  return out;
}

/// "Karim · B-03": the name from the directory (else [fallback], else the id) and the branch code from the directory
/// (else [code]); the code is not added twice.
String staffLabel(StaffDirEntry? e, String? fallback, {String? code, String lang = 'bn', String? id}) {
  final dirName = e == null ? '' : userName({'name': e.name, 'id': e.id}, lang);
  final name = dirName.trim().isNotEmpty ? dirName.trim() : ((fallback?.trim().isNotEmpty ?? false) ? fallback!.trim() : (id ?? e?.id ?? ''));
  final c = (e?.branchCode?.trim().isNotEmpty ?? false) ? e!.branchCode!.trim() : code?.trim();
  if (c == null || c.isEmpty || name.endsWith(' · $c')) return name;
  return '$name · $c';
}

/// [date] (`YYYY-MM-DD`) moved by [days] calendar days.
String shiftDate(String date, int days) {
  final p = date.split('-').map(int.parse).toList();
  final d = DateTime.utc(p[0], p[1], p[2]).add(Duration(days: days));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

/// Decodes a Google encoded polyline (precision 5, as `GET /location/history` sends it) into (lat, lng) points.
/// A broken string yields the points read so far.
List<(double, double)> decodePolyline(String encoded) {
  final out = <(double, double)>[];
  var index = 0, lat = 0, lng = 0;
  int? next() {
    var result = 0, shift = 0;
    while (index < encoded.length) {
      final b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
      if (b < 0x20) return (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    }
    return null;
  }

  while (index < encoded.length) {
    final dLat = next();
    final dLng = next();
    if (dLat == null || dLng == null) break;
    lat += dLat;
    lng += dLng;
    out.add((lat / 1e5, lng / 1e5));
  }
  return out;
}

/// A place a staff member stayed (`Stop`).
class RouteStop {
  const RouteStop({required this.lat, required this.lng, this.start, this.end, this.dwellMin = 0, this.customerId, this.customerName, this.distanceToPinM, this.visited = false});
  factory RouteStop.fromJson(Json j) => RouteStop(
        lat: (j['lat'] as num?)?.toDouble() ?? 0,
        lng: (j['lng'] as num?)?.toDouble() ?? 0,
        start: _time(j['start']),
        end: _time(j['end']),
        dwellMin: _int(j['dwellMin']),
        customerId: j['customerId'] as String?,
        customerName: j['customerName'] as String?,
        distanceToPinM: _intOrNull(j['distanceToPinM']),
        visited: j['visitId'] != null,
      );
  final double lat;
  final double lng;
  final DateTime? start;
  final DateTime? end;
  final int dwellMin;
  final String? customerId;
  final String? customerName;
  final int? distanceToPinM;

  /// A visit was recorded at this stop.
  final bool visited;
}

/// A staff member's day on the map: the route and where they stayed.
class StaffRoute {
  const StaffRoute({required this.points, required this.stops, this.gaps});
  factory StaffRoute.fromJson(Json history, List<Json> stops, {Json? gaps}) => StaffRoute(
        points: decodePolyline((history['polyline'] as String?) ?? ''),
        stops: [for (final s in stops) RouteStop.fromJson(s)],
        gaps: gaps == null ? null : TrackingGaps.fromJson(gaps),
      );
  final List<(double, double)> points;
  final List<RouteStop> stops;

  /// FR-M-134: GPS-off and silent times of the day; null when the server did not answer them (no key, older server).
  final TrackingGaps? gaps;

  bool get isEmpty => points.isEmpty && stops.isEmpty;
}

/// FR-M-134 (contract 1.58.0 `TrackingGaps`): when the phone's GPS was off or nothing came from it, on duty.
class TrackingGaps {
  const TrackingGaps({required this.gpsOffMin, required this.silentMin, required this.intervals});
  factory TrackingGaps.fromJson(Json j) => TrackingGaps(
        gpsOffMin: _int(j['gpsOffMin']),
        silentMin: _int(j['silentMin']),
        intervals: [
          for (final i in (j['intervals'] as List?) ?? const [])
            if (i is Json && _time(i['from']) != null)
              TrackingGap(
                kind: (i['kind'] as String?) ?? 'silent',
                from: _time(i['from'])!,
                to: _time(i['to']),
                minutes: _int(i['minutes']),
                open: i['open'] == true,
                reason: i['reason'] as String?,
              ),
        ],
      );
  final int gpsOffMin;
  final int silentMin;
  final List<TrackingGap> intervals;
}

class TrackingGap {
  const TrackingGap({required this.kind, required this.from, required this.to, required this.minutes, required this.open, this.reason});
  final String kind; // gps_off | silent
  final DateTime from;
  final DateTime? to;
  final int minutes;
  final bool open;
  final String? reason; // gps_off: gps_off | permission_denied
}

/// Two letters for a staff avatar: the first letters of the first two words (or the first two characters).
String initialsOf(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  String first(String w) => String.fromCharCodes(w.runes.take(1));
  if (words.length == 1) return String.fromCharCodes(words.first.runes.take(2));
  return first(words[0]) + first(words[1]);
}

/// The counts behind the hub (`GET /admin/summary`, 1.63.0, report.view): one cheap call, FOS activity only. A part
/// whose module is off is null, and its tile shows no count.
class AdminSummary {
  const AdminSummary({this.absent, this.late, this.approvals, this.attentionOpen, this.overLimitStaff, this.promisesDue, this.erpTrouble = false});

  factory AdminSummary.fromJson(Json j) {
    final a = j['attendance'] as Json?;
    final ap = (j['approvals'] as Json?) ?? const {};
    final parts = [for (final k in const ['pins', 'leave', 'devices', 'requests']) ap[k]].whereType<num>().toList();
    final erp = (j['erp'] as Json?) ?? const {};
    return AdminSummary(
      absent: a == null ? null : _int(a['absent']),
      late: a == null ? null : _int(a['late']),
      approvals: parts.isEmpty ? null : parts.fold<int>(0, (x, y) => x + y.toInt()),
      attentionOpen: (j['attention'] as Json?) == null ? null : _int((j['attention'] as Json)['open']),
      overLimitStaff: (j['cash'] as Json?) == null ? null : _int((j['cash'] as Json)['overLimitStaff']),
      promisesDue: (j['promises'] as Json?) == null ? null : _int((j['promises'] as Json)['dueToday']),
      erpTrouble: erp['circuit'] == 'open',
    );
  }

  final int? absent;
  final int? late;

  /// Pins, leave, new phones and requests waiting (deposits are final since 1.35.0 and not counted).
  final int? approvals;
  final int? attentionOpen;
  final int? overLimitStaff;
  final int? promisesDue;
  final bool erpTrouble;

  /// The count a hub entry shows (null or 0 = none), by the entry's id.
  int? countFor(String entry) => switch (entry) {
        'approvals' => approvals,
        'inbox' => attentionOpen,
        'cash' => overLimitStaff,
        'promises' => promisesDue,
        'attendance' => absent,
        _ => null,
      };
}
