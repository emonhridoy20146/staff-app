import '../../../core/api/api_models.dart';
import '../../../core/location/location_engine.dart' show distanceMeters;

/// Admin phase 2, operations (FR-M-099): the server's rows as the office screens read them. Money stays in
/// poisha; nothing is recomputed. Unknown enum values are kept as their raw key.

int _int(Object? v) => (v as num?)?.toInt() ?? 0;
int? _intOrNull(Object? v) => (v as num?)?.toInt();
Json _obj(Object? v) => v is Json ? v : const {};
String _str(Object? v) => v is String ? v : '';
DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;

/// `I18nText` (or a plain string) in [lang], falling back to the other language.
String i18n(Object? v, String lang) {
  if (v is String) return v;
  if (v is! Json) return '';
  final own = v[lang];
  if (own is String && own.trim().isNotEmpty) return own;
  return _str(v['bn']).isNotEmpty ? _str(v['bn']) : _str(v['en']);
}

/// The contract's reason rule for void, reject and resolve (at least 5 characters after trimming).
bool actionReasonValid(String reason) => reason.trim().length >= 5;

/// A collection as the office sees it (`Collection`, collection.view).
class AdminCollection {
  const AdminCollection({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerCode,
    required this.collectorName,
    this.collectorId,
    required this.amountPoisha,
    required this.method,
    required this.receiptNo,
    required this.status,
    this.recordedAt,
    this.conflictCode,
    this.conflictMessage,
    this.flags = const [],
  });

  factory AdminCollection.fromJson(Json j, String lang) {
    final c = _obj(j['customer']);
    final conflict = j['conflict'] is Json ? j['conflict'] as Json : null;
    return AdminCollection(
      id: _str(j['id']),
      customerId: _str(c['id']),
      customerName: i18n(c['name'], lang),
      customerCode: _str(c['code']),
      collectorName: _str(_obj(j['collector'])['name']),
      collectorId: _obj(j['collector'])['id'] as String?,
      amountPoisha: _int(j['amountPoisha']),
      method: _str(j['method']),
      receiptNo: _str(j['receiptNo']),
      status: _str(j['status']),
      recordedAt: _time(j['recordedAt']),
      conflictCode: conflict == null ? null : _str(conflict['code']),
      conflictMessage: conflict == null ? null : i18n(conflict['message'], lang),
      flags: [for (final f in (j['flags'] as List?) ?? const []) '$f'],
    );
  }

  final String id;
  final String customerId;
  final String customerName;
  final String customerCode;
  final String collectorName;
  final String? collectorId;
  final int amountPoisha;
  final String method;
  final String receiptNo;

  /// `CollectionStatus` as sent.
  final String status;
  final DateTime? recordedAt;
  final String? conflictCode;
  final String? conflictMessage;
  final List<String> flags;

  /// Not in the ERP yet: shown "pending in ERP", never as official money.
  bool get pendingInErp => const {'received', 'posting', 'posting_failed', 'conflict'}.contains(status);

  /// The office may void it (collection.void): only before it is posted.
  bool get voidable => pendingInErp;

  bool get isConflict => status == 'conflict' || status == 'posting_failed';
}

/// How a conflict is decided (`resolveCollection.action`), without `post_to_plan`, which needs an invoice picker the
/// phone does not have (admin-web keeps it).
enum ResolveAction { retryPost, postAsAdvance, refund, voidIt }

String resolveActionKey(ResolveAction a) => switch (a) {
      ResolveAction.retryPost => 'retry_post',
      ResolveAction.postAsAdvance => 'post_as_advance',
      ResolveAction.refund => 'refund',
      ResolveAction.voidIt => 'void',
    };

/// One staff member's cash now (`CashPosition`, cash.view).
class CashPositionRow {
  const CashPositionRow({required this.userId, required this.userName, required this.onHandPoisha, required this.limitPoisha, required this.state, this.oldestUndepositedAt});
  factory CashPositionRow.fromJson(Json j) => CashPositionRow(
        userId: _str(j['userId']),
        userName: _str(j['userName']),
        onHandPoisha: _int(j['onHandPoisha']),
        limitPoisha: _int(j['limitPoisha']),
        state: _str(j['state']),
        oldestUndepositedAt: _time(j['oldestUndepositedAt']),
      );
  final String userId;
  final String userName;
  final int onHandPoisha;
  final int limitPoisha;

  /// ok / warning / exceeded.
  final String state;
  final DateTime? oldestUndepositedAt;
}

/// Most cash first: the people to call are on top.
List<CashPositionRow> sortCash(Iterable<CashPositionRow> rows) => [...rows]..sort((a, b) => b.onHandPoisha.compareTo(a.onHandPoisha));

/// A deposit (`Deposit`, cash.view). Final since 1.35.0: read only.
class DepositRow {
  const DepositRow({required this.id, this.userId, required this.userName, required this.amountPoisha, required this.nonCashPoisha, required this.status, required this.destination, this.depositedAt});
  factory DepositRow.fromJson(Json j) => DepositRow(
        id: _str(j['id']),
        userId: j['userId'] as String?,
        userName: _str(j['userName']),
        amountPoisha: _int(j['amountPoisha']),
        nonCashPoisha: _int(j['nonCashPoisha']),
        status: _str(j['status']),
        destination: _str(j['destination']),
        depositedAt: _time(j['depositedAt']),
      );
  final String id;
  final String? userId;
  final String userName;
  final int amountPoisha;
  final int nonCashPoisha;
  final String status;
  final String destination;
  final DateTime? depositedAt;
}

/// A promise in the office list (`PromiseListItem`, promise.view).
class PromiseRow {
  const PromiseRow({required this.id, required this.customerId, required this.customerName, required this.byName, this.ownerId, this.ownerBranchCode, required this.promisedDate, required this.amountPoisha, required this.paidPoisha, required this.status, this.attempt = 1});
  factory PromiseRow.fromJson(Json j, String lang) {
    final c = _obj(j['customer']);
    return PromiseRow(
      id: _str(j['id']),
      customerId: _str(c['id']).isNotEmpty ? _str(c['id']) : _str(j['customerId']),
      customerName: i18n(c['name'], lang),
      byName: _str(j['createdByName']).isNotEmpty ? _str(j['createdByName']) : i18n(_obj(j['owner'])['name'], lang),
      ownerId: (_obj(j['owner'])['id'] as String?) ?? j['createdBy'] as String?,
      ownerBranchCode: _obj(j['owner'])['branchCode'] as String?,
      promisedDate: _str(j['promisedDate']),
      amountPoisha: _int(j['promisedAmountPoisha']),
      paidPoisha: _int(j['paidTowardsPoisha']),
      status: _str(j['status']),
      attempt: _intOrNull(j['attempt']) ?? 1,
    );
  }
  final String id;
  final String customerId;
  final String customerName;
  final String byName;
  final String? ownerId;
  final String? ownerBranchCode;
  final String promisedDate;
  final int amountPoisha;
  final int paidPoisha;
  final String status;
  final int attempt;
}

/// A "needs attention" item (`InboxItem`, inbox.view).
class InboxRow {
  const InboxRow({required this.id, required this.type, required this.severity, required this.summary, this.createdAt});
  factory InboxRow.fromJson(Json j, String lang) => InboxRow(
        id: _str(j['id']),
        type: _str(j['type']),
        severity: _str(j['severity']),
        summary: i18n(j['summary'], lang),
        createdAt: _time(j['createdAt']),
      );
  final String id;
  final String type;

  /// low / medium / high / critical.
  final String severity;
  final String summary;
  final DateTime? createdAt;

  int get rank => switch (severity) { 'critical' => 0, 'high' => 1, 'medium' => 2, _ => 3 };
}

/// Most severe first, then newest.
List<InboxRow> sortInbox(Iterable<InboxRow> rows) => [...rows]..sort((a, b) {
    final r = a.rank.compareTo(b.rank);
    if (r != 0) return r;
    return (b.createdAt ?? DateTime.utc(1970)).compareTo(a.createdAt ?? DateTime.utc(1970));
  });

/// A search hit (`SearchResult`): a customer, a user or a receipt.
class SearchHit {
  const SearchHit({required this.type, required this.id, required this.title, required this.subtitle, this.onlyReturned = false});
  factory SearchHit.fromJson(Json j) => SearchHit(type: _str(j['type']), id: _str(j['id']), title: _str(j['title']), subtitle: _str(j['subtitle']), onlyReturned: j['onlyReturned'] == true);
  final String type;
  final String id;
  final String title;
  final String subtitle;

  /// Found only by a returned invoice: shown, not opened (FR-CUS-024).
  final bool onlyReturned;
}

/// The search box needs two characters (the contract's `minLength`).
bool searchQueryValid(String q) => q.trim().length >= 2;

/// A pin correction waiting for a decision (`LocationProposal`, customer.location.approve): where staff say the
/// customer is, where the customer's pin is now (if any), how it was picked and how sure the phone was.
class PinProposal {
  const PinProposal({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerCode,
    required this.proposerName,
    required this.method,
    required this.lat,
    required this.lng,
    this.note,
    this.deviceDistanceM,
    this.deviceMock = false,
    this.currentLat,
    this.currentLng,
    this.accuracyM,
    this.photoMediaId,
    this.autoApplied = false,
    this.createdAt,
  });

  factory PinProposal.fromJson(Json j, String lang) {
    final c = _obj(j['customer']);
    final cur = c['current'] is Json ? c['current'] as Json : null;
    double? dbl(Object? v) => (v as num?)?.toDouble();
    return PinProposal(
      id: _str(j['id']),
      customerId: _str(c['id']),
      customerName: i18n(c['name'], lang),
      customerCode: _str(c['code']),
      proposerName: _str(_obj(j['proposer'])['name']),
      method: _str(j['method']),
      lat: dbl(j['lat']) ?? 0,
      lng: dbl(j['lng']) ?? 0,
      note: j['note'] as String?,
      deviceDistanceM: _intOrNull(j['deviceDistanceM']),
      deviceMock: j['deviceMock'] == true,
      currentLat: dbl(cur?['lat']),
      currentLng: dbl(cur?['lng']),
      accuracyM: dbl(j['accuracyM']),
      photoMediaId: (j['photoMediaId'] as String?)?.trim().isEmpty ?? true ? null : j['photoMediaId'] as String,
      autoApplied: j['autoApplied'] == true,
      createdAt: _time(j['createdAt']),
    );
  }

  final String id;
  final String customerId;
  final String customerName;
  final String customerCode;
  final String proposerName;

  /// `gps` (stood at the door) or `map` (picked on the map); unknown values as sent.
  final String method;
  final double lat;
  final double lng;
  final String? note;

  /// Metres between a map pin and where the phone was when it was picked.
  final int? deviceDistanceM;
  final bool deviceMock;
  final double? currentLat;
  final double? currentLng;

  /// GPS accuracy of a `gps` proposal; 0 for a map pin.
  final double? accuracyM;
  final String? photoMediaId;
  final bool autoApplied;
  final DateTime? createdAt;

  bool get hasCurrentPin => currentLat != null && currentLng != null;
  bool get hasPoint => lat != 0 || lng != 0;

  /// Metres the pin would move (null without a current pin).
  int? get moveM => hasCurrentPin && hasPoint ? distanceMeters(currentLat!, currentLng!, lat, lng) : null;

  /// An accuracy worth drawing (a GPS fix; a map pin reports 0).
  double? get accuracyCircleM => accuracyM != null && accuracyM! > 0 ? accuracyM : null;
}

/// A leave request (`LeaveRequest`, attendance.manage).
class LeaveRow {
  const LeaveRow({required this.id, this.userId, required this.userName, required this.type, required this.from, required this.to, required this.days, this.reason});
  factory LeaveRow.fromJson(Json j) => LeaveRow(
        id: _str(j['id']),
        userId: j['userId'] as String?,
        userName: _str(j['userName']),
        type: _str(j['type']),
        from: _str(j['from']),
        to: _str(j['to']),
        days: _int(j['days']),
        reason: j['reason'] as String?,
      );
  final String id;
  final String? userId;
  final String userName;
  final String type;
  final String from;
  final String to;
  final int days;
  final String? reason;
}

/// A staff tag (or a "balance cleared" prompt) waiting for the office (`TagReviewItem`, tag.approve).
class TagReview {
  const TagReview({required this.eventId, required this.kind, required this.customerId, required this.customerName, required this.customerCode, required this.outstandingPoisha, required this.requestedBy, this.severity, this.reason});
  factory TagReview.fromJson(Json j, String lang) {
    final c = _obj(j['customer']);
    final req = _obj(j['requested']);
    return TagReview(
      eventId: _str(j['eventId']),
      kind: _str(j['kind']),
      customerId: _str(c['id']),
      customerName: i18n(c['name'], lang),
      customerCode: _str(c['code']),
      outstandingPoisha: _int(c['totalOutstandingPoisha']),
      requestedBy: _str(_obj(j['requestedBy'])['name']),
      severity: req['severity'] as String?,
      reason: req['reason'] as String?,
    );
  }
  final String eventId;

  /// approval / balance_cleared.
  final String kind;
  final String customerId;
  final String customerName;
  final String customerCode;
  final int outstandingPoisha;
  final String requestedBy;
  final String? severity;
  final String? reason;
}

/// A phone (`Device`, device.manage).
class DeviceRow {
  const DeviceRow({required this.id, required this.userId, required this.model, required this.status, this.androidVersion, this.appVersion, this.lastSeenAt, this.likelyReinstall = false, this.rooted = false, this.emulator = false});
  factory DeviceRow.fromJson(Json j) => DeviceRow(
        id: _str(j['id']),
        userId: _str(j['userId']),
        model: _str(j['model']),
        status: _str(j['status']),
        androidVersion: j['androidVersion'] as String?,
        appVersion: j['appVersion'] as String?,
        lastSeenAt: _time(j['lastSeenAt']),
        likelyReinstall: j['likelyReinstall'] == true,
        rooted: j['rooted'] == true,
        emulator: j['emulator'] == true,
      );
  final String id;
  final String userId;
  final String model;

  /// active / pending_approval / unbound.
  final String status;
  final String? androidVersion;
  final String? appVersion;
  final DateTime? lastSeenAt;
  final bool likelyReinstall;
  final bool rooted;
  final bool emulator;

  bool get pending => status == 'pending_approval';
}

/// A user (`User`, user.view).
class StaffUser {
  const StaffUser({required this.id, required this.name, required this.role, required this.active, this.phone, this.employeeCode, this.branchIds = const [], this.lastLoginAt, this.cashLimitPoisha});
  factory StaffUser.fromJson(Json j, String lang) => StaffUser(
        id: _str(j['id']),
        name: i18n(j['name'], lang).isNotEmpty ? i18n(j['name'], lang) : _str(j['username']),
        role: _str(j['role']),
        active: j['active'] != false,
        phone: j['phone'] as String?,
        employeeCode: j['employeeCode'] as String?,
        branchIds: [for (final b in (j['branchIds'] as List?) ?? const []) '$b'],
        lastLoginAt: _time(j['lastLoginAt']),
        cashLimitPoisha: _intOrNull(j['cashLimitPoisha']),
      );
  final String id;
  final String name;

  /// `Role` as sent; an unknown role is shown as its raw key.
  final String role;
  final bool active;
  final String? phone;
  final String? employeeCode;
  final List<String> branchIds;
  final DateTime? lastLoginAt;
  final int? cashLimitPoisha;
}

/// The staff member's phone as last reported (`DeviceHealth`, 1.57.0).
class DeviceHealthInfo {
  const DeviceHealthInfo({this.appVersion, this.lastSyncAt, this.lastSeenAt, this.outboxPending = 0, this.mediaPending = 0, this.mediaFailed = 0, this.locationPermission, this.gpsOn, this.batteryOptimized, this.lastError});
  factory DeviceHealthInfo.fromJson(Json j) => DeviceHealthInfo(
        appVersion: j['appVersion'] as String?,
        lastSyncAt: _time(j['lastSyncAt']),
        lastSeenAt: _time(j['lastSeenAt']),
        outboxPending: _int(j['outboxPending']),
        mediaPending: _int(j['mediaPending']),
        mediaFailed: _int(j['mediaFailed']),
        locationPermission: j['locationPermission'] as String?,
        gpsOn: j['gpsOn'] as bool?,
        batteryOptimized: j['batteryOptimized'] as bool?,
        lastError: j['lastError'] as String?,
      );
  final String? appVersion;
  final DateTime? lastSyncAt;
  final DateTime? lastSeenAt;
  final int outboxPending;
  final int mediaPending;
  final int mediaFailed;
  final String? locationPermission;
  final bool? gpsOn;
  final bool? batteryOptimized;
  final String? lastError;
}

/// One field staff member's daily target on a date (`StaffTarget`, target.view).
class TargetRow {
  const TargetRow({required this.userId, required this.name, required this.amountPoisha, required this.visits, required this.personal, required this.workingDay});
  factory TargetRow.fromJson(Json j) => TargetRow(
        userId: _str(j['userId']),
        name: _str(j['name']),
        amountPoisha: _int(j['amountPoisha']),
        visits: (j['visits'] as num?)?.toDouble() ?? 0,
        personal: j['source'] == 'personal',
        workingDay: j['workingDay'] != false,
      );
  final String userId;
  final String name;
  final int amountPoisha;
  final double visits;
  final bool personal;
  final bool workingDay;
}
