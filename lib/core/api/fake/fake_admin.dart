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
  static const keys = ['report.view', 'location.view', 'attendance.view', 'attendance.override', 'user.view'];

  /// Every `PUT …/override` as (userId, date, status, reason).
  final overridePuts = <(String, String, String, String)>[];

  /// A refusal the override answers with: (status, rule).
  ({int status, String rule})? overrideRefusal;

  static final staff = <Json>[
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
      ('GET', '/attendance/days') => 'attendance.view',
      ('GET', '/users') => 'user.view',
      _ => ov != null ? 'attendance.override' : null,
    };
    if (route == null) return null;
    if (!_can(route)) return _problem(403, 'FORBIDDEN');
    return switch ((method, path)) {
      ('GET', '/dashboard/overview') => (200, _dashboard()),
      ('GET', '/location/latest') => (200, _latest()),
      ('GET', '/tracking/status') => (200, _tracking()),
      ('GET', '/attendance/days') => (200, _attendanceDays(query)),
      ('GET', '/users') => (200, {'items': staff, 'nextCursor': null}),
      _ => method == 'PUT' ? _override(ov!.group(1)!, ov.group(2)!, (body as Json?) ?? const {}) : (200, _history(ov!.group(1)!, ov.group(2)!)),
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

  List<Json> _latest() => [
        {'userId': 'u-fs-021', 'name': 'সজীব আহমেদ', 'lat': 22.1652, 'lng': 90.4271, 'accuracyM': 12, 'recordedAt': _iso(const Duration(minutes: 2)), 'freshness': 'fresh', 'battery': 0.81, 'onBreak': false, 'mock': false, 'todayVisits': 9, 'todayCollectedPoisha': 4200000, 'source': 'track', 'lowAccuracy': false},
        {'userId': 'u-fs-022', 'name': 'মিতু আক্তার', 'lat': 22.1588, 'lng': 90.4199, 'accuracyM': 85, 'recordedAt': _iso(const Duration(minutes: 24)), 'freshness': 'stale', 'battery': 0.34, 'onBreak': false, 'mock': false, 'todayVisits': 4, 'todayCollectedPoisha': 1500000, 'source': 'track', 'lowAccuracy': true},
        {'userId': 'u-fs-024', 'name': 'রুমা বেগম', 'lat': 22.1711, 'lng': 90.4355, 'accuracyM': 20, 'recordedAt': _iso(const Duration(hours: 2)), 'freshness': 'lost', 'battery': 0.12, 'onBreak': true, 'mock': false, 'todayVisits': 2, 'todayCollectedPoisha': 0, 'source': 'attendance', 'lowAccuracy': false},
      ];

  List<Json> _tracking() => [
        {'userId': 'u-fs-021', 'name': 'সজীব আহমেদ', 'branchId': 'br-01', 'state': 'ok', 'onBreak': false, 'lastPointAt': _iso(const Duration(minutes: 2)), 'lastSignalAt': _iso(const Duration(minutes: 2)), 'lastLocation': null, 'gpsOn': true, 'permission': 'always', 'batteryOptimized': false, 'appVersion': '0.13.0', 'deviceStateAt': _iso(const Duration(minutes: 2)), 'incident': null},
        {'userId': 'u-fs-022', 'name': 'মিতু আক্তার', 'branchId': 'br-01', 'state': 'gps_off', 'onBreak': false, 'lastPointAt': _iso(const Duration(minutes: 24)), 'lastSignalAt': _iso(const Duration(minutes: 3)), 'lastLocation': null, 'gpsOn': false, 'permission': 'always', 'batteryOptimized': false, 'appVersion': '0.13.0', 'deviceStateAt': _iso(const Duration(minutes: 3)), 'incident': {'id': 'inc-1', 'kind': 'gps_off', 'reason': 'gps_off', 'since': _iso(const Duration(minutes: 22)), 'openedAt': _iso(const Duration(minutes: 17)), 'resolvedAt': null, 'resolvedBy': null}},
        {'userId': 'u-fs-024', 'name': 'রুমা বেগম', 'branchId': 'br-02', 'state': 'tracking_lost', 'onBreak': true, 'lastPointAt': _iso(const Duration(hours: 2)), 'lastSignalAt': _iso(const Duration(hours: 2)), 'lastLocation': null, 'gpsOn': null, 'permission': null, 'batteryOptimized': null, 'appVersion': '0.12.0', 'deviceStateAt': null, 'incident': null},
      ];

  List<Json> _attendanceDays(Map<String, dynamic> q) {
    final from = q['from'] as String;
    final to = q['to'] as String;
    final user = q['userId'] as String?;
    _seed(from);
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
}
