import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_models.dart';
import '../../../core/db/app_database.dart';
import '../../../core/location/location_engine.dart';
import '../../../core/media/media.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/settings/duty_settings.dart';
import '../../../core/sync/outbox.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/sync/sync_handlers.dart';
import '../../../core/notifications/push_sync.dart' show pushSyncTriggerProvider;
import '../../../core/time/clock.dart';
import 'attendance_domain.dart';

/// Server's view of the day (`AttendanceDay`) replaces the local estimate.
class AttendanceDayPullHandler implements PullHandler {
  @override
  String get entity => 'attendance_day';

  @override
  Future<void> upsert(AppDatabase db, String id, Json d) async {
    DateTime? dt(Object? v) => v == null ? null : DateTime.parse(v as String).toUtc();
    final override = DayOverride.fromJson(d['override'], halfDay: d['halfDay'] == true);
    final halfDay = d['halfDay'] == true || ((d['flags'] as List?)?.contains('half_day') ?? false);
    await db.into(db.attendanceDays).insertOnConflictUpdate(AttendanceDaysCompanion.insert(
          businessDate: d['businessDate'] as String,
          status: (d['status'] as String?) ?? 'not_started',
          firstIn: Value(dt(d['firstIn'])),
          lastOut: Value(dt(d['lastOut'])),
          breakMin: Value((d['breakMin'] as num?)?.toInt() ?? 0),
          lateMin: Value((d['lateMin'] as num?)?.toInt() ?? 0),
          overtimeMin: Value((d['overtimeMin'] as num?)?.toInt() ?? 0),
          overBreakMin: Value((d['overBreakMin'] as num?)?.toInt() ?? 0),
          // FR-M-107: the day's breaks (start / end), so the month shows how many breaks were taken. The column was
          // there since schema 1 but never filled.
          breaksJson: Value(jsonEncode(d['breaks'] is List ? d['breaks'] : const <Object>[])),
          // 1.55.0 (FR-ATT-015): small / big late and the half day. An older server sends neither: the kind
          // stays null and is worked out from lateMin (FR-M-087).
          lateKind: Value(LateKindX.fromWire(d['lateKind'])?.wire),
          halfDay: Value(halfDay),
          // 1.60.0 (FR-M-093): the admin's override (null clears an old one) and the present days the day counts.
          countedPresent: Value(countedPresentFromWire(d['countedPresent'], halfDay: halfDay)),
          overrideJson: Value(override == null ? null : jsonEncode(override.toJson())),
        ));
  }

  @override
  Future<void> delete(AppDatabase db, String id, {String? reason}) async {}
}

class AttendancePushHandler implements PushResultHandler {
  @override
  Set<String> get mutationTypes => const {'attendance_event'};

  @override
  Future<void> onResult(AppDatabase db, OutboxRow m, SyncPushResult r) =>
      (db.update(db.attendanceEvents)..where((t) => t.clientId.equals(m.mutationId))).write(
        AttendanceEventsCompanion(syncState: Value(r.result == 'rejected' ? 'failed' : 'synced')),
      );
}

class InvalidAttendanceTransition implements Exception {}

class AttendanceService {
  AttendanceService(this._ref);
  final Ref _ref;

  AppDatabase get _db => _ref.read(databaseProvider);
  Clock get _clock => _ref.read(clockProvider);

  String? _checkedServerFor;

  /// FR-M-061: a phone that lost its local data (app reinstalled, data cleared)
  /// takes today's events back from the server (contract 1.36.0), so staff are
  /// not asked to work in again. Only while the phone has no event of today;
  /// asks the server once per day per app run; inserted as already sent (no
  /// outbox entry) under the phone's own clientId. Never changes local events.
  Future<int> restoreTodayIfMissing() async {
    if (!_ref.read(attendanceRequiredProvider)) return 0; // FR-M-070: never ask a super admin's day
    final date = _clock.businessDate();
    if (_checkedServerFor == date) return 0;
    Future<bool> empty() async => (await (_db.select(_db.attendanceEvents)..where((t) => t.businessDate.equals(date))..limit(1)).get()).isEmpty;
    if (!await empty()) {
      _checkedServerFor = date;
      return 0;
    }
    final j = await _ref.read(fieldApiProvider).myAttendanceToday();
    _checkedServerFor = date;
    final rows = [
      for (final e in (j['events'] as List? ?? const []).whereType<Map<String, dynamic>>())
        if (e['type'] is String && e['at'] is String && AttendanceService._tryWire(e['type'] as String) != null) e,
    ];
    if (rows.isEmpty) return 0;
    return _db.transaction(() async {
      if (!await empty()) return 0; // staff recorded one meanwhile: the phone's own data wins
      var n = 0;
      for (final e in rows) {
        final at = DateTime.parse(e['at'] as String).toUtc();
        n += await _db.into(_db.attendanceEvents).insert(
              AttendanceEventsCompanion.insert(
                clientId: (e['clientId'] as String?) ?? 'server-${e['id']}',
                type: e['type'] as String,
                at: at,
                deviceTime: at,
                businessDate: date,
                syncState: const Value('synced'),
              ),
              mode: InsertMode.insertOrIgnore,
            ) > 0
            ? 1
            : 0;
      }
      return n;
    });
  }

  /// [day]: the business date to watch; [todayAttendanceProvider] passes the live one (new day at midnight).
  Stream<List<AttendanceEventIn>> watchToday([String? day]) {
    final date = day ?? _clock.businessDate();
    return (_db.select(_db.attendanceEvents)
          ..where((t) => t.businessDate.equals(date))
          ..orderBy([(t) => OrderingTerm.asc(t.at)]))
        .watch()
        .map((rows) => [for (final r in rows) AttendanceEventIn(AttendanceEventTypeX.fromWire(r.type), r.at)]);
  }

  DateTime dhakaMidnightUtc() => parseBusinessDate(_clock.businessDate()).subtract(dhakaOffset);

  /// Events that need a front-camera photo (contract 1.8.0): master switch
  /// `attendance.selfieRequired` (default true) and the list
  /// `attendance.selfieEvents` (default work-in and work-out only: no photo at
  /// breaks, owner 2026-11-22, contract 1.36.0). Both come resolved for the user's branch.
  Set<AttendanceEventType> selfieEvents() {
    final settings = _ref.read(serverSettingsProvider);
    if (settings['attendance.selfieRequired'] == false) return const {};
    final v = settings['attendance.selfieEvents'];
    if (v is! List) return const {AttendanceEventType.workIn, AttendanceEventType.workOut};
    return {for (final w in v.whereType<String>()) ?_tryWire(w)};
  }

  static AttendanceEventType? _tryWire(String w) {
    try {
      return AttendanceEventTypeX.fromWire(w);
    } catch (_) {
      return null;
    }
  }

  bool needsSelfie(AttendanceEventType type) => selfieEvents().contains(type);

  /// Records an event offline-first (FR-ATT-001/002). The event is sent at
  /// once, never held for its [selfie] (ADR-M19, contract 1.21.0): duty and
  /// location must not wait for an upload. The photo uploads on its own and
  /// is linked afterwards (see [linkAttendanceSelfie]). Each event depends on
  /// the previous one of the day, so they always reach the server in order.
  Future<void> record(AttendanceEventType type, {GeoFix? fix, Uint8List? selfie}) async {
    if (selfie == null && needsSelfie(type)) throw SelfieRequired();
    final date = _clock.businessDate();
    final events = await (_db.select(_db.attendanceEvents)
          ..where((t) => t.businessDate.equals(date))
          ..orderBy([(t) => OrderingTerm.asc(t.at)]))
        .get();
    final day = computeDay([for (final e in events) AttendanceEventIn(AttendanceEventTypeX.fromWire(e.type), e.at)], dhakaMidnightUtc: dhakaMidnightUtc());
    if (!allowedNext(day.status).contains(type)) throw InvalidAttendanceTransition();
    final id = const Uuid().v7();
    final at = _clock.nowUtc();
    final device = _clock.deviceNowUtc();
    final previous = events.isEmpty ? null : events.last.clientId;
    // The photo is made ready first, so the event can say that it follows (`selfiePending`, contract 1.57.0,
    // FR-M-089): the office then sees "photo taken, still on the phone" instead of "no photo".
    ProcessedPhoto? processed;
    if (selfie != null) {
      final user = await _ref.read(secureStoreProvider).read('session_user');
      final code = user == null ? '' : ((jsonDecode(user) as Map)['employeeCode'] ?? '').toString();
      final f = _ref.read(fmtProvider);
      final wm = '${f.dateTime(at).replaceAll(RegExp('[^\\x00-\\x7F]'), '')} ${type.wire} $code${fix == null ? '' : ' ${fix.lat.toStringAsFixed(5)},${fix.lng.toStringAsFixed(5)}'}';
      processed = await processPhoto(selfie, watermark: wm.trim());
    }
    await _db.transaction(() async {
      await _db.into(_db.attendanceEvents).insert(AttendanceEventsCompanion.insert(
            clientId: id,
            type: type.wire,
            at: at,
            deviceTime: device,
            businessDate: date,
            lat: Value(fix?.lat),
            lng: Value(fix?.lng),
            accuracyM: Value(fix?.accuracyM),
            mock: Value(fix?.mock ?? false),
          ));
      await _ref.read(outboxWriterProvider).enqueue(
        mutationId: id,
        entity: 'attendance_event',
        dependsOn: [?previous],
        payload: {
          'clientId': id,
          'type': type.wire,
          'at': at.toIso8601String(),
          'deviceTime': device.toIso8601String(),
          // Never an app event without `geo`: null + the reason when there is no fix (1.2.0).
          ...geoFields(fix, _ref.read(locationEngineProvider).lastFailureReason),
          if (processed != null) 'selfiePending': true,
        },
      );
      // In the same transaction: an event that says its photo follows always has that photo queued.
      if (processed != null) {
        final mediaId = await _ref
            .read(mediaServiceProvider)
            .enqueue(photo: processed, kind: 'selfie', ownerEntity: 'attendance_event', ownerClientId: id, fix: fix);
        await (_db.update(_db.attendanceEvents)..where((t) => t.clientId.equals(id))).write(AttendanceEventsCompanion(selfieMediaClientId: Value(mediaId)));
      }
    });
    // FR-M-103: every attendance event goes up at once, also past an earlier failure's backoff, and every queued photo
    // goes with it (not only this selfie). Never awaited here: saving attendance never waits for the network.
    lastFlush = flushNow();
    unawaited(lastFlush);
  }

  /// The upload started by the latest [record] (check-out reads it to tell the user how it ended).
  Future<int>? lastFlush;

  /// Sends everything that waits: outbox items due or in backoff (`syncNow` clears the backoff of `pending` ones;
  /// `failed` items, money included, are never touched), then every queued photo, then what the photos' links
  /// queued. Never throws. Returns how many items are still unsynced afterwards (outbox + photos; -1 if unknown).
  Future<int> flushNow() async {
    try {
      await _ref.read(syncEngineProvider).syncNow();
    } catch (_) {}
    try {
      await _ref.read(mediaServiceProvider).uploadPending();
      // A photo that just reached the server queues its link: send it too.
      await _ref.read(syncEngineProvider).kick(reason: 'attendance');
    } catch (_) {}
    try {
      return await _ref.read(outboxReaderProvider).unsyncedCount();
    } catch (_) {
      return -1;
    }
  }
}

final attendanceServiceProvider = Provider<AttendanceService>(AttendanceService.new);

class SelfieRequired implements Exception {}

/// Media hook: the selfie is on the server → link it to its event.
///
/// An event saved by an app before 0.12.1 may still be held for its photo:
/// it is sent now with `selfieMediaId`. Otherwise the event went without the
/// photo and `attendance_selfie` links it (after the event, via `dependsOn`).
Future<void> linkAttendanceSelfie(OutboxWriter outbox, AppDatabase db, String eventClientId, List<String> mediaIds) async {
  if (mediaIds.isEmpty) return;
  if (await outbox.release(eventClientId, {'selfieMediaId': mediaIds.first})) return;
  // The event itself already carries the photo (released by an older app): nothing to link.
  final event = await (db.select(db.outbox)..where((t) => t.mutationId.equals(eventClientId))).getSingleOrNull();
  if (event != null && event.payloadJson.contains('"selfieMediaId"')) return;
  final already = await (db.select(db.outbox)
        ..where((t) => t.entity.equals('attendance_selfie') & t.payloadJson.like('%"eventClientId":"$eventClientId"%')))
      .get();
  if (already.isNotEmpty) return;
  await outbox.enqueue(
    mutationId: const Uuid().v7(),
    entity: 'attendance_selfie',
    dependsOn: [eventClientId],
    payload: {'eventClientId': eventClientId, 'selfieMediaId': mediaIds.first},
  );
}

/// Sends attendance events that an app before 0.12.1 held for their photo,
/// so a phone already stuck on "waiting" recovers without losing anything.
/// Their photos are linked by [linkAttendanceSelfie] once they upload.
Future<int> releaseHeldAttendance(AppDatabase db) =>
    (db.update(db.outbox)..where((t) => t.entity.equals('attendance_event') & t.state.equals('held')))
        .write(const OutboxCompanion(state: Value('pending')));

/// Attendance is shown and asked for only when the module is on, the user may record it, and the server says
/// this user gives attendance (contract 1.45.0 `attendanceRequired`; false for a super admin, FR-M-070).
final attendanceShownProvider = Provider<bool>((ref) {
  final access = ref.watch(accessProvider);
  return access.flag('module.attendance') && access.can(Perm.attendanceRecord) && ref.watch(attendanceRequiredProvider);
});

/// CLAUDE.md §2.6 (FR-M-141, FR-M-143, ADR-M66): whether the phone may read its location now. On duty yes; on a
/// break only when the office set `location.trackDuringBreak` (default off); otherwise never, also for a user who
/// gives no attendance (a super admin is never "on duty"). The one rule for tracking and for distances.
bool locationAllowedFor(DayStatus? status, {required bool trackDuringBreak}) =>
    status == DayStatus.onDuty || (status == DayStatus.onBreak && trackDuringBreak);

/// [locationAllowedFor] today, from the phone's own attendance (works offline).
final locationAllowedNowProvider = Provider<bool>((ref) => locationAllowedFor(
      ref.watch(todayAttendanceProvider.select((a) => a.value?.status)),
      trackDuringBreak: ref.watch(serverSettingsProvider.select((s) => s['location.trackDuringBreak'] == true)),
    ));

final todayAttendanceProvider = StreamProvider<AttendanceDay>((ref) {
  final s = ref.watch(attendanceServiceProvider);
  // FR-M-113: a new Dhaka day starts a new attendance day, even while the app stays open overnight.
  final today = ref.watch(businessDateProvider);
  // The branch's duty hours as the office set them (FR-M-047).
  final settings = ref.watch(serverSettingsProvider);
  final duty = DutySettings.of(settings);
  final rules = LateRules.fromSettings(settings);
  // FR-M-087: once the server has today's work-in, its late minutes and kind win (it knows the user's own shift,
  // holidays and leave); until then the phone's estimate from its own events is shown.
  // One stream of both tables (a second provider here made readers that only `read` this one wait forever).
  final db = ref.watch(databaseProvider);
  final serverDay = (db.select(db.attendanceDays)..where((t) => t.businessDate.equals(today))).watchSingleOrNull();
  final out = StreamController<AttendanceDay>();
  List<AttendanceEventIn>? events;
  AttendanceDayRow? server;
  var serverRead = false;
  void emit() {
    final ev = events;
    if (ev == null || !serverRead || out.isClosed) return;
    final day = computeDay(ev, dhakaMidnightUtc: s.dhakaMidnightUtc(), dutyStart: duty.start, graceMin: duty.lateGraceMin, rules: rules);
    final sv = server;
    final override = DayOverride.decode(sv?.overrideJson);
    // FR-M-093: an admin's override of today always wins: the server's late (often none) replaces the estimate.
    if (sv != null && override != null) {
      out.add(day.withLate(sv.lateMin, lateKindOf(wire: sv.lateKind, lateMin: sv.lateMin, rules: rules), override: override));
      return;
    }
    out.add(sv == null || sv.firstIn == null || sv.lateKind == null || day.firstIn == null
        ? day
        : day.withLate(sv.lateMin, lateKindOf(wire: sv.lateKind, lateMin: sv.lateMin, rules: rules)));
  }

  final subs = [
    s.watchToday(today).listen((e) {
      events = e;
      emit();
    }, onError: out.addError),
    serverDay.listen((r) {
      server = r;
      serverRead = true;
      emit();
    }, onError: out.addError),
  ];
  ref.onDispose(() {
    for (final x in subs) {
      unawaited(x.cancel());
    }
    unawaited(out.close());
  });
  return out.stream;
});

/// The late rules of the settings snapshot (FR-ATT-015); a month's own `rules` win on the month screen.
final lateRulesProvider = Provider<LateRules>((ref) => LateRules.fromSettings(ref.watch(serverSettingsProvider)));

// ── my month (FR-M-087, contract 1.55.0 GET /attendance/me/month) ────────────

/// One day of the month screen.
class MonthDay {
  const MonthDay({required this.row, required this.kind});
  final AttendanceDayRow row;
  final LateKind kind;
  String get date => row.businessDate;

  /// FR-M-093: the admin's override of the day, if any.
  DayOverride? get override => DayOverride.decode(row.overrideJson);
  bool get halfDay => kind == LateKind.big || row.halfDay || (override?.isHalfDay ?? false);

  /// The present days this day counts (the server's `countedPresent`, 1.60.0).
  double get counted => countedPresentOf(counted: row.countedPresent, firstIn: row.firstIn, halfDay: halfDay);
}

/// What the month screen shows: the synced days of the month (from this phone's database, so it works offline)
/// and the month's late summary: the server's answer when one was fetched (cached), otherwise worked out from
/// the days on the phone ([fromServer] false).
class MonthView {
  const MonthView({required this.month, required this.days, required this.summary, required this.rules, required this.fromServer, this.fetchedAt, this.exempt = false, this.upcoming = const {}});
  final String month;
  final List<MonthDay> days;

  /// FR-M-107 (contract 1.79.0): the kind of each date still to come (working, weekly_off, holiday, leave) from the
  /// last fetch; empty when never fetched or from an older server.
  final Map<String, String> upcoming;
  final LateMonthSummary summary;
  final LateRules rules;
  final bool fromServer;
  final DateTime? fetchedAt;

  /// The server says this user gives no attendance (summary null): nothing is shown.
  final bool exempt;

  /// FR-M-093: present days of the month as the server counts them (`countedPresent`, overrides included).
  double get presentDays => days.fold(0, (s, d) => s + d.counted);
}

String _monthKey(String month) => 'attendance.month.$month';

extension AttendanceMonthService on AttendanceService {
  /// Fetches the month from the server (online only), stores its days like the sync does and caches the summary
  /// and rules. Returns false when offline or the server failed; the screen then shows what the phone has.
  Future<bool> refreshMonth(String month) async {
    if (!_ref.read(attendanceRequiredProvider)) return false;
    final Json j;
    try {
      j = await _ref.read(fieldApiProvider).myAttendanceMonth(month);
    } catch (_) {
      return false;
    }
    final handler = AttendanceDayPullHandler();
    await _db.transaction(() async {
      for (final d in (j['days'] as List? ?? const []).whereType<Json>()) {
        // FR-M-130: one day the phone cannot read is skipped; it never drops the rest of the month.
        if (d['businessDate'] is! String) continue;
        try {
          await handler.upsert(_db, d['businessDate'] as String, d);
        } catch (_) {}
      }
      await _db.kvSet(_monthKey(month), jsonEncode({
        'summary': j['summary'],
        'rules': j['rules'],
        // 1.79.0 (FR-ATT-019, FR-M-107): the dates still to come with their kind, so the month shows offline too.
        'upcoming': j['upcoming'],
        // 1.94.0: the server says outright that attendance is not required of this user (older: summary null).
        if (j['exempt'] == true) 'exempt': true,
        'fetchedAt': _clock.nowUtc().toIso8601String(),
      }));
    });
    return true;
  }
}

/// Fetch of one month; the screen watches it and a pull runs it again. Never throws.
final attendanceMonthRefreshProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, month) => ref.read(attendanceServiceProvider).refreshMonth(month),
);

final _monthRowsProvider = StreamProvider.autoDispose.family<List<AttendanceDayRow>, String>((ref, month) {
  final db = ref.watch(databaseProvider);
  final today = ref.watch(businessDateProvider);
  return (db.select(db.attendanceDays)
        ..where((t) => t.businessDate.like('$month-%') & t.businessDate.isSmallerOrEqualValue(today))
        ..orderBy([(t) => OrderingTerm.desc(t.businessDate)]))
      .watch();
});

final _monthCacheProvider = StreamProvider.autoDispose.family<String?, String>(
  (ref, month) => ref.watch(databaseProvider).kvWatch(_monthKey(month)),
);

/// The month screen's data; null while the phone's database is still loading.
final attendanceMonthProvider = Provider.autoDispose.family<MonthView?, String>((ref, month) {
  final rows = ref.watch(_monthRowsProvider(month)).value;
  final cache = ref.watch(_monthCacheProvider(month));
  if (rows == null || cache.isLoading) return null;
  Map<String, dynamic>? cached;
  try {
    final raw = cache.value;
    final v = raw == null ? null : jsonDecode(raw);
    cached = v is Map<String, dynamic> ? v : null;
  } on FormatException {
    cached = null;
  }
  final settingsRules = ref.watch(lateRulesProvider);
  final rules = cached?['rules'] is Map ? LateRules.fromJson((cached!['rules'] as Map).cast<String, dynamic>(), fallback: settingsRules) : settingsRules;
  final days = [for (final r in rows) MonthDay(row: r, kind: lateKindOf(wire: r.lateKind, lateMin: r.lateMin, rules: rules))];
  final local = LateMonthSummary.fromDays([for (final d in days) (date: d.date, lateMin: d.row.lateMin, kind: d.kind)], month: month, rules: rules);
  final server = cached == null ? null : LateMonthSummary.fromJson(cached['summary']);
  return MonthView(
    month: month,
    days: days,
    // The server's counters, with the phone's marks of which small late day completes a group.
    summary: server == null
        ? local
        : LateMonthSummary(
            smallLateCount: server.smallLateCount,
            bigLateCount: server.bigLateCount,
            bigLateHalfDays: server.bigLateHalfDays,
            smallLateAbsences: server.smallLateAbsences,
            bigLateAbsentDays: server.bigLateAbsentDays,
            lateDeductionDays: server.lateDeductionDays,
            absenceDates: local.absenceDates,
          ),
    rules: rules,
    fromServer: server != null,
    fetchedAt: DateTime.tryParse((cached?['fetchedAt'] as String?) ?? '')?.toUtc(),
    exempt: cached != null && (cached['exempt'] == true || (cached.containsKey('summary') && cached['summary'] == null)),
    upcoming: upcomingKinds(cached?['upcoming']),
  );
});

/// Recent attendance days from the server snapshot (most recent first, up to 60).
final recentAttendanceDaysProvider = StreamProvider<List<AttendanceDayRow>>((ref) {
  final db = ref.watch(databaseProvider);
  final today = ref.watch(businessDateProvider);
  return (db.select(db.attendanceDays)
        ..where((t) => t.businessDate.isSmallerOrEqualValue(today))
        ..orderBy([(t) => OrderingTerm.desc(t.businessDate)])
        ..limit(60))
      .watch();
});

/// Ticks every 30 s so durations on screen stay fresh.
final minuteTickerProvider = StreamProvider<DateTime>((ref) async* {
  final clock = ref.watch(clockProvider);
  yield clock.nowUtc();
  yield* Stream.periodic(const Duration(seconds: 30), (_) => clock.nowUtc());
});

// ── admin override push (FR-M-093, contract 1.60.0) ──────────────────────────

/// Push type sent when an admin overrides one of my days: `{type, businessDate, status}`, visible, general channel.
const attendanceOverriddenType = 'attendance.overridden';

/// Pulls at once (the server also puts the day on the change feed), the same debounced way as a `sync` push. True
/// for this type: the push service still shows it in front, because it has a route to open.
bool handleOverridePush(Ref ref, Map<String, dynamic> data) {
  if (data['type'] != attendanceOverriddenType) return false;
  ref.read(pushSyncTriggerProvider).handle(const {'type': 'sync'});
  return true;
}

/// The day the notification is about: My month on that day; null for any other message or a malformed date.
String? overridePushRoute(Map<String, dynamic> data) {
  if (data['type'] != attendanceOverriddenType) return null;
  final d = data['businessDate'];
  if (d is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d)) return '/attendance/month';
  return '/attendance/month?month=${d.substring(0, 7)}&day=$d';
}
