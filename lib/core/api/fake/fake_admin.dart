import '../../time/clock.dart';
import '../api_models.dart';

/// The office routes of field-api (`openapi.yaml`) that the app's Admin tab reads (FR-M-098), for the demo build
/// and tests. Off by default: the demo user is field staff. [enabled] makes the signed-in user an office user that
/// holds [keys]; a key in [denied] answers 403 as the server would after the office took it away.
class FakeAdmin {
  FakeAdmin(this.clock);
  final Clock clock;

  bool enabled = false;
  final denied = <String>{};

  /// Office keys a super admin holds by default (master catalog §3.1), as far as the app's admin screens use them.
  static const keys = [
    'report.view', 'location.view', 'attendance.view', 'attendance.override', 'user.view', //
    // Phase 2 (FR-M-099).
    'inbox.view', 'collection.void', 'collection.resolve', 'tag.approve', 'device.manage', 'target.view', 'attendance.manage',
    'customer.location.approve', 'location.history.view',
    // Phase 3 (FR-M-100).
    'payroll.view', 'settings.manage', 'notification.broadcast', 'audit.view', 'user.manage', 'erp.sync',
    'target.manage',
    // 1.65.0 (FR-CUS-025).
    'customer.address.approve', 'customer.address.manage', 'customer.phone.change',
    // 1.20.0 (FR-M-135).
    'task.view', 'task.manage',
    // 1.48.0 (FR-M-136).
    'request.view', 'request.manage', 'request.important.manage',
    // FR-M-138.
    'assignment.view', 'assignment.manage',
  ];

  /// Every `GET /reports/staff-activity` query.
  final activityAsks = <Map<String, dynamic>>[];

  Json _activity(Map<String, dynamic> q) {
    final month = q['period'] == 'month';
    final k = month ? 20 : 1;
    Json row(String id, {required int visits, required int collected, required int kept, int broken = 0, bool linked = true}) {
      final u = staff.firstWhere((x) => x['id'] == id);
      return {
        'user': {'id': id, 'name': u['name'], 'employeeCode': 'FS${id.substring(5)}', 'branchCode': branchCodes[(u['branchIds'] as List).first]}, //
        'visits': visits * k, 'uniqueCustomers': (visits * k * 0.8).round(), 'coworkVisits': k > 1 ? 3 : 0,
        'promises': {'made': (kept + broken + 2) * k, 'kept': kept * k, 'broken': broken * k, 'partiallyKept': k > 1 ? 2 : 0},
        'repeatPromises': [
          if (id == 'u-fs-021') {'customer': {'id': 'c-1006', 'name': {'bn': 'হাসান আলী', 'en': 'Hasan Ali'}, 'code': 'C-1006'}, 'count': 3, 'broken': 2},
        ],
        'repeatCustomers': id == 'u-fs-021' ? 1 : 0,
        'collections': {'count': 5 * k, 'amountPoisha': collected * k, 'postedPoisha': collected * k - 290000, 'pendingInErpPoisha': 290000},
        'erpLinked': linked,
        'erpPosted': linked ? {'amountPoisha': collected * k - 100000, 'fieldAppPoisha': collected * k - 290000, 'officePoisha': 190000, 'salesPoisha': 2500000 * k, 'salesCount': 2 * k} : null,
        'pins': {'proposed': 3, 'approved': 1, 'rejected': 1, 'pending': 1, 'autoApplied': 0, 'setDirectly': 1},
        'placesCreated': 1, 'customerEdits': {'phonesAdded': 2, 'phonesRemoved': 0, 'tagRequests': 1, 'notes': 4},
        'distanceKm': 18.4 * k, 'presentDays': month ? 12 : 1, 'lateDays': month ? 2 : 0,
      };
    }

    final all = [
      row('u-fs-021', visits: 9, collected: 4200000, kept: 3, broken: 1),
      row('u-fs-022', visits: 4, collected: 1500000, kept: 1),
      row('u-fs-023', visits: 0, collected: 0, kept: 0, linked: false),
      row('u-fs-024', visits: 2, collected: 1500000, kept: 2),
    ];
    final user = q['userId'] as String?;
    return {
      'period': q['period'], 'date': q['date'], 'from': '2026-11-01', 'to': clock.businessDate(), 'branchId': q['branchId'], //
      'erp': {'available': true, 'stale': false, 'erpFetchedAt': _iso(const Duration(minutes: 15))},
      'items': [for (final r in all) if (user == null || (r['user'] as Json)['id'] == user) r],
    };
  }

  Json _activityItems(Map<String, dynamic> q) {
    final kind = q['kind'] as String;
    Json cust(String id, String bn, String en) => {'id': id, 'name': {'bn': bn, 'en': en}, 'code': 'C-${id.substring(2)}'};
    final items = switch (kind) {
      'pins' => [
          {'id': 'lp-1', 'at': _iso(const Duration(hours: 2)), 'status': 'pending', 'customer': cust('c-1001', 'আব্দুল করিম', 'Abdul Karim')},
          {'id': 'lp-9', 'at': _iso(const Duration(days: 2)), 'status': 'approved', 'customer': cust('c-1003', 'রহিমা খাতুন', 'Rahima Khatun')},
        ],
      'notes' => [
          {'id': 'n-1', 'at': _iso(const Duration(hours: 5)), 'category': 'follow_up', 'text': 'বৃহস্পতিবার আবার আসতে বলেছেন', 'customer': cust('c-1002', 'ফাতেমা বেগম', 'Fatema Begum')},
        ],
      'repeat_promises' => [
          {'id': 'c-1006', 'customer': cust('c-1006', 'হাসান আলী', 'Hasan Ali'), 'count': 3, 'broken': 2},
        ],
      _ => [
          {'id': 'a-1', 'at': _iso(const Duration(hours: 3)), 'action': 'customer.phone_added', 'label': {'bn': 'ফোন নম্বর যোগ', 'en': 'Phone added'}, 'summary': {'bn': 'আব্দুল করিম: 017…', 'en': 'Abdul Karim: 017…'}},
        ],
    };
    return {'kind': kind, 'userId': q['userId'], 'from': '2026-11-01', 'to': clock.businessDate(), 'items': items, 'nextCursor': null};
  }

  /// `erp.hrSync` off: the ERP HR routes answer 403 FEATURE_DISABLED.
  bool hrOff = false;

  /// Every `PUT /hr/targets` body.
  final targetPuts = <Json>[];

  /// The monthly ERP targets by user id: (sales, collection) in poisha.
  final erpTargets = <String, (int?, int?)>{'u-fs-021': (5000000, 3000000), 'u-fs-022': (4000000, 2500000)};

  Json _teamPerf(String month) {
    final today = clock.businessDate();
    final cur = today.substring(0, 7);
    final p = month.split('-').map(int.parse).toList();
    final days = DateTime.utc(p[0], p[1] + 1, 0).day;
    final expected = month.compareTo(cur) < 0 ? 100.0 : (month.compareTo(cur) > 0 ? 0.0 : int.parse(today.substring(8)) / days * 100);
    Json row(String id, bool linked, int sales, int coll, {int? fosTarget, int? fosDone}) {
      final u = staff.firstWhere((x) => x['id'] == id);
      final t = erpTargets[id];
      double? pct(int done, int? target) => target == null || target == 0 ? null : (done * 1000 ~/ target) / 10;
      return {
        'user': {'id': id, 'name': u['name'], 'employeeCode': 'FS${id.substring(5)}', 'role': 'field_staff', 'branchCode': branchCodes[(u['branchIds'] as List).first]}, //
        'linked': linked,
        'salesTargetPoisha': linked ? t?.$1 : null, 'collectionTargetPoisha': linked ? t?.$2 : null,
        'salesPoisha': linked ? sales : 0, 'collectionsPoisha': linked ? coll : 0,
        'salesAchievementPct': linked ? pct(sales, t?.$1) : null, 'collectionAchievementPct': linked ? pct(coll, t?.$2) : null,
        'fos': fosTarget == null ? null : {'targetToDatePoisha': fosTarget, 'collectedPoisha': fosDone, 'amountAchievement': fosDone! / fosTarget, 'visitAchievement': 0.8},
      };
    }

    return {
      'month': month, 'branchId': null, 'expectedToDatePct': expected, 'erpFetchedAt': _iso(const Duration(minutes: 20)), 'stale': false, 'linked': 3, //
      'items': [
        row('u-fs-021', true, 2600000, 1800000, fosTarget: 1400000, fosDone: 1500000),
        row('u-fs-022', true, 900000, 600000, fosTarget: 1400000, fosDone: 700000),
        row('u-fs-023', false, 0, 0),
        row('u-fs-024', true, 0, 0, fosTarget: 1400000, fosDone: 1300000),
      ],
    };
  }

  /// Every office decision of phase 2 as `what id [extra]`, e.g. `void col-a1 reason`, `resolve col-c1 retry_post key`.
  final decisions = <String>[];

  /// The next decision answers 503 once (the server was busy), so a retry can be checked.
  bool failNextDecision = false;

  /// Every `PUT …/override` as (userId, date, status, reason).
  final overridePuts = <(String, String, String, String)>[];

  /// A refusal the override answers with: (status, rule).
  ({int status, String rule})? overrideRefusal;

  final staff = <Json>[
    {'id': 'u-fs-021', 'name': {'bn': 'সজীব আহমেদ', 'en': 'Sajib Ahmed'}, 'role': 'field_staff', 'branchIds': ['br-01'], 'active': true},
    {'id': 'u-fs-022', 'name': {'bn': 'মিতু আক্তার', 'en': 'Mitu Akter'}, 'role': 'field_staff', 'branchIds': ['br-01'], 'active': true},
    {'id': 'u-fs-023', 'name': {'bn': 'নাঈম ইসলাম', 'en': 'Naim Islam'}, 'role': 'field_staff', 'branchIds': ['br-01'], 'active': true},
    {'id': 'u-fs-024', 'name': {'bn': 'রুমা বেগম', 'en': 'Ruma Begum'}, 'role': 'field_staff', 'branchIds': ['br-02'], 'active': true},
  ];

  /// The days the board shows, by `userId|date`; seeded for today on first use.
  final _days = <String, Json>{};

  String _iso(Duration ago) => clock.nowUtc().subtract(ago).toIso8601String();

  void _seed(String date) {
    if (_days.keys.any((k) => k.endsWith('|$date'))) return;
    final today = clock.businessDate();
    if (date != today) return;
    Json day(String user, String status, {Duration? inAgo, int lateMin = 0, String lateKind = 'none'}) => {
          'userId': user, 'businessDate': date, 'status': status, //
          'firstIn': inAgo == null ? null : _iso(inAgo), 'lastOut': null, 'lateMin': lateMin, 'lateKind': lateKind,
          'halfDay': false, 'breakMin': 0, 'dutyMin': inAgo?.inMinutes ?? 0, 'overtimeMin': 0, 'flags': const <String>[],
          'gpsOffMin': inAgo == null ? null : 0, 'silentMin': inAgo == null ? null : 0,
          'countedPresent': inAgo != null, 'override': null, 'overrideHistory': const <Json>[], 'erpSync': null,
        };
    for (final d in [
      day('u-fs-021', 'on_duty', inAgo: const Duration(hours: 2)),
      day('u-fs-022', 'on_duty', inAgo: const Duration(hours: 1), lateMin: 25, lateKind: 'small'),
      day('u-fs-023', 'not_started'),
      day('u-fs-024', 'on_break', inAgo: const Duration(hours: 3)),
    ]) {
      _days['${d['userId']}|$date'] = d;
    }
  }

  /// The server is older than 1.63.0: no `/admin/summary`, no `/attendance/overrides`.
  bool before163 = false;

  /// `GET /admin/summary` (1.63.0).
  late Json summary = {
    'date': clock.businessDate(), 'branchId': null, //
    'attendance': {'present': 3, 'late': 1, 'absent': 2, 'onLeave': 0, 'halfDay': 0, 'onDutyNow': 2},
    'approvals': {'pins': 2, 'leave': 1, 'devices': 1, 'deposits': 0, 'requests': null},
    'attention': {'open': 3, 'byType': {'collection.conflict': 1, 'promise.broken': 1, 'tracking.gps_off': 1}},
    'cash': {'onHandPoisha': 9200000, 'overLimitStaff': 1},
    'promises': {'dueToday': 14, 'keptToday': 6, 'brokenYesterday': 3},
    'erp': {'mode': 'live', 'circuit': 'closed', 'lastSuccessAt': _iso(const Duration(minutes: 4)), 'lagSec': 240},
  };

  /// `GET /attendance/overrides`: every change of the days in [from, to], newest first.
  Json _overrideLog(Map<String, dynamic> q) {
    final user = q['userId'] as String?;
    if (user == 'u-fs-021') _seedHistory();
    final from = q['from'] as String, to = q['to'] as String;
    final items = <Json>[
      for (final d in _days.values)
        if ((user == null || d['userId'] == user) && (d['businessDate'] as String).compareTo(from) >= 0 && (d['businessDate'] as String).compareTo(to) <= 0)
          for (final c in (d['overrideHistory'] as List? ?? const []).cast<Json>())
            {
              'user': {'id': d['userId'], 'name': staff.firstWhere((s) => s['id'] == d['userId'])['name'], 'branchCode': 'BRL01'},
              'businessDate': d['businessDate'], 'at': c['at'], 'byName': c['byName'], 'from': c['from'], 'to': c['to'], 'reason': c['reason'],
              'source': c['source'] ?? 'fos', 'current': d['override'],
            },
    ]..sort((a, b) => (b['at'] as String).compareTo(a['at'] as String));
    return {'from': from, 'to': to, 'items': items};
  }

  bool _historySeeded = false;

  /// u-fs-021's earlier days of the current month (the admin month calendar): mostly present, Fridays off, a few
  /// late, a half day, an absent day, a leave day, and one day an admin changed from absent to present.
  void _seedHistory() {
    if (_historySeeded) return;
    _historySeeded = true;
    final today = clock.businessDate();
    final month = today.substring(0, 7);
    final todayN = int.parse(today.substring(8));
    for (var n = 1; n < todayN; n++) {
      final date = '$month-${n.toString().padLeft(2, '0')}';
      final p = date.split('-').map(int.parse).toList();
      final friday = DateTime.utc(p[0], p[1], p[2]).weekday == DateTime.friday;
      final (status, late, half) = friday
          ? ('weekly_off', 0, false)
          : switch (n % 11) {
              3 => ('absent', 0, false),
              9 => ('leave', 0, false),
              2 || 7 => ('late', 18, false),
              5 => ('late', 135, true),
              _ => ('present', 0, false),
            };
      final worked = status == 'present' || status == 'late';
      _days['u-fs-021|$date'] = {
        'userId': 'u-fs-021', 'businessDate': date, 'status': status, //
        'firstIn': worked ? '${date}T03:${(10 + late % 50).toString().padLeft(2, '0')}:00Z' : null,
        'lastOut': worked ? '${date}T12:05:00Z' : null,
        'lateMin': late, 'lateKind': late == 0 ? 'none' : (half ? 'big' : 'small'), 'halfDay': half,
        'breakMin': worked ? 40 : 0, 'dutyMin': worked ? 520 - late : 0, 'overtimeMin': 0, 'flags': const <String>[],
        'gpsOffMin': worked ? 0 : null, 'silentMin': worked ? 0 : null, 'countedPresent': worked,
        'override': null, 'overrideHistory': const <Json>[], 'erpSync': null,
      };
    }
    // An ERP user corrected one day in the ERP (1.63.0 source: erp), with the ERP's own times.
    final erpDay = '$month-${(todayN > 5 ? 5 : 1).toString().padLeft(2, '0')}';
    final erpAt = '${erpDay}T13:00:00Z';
    _days['u-fs-021|$erpDay'] = {
      ...?_days['u-fs-021|$erpDay'],
      'userId': 'u-fs-021', 'businessDate': erpDay,
      'override': {'status': 'present', 'reason': 'Leave: ব্যাংকে কাজ', 'byName': 'Rahim (ERP)', 'at': erpAt, 'source': 'erp'},
      'overrideHistory': [
        {'at': erpAt, 'byName': 'Rahim (ERP)', 'from': null, 'to': 'present', 'reason': 'Leave: ব্যাংকে কাজ', 'source': 'erp'},
      ],
      'erpCorrection': {'status': 'present', 'firstIn': '${erpDay}T03:00:00Z', 'lastOut': '${erpDay}T11:00:00Z', 'reason': 'Leave: ব্যাংকে কাজ', 'byName': 'Rahim (ERP)', 'at': erpAt},
    };
    // An admin changed one absent day to present (seen on the calendar and in the month's log).
    final changed = '$month-${(todayN > 12 ? 12 : 1).toString().padLeft(2, '0')}';
    final at = '${changed}T14:20:00Z';
    _days['u-fs-021|$changed'] = {
      ...?_days['u-fs-021|$changed'],
      'userId': 'u-fs-021', 'businessDate': changed, 'status': 'absent',
      'override': {'status': 'present', 'reason': 'ব্রাঞ্চ মিটিংয়ে ছিলেন', 'byName': 'অফিস অ্যাডমিন', 'at': at},
      'overrideHistory': [
        {'at': at, 'byName': 'অফিস অ্যাডমিন', 'from': null, 'to': 'present', 'reason': 'ব্রাঞ্চ মিটিংয়ে ছিলেন'},
      ],
    };
  }

  // ── Attendance month summary (FR-M-137) ─────────────────────────────────

  /// Every `GET /attendance/summary` query.
  final summaryAsks = <Map<String, dynamic>>[];

  /// `GET /attendance/summary`: every staff member of the branch (or of every branch) in the month. The current month
  /// and the one before have their own figures; earlier months are quieter. A future month has no days yet (zeros),
  /// as the server answers it.
  (int, Object?) _attSummary(Map<String, dynamic> q) {
    summaryAsks.add(Map.of(q));
    final month = q['month'] as String?;
    if (month == null || !RegExp(r'^\d{4}-\d{2}$').hasMatch(month)) return _problem(400, 'VALIDATION_FAILED');
    final current = clock.businessDate().substring(0, 7);
    final back = month == current ? 0 : (month.compareTo(current) > 0 ? -1 : (month == _prevMonth(current) ? 1 : 2));
    final branch = q['branchId'] as String?;
    Json row(String id, List<int> f, {int small = 0, int big = 0, int manual = 0, int overtime = 0, int offWorked = 0}) {
      final u = staff.firstWhere((x) => x['id'] == id);
      final cut = small ~/ 3 + big * 0.5;
      return {
        'userId': id, 'userName': (u['name'] as Json)['bn'], //
        'present': f[0], 'late': small + big, 'absent': f[1], 'leave': f[2], 'holiday': f[3], 'weeklyOff': f[4],
        'lateMin': small * 15 + big * 130, 'breakMin': f[0] * 40, 'dutyMin': f[0] * 480, 'overBreakDays': 0, 'overBreakMin': 0,
        'overtimeMin': overtime, 'overtimeDays': overtime > 0 ? 1 : 0, 'offDaysWorked': offWorked,
        'smallLateCount': small, 'bigLateCount': big, 'bigLateHalfDays': big, 'smallLateAbsences': small ~/ 3, 'bigLateAbsentDays': big * 0.5,
        'lateDeductionDays': cut, 'lateAbsences': cut.floor(), 'manualHalfDays': manual,
      };
    }

    final rows = switch (back) {
      -1 => [for (final u in staff) row(u['id'] as String, const [0, 0, 0, 0, 0])],
      0 => [
          row('u-fs-021', const [10, 1, 1, 0, 2], small: 2, big: 1, overtime: 75),
          row('u-fs-022', const [8, 3, 0, 0, 2], small: 4, manual: 1),
          row('u-fs-023', const [12, 0, 0, 0, 2]),
          row('u-fs-024', const [9, 2, 1, 0, 2], small: 1, offWorked: 1),
        ],
      1 => [
          row('u-fs-021', const [22, 0, 2, 1, 5], small: 1),
          row('u-fs-022', const [20, 2, 1, 1, 5], small: 3, big: 2),
          row('u-fs-023', const [18, 5, 0, 1, 5]),
          row('u-fs-024', const [23, 0, 0, 1, 5]),
        ],
      _ => [for (final u in staff) row(u['id'] as String, const [24, 0, 0, 1, 5])],
    };
    final inBranch = {for (final u in staff) if (branch == null || (u['branchIds'] as List).contains(branch)) u['id']};
    return (200, {'month': month, 'items': [for (final r in rows) if (inBranch.contains(r['userId'])) r]});
  }

  static String _prevMonth(String month) {
    final p = month.split('-').map(int.parse).toList();
    final total = p[0] * 12 + p[1] - 2;
    return '${total ~/ 12}-${((total % 12) + 1).toString().padLeft(2, '0')}';
  }

  /// Branch codes of the demo branches.
  static const branchCodes = {'br-01': 'BRL01', 'br-02': 'PTK02'};

  /// Every `GET /users/directory` `since` asked (null = the full list).
  final directoryAsks = <String?>[];

  /// `UserDirectory`: everyone, or (with [since]) only the users whose `updatedAt` is later.
  Json _directory(String? since) {
    directoryAsks.add(since);
    final rows = [
      for (final u in staff)
        {
          'id': u['id'], 'name': u['name'], 'employeeCode': 'FS${(u['id'] as String).substring(5)}', 'role': u['role'], //
          'active': userActive[u['id']] ?? u['active'] ?? true,
          'homeBranch': {'id': (u['branchIds'] as List).first, 'code': branchCodes[(u['branchIds'] as List).first], 'name': {'bn': 'শাখা', 'en': 'Branch'}},
          'branchCodes': [for (final b in u['branchIds'] as List) branchCodes[b]],
          'updatedAt': (u['updatedAt'] as String?) ?? '2026-11-01T00:00:00Z',
        },
    ];
    return {
      'serverTime': clock.nowUtc().toIso8601String(),
      'items': [for (final r in rows) if (since == null || (r['updatedAt'] as String).compareTo(since) > 0) r],
    };
  }

  (int, Object?) _problem(int status, String code, [Json? details]) =>
      (status, {'type': 'about:blank', 'status': status, 'code': code, 'title': code, 'details': ?details});

  bool _can(String key) => enabled && !denied.contains(key);

  /// Answers an office route, or null when [path] is not one.
  (int, Object?)? handle(String method, String path, Map<String, dynamic> query, Object? body) {
    final ov = RegExp(r'^/attendance/days/([^/]+)/(\d{4}-\d{2}-\d{2})/override$').firstMatch(path);
    final route = switch ((method, path)) {
      ('GET', '/dashboard/overview') => 'report.view',
      ('GET', '/location/latest') => 'location.view',
      ('GET', '/tracking/status') => _can('location.view') ? 'location.view' : 'attendance.view',
      ('GET', '/tracking/gaps') => _can('location.view') ? 'location.view' : 'attendance.view',
      ('GET', '/attendance/days') || ('GET', '/attendance/overrides') || ('GET', '/attendance/summary') => 'attendance.view',
      ('GET', '/admin/summary') => 'report.view',
      ('GET', '/users') || ('GET', '/users/directory') => 'user.view',
      _ => ov != null ? 'attendance.override' : _opsKey(method, path, query),
    };
    if (route == null) return null;
    // A server older than 1.63.0 has neither route.
    if (before163 && (path == '/admin/summary' || path == '/attendance/overrides')) return _problem(404, 'NOT_FOUND');
    if (!_can(route)) return _problem(403, 'FORBIDDEN');
    return switch ((method, path)) {
      ('GET', '/dashboard/overview') => (200, _dashboard()),
      ('GET', '/location/latest') => (200, _latest()),
      ('GET', '/tracking/status') => (200, _tracking()),
      ('GET', '/attendance/days') => (200, _attendanceDays(query)),
      ('GET', '/attendance/overrides') => (200, _overrideLog(query)),
      ('GET', '/attendance/summary') => _attSummary(query),
      ('GET', '/admin/summary') => (200, summary),
      // `User.phone` is on the list too (contract `UserPage`), the same number as the user's own page.
      ('GET', '/users') => (200, {'items': [for (final u in staff) {...u, 'phone': '0171100002${(u['id'] as String).substring((u['id'] as String).length - 1)}'}], 'nextCursor': null}),
      ('GET', '/users/directory') => (200, _directory(query['since'] as String?)),
      _ when ov == null => _ops(method, path, query, (body as Json?) ?? const {}),
      _ => method == 'PUT' ? _override(ov.group(1)!, ov.group(2)!, (body as Json?) ?? const {}) : (200, _history(ov.group(1)!, ov.group(2)!)),
    };
  }

  Json _link(String path) => {'path': path, 'query': const <String, String>{}};
  Json _amount(int poisha, int count, String path) => {'amountPoisha': poisha, 'count': count, 'link': _link(path)};
  Json _count(int count, String path) => {'count': count, 'link': _link(path)};

  Json _dashboard() {
    final today = clock.businessDate();
    _seed(today);
    final days = _days.values.where((d) => d['businessDate'] == today);
    final onDuty = days.where((d) => d['status'] == 'on_duty' || d['status'] == 'on_break').length;
    return {
      'date': today,
      'collected': {'totalPoisha': 18500000, 'cashPoisha': 15000000, 'mobilePoisha': 3500000, 'count': 42, 'targetPoisha': 25000000},
      'visits': {'count': 63, 'uniqueCustomers': 58, 'credit': 61.5, 'target': 80},
      'promises': {'dueToday': 14, 'keptToday': 6, 'brokenYesterday': 3},
      'attendance': {'present': 3, 'late': 1, 'absent': 0, 'onDutyNow': onDuty},
      'cash': {'onHandPoisha': 9200000, 'overLimitStaff': 1, 'pendingDeposits': 2},
      'overdue': {'customers': 87, 'amountPoisha': 412500000, 'badSuggested': 5, 'tagged': 3},
      'erp': {'mode': 'live', 'lastSuccessAt': _iso(const Duration(minutes: 4)), 'lagSec': 240, 'consecutiveFailures': 0, 'circuit': 'closed', 'outboxPending': 3, 'outboxFailed': 0},
      'collections': {
        'today': _amount(18500000, 42, '/collections'),
        'thisMonth': _amount(265000000, 610, '/collections'),
        'previousMonth': _amount(301000000, 702, '/collections'),
        'inRange': _amount(265000000, 610, '/collections'),
        'erpPosted': _amount(15600000, 36, '/collections'),
        'pendingInField': _amount(2900000, 6, '/collections'),
      },
      'promiseStats': {'dueToday': _amount(3150000, 14, '/promises')},
      'overdueCustomers': _amount(412500000, 87, '/customers'),
      'attendanceToday': {
        'present': _count(3, '/attendance/days'),
        'late': _count(1, '/attendance/days'),
        'absent': _count(0, '/attendance/days'),
        'onLeave': _count(0, '/attendance/days'),
        'onDutyNow': _count(onDuty, '/attendance/days'),
        'halfDay': _count(0, '/attendance/days'),
      },
      'pinApprovals': _count(4, '/location-proposals'),
      'cashInHand': _amount(9200000, 3, '/cash/positions'),
    };
  }

  /// Tests: more last locations (e.g. someone the server located without a tracking row).
  final extraLatest = <Json>[];

  List<Json> _latest() => [
        ...extraLatest,
        {'userId': 'u-fs-021', 'name': 'সজীব আহমেদ', 'branchCode': 'BRL01', 'lat': 22.1652, 'lng': 90.4271, 'accuracyM': 12, 'recordedAt': _iso(const Duration(minutes: 2)), 'freshness': 'fresh', 'battery': 0.81, 'onBreak': false, 'mock': false, 'todayVisits': 9, 'todayCollectedPoisha': 4200000, 'source': 'track', 'lowAccuracy': false},
        {'userId': 'u-fs-022', 'name': 'মিতু আক্তার', 'branchCode': 'BRL01', 'lat': 22.1588, 'lng': 90.4199, 'accuracyM': 85, 'recordedAt': _iso(const Duration(minutes: 24)), 'freshness': 'stale', 'battery': 0.34, 'onBreak': false, 'mock': false, 'todayVisits': 4, 'todayCollectedPoisha': 1500000, 'source': 'track', 'lowAccuracy': true},
        {'userId': 'u-fs-024', 'name': 'রুমা বেগম', 'branchCode': 'PTK02', 'lat': 22.1711, 'lng': 90.4355, 'accuracyM': 20, 'recordedAt': _iso(const Duration(hours: 2)), 'freshness': 'lost', 'battery': 0.12, 'onBreak': true, 'mock': false, 'todayVisits': 2, 'todayCollectedPoisha': 0, 'source': 'attendance', 'lowAccuracy': false},
      ];

  List<Json> _tracking() => [
        {'userId': 'u-fs-021', 'name': 'সজীব আহমেদ', 'branchCode': 'BRL01', 'branchId': 'br-01', 'state': 'ok', 'onBreak': false, 'lastPointAt': _iso(const Duration(minutes: 2)), 'lastSignalAt': _iso(const Duration(minutes: 2)), 'lastLocation': null, 'gpsOn': true, 'permission': 'always', 'batteryOptimized': false, 'appVersion': '0.13.0', 'deviceStateAt': _iso(const Duration(minutes: 2)), 'incident': null},
        {'userId': 'u-fs-022', 'name': 'মিতু আক্তার', 'branchCode': 'BRL01', 'branchId': 'br-01', 'state': 'gps_off', 'onBreak': false, 'lastPointAt': _iso(const Duration(minutes: 24)), 'lastSignalAt': _iso(const Duration(minutes: 3)), 'lastLocation': null, 'gpsOn': false, 'permission': 'always', 'batteryOptimized': false, 'appVersion': '0.13.0', 'deviceStateAt': _iso(const Duration(minutes: 3)), 'incident': {'id': 'inc-1', 'kind': 'gps_off', 'reason': 'gps_off', 'since': _iso(const Duration(minutes: 22)), 'openedAt': _iso(const Duration(minutes: 17)), 'resolvedAt': null, 'resolvedBy': null}},
        {'userId': 'u-fs-024', 'name': 'রুমা বেগম', 'branchCode': 'PTK02', 'branchId': 'br-02', 'state': 'tracking_lost', 'onBreak': true, 'lastPointAt': _iso(const Duration(hours: 2)), 'lastSignalAt': _iso(const Duration(hours: 2)), 'lastLocation': null, 'gpsOn': null, 'permission': null, 'batteryOptimized': null, 'appVersion': '0.12.0', 'deviceStateAt': null, 'incident': null},
      ];

  List<Json> _attendanceDays(Map<String, dynamic> q) {
    final from = q['from'] as String;
    final to = q['to'] as String;
    final user = q['userId'] as String?;
    _seed(from);
    if (user == 'u-fs-021') _seedHistory();
    return [
      for (final d in _days.values)
        if ((d['businessDate'] as String).compareTo(from) >= 0 && (d['businessDate'] as String).compareTo(to) <= 0 && (user == null || d['userId'] == user)) d,
    ];
  }

  Json _history(String userId, String date) {
    final d = _days['$userId|$date'];
    return {'userId': userId, 'businessDate': date, 'override': d?['override'], 'erpSync': d?['erpSync'], 'items': d?['overrideHistory'] ?? const <Json>[]};
  }

  (int, Object?) _override(String userId, String date, Json body) {
    final status = body['status'] as String?;
    final reason = ((body['reason'] as String?) ?? '').trim();
    if (status == null || reason.length < 5) return _problem(400, 'VALIDATION_FAILED');
    if (date.compareTo(clock.businessDate()) > 0) return _problem(422, 'BUSINESS_RULE', {'rule': 'FUTURE_DATE'});
    if (overrideRefusal case final r?) return _problem(r.status, r.status == 409 ? 'INVALID_STATE' : 'BUSINESS_RULE', {r.status == 409 ? 'reason' : 'rule': r.rule});
    if (!staff.any((s) => s['id'] == userId)) return _problem(404, 'NOT_FOUND');
    overridePuts.add((userId, date, status, reason));
    _seed(date);
    if (userId == 'u-fs-021') _seedHistory();
    final before = _days['$userId|$date'] ?? {'userId': userId, 'businessDate': date, 'status': 'absent', 'lateMin': 0, 'lateKind': 'none', 'overrideHistory': const <Json>[]};
    final prev = (before['override'] as Json?)?['status'] as String?;
    final at = clock.nowUtc().toIso8601String();
    final change = {'at': at, 'byName': 'অফিস অ্যাডমিন', 'from': prev, 'to': status, 'reason': reason};
    final next = {
      ...before,
      'override': status == 'auto' ? null : {'status': status, 'reason': reason, 'byName': 'অফিস অ্যাডমিন', 'at': at},
      'overrideHistory': [...(before['overrideHistory'] as List? ?? const []), change],
      if (status != 'auto') 'lateMin': 0,
      if (status != 'auto') 'lateKind': 'none',
    };
    _days['$userId|$date'] = next;
    return (200, next);
  }

  // ── Phase 2, operations (FR-M-099) ──

  /// Collections in the office list; `conflict` rows also make up the conflicts list.
  final collections = <Json>[
    {'id': 'col-a1', 'customer': {'id': 'c-1001', 'name': {'bn': 'আব্দুল করিম', 'en': 'Abdul Karim'}, 'code': 'C-1001'}, 'collector': {'id': 'u-fs-021', 'name': 'সজীব আহমেদ'}, 'amountPoisha': 250000, 'method': 'cash', 'receiptNo': 'BRL01-FS021-000201', 'status': 'received', 'recordedAt': '2026-11-15T03:10:00Z', 'conflict': null, 'flags': <String>[]},
    {'id': 'col-a2', 'customer': {'id': 'c-1003', 'name': {'bn': 'রহিমা খাতুন', 'en': 'Rahima Khatun'}, 'code': 'C-1003'}, 'collector': {'id': 'u-fs-022', 'name': 'মিতু আক্তার'}, 'amountPoisha': 180000, 'method': 'bkash', 'receiptNo': 'BRL01-FS022-000077', 'status': 'posted', 'recordedAt': '2026-11-15T02:40:00Z', 'conflict': null, 'flags': <String>[]},
    {'id': 'col-c1', 'customer': {'id': 'c-1008', 'name': {'bn': 'জসিম উদ্দিন', 'en': 'Jasim Uddin'}, 'code': 'C-1008'}, 'collector': {'id': 'u-fs-021', 'name': 'সজীব আহমেদ'}, 'amountPoisha': 120000, 'method': 'cash', 'receiptNo': 'BRL01-FS021-000199', 'status': 'conflict', 'recordedAt': '2026-11-14T09:00:00Z', 'conflict': {'code': 'PLAN_SETTLED', 'message': {'bn': 'ইনভয়েস অফিসে আগেই শোধ হয়েছে', 'en': 'The invoice was already paid at the office'}, 'raisedAt': '2026-11-14T09:05:00Z'}, 'flags': <String>[]},
  ];

  final leave = <Json>[
    {'id': 'lv-1', 'userId': 'u-fs-022', 'userName': 'মিতু আক্তার', 'type': 'sick', 'from': '2026-11-17', 'to': '2026-11-18', 'days': 2, 'reason': 'জ্বর', 'status': 'pending',
      // 1.100.0 (FR-ATT-020): for approvers, other leave in the branch on those dates and this year's approved days.
      'overlapsWith': [{'id': 'lv-0', 'userId': 'u-fs-021', 'userName': 'সজীব আহমেদ', 'from': '2026-11-18', 'to': '2026-11-19', 'status': 'approved'}],
      'takenDaysThisYear': 6},
  ];
  final pins = <Json>[
    {'id': 'lp-1', 'customer': {'id': 'c-1005', 'name': {'bn': 'নুরুল ইসলাম', 'en': 'Nurul Islam'}, 'code': 'C-1005', 'current': {'lat': 22.1612, 'lng': 90.4231}}, 'lat': 22.1626, 'lng': 90.4249, 'accuracyM': 12, 'photoMediaId': 'md-pin-1', 'note': 'দোকানের পেছনের গলি', 'proposer': {'id': 'u-fs-021', 'name': 'সজীব আহমেদ'}, 'status': 'pending', 'method': 'gps', 'deviceMock': false, 'createdAt': '2026-11-15T02:00:00Z'},
    {'id': 'lp-2', 'customer': {'id': 'c-1007', 'name': {'bn': 'আমেনা খাতুন', 'en': 'Amena Khatun'}, 'code': 'C-1007', 'current': null}, 'lat': 22.1590, 'lng': 90.4180, 'accuracyM': 0, 'proposer': {'id': 'u-fs-022', 'name': 'মিতু আক্তার'}, 'status': 'pending', 'method': 'map', 'deviceDistanceM': 640, 'deviceMock': true, 'createdAt': '2026-11-15T03:00:00Z'},
  ];
  final tagReviews = <Json>[
    {'eventId': 'tg-1', 'kind': 'approval', 'customer': {'id': 'c-1004', 'code': 'C-1004', 'name': {'bn': 'সালমা বেগম', 'en': 'Salma Begum'}, 'totalOutstandingPoisha': 1250000}, 'requested': {'state': 'pending', 'severity': 'bad', 'reason': 'ফোন ধরে না'}, 'requestedBy': {'id': 'u-fs-022', 'name': 'মিতু আক্তার'}, 'createdAt': '2026-11-15T01:00:00Z'},
  ];
  final devices = <Json>[
    {'id': 'dv-1', 'deviceId': 'a1', 'userId': 'u-fs-023', 'model': 'Samsung A15', 'androidVersion': '14', 'appVersion': '0.13.0', 'status': 'pending_approval', 'lastSeenAt': '2026-11-15T03:30:00Z', 'likelyReinstall': true, 'rooted': false, 'emulator': false},
    {'id': 'dv-2', 'deviceId': 'b2', 'userId': 'u-fs-021', 'model': 'Xiaomi Redmi 12', 'androidVersion': '13', 'appVersion': '0.13.0', 'status': 'active', 'lastSeenAt': '2026-11-15T03:58:00Z'},
  ];
  final inbox = <Json>[
    {
      'id': 'ib-1', 'type': 'collection.conflict', 'severity': 'high', 'summary': {'bn': 'জসিম উদ্দিনের ৳1,200 কালেকশন ERP নেয়নি', 'en': 'ERP refused ৳1,200 from Jasim Uddin'}, //
      'status': 'open', 'createdAt': '2026-11-14T09:05:00Z', 'link': '/collections/col-c1', 'typeLabel': {'bn': 'কালেকশনে গরমিল', 'en': 'Collection conflict'},
      'context': {'staff': {'id': 'u-fs-021', 'name': {'bn': 'সজীব আহমেদ', 'en': 'Sajib Ahmed'}, 'branchCode': 'BRL01'}, 'customer': {'id': 'c-1008', 'name': {'bn': 'জসিম উদ্দিন', 'en': 'Jasim Uddin'}, 'code': 'C-1008'}, 'amountPoisha': 120000},
    },
    {
      'id': 'ib-2', 'type': 'tracking.gps_off', 'severity': 'medium', 'summary': {'bn': 'মিতু আক্তারের GPS বন্ধ', 'en': 'Mitu Akter has GPS off'}, //
      'status': 'open', 'createdAt': '2026-11-15T03:43:00Z', 'typeLabel': {'bn': 'GPS বন্ধ', 'en': 'GPS off'},
      'context': {'staff': {'id': 'u-fs-022', 'name': {'bn': 'মিতু আক্তার', 'en': 'Mitu Akter'}, 'branchCode': 'BRL01'}},
    },
    {
      'id': 'ib-3', 'type': 'promise.broken', 'severity': 'medium', 'summary': {'bn': 'হাসান আলী কথা রাখেননি', 'en': 'Hasan Ali broke a promise'}, //
      'status': 'open', 'createdAt': '2026-11-15T02:00:00Z', 'link': '/promises/pr-b1', 'typeLabel': {'bn': 'কথা রাখেননি', 'en': 'Promise broken'},
      'context': {
        'staff': {'id': 'u-fs-021', 'name': {'bn': 'সজীব আহমেদ', 'en': 'Sajib Ahmed'}, 'branchCode': 'BRL01'},
        'maker': {'id': 'u-of-001', 'name': {'bn': 'রিনা অফিস', 'en': 'Rina Office'}, 'branchCode': 'BRL01'},
        'customer': {'id': 'c-1006', 'name': {'bn': 'হাসান আলী', 'en': 'Hasan Ali'}, 'code': 'C-1006'},
        'amountPoisha': 300000, 'date': '2026-11-12', 'breakCount': 3, 'promiseId': 'pr-b1',
      },
    },
  ];

  /// Every `POST /inbox/{id}/snooze` as (id, until).
  final snoozes = <(String, String)>[];

  /// `GET /visits` of [date] (contract 1.81.0, FR-VIS-007): one near the pin, one far, one off duty (no point kept).
  List<Json> visits(String date) {
    Json v(String id, String user, String userName, String customer, String bn, String en, String time, {Json? geo, Json? pin, int? dist, String? reason, List<String> flags = const []}) => {
          'id': id, 'clientId': '0190a0b0-0000-7000-8000-00000000000${id.substring(id.length - 1)}', 'customerId': customer, 'userId': user, 'userName': userName,
          'checkInAt': '${date}T$time:00+06:00', 'checkOutAt': null, 'outcome': 'not_home', 'geo': geo, 'geoUnavailableReason': ?reason,
          'customerPin': pin, 'distanceToPinM': dist, 'flags': flags, 'photoMediaIds': const <String>[], 'source': 'manual', 'coWork': null,
          'customer': {'id': customer, 'name': {'bn': bn, 'en': en}, 'code': 'C-${customer.substring(2)}'}, 'user': {'id': user, 'name': userName},
          'businessDate': date, 'checkInLocalTime': time,
        };
    return [
      v('vi-3', 'u-fs-022', 'মিতু আক্তার', 'c-1006', 'হাসান আলী', 'Hasan Ali', '20:10', pin: {'lat': 22.1640, 'lng': 90.4250}, reason: 'off_duty', flags: const ['off_duty']),
      v('vi-2', 'u-fs-022', 'মিতু আক্তার', 'c-1002', 'ফাতেমা বেগম', 'Fatema Begum', '11:40', geo: {'lat': 22.1625, 'lng': 90.4210, 'accuracyM': 18, 'mock': false, 'fixAt': '${date}T05:40:00Z'}, pin: {'lat': 22.1588, 'lng': 90.4199}, dist: 420, flags: const ['far_from_pin']),
      v('vi-1', 'u-fs-021', 'সজীব আহমেদ', 'c-1001', 'রহিম উদ্দিন', 'Rahim Uddin', '10:15', geo: {'lat': 22.1653, 'lng': 90.4272, 'accuracyM': 9, 'mock': false, 'fixAt': '${date}T04:15:00Z'}, pin: {'lat': 22.1652, 'lng': 90.4271}, dist: 14),
    ];
  }

  bool _isAdminPromiseList(Map<String, dynamic> q) => q['customerId'] == null;

  String? _opsKey(String method, String path, Map<String, dynamic> q) => switch ((method, path)) {
        ('GET', '/collections') || ('GET', '/collections/conflicts') => 'collection.view',
        ('GET', '/cash/positions') || ('GET', '/cash/deposits') => 'cash.view',
        ('GET', '/promises') when _isAdminPromiseList(q) => 'promise.view',
        ('GET', '/visits') => 'visit.view',
        ('GET', '/inbox') => 'inbox.view',
        ('GET', '/search') => 'customer.view',
        ('GET', '/location-proposals') => 'customer.location.approve',
        ('GET', '/leave-requests') when q['status'] != null => 'attendance.manage',
        ('GET', '/tags/review-queue') => 'tag.approve',
        ('GET', '/devices') => 'device.manage',
        ('GET', '/location/history') || ('GET', '/location/stops') => 'location.history.view',
        ('GET', _) when RegExp(r'^/media/[^/]+/url$').hasMatch(path) => 'customer.location.approve',
        ('GET', '/targets') => 'target.view',
        ('GET', _) when RegExp(r'^/targets/users/[^/]+/history$').hasMatch(path) => 'target.view',
        ('PUT', _) when RegExp(r'^/targets/users/[^/]+$').hasMatch(path) => 'target.manage',
        ('POST', _) when RegExp(r'^/targets/users/[^/]+/clear$').hasMatch(path) => 'target.manage',
        ('POST', _) when RegExp(r'^/collections/[^/]+/void$').hasMatch(path) => 'collection.void',
        ('POST', _) when RegExp(r'^/collections/[^/]+/resolve$').hasMatch(path) => 'collection.resolve',
        ('POST', _) when RegExp(r'^/inbox/[^/]+/(resolve|snooze)$').hasMatch(path) => 'inbox.view',
        ('GET', '/reports/broken-promises') => 'report.view',
        ('POST', _) when RegExp(r'^/location-proposals/[^/]+/decision$').hasMatch(path) => 'customer.location.approve',
        ('POST', _) when RegExp(r'^/leave-requests/[^/]+/decision$').hasMatch(path) => 'attendance.manage',
        ('POST', _) when RegExp(r'^/tags/review-queue/[^/]+/decision$').hasMatch(path) => 'tag.approve',
        ('POST', _) when RegExp(r'^/devices/[^/]+/approve$').hasMatch(path) => 'device.manage',
        ('GET', _) when RegExp(r'^/users/[^/]+(/device-health)?$').hasMatch(path) => path.endsWith('/device-health') ? 'attendance.view' : 'user.view',
        _ => _moreKey(method, path) ?? _taskKey(method, path) ?? _moveKey(method, path, q),
      };

  (int, Object?) _ops(String method, String path, Map<String, dynamic> q, Json body) {
    if (_taskKey(method, path) != null) return _taskRoute(method, path, q, body);
    if (_moveKey(method, path, q) != null) return _moveRoute(method, path, q, body);
    if (path.startsWith('/targets/users/')) return _userTargetRoute(method, path, body);
    if (_moreKey(method, path) != null) return _more(method, path, q, body);
    final seg = path.split('/');
    final id = seg.length > 2 ? seg[2] : '';
    final reason = ((body['reason'] as String?) ?? '').trim();
    switch ((method, path)) {
      case ('GET', '/collections'):
        final status = q['status'] as String?;
        final from = q['from'] as String?;
        final all = [for (final c in collections) if ((status == null || c['status'] == status) && (from == null || _dhakaDay(c['recordedAt'] as String) == from)) c];
        final limit = int.tryParse('${q['limit'] ?? ''}') ?? 50;
        final totals = <String, int>{};
        for (final c in all) {
          if ('${c['status']}'.contains('void')) continue;
          totals.update('${c['method']}', (v) => v + (c['amountPoisha'] as int), ifAbsent: () => c['amountPoisha'] as int);
        }
        // 1.98.0 (FR-COL-018): the whole filter by ERP stage, as field-api counts it.
        Json stage(Set<String> statuses) {
          final rows = [for (final c in all) if (statuses.contains(c['status'])) c];
          return {'poisha': rows.fold<int>(0, (s, c) => s + (c['amountPoisha'] as int)), 'count': rows.length};
        }
        return (200, {
          'items': all.take(limit).toList(),
          'nextCursor': all.length > limit ? 'p2' : null,
          'totals': totals,
          'totalsByStage': {'posted': stage({'posted', 'resolved_posted'}), 'waiting': stage({'received', 'posting'}), 'problem': stage({'conflict', 'posting_failed'})},
        });
      case ('GET', '/collections/conflicts'):
        return (200, {'items': [for (final c in collections) if (c['status'] == 'conflict' || c['status'] == 'posting_failed') c], 'nextCursor': null});
      case ('GET', '/cash/positions'):
        return (200, [
          {'userId': 'u-fs-021', 'userName': 'সজীব আহমেদ', 'onHandPoisha': 5200000, 'limitPoisha': 5000000, 'state': 'exceeded', 'oldestUndepositedAt': '2026-11-14T05:00:00Z'},
          {'userId': 'u-fs-022', 'userName': 'মিতু আক্তার', 'onHandPoisha': 1500000, 'limitPoisha': 5000000, 'state': 'ok', 'oldestUndepositedAt': '2026-11-15T03:00:00Z'},
        ]);
      case ('GET', '/cash/deposits'):
        return (200, {'items': [{'id': 'dp-1', 'userId': 'u-fs-022', 'userName': 'মিতু আক্তার', 'amountPoisha': 3200000, 'nonCashPoisha': 450000, 'status': 'submitted', 'destination': 'branch_cashier', 'depositedAt': '2026-11-14T11:00:00Z'}], 'nextCursor': null});
      case ('GET', '/visits'):
        return (200, {'items': [for (final v in visits(clock.businessDate())) if (q['userId'] == null || v['userId'] == q['userId']) if (q['date'] == null || q['date'] == clock.businessDate()) v], 'nextCursor': null});
      case ('GET', '/promises'):
        final broken = q['brokenWithoutFollowUp'] == 'true';
        return (200, {
          'items': [
            if (broken) {'id': 'pr-b1', 'customer': {'id': 'c-1006', 'name': {'bn': 'হাসান আলী', 'en': 'Hasan Ali'}, 'code': 'C-1006', 'breakCount': 3}, 'createdByName': 'সজীব আহমেদ', 'owner': {'id': 'u-fs-021', 'name': {'bn': 'সজীব আহমেদ', 'en': 'Sajib Ahmed'}, 'branchCode': 'BRL01'}, 'promisedDate': '2026-11-12', 'promisedAmountPoisha': 300000, 'paidTowardsPoisha': 100000, 'status': 'partially_kept', 'attempt': 2},
            if (!broken) {'id': 'pr-d1', 'customer': {'id': 'c-1002', 'name': {'bn': 'ফাতেমা বেগম', 'en': 'Fatema Begum'}, 'code': 'C-1002'}, 'createdByName': 'মিতু আক্তার', 'promisedDate': clock.businessDate(), 'promisedAmountPoisha': 200000, 'paidTowardsPoisha': 0, 'status': 'open', 'attempt': 1},
            // FR-M-164: made by the office for a customer assigned to a field staff member (owner ≠ maker, 1.64.0).
            if (!broken) {'id': 'pr-d2', 'customer': {'id': 'c-1003', 'name': {'bn': 'রহিম উদ্দিন', 'en': 'Rahim Uddin'}, 'code': 'C-1003'}, 'createdBy': 'u-of-001', 'createdByName': 'রিনা অফিস', 'maker': {'id': 'u-of-001', 'name': 'রিনা অফিস', 'branchCode': 'BRL01'}, 'owner': {'id': 'u-fs-021', 'name': {'bn': 'সজীব আহমেদ', 'en': 'Sajib Ahmed'}, 'branchCode': 'BRL01'}, 'promisedDate': clock.businessDate(), 'promisedAmountPoisha': 150000, 'paidTowardsPoisha': 0, 'status': 'open', 'attempt': 1},
          ],
          'nextCursor': null,
        });
      case ('GET', '/inbox'):
        final status = (q['status'] as String?) ?? 'open';
        return (200, {'items': [for (final i in inbox) if (i['status'] == status) i], 'counts': {'open': inbox.where((i) => i['status'] == 'open').length}, 'nextCursor': null});
      case ('GET', '/reports/broken-promises'):
        Json staffRef(String id, String bn, String en, int count) => {'id': id, 'name': {'bn': bn, 'en': en}, 'branchCode': 'BRL01', 'count': count};
        return (200, {
          'from': q['from'] ?? '2026-10-17', 'to': q['to'] ?? clock.businessDate(), 'groupBy': 'customer', 'truncated': false, //
          'totals': {'broken': 5, 'partiallyKept': 2, 'customers': 2, 'staff': 2},
          'items': [
            {
              'customer': {'id': 'c-1006', 'name': {'bn': 'হাসান আলী', 'en': 'Hasan Ali'}, 'code': 'C-1006', 'breakCount': 6}, //
              'staff': [staffRef('u-fs-021', 'সজীব আহমেদ', 'Sajib Ahmed', 3), staffRef('u-fs-022', 'মিতু আক্তার', 'Mitu Akter', 1)],
              'broken': 3, 'partiallyKept': 1, 'promisedPoisha': 1100000, 'paidTowardsPoisha': 100000, 'lastPromisedDate': '2026-11-12', 'lastPromiseId': 'pr-b1',
            },
            {
              'customer': {'id': 'c-1002', 'name': {'bn': 'ফাতেমা বেগম', 'en': 'Fatema Begum'}, 'code': 'C-1002', 'breakCount': 3}, //
              'staff': [staffRef('u-fs-022', 'মিতু আক্তার', 'Mitu Akter', 3)],
              'broken': 2, 'partiallyKept': 1, 'promisedPoisha': 600000, 'paidTowardsPoisha': 0, 'lastPromisedDate': '2026-11-10', 'lastPromiseId': 'pr-x2',
            },
          ],
        });
      case ('GET', '/search'):
        final t = ((q['q'] as String?) ?? '').toLowerCase();
        return (200, [
          if ('করিম'.contains(t) || 'karim'.contains(t)) {'type': 'customer', 'id': 'c-1001', 'title': 'আব্দুল করিম', 'subtitle': 'C-1001 · 01711000001'},
          for (final u in staff)
            if (((u['name'] as Json)['bn'] as String).contains(t) || ((u['name'] as Json)['en'] as String).toLowerCase().contains(t)) {'type': 'user', 'id': u['id'], 'title': (u['name'] as Json)['bn'], 'subtitle': 'মাঠকর্মী'},
        ]);
      case ('GET', '/location-proposals'):
        return (200, [for (final p in pins) if (p['status'] == 'pending') p]);
      case ('GET', '/leave-requests'):
        return (200, {'items': [for (final r in leave) if (r['status'] == q['status']) r]});
      case ('GET', '/tags/review-queue'):
        return (200, {'items': tagReviews});
      case ('GET', '/devices'):
        final user = q['userId'] as String?;
        return (200, [for (final d in devices) if (user == null || d['userId'] == user) d]);
      case ('GET', '/targets'):
        final date = (q['date'] as String?) ?? clock.businessDate();
        return (200, {
          'branchId': 'br-01',
          'date': date,
          'defaults': {'amountPoisha': 4000000, 'visits': 20},
          'items': [
            _staffTarget('u-fs-021', date),
            _staffTarget('u-fs-022', date),
            {'userId': 'u-fs-023', 'name': 'নাঈম ইসলাম', 'amountPoisha': 0, 'visits': 0, 'source': 'branch', 'workingDay': false},
          ],
        });
    }
    if (method == 'GET' && path == '/location/history') {
      if (q['userId'] != 'u-fs-021') return (200, {'polyline': '', 'segments': const <Json>[], 'stops': const <Json>[], 'events': const <Json>[]});
      return (200, {'polyline': '_cgfC_d{fPkHwLsI_IoKsS', 'segments': const <Json>[], 'stops': const <Json>[], 'events': const <Json>[]});
    }
    if (method == 'GET' && path == '/tracking/gaps') {
      final mine = q['userId'] == 'u-fs-021';
      return (200, {
        'userId': q['userId'], 'businessDate': q['date'], 'gpsOffMin': mine ? 25 : 0, 'silentMin': mine ? 30 : 0, //
        'intervals': [
          if (mine) {'kind': 'gps_off', 'from': '2026-11-15T04:20:00Z', 'to': '2026-11-15T04:45:00Z', 'minutes': 25, 'open': false, 'reason': 'gps_off'},
          if (mine) {'kind': 'silent', 'from': '2026-11-15T08:00:00Z', 'to': '2026-11-15T08:30:00Z', 'minutes': 30, 'open': true, 'reason': null},
        ],
        'states': const <Json>[], 'incidents': const <Json>[],
      });
    }
    if (method == 'GET' && path == '/location/stops') {
      if (q['userId'] != 'u-fs-021') return (200, const <Json>[]);
      return (200, [
        {'start': '2026-11-15T03:05:00Z', 'end': '2026-11-15T03:25:00Z', 'dwellMin': 20, 'lat': 22.1615, 'lng': 90.4222, 'customerId': 'c-1001', 'customerName': 'আব্দুল করিম', 'distanceToPinM': 18, 'visitId': 'v-1'},
        {'start': '2026-11-15T03:40:00Z', 'end': '2026-11-15T03:52:00Z', 'dwellMin': 12, 'lat': 22.1632, 'lng': 90.4238, 'customerId': null, 'customerName': null, 'distanceToPinM': null, 'visitId': null},
      ]);
    }
    if (method == 'GET' && path.startsWith('/media/')) {
      return (200, {'url': 'https://storage.invalid/${seg[2]}.jpg', 'expiresAt': clock.nowUtc().add(const Duration(minutes: 5)).toIso8601String()});
    }
    if (method == 'GET' && path.startsWith('/users/')) {
      final u = staff.where((u) => u['id'] == id).firstOrNull;
      if (u == null) return _problem(404, 'NOT_FOUND');
      if (path.endsWith('/device-health')) {
        return (200, {'userId': id, 'deviceId': 'b2', 'appVersion': '0.13.0', 'lastSyncAt': '2026-11-15T03:55:00Z', 'lastSeenAt': '2026-11-15T03:58:00Z', 'outboxPending': 2, 'mediaPending': 1, 'mediaFailed': 0, 'locationPermission': 'always', 'gpsOn': true, 'batteryOptimized': false, 'devices': const <Json>[]});
      }
      return (200, {...u, 'phone': '0171100002${id.substring(id.length - 1)}', 'employeeCode': 'FS0${id.substring(id.length - 2)}', 'lastLoginAt': '2026-11-15T02:00:00Z', 'cashLimitPoisha': 5000000});
    }
    // ── decisions ──
    if (failNextDecision) {
      failNextDecision = false;
      return _problem(503, 'ERP_UNAVAILABLE');
    }
    if (path.endsWith('/void')) {
      if (reason.length < 5) return _problem(400, 'VALIDATION_FAILED');
      final c = collections.where((c) => c['id'] == id).firstOrNull;
      if (c == null) return _problem(404, 'NOT_FOUND');
      if (c['status'] == 'posted') return _problem(409, 'INVALID_STATE', {'reason': 'ALREADY_POSTED'});
      decisions.add('void $id $reason');
      c['status'] = 'voided';
      return (200, null);
    }
    if (path.endsWith('/resolve') && path.startsWith('/collections/')) {
      if (reason.length < 5) return _problem(400, 'VALIDATION_FAILED');
      final c = collections.where((c) => c['id'] == id).firstOrNull;
      if (c == null) return _problem(404, 'NOT_FOUND');
      decisions.add('resolve $id ${body['action']}');
      c['status'] = switch (body['action']) { 'refund' => 'resolved_refund', 'void' => 'resolved_voided', _ => 'resolved_posted' };
      return (200, c);
    }
    if (path.startsWith('/inbox/') && path.endsWith('/snooze')) {
      snoozes.add((id, '${body['until']}'));
      for (final i in inbox) {
        if (i['id'] == id) i['status'] = 'snoozed';
      }
      return (200, null);
    }
    if (path.startsWith('/inbox/')) {
      decisions.add('inbox $id');
      for (final i in inbox) {
        if (i['id'] == id) i['status'] = 'resolved';
      }
      return (200, null);
    }
    if (path.endsWith('/decision') || path.endsWith('/approve')) {
      final approve = path.endsWith('/approve') || body['decision'] == 'approve';
      if (!approve && reason.length < 5) return _problem(422, 'BUSINESS_RULE', {'rule': 'REASON_REQUIRED'});
      final kind = seg[1];
      final key = kind == 'tags' ? seg[3] : id;
      decisions.add('$kind $key ${approve ? 'approve' : 'reject'}');
      final list = switch (kind) { 'location-proposals' => pins, 'leave-requests' => leave, 'devices' => devices, _ => tagReviews };
      if (kind == 'tags') {
        tagReviews.removeWhere((t) => t['eventId'] == key);
      } else {
        for (final r in list) {
          if (r['id'] == key) r['status'] = kind == 'devices' ? 'active' : (approve ? 'approved' : 'rejected');
        }
      }
      return (200, kind == 'leave-requests' ? list.firstWhere((r) => r['id'] == key) : null);
    }
    return _problem(404, 'NOT_FOUND');
  }

  String _dhakaDay(String iso) {
    final d = DateTime.parse(iso).toUtc().add(const Duration(hours: 6));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  // ── Phase 3, HR and office (FR-M-100) ──

  final notices = <Json>[
    {'id': 'bc-1', 'title': {'bn': 'শুক্রবার অফিস বন্ধ', 'en': 'Office closed on Friday'}, 'body': {'bn': 'শুক্রবার অফিস বন্ধ থাকবে।', 'en': 'The office is closed on Friday.'}, 'requireAck': true, 'createdBy': {'id': 'u-sa', 'name': 'অফিস অ্যাডমিন'}, 'createdAt': '2026-11-14T04:00:00Z', 'recipientCount': 4, 'ackCount': 3},
  ];
  final userActive = <String, bool>{};

  /// The audit log (contract 1.61.0 fields: label, group, target, summary, actor.branchCode).
  late final audit = <Json>[
    {
      'id': 'au-1', 'at': _iso(const Duration(hours: 1)), 'actor': {'id': 'u-sa', 'name': 'অফিস অ্যাডমিন', 'role': 'super_admin', 'branchCode': 'HQ'}, //
      'action': 'attendance.override', 'label': {'bn': 'হাজিরা বদলানো হয়েছে', 'en': 'Attendance changed'}, 'group': 'attendance',
      'entity': 'attendance_day', 'entityId': 'u-fs-023:2026-11-15', 'target': {'type': 'user', 'id': 'u-fs-023', 'name': {'bn': 'নাঈম ইসলাম', 'en': 'Naim Islam'}, 'code': 'FS023'},
      'summary': {'bn': 'হাজিরা বদলানো: নাঈম ইসলাম (FS023), 15 নভেম্বর → অনুপস্থিত', 'en': 'Attendance changed: Naim Islam (FS023), 15 Nov → absent'},
      'before': {'status': 'not_started'}, 'after': {'status': 'absent'}, 'reason': 'অফিসে আসেনি',
    },
    {
      'id': 'au-2', 'at': _iso(const Duration(hours: 2)), 'actor': {'id': 'u-sa', 'name': 'অফিস অ্যাডমিন', 'role': 'super_admin', 'branchCode': 'HQ'}, //
      'action': 'settings.changed', 'label': {'bn': 'সেটিং বদলানো হয়েছে', 'en': 'Setting changed'}, 'group': 'settings',
      'entity': 'setting', 'entityId': 'cash.limitPoisha', 'target': {'type': 'setting', 'id': 'cash.limitPoisha', 'name': {'bn': 'হাতে ক্যাশের সীমা', 'en': 'Cash in hand limit'}, 'code': 'cash.limitPoisha'},
      'summary': {'bn': 'সেটিং বদলানো: হাতে ক্যাশের সীমা: ৳50,000 → ৳60,000', 'en': 'Setting changed: Cash in hand limit: ৳50,000 → ৳60,000'},
      'before': {'value': 5000000, 'scope': 'global'}, 'after': {'value': 6000000, 'scope': 'global'},
    },
    {
      'id': 'au-3', 'at': _iso(const Duration(hours: 3)), 'actor': {'id': 'u-sa', 'name': 'অফিস অ্যাডমিন', 'role': 'super_admin', 'branchCode': null}, //
      'action': 'legacy.thing', 'label': {'bn': 'Legacy thing', 'en': 'Legacy thing'}, 'group': 'other', 'entity': 'misc', 'entityId': 'x', 'target': null,
      'summary': {'bn': '', 'en': ''},
    },
  ];

  /// The settings catalog (contract 1.61.0 `SettingsCatalog`).
  final settingsCatalog = <String, Object?>{
    'branchId': null,
    'groups': [
      {'key': 'attendance', 'label': {'bn': 'হাজিরা', 'en': 'Attendance'}},
      {'key': 'cash', 'label': {'bn': 'ক্যাশ', 'en': 'Cash'}},
      {'key': 'tracking', 'label': {'bn': 'লোকেশন ট্র্যাকিং', 'en': 'Location tracking'}},
    ],
    'items': [
      _setting('attendance.lateGraceMin', 'attendance', {'bn': 'লেট ধরার আগে ছাড়', 'en': 'Grace before late'}, {'bn': 'শিফট শুরুর পর এত মিনিট পর্যন্ত লেট ধরা হয় না।', 'en': 'Minutes after the shift start that do not count as late.'}, 'int', 'min', 15, {'bn': '15 মিনিট', 'en': '15 min'}, 10, {'bn': '10 মিনিট', 'en': '10 min'}, 'global', min: 0, max: 120, branch: true),
      _setting('attendance.selfieRequired', 'attendance', {'bn': 'কাজ শুরুতে সেলফি', 'en': 'Selfie at work in'}, {'bn': 'কাজ শুরুর সময় ছবি তোলা বাধ্যতামূলক।', 'en': 'A photo is required at work in.'}, 'bool', null, true, {'bn': 'চালু', 'en': 'On'}, true, {'bn': 'চালু', 'en': 'On'}, 'default'),
      _setting('cash.limitPoisha', 'cash', {'bn': 'হাতে ক্যাশের সীমা', 'en': 'Cash in hand limit'}, {'bn': 'এর বেশি ক্যাশ হাতে থাকলে জমা দিতে বলা হয়।', 'en': 'Above this the staff member is asked to deposit.'}, 'int', 'poisha', 6000000, {'bn': '৳60,000', 'en': '৳60,000'}, 5000000, {'bn': '৳50,000', 'en': '৳50,000'}, 'branch', min: 0, branch: true),
      _setting('erp.apiKey', 'cash', {'bn': 'ERP চাবি', 'en': 'ERP key'}, {'bn': '', 'en': ''}, 'string', null, null, {'bn': 'লুকানো', 'en': 'Hidden'}, null, {'bn': '', 'en': ''}, 'global', sensitive: true),
      _setting('tracking.silentAlertMin', 'tracking', {'bn': 'সিগন্যাল না পেলে সতর্কতা', 'en': 'Alert after no signal'}, {'bn': '', 'en': ''}, 'enum', 'min', '15', {'bn': '15 মিনিট', 'en': '15 min'}, '15', {'bn': '15 মিনিট', 'en': '15 min'}, 'default', options: [('10', '10 মিনিট', '10 min'), ('15', '15 মিনিট', '15 min'), ('30', '30 মিনিট', '30 min')]),
      _setting('tracking.oldMode', 'tracking', {'bn': 'পুরনো ট্র্যাকিং', 'en': 'Old tracking'}, {'bn': '', 'en': ''}, 'bool', null, false, {'bn': 'বন্ধ', 'en': 'Off'}, false, {'bn': 'বন্ধ', 'en': 'Off'}, 'default', deprecated: true),
    ],
  };

  static Json _setting(String key, String group, Json label, Json help, String type, String? unit, Object? value, Json formatted, Object? def, Json defFormatted, String source,
          {num? min, num? max, bool branch = false, bool sensitive = false, bool deprecated = false, List<(String, String, String)> options = const []}) =>
      {
        'key': key, 'module': key.split('.').first, 'group': group, 'label': label, 'help': help, 'type': type, 'unit': unit, 'min': min, 'max': max, //
        'options': [for (final (v, bn, en) in options) {'value': v, 'label': {'bn': bn, 'en': en}}],
        'branchOverridable': branch, 'exposeToApp': !sensitive, 'sensitive': sensitive, 'deprecated': deprecated,
        'value': value, 'formatted': formatted, 'default': def, 'defaultFormatted': defFormatted, 'source': source,
        'updatedAt': source == 'default' ? null : '2026-11-10T06:00:00Z',
      };

  String? _moreKey(String method, String path) => switch ((method, path)) {
        ('GET', _) when RegExp(r'^/hr/users/[^/]+/(attendance|performance)$').hasMatch(path) => path.endsWith('/attendance') ? 'attendance.view' : 'target.view',
        ('GET', _) when RegExp(r'^/users/[^/]+/payslips$').hasMatch(path) => 'payroll.view',
        ('GET', '/hr/data-quality') => 'report.view',
        ('GET', '/hr/performance') => 'target.view',
        ('GET', '/reports/staff-activity') || ('GET', '/reports/staff-activity/items') => 'report.view',
        ('PUT', '/hr/targets') => 'target.manage',
        ('GET', '/settings') || ('GET', '/settings/catalog') => 'settings.manage',
        ('GET', '/audit/catalog') => 'audit.view',
        ('GET', '/broadcasts') || ('POST', '/broadcasts') => 'notification.broadcast',
        ('GET', _) when RegExp(r'^/broadcasts/[^/]+/recipients$').hasMatch(path) => 'notification.broadcast',
        ('GET', '/audit') => 'audit.view',
        ('POST', _) when RegExp(r'^/users/[^/]+/(activate|deactivate|reset-password)$').hasMatch(path) => 'user.manage',
        ('POST', _) when RegExp(r'^/devices/[^/]+/unbind$').hasMatch(path) => 'device.manage',
        ('GET', '/system/erp-status') || ('GET', '/system/sync-health') => 'report.view',
        ('POST', '/system/erp-sync') => 'erp.sync',
        _ => null,
      };

  (int, Object?) _more(String method, String path, Map<String, dynamic> q, Json body) {
    final seg = path.split('/');
    final reason = ((body['reason'] as String?) ?? '').trim();
    final month = (q['month'] as String?) ?? clock.businessDate().substring(0, 7);
    if (path.startsWith('/hr/users/') && path.endsWith('/attendance')) {
      return (200, {
        'month': month, 'source': 'erp', 'reason': null, 'erpFetchedAt': _iso(const Duration(minutes: 30)), 'stale': false, 'days': const <Json>[], //
        'summary': {
          'presentDays': 12, 'absentDays': 1, 'halfDays': 1, 'manualHalfDays': 0, 'holidays': 1, 'weeklyOffs': 2, 'offDayDuties': 0, 'pendingDays': 0, //
          'smallLates': 2, 'bigLates': 1, 'lateDeductionDays': 0.5, 'overtimeNormalMin': 0, 'overtimeOffDayMin': 0, 'overtimeDays': 0, 'payableDays': 28, 'locked': false,
        },
      });
    }
    if (path.endsWith('/payslips')) {
      return (200, {
        'month': month, 'linked': true, 'erpFetchedAt': _iso(const Duration(minutes: 30)), 'stale': false,
        'items': [
          {
            'month': month, 'status': 'draft', 'components': [{'key': 'basic_salary', 'amountPoisha': 1200000}], 'grossPoisha': 1500000, 'perDayRatePoisha': 50000, //
            'attendance': {'daysInMonth': 30, 'absentDays': 1}, 'deductions': {'absentPoisha': 50000, 'halfDayPoisha': 25000, 'latePoisha': 25000, 'notEmployedPoisha': 0, 'totalPoisha': 100000, 'appliedPoisha': 100000, 'capped': false},
            'additions': {'offDayPayPoisha': 0, 'performanceBonusPoisha': 0, 'overtimeBonusPoisha': 0, 'totalPoisha': 0},
            'advance': {'outstandingPoisha': 200000, 'plannedPoisha': 50000, 'deductionPoisha': 50000, 'carriedForwardPoisha': 150000},
            'netPoisha': 1350000, 'paidPoisha': 0, 'unpaidPoisha': 1350000,
          },
        ],
        'advances': {'outstandingPoisha': 200000, 'advancedPoisha': 300000, 'recoveredPoisha': 100000, 'plannedNextDeductionPoisha': 50000, 'items': const <Json>[]},
      });
    }
    if (path.startsWith('/hr/users/') && path.endsWith('/performance')) {
      return (200, {
        'userId': seg[3], 'month': month, 'linked': true, 'erpFetchedAt': _iso(const Duration(minutes: 30)), 'stale': false, //
        'salesTargetPoisha': 50000000, 'collectionTargetPoisha': 30000000, 'notes': null, 'salesPoisha': 21000000, 'collectionsPoisha': 18000000,
        'salesAchievementPct': 42, 'collectionAchievementPct': 60, 'branches': const <Json>[],
      });
    }
    if (hrOff && (path == '/hr/performance' || path == '/hr/targets')) return _problem(403, 'FEATURE_DISABLED');
    switch ((method, path)) {
      case ('GET', '/reports/staff-activity'):
        activityAsks.add(Map.of(q));
        return (200, _activity(q));
      case ('GET', '/reports/staff-activity/items'):
        return (200, _activityItems(q));
      case ('GET', '/hr/performance'):
        return (200, _teamPerf(month));
      case ('PUT', '/hr/targets'):
        targetPuts.add(body);
        final results = <Json>[];
        for (final i in (body['items'] as List).cast<Json>()) {
          final id = i['userId'] as String;
          if (!staff.any((u) => u['id'] == id)) {
            results.add({'userId': id, 'status': 'not_found'});
          } else if (id == 'u-fs-023') {
            results.add({'userId': id, 'status': 'not_linked'});
          } else {
            final sales = i['salesTargetPoisha'] as int?;
            final coll = i['collectionTargetPoisha'] as int?;
            if (sales == null && coll == null) {
              erpTargets.remove(id);
            } else {
              erpTargets[id] = (sales, coll);
            }
            results.add({'userId': id, 'status': 'saved'});
          }
        }
        return (200, {'month': body['month'], 'saved': results.where((r) => r['status'] == 'saved').length, 'results': results});
      case ('GET', '/hr/data-quality'):
        return (200, {
          'hrSync': true,
          'unlinked': [{'userId': 'u-fs-023', 'name': {'bn': 'নাঈম ইসলাম', 'en': 'Naim Islam'}, 'employeeCode': 'FS023', 'branchId': 'br-01', 'waitingEvents': 6, 'oldestDate': '2026-11-10'}],
          'problems': [{'id': 'p-1', 'kind': 'override', 'userId': 'u-fs-021', 'branchId': 'br-01', 'businessDate': '2026-11-12', 'status': 'refused', 'code': 'LOCKED', 'message': 'Payroll finalized', 'at': '2026-11-13T04:00:00Z'}],
        });
      case ('GET', '/settings'):
        return (200, {'attendance': {'lateGraceMin': 10, 'selfieRequired': true}, 'cash': {'defaultLimitPoisha': 5000000}, 'tracking': {'silentAlertMin': 15}});
      case ('GET', '/broadcasts'):
        return (200, {'items': notices, 'nextCursor': null});
      case ('POST', '/broadcasts'):
        final n = {
          'id': 'bc-${notices.length + 1}', 'title': body['title'], 'body': body['body'], 'requireAck': body['requireAck'] == true, //
          'createdBy': {'id': 'u-sa', 'name': 'অফিস অ্যাডমিন'}, 'createdAt': clock.nowUtc().toIso8601String(), 'recipientCount': 4, 'ackCount': 0,
        };
        notices.insert(0, n);
        decisions.add('broadcast ${(body['title'] as Json)['bn']}');
        return (201, n);
      case ('GET', '/audit'):
        final group = q['group'] as String?;
        return (200, {'items': [for (final a in audit) if (group == null || a['group'] == group) a], 'nextCursor': null});
      case ('GET', '/audit/catalog'):
        return (200, {
          'groups': [
            {'key': 'attendance', 'label': {'bn': 'হাজিরা', 'en': 'Attendance'}},
            {'key': 'settings', 'label': {'bn': 'সেটিং', 'en': 'Settings'}},
            {'key': 'users', 'label': {'bn': 'স্টাফ ও অ্যাক্সেস', 'en': 'Staff and access'}},
          ],
          'actions': [
            {'action': 'attendance.override', 'label': {'bn': 'হাজিরা বদলানো হয়েছে', 'en': 'Attendance changed'}, 'group': 'attendance', 'entity': 'attendance_day', 'module': 'attendance'},
            {'action': 'settings.changed', 'label': {'bn': 'সেটিং বদলানো হয়েছে', 'en': 'Setting changed'}, 'group': 'settings', 'entity': 'setting', 'module': 'settings'},
            {'action': 'user.deactivated', 'label': {'bn': 'স্টাফ বন্ধ করা হয়েছে', 'en': 'Staff deactivated'}, 'group': 'users', 'entity': 'user', 'module': 'users'},
          ],
        });
      case ('GET', '/settings/catalog'):
        return (200, settingsCatalog);
      case ('GET', '/system/erp-status'):
        return (200, {'mode': 'live', 'lastSuccessAt': _iso(const Duration(minutes: 4)), 'lagSec': 240, 'consecutiveFailures': 0, 'circuit': 'closed', 'outboxPending': 3, 'outboxFailed': 1});
      case ('GET', '/system/sync-health'):
        return (200, [
          {'userId': 'u-fs-021', 'userName': 'সজীব আহমেদ', 'deviceId': 'b2', 'lastPullAt': _iso(const Duration(minutes: 3)), 'lastSeenAt': _iso(const Duration(minutes: 3)), 'pendingReported': 0, 'appVersion': '0.13.0'},
          {'userId': 'u-fs-022', 'userName': 'মিতু আক্তার', 'deviceId': 'c3', 'lastPullAt': _iso(const Duration(hours: 5)), 'lastSeenAt': _iso(const Duration(hours: 5)), 'pendingReported': 7, 'lastError': 'attendance_event: VALIDATION_FAILED', 'appVersion': '0.12.0'},
        ]);
      case ('POST', '/system/erp-sync'):
        decisions.add('erp-sync');
        return (202, {'queued': true, 'scope': 'all'});
    }
    if (path.startsWith('/broadcasts/')) {
      return (200, {
        'broadcastId': seg[2], 'recipientCount': 2, 'ackCount': 1, //
        'items': [
          {'userId': 'u-fs-022', 'name': {'bn': 'মিতু আক্তার', 'en': 'Mitu Akter'}, 'acked': false},
          {'userId': 'u-fs-021', 'name': {'bn': 'সজীব আহমেদ', 'en': 'Sajib Ahmed'}, 'acked': true, 'ackedAt': '2026-11-14T05:00:00Z'},
        ],
      });
    }
    if (path.startsWith('/users/')) {
      final id = seg[2];
      if (path.endsWith('/reset-password')) {
        decisions.add('reset $id');
        return (200, {'temporaryPassword': 'Temp-4821'});
      }
      final active = path.endsWith('/activate');
      if (!active && reason.length < 5) return _problem(400, 'VALIDATION_FAILED');
      userActive[id] = active;
      for (final u in staff) {
        if (u['id'] == id) u['active'] = active;
      }
      decisions.add('${active ? 'activate' : 'deactivate'} $id');
      return (200, null);
    }
    if (path.endsWith('/unbind')) {
      if (reason.length < 5) return _problem(400, 'VALIDATION_FAILED');
      for (final d in devices) {
        if (d['id'] == seg[2]) d['status'] = 'unbound';
      }
      decisions.add('unbind ${seg[2]}');
      return (200, null);
    }
    return _problem(404, 'NOT_FOUND');
  }

  // ── Tasks from the office (contract 1.20.0, FR-M-135) ────────────────────

  /// The office's tasks by id, seeded on first use (one waiting for the check, one overdue, …).
  final tasks = <String, Json>{};

  /// Every `clientId` a `POST /tasks` carried, failed or not (the idempotency key must be the same on a retry).
  final taskCreateIds = <String>[];

  /// The next task decision is refused with 409 INVALID_STATE and this rule once (e.g. TASK_CHANGED).
  String? taskRefusal;

  final _taskByClientId = <String, String>{};
  var _taskSeq = 0;

  String? _taskKey(String method, String path) {
    if (path == '/tasks') return method == 'GET' ? 'task.view' : (method == 'POST' ? 'task.manage' : null);
    final m = RegExp(r'^/tasks/([^/]+)(/(verify|reject|cancel))?$').firstMatch(path);
    if (m == null || m.group(1) == 'mine') return null;
    if (m.group(2) == null) return method == 'GET' ? 'task.view' : null;
    return method == 'POST' ? 'task.manage' : null;
  }

  Json _taskPerson(String id) {
    final u = staff.firstWhere((x) => x['id'] == id);
    return {'id': id, 'name': (u['name'] as Json)['bn'], 'employeeCode': 'FS${id.substring(5)}'};
  }

  static const _office = {'id': 'u-sa-001', 'name': 'অফিস অ্যাডমিন'};

  Json _newTask(String id, String userId, String title, {String? note, String? due, String status = 'open', String? resolveNote, Duration ago = const Duration(days: 1)}) {
    final created = _iso(ago);
    final requested = status == 'open' || (status == 'cancelled' && resolveNote == null) ? null : _iso(const Duration(hours: 2));
    final decided = status == 'resolved' || status == 'cancelled' ? _iso(const Duration(hours: 1)) : null;
    final by = _taskPerson(userId);
    return {
      'id': id, 'branchId': (staff.firstWhere((x) => x['id'] == userId)['branchIds'] as List).first, 'assignee': by, 'createdBy': _office, //
      'title': title, 'note': note, 'dueDate': due, 'status': status, 'overdue': false,
      'resolveNote': resolveNote, 'resolveRequestedAt': requested,
      'decisionNote': null, 'decidedBy': decided == null ? null : _office, 'decidedAt': decided,
      'events': [
        {'type': 'created', 'by': _office, 'at': created, 'note': null},
        if (requested != null) {'type': 'resolve_requested', 'by': {'id': userId, 'name': by['name']}, 'at': requested, 'note': resolveNote},
        if (status == 'resolved') {'type': 'verified', 'by': _office, 'at': decided, 'note': null},
        if (status == 'cancelled') {'type': 'cancelled', 'by': _office, 'at': decided, 'note': null},
      ],
      'createdAt': created, 'updatedAt': decided ?? requested ?? created,
    };
  }

  void _seedTasks() {
    if (tasks.isNotEmpty || _taskSeq > 0) return;
    _taskSeq = 1;
    final today = clock.businessDate();
    for (final t in [
      _newTask('t-1', 'u-fs-021', 'বাজারের দোকানগুলোর তালিকা দিন', note: 'নতুন বাজারের সব দোকানের নাম ও ফোন', due: today, status: 'resolve_requested', resolveNote: 'তালিকা অফিসে জমা দিয়েছি'),
      _newTask('t-2', 'u-fs-022', 'হাসান আলীর সাথে দেখা করুন', due: shiftBusinessDate(today, -2), ago: const Duration(days: 4)),
      _newTask('t-3', 'u-fs-023', 'নতুন এলাকার ঠিকানা যাচাই', ago: const Duration(hours: 5)),
      _newTask('t-4', 'u-fs-021', 'পুরনো রসিদ জমা দিন', status: 'resolved', resolveNote: 'জমা দিয়েছি', ago: const Duration(days: 3)),
      _newTask('t-5', 'u-fs-024', 'শাখা মিটিংয়ে আসুন', status: 'cancelled', ago: const Duration(days: 2)),
    ]) {
      tasks[t['id'] as String] = t;
    }
  }

  /// The task as the server sends it: `overdue` worked out for today.
  Json _taskOut(Json t) {
    final due = t['dueDate'] as String?;
    final going = t['status'] == 'open' || t['status'] == 'resolve_requested';
    return {...t, 'overdue': going && due != null && due.compareTo(clock.businessDate()) < 0};
  }

  (int, Object?) _taskRoute(String method, String path, Map<String, dynamic> q, Json body) {
    _seedTasks();
    if (path == '/tasks' && method == 'GET') {
      final all = [for (final t in tasks.values) _taskOut(t)]..sort((a, b) => (b['createdAt'] as String).compareTo(a['createdAt'] as String));
      final who = q['assigneeId'] as String?;
      final scoped = [for (final t in all) if (who == null || (t['assignee'] as Json)['id'] == who) t];
      final status = q['status'] as String?;
      final overdue = '${q['overdue']}' == 'true';
      final rows = [for (final t in scoped) if ((status == null || t['status'] == status) && (!overdue || t['overdue'] == true)) t];
      final limit = int.tryParse('${q['limit'] ?? ''}') ?? 50;
      final start = int.tryParse('${q['cursor'] ?? ''}') ?? 0;
      final page = rows.skip(start).take(limit).toList();
      int count(String s) => scoped.where((t) => t['status'] == s).length;
      return (200, {
        'items': page,
        'nextCursor': start + limit < rows.length ? '${start + limit}' : null,
        'counts': {
          'open': count('open'), 'resolve_requested': count('resolve_requested'), 'resolved': count('resolved'), 'cancelled': count('cancelled'), //
          'overdue': scoped.where((t) => t['overdue'] == true).length,
        },
      });
    }
    if (path == '/tasks') {
      final clientId = body['clientId'] as String?;
      if (clientId != null) taskCreateIds.add(clientId);
      if (failNextDecision) {
        failNextDecision = false;
        return _problem(503, 'ERP_UNAVAILABLE');
      }
      if (_taskByClientId[clientId] case final String id) return (200, _taskOut(tasks[id]!));
      final title = ((body['title'] as String?) ?? '').trim();
      if (title.isEmpty || title.length > 120) return _problem(400, 'VALIDATION_FAILED');
      final user = staff.where((u) => u['id'] == body['assigneeId']).firstOrNull;
      if (user == null || user['role'] != 'field_staff' || (userActive[user['id']] ?? user['active']) == false) return _problem(422, 'BUSINESS_RULE', {'rule': 'TASK_INVALID_ASSIGNEE'});
      final due = body['dueDate'] as String?;
      if (due != null && due.compareTo(clock.businessDate()) < 0) return _problem(422, 'BUSINESS_RULE', {'rule': 'TASK_DUE_IN_PAST'});
      final id = 't-new-${++_taskSeq}';
      final t = {..._newTask(id, user['id'] as String, title, note: body['note'] as String?, due: due, ago: Duration.zero), if (body['branchId'] != null) 'branchId': body['branchId']};
      tasks[id] = t;
      if (clientId != null) _taskByClientId[clientId] = id;
      decisions.add('task-create ${user['id']} $title');
      return (201, _taskOut(t));
    }
    final seg = path.split('/');
    final t = tasks[seg[2]];
    if (t == null) return _problem(404, 'NOT_FOUND');
    if (seg.length == 3) return (200, _taskOut(t));
    final action = seg[3];
    if (failNextDecision) {
      failNextDecision = false;
      return _problem(503, 'ERP_UNAVAILABLE');
    }
    final status = t['status'] as String;
    final reason = ((body['reason'] as String?) ?? '').trim();
    if (action == 'reject' && reason.length < 5) return _problem(422, 'BUSINESS_RULE', {'rule': 'REASON_REQUIRED'});
    (int, Object?) refuse(String rule) => _problem(409, 'INVALID_STATE', {'reason': rule});
    if (taskRefusal case final r?) {
      taskRefusal = null;
      return refuse(r);
    }
    // Idempotent repeats answer the task as it is.
    if ((action == 'verify' && status == 'resolved') || (action == 'cancel' && status == 'cancelled')) return (200, _taskOut(t));
    if (status == 'cancelled') return refuse('TASK_CANCELLED');
    if (status == 'resolved') return refuse('TASK_RESOLVED');
    if (action != 'cancel' && status == 'open') return refuse('TASK_OPEN');
    final note = action == 'reject' ? reason : (body['note'] as String?);
    final at = clock.nowUtc().toIso8601String();
    final next = {
      ...t,
      'status': switch (action) { 'verify' => 'resolved', 'reject' => 'open', _ => 'cancelled' },
      'decisionNote': note, 'decidedBy': _office, 'decidedAt': at, 'updatedAt': at,
      'events': [...(t['events'] as List), {'type': switch (action) { 'verify' => 'verified', 'reject' => 'rejected', _ => 'cancelled' }, 'by': _office, 'at': at, 'note': note}],
    };
    tasks[t['id'] as String] = next;
    decisions.add('task-$action ${t['id']}${action == 'reject' ? ' $reason' : ''}');
    return (200, _taskOut(next));
  }

  // ── Moving customers to another staff member (FR-M-138) ──────────────────

  /// Who holds each customer (the primary staff member), by customer id.
  final customerOwners = <String, String>{
    'c-2001': 'u-fs-021', 'c-2002': 'u-fs-021', 'c-2003': 'u-fs-021', 'c-2004': 'u-fs-021', 'c-2005': 'u-fs-021', //
    'c-2101': 'u-fs-022', 'c-2102': 'u-fs-022',
  };

  /// Customers the server leaves as they are on a move (out of the caller's scope by now): counted as skipped.
  final moveOutOfScope = <String>{};

  /// Every `POST /assignments/bulk` body.
  final moveBodies = <Json>[];

  /// The next move is refused once with this status and rule (e.g. 409 / 422).
  ({int status, String rule})? moveRefusal;

  static const _moveCustomerRows = <String, (String, String, int)>{
    'c-2001': ('আব্দুল করিম', 'Abdul Karim', 1250000),
    'c-2002': ('ফাতেমা বেগম', 'Fatema Begum', 480000),
    'c-2003': ('রহিমা খাতুন', 'Rahima Khatun', 0),
    'c-2004': ('হাসান আলী', 'Hasan Ali', 2300000),
    'c-2005': ('জামাল হোসেন', 'Jamal Hossain', 75000),
    'c-2101': ('কামরুন নাহার', 'Kamrun Nahar', 310000),
    'c-2102': ('মোস্তফা কামাল', 'Mostafa Kamal', 990000),
  };

  String? _moveKey(String method, String path, Map<String, dynamic> q) => switch ((method, path)) {
        ('GET', '/customers') when q['assignedTo'] != null => 'customer.view',
        ('POST', '/assignments/bulk') => 'assignment.manage',
        _ => null,
      };

  (int, Object?) _moveRoute(String method, String path, Map<String, dynamic> q, Json body) {
    if (method == 'GET') {
      final who = q['assignedTo'] as String;
      final rows = [
        for (final e in customerOwners.entries)
          if (e.value == who)
            {
              'id': e.key, 'code': 'C-${e.key.substring(2)}', //
              'name': {'bn': _moveCustomerRows[e.key]!.$1, 'en': _moveCustomerRows[e.key]!.$2},
              'totalOutstandingPoisha': _moveCustomerRows[e.key]!.$3, 'areaName': {'bn': 'বাজার এলাকা', 'en': 'Bazar area'},
              'assignee': {'id': who, 'name': (staff.firstWhere((u) => u['id'] == who)['name'] as Json)['bn']},
            },
      ]..sort((a, b) => ((a['name'] as Json)['en'] as String).compareTo((b['name'] as Json)['en'] as String));
      return (200, {'items': rows, 'nextCursor': null});
    }
    moveBodies.add(body);
    if (failNextDecision) {
      failNextDecision = false;
      return _problem(503, 'ERP_UNAVAILABLE');
    }
    if (moveRefusal case final r?) {
      moveRefusal = null;
      return _problem(r.status, r.status == 409 ? 'CONFLICT' : 'BUSINESS_RULE', {'rule': r.rule});
    }
    final ids = [for (final i in (body['customerIds'] as List?) ?? const []) '$i'];
    if (ids.isEmpty || ids.length > 1000) return _problem(400, 'VALIDATION_FAILED');
    final user = staff.where((u) => u['id'] == body['userId']).firstOrNull;
    if (user == null || user['role'] != 'field_staff' || (userActive[user['id']] ?? user['active']) == false) return _problem(404, 'NOT_FOUND');
    var assigned = 0, skipped = 0;
    for (final id in ids) {
      if (!customerOwners.containsKey(id) || customerOwners[id] == user['id'] || moveOutOfScope.contains(id)) {
        skipped++;
      } else {
        customerOwners[id] = user['id'] as String;
        assigned++;
      }
    }
    decisions.add('move ${user['id']} ${ids.join(',')} ${body['reason']}');
    return (200, {'assigned': assigned, 'skipped': skipped});
  }

  // ── A staff member's daily field target (contract 1.10.0, FR-M-139) ──────

  /// Every personal target change (`TargetChange`), oldest first; u-fs-021 has had a personal target for two weeks.
  late final userTargetChanges = <Json>[
    {
      'id': 'tc-1', 'userId': 'u-fs-021', 'branchId': 'br-01', 'kind': 'set', 'amountPoisha': 5000000, 'visits': 25, //
      'effectiveFrom': shiftBusinessDate(clock.businessDate(), -14), 'reason': 'নতুন বাজার যোগ হয়েছে',
      'setBy': _office, 'setAt': _iso(const Duration(days: 15)),
    },
  ];

  /// Every `PUT /targets/users/{id}` and `POST …/clear` body, with `id` and `kind` added.
  final userTargetBodies = <Json>[];

  /// The next set or clear is refused once with 422 and this rule (e.g. TARGET_IN_PAST).
  String? userTargetRefusal;

  /// The change in force for [userId] on [date]: the latest start on or before it (the later one on the same day).
  Json? _targetChangeOn(String userId, String date) {
    Json? best;
    for (final c in userTargetChanges) {
      if (c['userId'] != userId || (c['effectiveFrom'] as String).compareTo(date) > 0) continue;
      if (best == null || (c['effectiveFrom'] as String).compareTo(best['effectiveFrom'] as String) >= 0) best = c;
    }
    return best;
  }

  /// `StaffTarget` of one person on [date]: personal when a set is in force, else the branch default.
  Json _staffTarget(String userId, String date) {
    final u = staff.firstWhere((x) => x['id'] == userId);
    final c = _targetChangeOn(userId, date);
    final personal = c != null && c['kind'] == 'set';
    return {
      'userId': userId, 'name': (u['name'] as Json)['bn'], 'employeeCode': 'FS${userId.substring(5)}', //
      'amountPoisha': personal ? c['amountPoisha'] : 4000000, 'visits': personal ? c['visits'] : 20,
      'source': personal ? 'personal' : 'branch', 'workingDay': true,
    };
  }

  (int, Object?) _userTargetRoute(String method, String path, Json body) {
    final seg = path.split('/');
    final id = seg[3];
    final user = staff.where((u) => u['id'] == id).firstOrNull;
    if (user == null || user['role'] != 'field_staff' || (userActive[id] ?? user['active']) == false) return _problem(404, 'NOT_FOUND');
    if (method == 'GET') {
      return (200, [for (final c in userTargetChanges.reversed) if (c['userId'] == id) c]);
    }
    final clear = seg.length == 5;
    userTargetBodies.add({...body, 'id': id, 'kind': clear ? 'cleared' : 'set'});
    if (failNextDecision) {
      failNextDecision = false;
      return _problem(503, 'ERP_UNAVAILABLE');
    }
    if (userTargetRefusal case final r?) {
      userTargetRefusal = null;
      return _problem(422, 'BUSINESS_RULE', {'rule': r});
    }
    final today = clock.businessDate();
    final from = (body['effectiveFrom'] as String?) ?? today;
    final reason = ((body['reason'] as String?) ?? '').trim();
    if (reason.length < 3 || reason.length > 300) return _problem(400, 'VALIDATION_FAILED');
    if (from.compareTo(today) < 0) return _problem(422, 'BUSINESS_RULE', {'rule': 'TARGET_IN_PAST'});
    if (!clear) {
      final a = body['amountPoisha'], v = body['visits'];
      if (a is! int || a < 0 || v is! num || v < 0 || v > 100) return _problem(400, 'VALIDATION_FAILED');
    }
    userTargetChanges.add({
      'id': 'tc-${userTargetChanges.length + 1}', 'userId': id, 'branchId': (user['branchIds'] as List).first, 'kind': clear ? 'cleared' : 'set', //
      'amountPoisha': clear ? null : body['amountPoisha'], 'visits': clear ? null : body['visits'],
      'effectiveFrom': from, 'reason': reason, 'setBy': _office, 'setAt': clock.nowUtc().toIso8601String(),
    });
    decisions.add('target-${clear ? 'clear' : 'set'} $id${clear ? '' : ' ${body['amountPoisha']} ${body['visits']}'} $from');
    return (200, _staffTarget(id, from));
  }
}
