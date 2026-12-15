import 'package:dio/dio.dart';

import 'api_models.dart';

/// What kind of failure an [ApiException] is (owner report 2026-12-03: a slow or failing server on mobile data
/// was shown as "no internet").
enum ApiFailureKind {
  /// No connection at all: no network, DNS, refused, reset. Only this means "offline".
  offline,

  /// A connection was made or attempted but nothing came back in time (slow mobile data, a busy server).
  timeout,

  /// The server answered 5xx (including 503 ERP_UNAVAILABLE): it is reachable but could not do it now.
  server,

  /// The server answered 4xx: the request itself was refused.
  client,
}

/// Thrown for any API failure. [isNetwork] means "try again later" (offline,
/// timeout, 5xx) and keeps the outbox retrying; [kind] says which of them it
/// is, so only a real [ApiFailureKind.offline] is shown as "no internet";
/// otherwise [problem] carries the server's RFC 9457 body.
class ApiException implements Exception {
  ApiException({this.problem, this.statusCode, this.isNetwork = false, this.cause, ApiFailureKind? kind}) : _kind = kind;
  final Problem? problem;
  final int? statusCode;
  final bool isNetwork;
  final Object? cause;
  final ApiFailureKind? _kind;

  ApiFailureKind get kind =>
      _kind ??
      switch (statusCode) {
        null => isNetwork ? ApiFailureKind.offline : ApiFailureKind.client,
        final int c when c >= 500 => ApiFailureKind.server,
        _ => ApiFailureKind.client,
      };

  /// No connection at all (not a slow or failing server).
  bool get isOffline => kind == ApiFailureKind.offline;

  String get code => problem?.code ?? (isNetwork ? 'NETWORK' : 'HTTP_$statusCode');

  bool get isRetryable => isNetwork || (statusCode != null && statusCode! >= 500) || statusCode == 429;

  /// Dio's failure kinds: the timeouts are [ApiFailureKind.timeout]; a connection that could not be made (or any
  /// other failure without a response) is [ApiFailureKind.offline].
  static ApiFailureKind kindOf(DioExceptionType t) => switch (t) {
        DioExceptionType.connectionTimeout || DioExceptionType.sendTimeout || DioExceptionType.receiveTimeout => ApiFailureKind.timeout,
        _ => ApiFailureKind.offline,
      };

  static ApiException from(DioException e) {
    final res = e.response;
    if (res == null) return ApiException(isNetwork: true, cause: e, kind: kindOf(e.type));
    final data = res.data;
    final problem = data is Map<String, dynamic> && data['code'] != null ? Problem.fromJson(data) : null;
    final code = res.statusCode ?? 0;
    return ApiException(problem: problem, statusCode: code, isNetwork: code >= 500, cause: e);
  }

  @override
  String toString() => 'ApiException($code, ${problem?.title ?? cause})';
}

/// Typed facade over the field-api v1 endpoints the app uses.
///
/// Only the sync engine, auth/session and explicitly online-only use cases
/// (ADR-M08) may depend on this class — never widgets (fos_lints rule
/// `no_network_in_presentation`).
/// How long a sync page may take to arrive: longer than field-api's 60 s serverless limit, so a slow page ends
/// with the server's own answer rather than the phone giving up first.
const syncLongTimeout = Duration(seconds: 75);

/// The answer of a GET on a route that sends an ETag (contract 1.61.0+ dashboard, days, reports, summary):
/// [notModified] when the server answered 304 to `If-None-Match` (the phone's copy is still current).
class EtagAnswer {
  const EtagAnswer({this.data, this.etag, this.notModified = false});
  final Object? data;
  final String? etag;
  final bool notModified;
}

class FieldApi {
  FieldApi(this._dio);
  final Dio _dio;

  Future<T> _call<T>(Future<Response<dynamic>> Function() f, T Function(dynamic data) map) async {
    try {
      final r = await f();
      return map(r.data);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// GET [path] with `If-None-Match: [ifNoneMatch]` when given; a 304 is an answer, not an error.
  Future<EtagAnswer> getEtag(String path, {Map<String, dynamic> query = const {}, String? ifNoneMatch}) async {
    try {
      final r = await _dio.get<dynamic>(
        path,
        queryParameters: query,
        options: Options(headers: {'If-None-Match': ?ifNoneMatch}, validateStatus: (s) => s != null && (s < 300 || s == 304)),
      );
      final etag = r.headers.value('etag');
      if (r.statusCode == 304) return EtagAnswer(etag: etag ?? ifNoneMatch, notModified: true);
      return EtagAnswer(data: r.data, etag: etag);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<AppConfig> appConfig() =>
      _call(() => _dio.get<dynamic>('/meta/app-config'), (d) => AppConfig.fromJson(d as Json));

  /// The map this app should draw (contract 1.95.0, FR-SET-005, FR-M-142): raw `MapConfig` JSON, parsed by
  /// `core/map/map_config.dart` (which keeps the last good answer when this one cannot be used).
  /// Contract 1.105.0 (FR-COL-019, FR-M-153): the managers of the caller's own branch to call about a collection
  /// problem (collection.record). Online only (a lookup, ADR-M08); an older server answers 404.
  Future<List<CollectionContact>> collectionContacts() => _call(
        () => _dio.get<dynamic>('/collections/contacts'),
        (d) => [for (final x in (((d as Json)['items'] as List?) ?? const [])) CollectionContact.fromJson(x as Json)],
      );

  /// Contract 1.97.0 (FR-SET-006, FR-M-161): the address at a point, a suggestion only (customer.location.propose).
  /// Online only; 404 on an older server.
  Future<Json> reverseGeocode({required double lat, required double lng}) =>
      _call(() => _dio.get<dynamic>('/geocode/reverse', queryParameters: {'lat': lat, 'lng': lng}), (d) => d as Json);

  Future<Json> mapsConfig() =>
      _call(() => _dio.get<dynamic>('/maps/config', queryParameters: {'client': 'app'}), (d) => d as Json);

  Future<LoginResponse> login({required String phone, required String password}) => _call(
        () => _dio.post<dynamic>('/auth/login', data: {'phone': phone, 'password': password, 'client': 'app'}),
        (d) => LoginResponse.fromJson(d as Json),
      );

  Future<LoginResponse> refresh(String refreshToken) => _call(
        () => _dio.post<dynamic>(
          '/auth/refresh',
          data: {'refreshToken': refreshToken},
          options: Options(extra: {'skipAuth': true}),
        ),
        (d) => LoginResponse.fromJson(d as Json),
      );

  Future<void> changePassword({required String current, required String next}) => _call(
        () => _dio.post<dynamic>('/auth/password/change', data: {'currentPassword': current, 'newPassword': next}),
        (_) {},
      );

  Future<void> logout() => _call(() => _dio.post<dynamic>('/auth/logout'), (_) {});

  /// FR-M-091: this phone's FCM token for push messages (contract `registerPushToken`, 204).
  Future<void> registerPushToken({required String deviceId, required String fcmToken}) =>
      _call(() => _dio.post<dynamic>('/devices/push-token', data: {'deviceId': deviceId, 'fcmToken': fcmToken}), (_) {});

  /// Bootstrap page: `items` + a snapshot `nextCursor`; the final page carries `pullCursor`.
  /// [limit] 50: field-api fills a page within a 15 s work budget and a serverless call may run 60 s, so the
  /// snapshot waits [syncLongTimeout] for each page instead of the default 30 s (owner report 2026-12-03, first
  /// login stuck on "connecting").
  Future<SyncPullResponse> syncBootstrap({String? cursor, int limit = 50}) => _call(
        () => _dio.get<dynamic>('/sync/bootstrap', queryParameters: {'cursor': ?cursor, 'limit': limit}, options: Options(receiveTimeout: syncLongTimeout)),
        (d) => SyncPullResponse.fromBootstrapJson(d as Json),
      );

  /// [fresh] (1.56.0, FR-ERP-012): only on the user's pull gesture; the server first runs a short ERP sync and
  /// answers `erpSync`. Never on the periodic pull. [deviceState]: the phone's state as query parameters
  /// (1.57.0, `DeviceState.toQuery`).
  Future<SyncPullResponse> syncPull(String cursor, {int limit = 500, bool fresh = false, Map<String, String> deviceState = const {}}) => _call(
        () => _dio.get<dynamic>('/sync/pull', queryParameters: {'cursor': cursor, 'limit': limit, if (fresh) 'fresh': 'true', ...deviceState}, options: Options(receiveTimeout: syncLongTimeout)),
        (d) => SyncPullResponse.fromJson(d as Json),
      );

  /// [deviceState]: the phone's state (1.57.0 `deviceState`, `DeviceState.toJson`); left out when empty.
  Future<SyncPushResponse> syncPush({required String deviceId, required List<SyncMutation> mutations, String? lastPullCursor, Map<String, Object>? deviceState}) =>
      _call(
        () => _dio.post<dynamic>('/sync/push', data: {
          'deviceId': deviceId,
          'lastPullCursor': ?lastPullCursor,
          if (deviceState != null && deviceState.isNotEmpty) 'deviceState': deviceState,
          'mutations': mutations.map((m) => m.toJson()).toList(),
        }),
        (d) => SyncPushResponse.fromJson(d as Json),
      );

  Future<ReceiptBlockDto> allocateReceiptBlock({required String deviceId, required String businessDate, int size = 200}) =>
      _call(
        () => _dio.post<dynamic>('/receipts/blocks', data: {'deviceId': deviceId, 'businessDate': businessDate, 'size': size}),
        (d) => ReceiptBlockDto.fromJson(d as Json),
      );

  /// Online-only (ADR-M08): handover decision changes scope.
  Future<void> acceptHandover(String id) => _call(() => _dio.post<dynamic>('/handovers/$id/accept'), (_) {});

  Future<void> rejectHandover(String id, String reason) =>
      _call(() => _dio.post<dynamic>('/handovers/$id/reject', data: {'reason': reason}), (_) {});

  /// Location batch upload (phase 2). Returns accepted count and the
  /// server's next sampling config (may be null).
  Future<({int accepted, Json? nextSampling})> ingestPoints({required String deviceId, required List<Json> points}) => _call(
        () => _dio.post<dynamic>('/location/points', data: {'deviceId': deviceId, 'points': points}),
        (d) => (accepted: ((d as Json)['accepted'] as num?)?.toInt() ?? 0, nextSampling: d['nextSampling'] as Json?),
      );

  /// Contract 1.49.0 (`issueTrackingToken`, field-api ADR-067): a long-lived (about 24 h), points-only tracking
  /// token bound to this user, device and session, sent by the native service as `Authorization: Tracking <token>`
  /// on POST /location/points while the app is closed (the access token expires after 15 min). No body; the
  /// device comes from the session. Every call rotates: the previous token of this device stops at once.
  Future<({String token, DateTime expiresAt})> trackingToken() => _call(
        () => _dio.post<dynamic>('/location/tracking-token'),
        (d) => (token: (d as Json)['token'] as String, expiresAt: DateTime.parse(d['expiresAt'] as String).toUtc()),
      );

  /// Contract 1.58.0 (FR-LOC-014, field-api ADR-076): location state events (GPS on/off, permission, service,
  /// battery saver, mock). Only events taken on duty are stored; the rest come back per index (OFF_DUTY,
  /// FUTURE_TIME, DUPLICATE) and are not sent again.
  Future<({int accepted, int rejected})> reportLocationState({required String deviceId, required List<Json> events}) => _call(
        () => _dio.post<dynamic>('/location/state', data: {'deviceId': deviceId, 'events': events}),
        (d) => (accepted: ((d as Json)['accepted'] as num?)?.toInt() ?? 0, rejected: (d['rejected'] as List?)?.length ?? 0),
      );

  Future<void> heartbeat(Json body) => _call(() => _dio.post<dynamic>('/location/heartbeat', data: body), (_) {});

  // ── co-work (1.9.0) — online-only (ADR-M08): partners must see answers at once.

  Future<List<Json>> coworkColleagues() =>
      _call(() => _dio.get<dynamic>('/cowork/colleagues'), (d) => (d as List).cast<Json>());

  Future<List<Json>> myCoworkSessions() =>
      _call(() => _dio.get<dynamic>('/cowork/sessions/mine'), (d) => (d as List).cast<Json>());

  Future<Json> requestCowork({required String clientId, required List<String> toUserIds, String? note}) => _call(
        () => _dio.post<dynamic>('/cowork/requests', data: {'clientId': clientId, 'toUserIds': toUserIds, 'note': ?note}),
        (d) => d as Json,
      );

  Future<Json> respondCowork(String id, {required bool accept}) => _call(
        () => _dio.post<dynamic>('/cowork/sessions/$id/respond', data: {'decision': accept ? 'accept' : 'reject'}),
        (d) => d as Json,
      );

  Future<Json> leaveCowork(String id) => _call(() => _dio.post<dynamic>('/cowork/sessions/$id/leave'), (d) => d as Json);

  // ── reports (1.10.0) — online; the app keeps the last answer for offline viewing.

  /// My month: totals, per-day rows, rank (null unless the leaderboard is visible to staff).
  Future<Json> myPerformance(String month) =>
      _call(() => _dio.get<dynamic>('/reports/me/performance', queryParameters: {'month': month}), (d) => d as Json);

  /// My branch's leaderboard; 403 unless setting reports.leaderboardVisibleToStaff.
  Future<Json> leaderboard({required String period, String? date, String? metric}) => _call(
        () => _dio.get<dynamic>('/reports/leaderboard', queryParameters: {'period': period, 'date': ?date, 'metric': ?metric}),
        (d) => d as Json,
      );

  /// The collections behind my cash on hand (1.27.0, FR-CASH-007): online.
  Future<Json> myCashInHand() => _call(() => _dio.get<dynamic>('/cash/me/collections'), (d) => d as Json);

  /// 1.48.0 (FR-M-075): reopen my resolved or closed request with a note. Online only; answers the `Request`.
  Future<Json> reopenRequest(String id, {required String note}) =>
      _call(() => _dio.post<dynamic>('/requests/$id/reopen', data: {'note': note}), (d) => d as Json);

  /// 1.32.0 (FR-COL-016): withdraw (delete) my own cash collection until it is deposited. Online only.
  Future<Json> withdrawCollection(String id, {String? reason}) =>
      _call(() => _dio.post<dynamic>('/collections/$id/withdraw', data: {'reason': ?reason}), (d) => d as Json);

  /// 1.32.0: change the amount, note or payer of my own cash collection until it is deposited. Online only.
  Future<Json> editCollection(String id, {int? amountPoisha, String? note, String? payerName}) => _call(
        () => _dio.patch<dynamic>('/collections/$id', data: {'amountPoisha': ?amountPoisha, 'note': ?note, 'payerName': ?payerName}),
        (d) => d as Json,
      );

  /// FR-M-053 (contract 1.23.0): remove a number added in the field; the ERP's own numbers cannot be removed. Online only.
  Future<void> removeCustomerPhone(String customerId, String number) =>
      _call(() => _dio.delete<dynamic>('/customers/$customerId/phones/$number'), (_) {});

  /// 1.65.0: every change of a customer's secondary address, newest first (`{items: SecondaryAddressChange[]}`).
  Future<Json> secondaryAddressHistory(String customerId) => _call(
        () => _dio.get<dynamic>('/customers/$customerId/secondary-address/history'),
        (d) => d as Json,
      );

  /// 1.65.0: staff requests to change or remove a secondary address (`customer.address.approve`).
  Future<Json> addressRequests({String? branchId, String status = 'pending'}) => _call(
        () => _dio.get<dynamic>('/customers/address-requests', queryParameters: {'branchId': ?branchId, 'status': status}),
        (d) => d as Json,
      );

  Future<Json> approveAddressRequest(String id, {String? note}) => _call(
        () => _dio.post<dynamic>('/customers/address-requests/$id/approve', data: {'note': ?note}),
        (d) => d as Json,
      );

  Future<Json> rejectAddressRequest(String id, {required String reason}) => _call(
        () => _dio.post<dynamic>('/customers/address-requests/$id/reject', data: {'reason': reason}),
        (d) => d as Json,
      );

  /// The collection board (1.26.0, FR-REP-007): everyone who collected,
  /// ranked by money the ERP has accepted, for a month or all time; 403
  /// unless the leaderboard is visible to staff.
  Future<Json> collectionBoard({required String period, String? month}) => _call(
        () => _dio.get<dynamic>('/reports/collection-board', queryParameters: {'period': period, 'month': ?month}),
        (d) => d as Json,
      );

  // ── leave, holidays, my shift (1.12.0) — online (ADR-M08 exception):
  // the server checks overlaps and tells the manager; answers are cached.

  /// My leave requests, newest first.
  Future<List<Json>> myLeaveRequests() =>
      _call(() => _dio.get<dynamic>('/leave-requests'), (d) => ((d as Json)['items'] as List).cast<Json>());

  Future<Json> requestLeave({required String type, required String from, required String to, String? reason}) => _call(
        () => _dio.post<dynamic>('/leave-requests', data: {'type': type, 'from': from, 'to': to, 'reason': ?reason}),
        (d) => d as Json,
      );

  /// Withdraw my own request while nobody has decided it.
  Future<Json> cancelLeave(String id) => _call(() => _dio.post<dynamic>('/leave-requests/$id/cancel'), (d) => d as Json);

  /// National holidays and my branch's own.
  Future<List<Json>> holidays({required int year, String? branchId}) => _call(
        () => _dio.get<dynamic>('/calendar/holidays', queryParameters: {'year': year, 'branchId': ?branchId}),
        (d) => (d as List).cast<Json>(),
      );

  /// Today's day with its events (contract 1.36.0): restores attendance after a reinstall.
  Future<Json> myAttendanceToday() => _call(() => _dio.get<dynamic>('/attendance/me/today'), (d) => d as Json);

  /// My days and my late summary of a Dhaka month `YYYY-MM` (contract 1.55.0, FR-ATT-015). Read-only; the app
  /// caches the answer and works offline from the synced days (FR-M-087).
  Future<Json> myAttendanceMonth(String month) =>
      _call(() => _dio.get<dynamic>('/attendance/me/month', queryParameters: {'month': month}), (d) => d as Json);

  /// My shift, or the branch default (`id: default`).
  Future<Json> myShift() => _call(() => _dio.get<dynamic>('/attendance/me/shift'), (d) => d as Json);

  // ── ERP HR (1.59.0, FR-HR-002..005, FR-M-092) — online reads (ADR-M08
  // exception: the ERP computes every figure); each answer is cached on the
  // phone so the screens can be read offline. While the server setting
  // `erp.hrSync` is off, `/hr/me/attendance` and `/hr/me/schedule` answer
  // `source: local` and the rest 403 FEATURE_DISABLED (hide the screens);
  // 409 INVALID_STATE `NOT_LINKED_TO_ERP` means no ERP employee.

  /// My month as the ERP HR decided it: days (late kind, half day, off-day duty, overtime) and month summary
  /// (payable / deduction days). `source` erp | local, `stale`.
  Future<Json> hrMyAttendance(String month) =>
      _call(() => _dio.get<dynamic>('/hr/me/attendance', queryParameters: {'month': month}), (d) => d as Json);

  /// My shift, weekly off days and the month's holidays, from the ERP when it is on.
  Future<Json> hrMySchedule(String month) =>
      _call(() => _dio.get<dynamic>('/hr/me/schedule', queryParameters: {'month': month}), (d) => d as Json);

  /// My off-day plans of a month, each with its window (`editable`, `opensAt`, `closesAt`).
  Future<Json> hrMyOffDayPlans(String month) =>
      _call(() => _dio.get<dynamic>('/hr/me/off-day-plans', queryParameters: {'month': month}), (d) => d as Json);

  /// I say whether I work or stay off on an off day. Online only; 422 BUSINESS_RULE `OFF_DAY_PLAN_WINDOW` outside
  /// the window (00:00 Dhaka two days before until 12:00 Dhaka on the day), `ERP_REJECTED` when the ERP refuses.
  Future<Json> hrSetMyOffDayPlan({required String date, required String plan}) => _call(
        () => _dio.put<dynamic>('/hr/me/off-day-plans/$date', data: {'plan': plan}),
        (d) => d as Json,
      );

  /// My payslip(s) of a month from the ERP payroll and my salary advances with what is still owed.
  Future<Json> myPayslips(String month) =>
      _call(() => _dio.get<dynamic>('/me/payslips', queryParameters: {'month': month}), (d) => d as Json);

  /// My ERP monthly sales and collection target and what the ERP attributes to me, in total and per branch.
  Future<Json> hrMyPerformance(String month) =>
      _call(() => _dio.get<dynamic>('/hr/me/performance', queryParameters: {'month': month}), (d) => d as Json);

  /// 1.54.0 (FR-PRM-007, FR-M-086): every promise of one customer, all statuses and months, newest first, paged
  /// (`{ items, nextCursor }`). Online read (ADR-M08 exception); 404 when the customer is outside my scope.
  Future<Json> promiseHistory(String customerId, {String? cursor, int limit = 20}) => _call(
        () => _dio.get<dynamic>('/promises', queryParameters: {'customerId': customerId, 'limit': limit, 'cursor': ?cursor}),
        (d) => d as Json,
      );

  /// `customerPromiseHistory` (promise.view, 1.64.0): every promise of one customer, newest first, each with who made
  /// it, the owner and who paid towards it (`outcome`), plus `months`. An older server has no such route (404).
  Future<Json> customerPromiseHistory(String customerId, {String? cursor, int limit = 25}) => _call(
        () => _dio.get<dynamic>('/customers/$customerId/promise-history', queryParameters: {'limit': limit, 'cursor': ?cursor}),
        (d) => d as Json,
      );

  /// 1.56.0 (FR-ERP-012): one customer's `CustomerDetail`, fetched live from the ERP first when [fresh] (the customer
  /// page's pull). When the ERP is slow the server answers its cached copy; `freshness` says which. Online read
  /// (ADR-M27, an ADR-M08 exception); the answer is stored through the `customer` pull handler.
  Future<Json> customer(String id, {bool fresh = false}) =>
      _call(() => _dio.get<dynamic>('/customers/$id', queryParameters: {if (fresh) 'fresh': 'true'}), (d) => d as Json);

  /// Online-only: on-demand balance refresh from ERP (FR-M-063; the page uses [customer] with `fresh` since 1.56.0).
  Future<Json> refreshCustomer(String id) =>
      _call(() => _dio.post<dynamic>('/customers/$id/refresh'), (d) => d as Json);

  // ── Admin in the app (FR-M-098, ADR-M55) — online-only reads and office
  // actions for users who hold the office keys (super admin first). The same
  // contract routes admin-web uses; nothing is queued and nothing is stored
  // in the local database. Every route re-checks the permission (403).

  /// `dashboardOverview` (report.view): the admin home figures of one day (default today) for a branch or all.
  Future<Json> dashboardOverview({String? branchId, String? date}) => _call(
        () => _dio.get<dynamic>('/dashboard/overview', queryParameters: {'branchId': ?branchId, 'date': ?date}),
        (d) => d as Json,
      );

  /// `latestLocations` (location.view): each staff member's last known position, freshness and battery.
  Future<List<Json>> latestLocations({String? branchId}) => _call(
        () => _dio.get<dynamic>('/location/latest', queryParameters: {'branchId': ?branchId}),
        (d) => (d as List).cast<Json>(),
      );

  /// `locationHistory` (location.history.view): one staff member's route of a Dhaka day as a Google encoded
  /// polyline (precision 5), with moving / gap segments, stops and events.
  Future<Json> locationHistory({required String userId, required String date}) =>
      _call(() => _dio.get<dynamic>('/location/history', queryParameters: {'userId': userId, 'date': date}), (d) => d as Json);

  /// `trackingGaps` (location.view or attendance.view, 1.58.0, FR-M-134): GPS-off and silent intervals of one staff
  /// member's day, on-duty time only.
  Future<Json> trackingGaps({required String userId, required String date}) =>
      _call(() => _dio.get<dynamic>('/tracking/gaps', queryParameters: {'userId': userId, 'date': date}), (d) => d as Json);

  /// `locationStops` (location.history.view): where the staff member stayed that day, with the customer when known.
  Future<List<Json>> locationStops({required String userId, required String date}) =>
      _call(() => _dio.get<dynamic>('/location/stops', queryParameters: {'userId': userId, 'date': date}), (d) => (d as List).cast<Json>());

  /// `trackingStatus` (location.view or attendance.view, 1.58.0): tracking health of everyone on duty now.
  Future<List<Json>> trackingStatus({String? branchId}) => _call(
        () => _dio.get<dynamic>('/tracking/status', queryParameters: {'branchId': ?branchId}),
        (d) => (d as List).cast<Json>(),
      );

  /// `listAttendanceDays` (attendance.view): the days of everyone in scope (or one [userId]) from [from] to [to].
  Future<List<Json>> attendanceDays({required String from, required String to, String? branchId, String? userId}) => _call(
        () => _dio.get<dynamic>('/attendance/days', queryParameters: {'from': from, 'to': to, 'branchId': ?branchId, 'userId': ?userId}),
        (d) => (d as List).cast<Json>(),
      );

  /// `attendanceSummary` (attendance.view, FR-M-137): every staff member's Dhaka [month] (`YYYY-MM`) as the server
  /// counted it (`{month, items: AttendanceSummaryRow[]}`), for a branch or every branch in scope.
  Future<Json> attendanceSummary({required String month, String? branchId}) => _call(
        () => _dio.get<dynamic>('/attendance/summary', queryParameters: {'month': month, 'branchId': ?branchId}),
        (d) => d as Json,
      );

  /// `overrideAttendanceDay` (attendance.override, 1.60.0): set one staff member's day status with a reason
  /// (≥ 5 characters); `auto` removes the override. Answers the day after the change.
  Future<Json> overrideAttendanceDay({required String userId, required String date, required String status, required String reason}) => _call(
        () => _dio.put<dynamic>('/attendance/days/$userId/$date/override', data: {'status': status, 'reason': reason}),
        (d) => d as Json,
      );

  /// `attendanceOverrideHistory` (attendance.override, 1.60.0): the override in force, its ERP state and every change.
  Future<Json> attendanceOverrideHistory({required String userId, required String date}) => _call(
        () => _dio.get<dynamic>('/attendance/days/$userId/$date/override'),
        (d) => d as Json,
      );

  /// `userDirectory` (user.view, 1.61.0): everyone in scope with name, employee code and home branch in one answer;
  /// [since] (the previous `serverTime`) answers only the users changed after it.
  Future<Json> userDirectory({String? branchId, String? since}) =>
      _call(() => _dio.get<dynamic>('/users/directory', queryParameters: {'branchId': ?branchId, 'since': ?since}), (d) => d as Json);

  /// `listUsers` (user.view): one page of users in scope (`{ items, nextCursor }`).
  Future<Json> listUsers({String? branchId, String? role, bool? active, String? q, int limit = 100, String? cursor}) => _call(
        () => _dio.get<dynamic>('/users', queryParameters: {
          'branchId': ?branchId,
          'role': ?role,
          if (active != null) 'active': '$active',
          'q': ?q,
          'limit': limit,
          'cursor': ?cursor,
        }),
        (d) => d as Json,
      );

  // ── Admin phase 2: operations (FR-M-099) — online only, like phase 1.

  /// `listCollections` (collection.view): one page of collections in scope, newest first (`{ items, nextCursor, totals }`).
  Future<Json> listCollections({String? branchId, String? from, String? to, String? status, String? collectorId, String? cursor, int limit = 50}) => _call(
        () => _dio.get<dynamic>('/collections', queryParameters: {
          'branchId': ?branchId, 'from': ?from, 'to': ?to, 'status': ?status, 'collectorId': ?collectorId, 'cursor': ?cursor, 'limit': limit, //
        }),
        (d) => d as Json,
      );

  /// `listConflicts` (collection.view): collections the ERP refused, waiting for an office decision.
  Future<Json> listConflicts({String? branchId, String? cursor, int limit = 50}) => _call(
        () => _dio.get<dynamic>('/collections/conflicts', queryParameters: {'branchId': ?branchId, 'cursor': ?cursor, 'limit': limit}),
        (d) => d as Json,
      );

  /// `voidCollection` (collection.void): void a collection not yet posted to the ERP, with a reason (≥ 5).
  Future<void> voidCollection(String id, {required String reason}) =>
      _call(() => _dio.post<dynamic>('/collections/$id/void', data: {'reason': reason}), (_) {});

  /// `resolveCollection` (collection.resolve): decide a conflict. [idempotencyKey] is made once per decision and
  /// sent again on a retry (CLAUDE.md §2.2).
  Future<Json> resolveCollection(String id, {required String action, required String reason, required String idempotencyKey}) => _call(
        () => _dio.post<dynamic>('/collections/$id/resolve', data: {'action': action, 'reason': reason}, options: Options(headers: {'Idempotency-Key': idempotencyKey})),
        (d) => d as Json,
      );

  /// `cashPositions` (cash.view): cash each staff member holds now.
  Future<List<Json>> cashPositions({String? branchId}) =>
      _call(() => _dio.get<dynamic>('/cash/positions', queryParameters: {'branchId': ?branchId}), (d) => (d as List).cast<Json>());

  /// `listDeposits` (cash.view): deposits in scope, newest first.
  Future<Json> listDeposits({String? branchId, String? cursor, int limit = 50}) => _call(
        () => _dio.get<dynamic>('/cash/deposits', queryParameters: {'branchId': ?branchId, 'cursor': ?cursor, 'limit': limit}),
        (d) => d as Json,
      );

  /// `listVisits` (visit.view): visits in scope of one Dhaka [date], newest first, each with who made it, the point
  /// and the customer pin it was measured to (contract 1.81.0, FR-VIS-007).
  Future<Json> listVisits({String? branchId, String? userId, String? date, String? cursor, int limit = 100}) => _call(
        () => _dio.get<dynamic>('/visits', queryParameters: {'branchId': ?branchId, 'userId': ?userId, 'date': ?date, 'cursor': ?cursor, 'limit': limit}),
        (d) => d as Json,
      );

  /// `listPromises` (promise.view): promises in scope; [brokenWithoutFollowUp] lists the broken ones nobody followed up.
  Future<Json> listPromises({String? branchId, String? from, String? to, String? status, bool brokenWithoutFollowUp = false, String? cursor, int limit = 50}) => _call(
        () => _dio.get<dynamic>('/promises', queryParameters: {
          'branchId': ?branchId, 'from': ?from, 'to': ?to, 'status': ?status, //
          if (brokenWithoutFollowUp) 'brokenWithoutFollowUp': 'true', 'cursor': ?cursor, 'limit': limit,
        }),
        (d) => d as Json,
      );

  /// `listInbox` (inbox.view): the "needs attention" items (`{ items, counts, nextCursor }`).
  Future<Json> listInbox({String? branchId, String status = 'open', String? cursor, int limit = 50}) => _call(
        () => _dio.get<dynamic>('/inbox', queryParameters: {'branchId': ?branchId, 'status': status, 'cursor': ?cursor, 'limit': limit}),
        (d) => d as Json,
      );

  /// `resolveInbox` (inbox.view): mark an item handled, optionally with a reason.
  Future<void> resolveInbox(String id, {String? reason}) =>
      _call(() => _dio.post<dynamic>('/inbox/$id/resolve', data: {'reason': ?reason}), (_) {});

  /// `snoozeInbox` (inbox.view): hide an item until [until]; it comes back as open then.
  Future<void> snoozeInbox(String id, DateTime until) =>
      _call(() => _dio.post<dynamic>('/inbox/$id/snooze', data: {'until': until.toUtc().toIso8601String()}), (_) {});

  /// `brokenPromiseReport` (report.view, 1.62.0): broken and partly kept promises in [from, to] grouped by customer
  /// (or staff).
  Future<Json> brokenPromises({String? branchId, String? from, String? to, String groupBy = 'customer'}) => _call(
        () => _dio.get<dynamic>('/reports/broken-promises', queryParameters: {'branchId': ?branchId, 'from': ?from, 'to': ?to, 'groupBy': groupBy}),
        (d) => d as Json,
      );

  /// `globalSearch`: customers, users and receipts matching [q] (≥ 2 characters).
  Future<List<Json>> search(String q, {String? types}) =>
      _call(() => _dio.get<dynamic>('/search', queryParameters: {'q': q, 'types': ?types}), (d) => (d as List).cast<Json>());

  /// `listLocationProposals` (customer.location.approve): pin corrections, newest first.
  Future<List<Json>> locationProposals({String? branchId, String status = 'pending'}) => _call(
        () => _dio.get<dynamic>('/location-proposals', queryParameters: {'branchId': ?branchId, 'status': status}),
        (d) => (d as List).cast<Json>(),
      );

  /// `decideLocationProposal` (customer.location.approve).
  Future<void> decideLocationProposal(String id, {required bool approve, String? reason}) => _call(
        () => _dio.post<dynamic>('/location-proposals/$id/decision', data: {'decision': approve ? 'approve' : 'reject', 'reason': ?reason}),
        (_) {},
      );

  /// `listLeave` (attendance.manage): leave requests of the branches in scope.
  Future<List<Json>> leaveRequests({String? branchId, String status = 'pending'}) => _call(
        () => _dio.get<dynamic>('/leave-requests', queryParameters: {'branchId': ?branchId, 'status': status}),
        (d) => (((d as Json)['items'] as List?) ?? const []).cast<Json>(),
      );

  /// `decideLeave` (attendance.manage): rejecting needs a reason (≥ 5).
  Future<Json> decideLeave(String id, {required bool approve, String? reason}) => _call(
        () => _dio.post<dynamic>('/leave-requests/$id/decision', data: {'decision': approve ? 'approve' : 'reject', 'reason': ?reason}),
        (d) => d as Json,
      );

  /// `tagReviewQueue` (tag.approve): staff tags and "balance cleared" prompts waiting for the office.
  Future<List<Json>> tagReviewQueue({String? branchId}) => _call(
        () => _dio.get<dynamic>('/tags/review-queue', queryParameters: {'branchId': ?branchId}),
        (d) => (((d as Json)['items'] as List?) ?? const []).cast<Json>(),
      );

  /// `decideTagReview` (tag.approve).
  Future<void> decideTagReview(String eventId, {required bool approve, String? reason}) => _call(
        () => _dio.post<dynamic>('/tags/review-queue/$eventId/decision', data: {'decision': approve ? 'approve' : 'reject', 'reason': ?reason}),
        (_) {},
      );

  /// `listDevices` (device.manage): phones in scope, or of one user.
  Future<List<Json>> devices({String? branchId, String? userId}) => _call(
        () => _dio.get<dynamic>('/devices', queryParameters: {'branchId': ?branchId, 'userId': ?userId}),
        (d) => (d as List).cast<Json>(),
      );

  /// `mediaUrl`: a link to a photo that works for 5 minutes ([thumb] for the small version).
  Future<String> mediaUrl(String id, {bool thumb = false}) =>
      _call(() => _dio.get<dynamic>('/media/$id/url', queryParameters: {if (thumb) 'variant': 'thumb'}), (d) => (d as Json)['url'] as String);

  /// `approveDevice` (device.manage): bind a phone waiting for approval.
  Future<void> approveDevice(String id) => _call(() => _dio.post<dynamic>('/devices/$id/approve'), (_) {});

  /// `getUser` (user.view).
  Future<Json> getUser(String id) => _call(() => _dio.get<dynamic>('/users/$id'), (d) => d as Json);

  /// `userDeviceHealth` (attendance.view or user.manage, 1.57.0): the staff member's phone as last reported.
  Future<Json> userDeviceHealth(String id) => _call(() => _dio.get<dynamic>('/users/$id/device-health'), (d) => d as Json);

  /// `listTargets` (target.view): daily targets of a branch's field staff on a date.
  Future<Json> branchTargets({String? branchId, String? date}) => _call(
        () => _dio.get<dynamic>('/targets', queryParameters: {'branchId': ?branchId, 'date': ?date}),
        (d) => d as Json,
      );

  // ── Admin phase 3: HR, settings, notices, audit, system (FR-M-100) — online only.

  /// `hrUserAttendance` (attendance.view): one staff member's ERP month, shaped as `GET /hr/me/attendance`.
  Future<Json> hrUserAttendance(String userId, String month) =>
      _call(() => _dio.get<dynamic>('/hr/users/$userId/attendance', queryParameters: {'month': month}), (d) => d as Json);

  /// `userPayslips` (payroll.view): one staff member's payslips and advances, shaped as `GET /me/payslips`.
  Future<Json> userPayslips(String userId, String month) =>
      _call(() => _dio.get<dynamic>('/users/$userId/payslips', queryParameters: {'month': month}), (d) => d as Json);

  /// `hrUserPerformance` (target.view): one staff member's ERP target and achievement.
  Future<Json> hrUserPerformance(String userId, String month) =>
      _call(() => _dio.get<dynamic>('/hr/users/$userId/performance', queryParameters: {'month': month}), (d) => d as Json);

  /// `hrTeamPerformance` (target.view, 1.62.0): everyone in scope with their monthly ERP targets and achievement,
  /// the field month to date and the share of the month gone, from one ERP call.
  Future<Json> hrTeamPerformance({String? branchId, required String month}) =>
      _call(() => _dio.get<dynamic>('/hr/performance', queryParameters: {'branchId': ?branchId, 'month': month}), (d) => d as Json);

  /// `hrSetTargets` (target.manage, 1.62.0): monthly ERP targets of up to 200 people in one ERP request (all or none).
  Future<Json> hrSetTargets({required String month, required List<Json> items}) =>
      _call(() => _dio.put<dynamic>('/hr/targets', data: {'month': month, 'items': items}), (d) => d as Json);

  /// `staffActivity` (report.view, 1.62.0): one row per field staff member for a day (`YYYY-MM-DD`) or a month
  /// (`YYYY-MM`); without [userId] everyone in scope (the ranking).
  Future<Json> staffActivity({String? branchId, String? userId, required String period, required String date}) => _call(
        () => _dio.get<dynamic>('/reports/staff-activity', queryParameters: {'branchId': ?branchId, 'userId': ?userId, 'period': period, 'date': date}),
        (d) => d as Json,
      );

  /// `staffActivityItems` (report.view, 1.62.0): the rows behind one counter of one person, newest first.
  Future<Json> staffActivityItems({required String userId, required String period, required String date, required String kind, String? cursor, int limit = 50}) => _call(
        () => _dio.get<dynamic>('/reports/staff-activity/items', queryParameters: {'userId': userId, 'period': period, 'date': date, 'kind': kind, 'cursor': ?cursor, 'limit': limit}),
        (d) => d as Json,
      );

  /// `hrDataQuality` (report.view): staff without an ERP employee and attendance the ERP refused.
  Future<Json> hrDataQuality({String? branchId}) =>
      _call(() => _dio.get<dynamic>('/hr/data-quality', queryParameters: {'branchId': ?branchId}), (d) => d as Json);

  /// `getSettings`: the organisation settings (or one branch's).
  Future<Json> settings({String? branchId}) =>
      _call(() => _dio.get<dynamic>('/settings', queryParameters: {'branchId': ?branchId}), (d) => d as Json);

  /// `listBroadcasts`: notices the caller sent or that went to their branches, newest first.
  Future<Json> broadcasts({String? cursor, int limit = 30}) =>
      _call(() => _dio.get<dynamic>('/broadcasts', queryParameters: {'cursor': ?cursor, 'limit': limit}), (d) => d as Json);

  /// `createBroadcast` (notification.broadcast): send a notice to the branches / roles (all when empty).
  Future<Json> createBroadcast({required Json title, required Json body, List<String>? branchIds, List<String>? roles, bool requireAck = false}) => _call(
        () => _dio.post<dynamic>('/broadcasts', data: {'title': title, 'body': body, 'branchIds': ?branchIds, 'roles': ?roles, 'requireAck': requireAck}),
        (d) => d as Json,
      );

  /// `listBroadcastRecipients` (notification.broadcast): who got a notice and who read it.
  Future<Json> broadcastRecipients(String id) => _call(() => _dio.get<dynamic>('/broadcasts/$id/recipients'), (d) => d as Json);

  /// `listAudit` (audit.view): the audit log, newest first; [from] / [to] are Dhaka business dates.
  Future<Json> audit({String? branchId, String? from, String? to, String? group, String? cursor, int limit = 50}) => _call(
        () => _dio.get<dynamic>('/audit', queryParameters: {'branchId': ?branchId, 'from': ?from, 'to': ?to, 'group': ?group, 'cursor': ?cursor, 'limit': limit}),
        (d) => d as Json,
      );

  /// `getAuditCatalog` (audit.view, 1.61.0): every action code with its bn/en label, group and entity.
  Future<Json> auditCatalog() => _call(() => _dio.get<dynamic>('/audit/catalog'), (d) => d as Json);

  /// `getSettingsCatalog` (1.61.0): every setting the caller may read, with label, help, group, unit, the value in
  /// force for the branch and that value in words.
  Future<Json> settingsCatalog({String? branchId}) =>
      _call(() => _dio.get<dynamic>('/settings/catalog', queryParameters: {'branchId': ?branchId}), (d) => d as Json);

  /// `activateUser` / `deactivateUser` (user.manage); deactivating takes a reason.
  Future<void> setUserActive(String id, {required bool active, String? reason}) => _call(
        () => active ? _dio.post<dynamic>('/users/$id/activate') : _dio.post<dynamic>('/users/$id/deactivate', data: {'reason': ?reason}),
        (_) {},
      );

  /// `resetPassword` (user.manage): answers the temporary password, shown once.
  Future<String?> resetPassword(String id) =>
      _call(() => _dio.post<dynamic>('/users/$id/reset-password'), (d) => (d as Json?)?['temporaryPassword'] as String?);

  /// `unbindDevice` (device.manage): free a phone with a reason; its sessions end.
  Future<void> unbindDevice(String id, {required String reason}) =>
      _call(() => _dio.post<dynamic>('/devices/$id/unbind', data: {'reason': reason}), (_) {});

  /// `erpStatus`: the ERP link's state (mode, last success, outbox).
  Future<Json> erpStatus() => _call(() => _dio.get<dynamic>('/system/erp-status'), (d) => d as Json);

  /// `syncHealth`: each phone's last pull / push and what it reports waiting.
  Future<List<Json>> syncHealth({String? branchId}) =>
      _call(() => _dio.get<dynamic>('/system/sync-health', queryParameters: {'branchId': ?branchId}), (d) => (d as List).cast<Json>());

  /// `erpSync` (erp.sync, 1.56.0 `wait: false`): queue a pull of what changed in the ERP; answers 202 at once.
  Future<Json> erpSyncNow() => _call(() => _dio.post<dynamic>('/system/erp-sync', data: {'wait': false}), (d) => (d as Json?) ?? const {});

  // ── Tasks from the office (contract 1.20.0, FR-M-135) — online only, the Admin tab.

  /// `listTasks` (task.view): tasks in scope, newest first, with `counts` of every status for the same filters.
  Future<Json> listTasks({String? status, String? assigneeId, String? branchId, bool? overdue, String? q, String? cursor, int limit = 50}) => _call(
        () => _dio.get<dynamic>('/tasks', queryParameters: {
          'status': ?status, 'assigneeId': ?assigneeId, 'branchId': ?branchId, 'overdue': ?overdue, 'q': ?q, 'cursor': ?cursor, 'limit': limit, //
        }),
        (d) => d as Json,
      );

  /// `getTask` (task.view): one task with its history.
  Future<Json> getTask(String id) => _call(() => _dio.get<dynamic>('/tasks/$id'), (d) => d as Json);

  /// `createTask` (task.manage): idempotent by [clientId] (a repeat answers 200 with the same task).
  Future<Json> createTask({required String clientId, required String assigneeId, String? branchId, required String title, String? note, String? dueDate}) => _call(
        () => _dio.post<dynamic>('/tasks', data: {'clientId': clientId, 'assigneeId': assigneeId, 'branchId': ?branchId, 'title': title, 'note': ?note, 'dueDate': ?dueDate}),
        (d) => d as Json,
      );

  /// `verifyTask` (task.manage): resolve_requested → resolved.
  Future<Json> verifyTask(String id, {String? note}) => _call(() => _dio.post<dynamic>('/tasks/$id/verify', data: {'note': ?note}), (d) => d as Json);

  /// `rejectTask` (task.manage): resolve_requested → open, with a reason (≥ 5) the assignee sees.
  Future<Json> rejectTask(String id, {required String reason}) => _call(() => _dio.post<dynamic>('/tasks/$id/reject', data: {'reason': reason}), (d) => d as Json);

  /// `cancelTask` (task.manage): an open or waiting task is withdrawn.
  Future<Json> cancelTask(String id, {String? note}) => _call(() => _dio.post<dynamic>('/tasks/$id/cancel', data: {'note': ?note}), (d) => d as Json);

  // ── Staff requests, the office's side (contract 1.48.0, FR-M-136) — online only, the Admin tab.

  /// `listRequests` (request.view: the branches in scope): newest first, with `counts` per status for the same filters
  /// without `status`. [status] is one value or several joined by commas; [assigneeId] may be `me`.
  Future<Json> listRequests({String? status, String? queue, String? assigneeId, String? branchId, String? q, String? from, String? to, String? cursor, int limit = 50}) => _call(
        () => _dio.get<dynamic>('/requests', queryParameters: {
          'status': ?status, 'queue': ?queue, 'assigneeId': ?assigneeId, 'branchId': ?branchId, 'q': ?q, 'from': ?from, 'to': ?to, 'cursor': ?cursor, 'limit': limit, //
        }),
        (d) => d as Json,
      );

  /// `getRequest`: one request with its full timeline (out of scope is 404).
  Future<Json> getRequest(String id) => _call(() => _dio.get<dynamic>('/requests/$id'), (d) => d as Json);

  /// `commentRequest`: idempotent by [clientId] (a retry sends the same one and the server keeps one comment).
  Future<Json> commentRequest(String id, {required String clientId, required String text}) =>
      _call(() => _dio.post<dynamic>('/requests/$id/comment', data: {'clientId': clientId, 'text': text}), (d) => d as Json);

  /// `forwardRequest` (request.manage): to a queue (`area_manager` / `super_admin`) or a person, with a note. Exactly one
  /// of [queue] / [userId].
  Future<Json> forwardRequest(String id, {String? queue, String? userId, required String note}) {
    assert((queue == null) != (userId == null), 'exactly one of queue / userId');
    return _call(() => _dio.post<dynamic>('/requests/$id/forward', data: {'queue': ?queue, 'userId': ?userId, 'note': note}), (d) => d as Json);
  }

  /// `assignRequest` (request.manage): give it to a person; status in_progress.
  Future<Json> assignRequest(String id, {required String userId, String? note}) =>
      _call(() => _dio.post<dynamic>('/requests/$id/assign', data: {'userId': userId, 'note': ?note}), (d) => d as Json);

  /// `resolveRequest` (request.manage or the assignee): a note is required.
  Future<Json> resolveRequest(String id, {required String note}) =>
      _call(() => _dio.post<dynamic>('/requests/$id/resolve', data: {'note': note}), (d) => d as Json);

  /// `closeRequest` (request.manage or the creator): the note is optional.
  Future<Json> closeRequest(String id, {String? note}) => _call(() => _dio.post<dynamic>('/requests/$id/close', data: {'note': ?note}), (d) => d as Json);

  // ── Moving customers to another staff member (FR-M-138) — online only, the Admin tab.

  /// `listCustomers` with `assignedTo` (customer.view): the customers [userId] holds, by name, one page of up to
  /// [limit] rows (`CustomerPage`). The office's list of a person's customers; `GET /assignments` carries only ids.
  Future<Json> customersAssignedTo(String userId, {String? cursor, int limit = 500}) => _call(
        () => _dio.get<dynamic>('/customers', queryParameters: {'assignedTo': userId, 'sort': 'name', 'limit': limit, 'cursor': ?cursor}),
        (d) => d as Json,
      );

  /// `bulkAssign` (assignment.manage): give up to 1000 customers to [userId] as their primary staff member (a direct
  /// assignment, which ends the earlier one). Answers `{assigned, skipped}`.
  Future<Json> bulkAssign({required String userId, required List<String> customerIds, String? reason}) => _call(
        () => _dio.post<dynamic>('/assignments/bulk', data: {'userId': userId, 'customerIds': customerIds, 'reason': ?reason}),
        (d) => (d as Json?) ?? const {},
      );

  // ── One staff member's daily field target (contract 1.10.0, FR-M-139) — online only, the Admin tab.

  /// `setUserTarget` (target.manage): a personal daily target from [effectiveFrom] (today when null) on. Answers the
  /// `StaffTarget` as it applies on that day. 422 TARGET_IN_PAST; 404 when not active field staff in scope.
  Future<Json> setUserTarget(String userId, {required int amountPoisha, required double visits, String? effectiveFrom, required String reason}) => _call(
        () => _dio.put<dynamic>('/targets/users/$userId', data: {
          'amountPoisha': amountPoisha, 'visits': visits == visits.roundToDouble() ? visits.toInt() : visits, 'effectiveFrom': ?effectiveFrom, 'reason': reason, //
        }),
        (d) => d as Json,
      );

  /// `clearUserTarget` (target.manage): from [effectiveFrom] (today when null) on, the branch default again.
  Future<Json> clearUserTarget(String userId, {String? effectiveFrom, required String reason}) => _call(
        () => _dio.post<dynamic>('/targets/users/$userId/clear', data: {'effectiveFrom': ?effectiveFrom, 'reason': reason}),
        (d) => d as Json,
      );

  /// `userTargetHistory` (target.view): every personal target change of one staff member, newest first.
  Future<List<Object?>> userTargetHistory(String userId) => _call(() => _dio.get<dynamic>('/targets/users/$userId/history'), (d) => (d as List?) ?? const []);
}
