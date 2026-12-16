import '../../../core/api/api_models.dart';
import '../../../core/location/fix_quality.dart';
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
  const PromiseRow({required this.id, required this.customerId, required this.customerName, required this.byName, this.ownerId, this.ownerBranchCode, this.makerId, this.makerBranchCode, this.breakCount, required this.promisedDate, required this.amountPoisha, required this.paidPoisha, required this.status, this.attempt = 1});
  factory PromiseRow.fromJson(Json j, String lang) {
    final c = _obj(j['customer']);
    return PromiseRow(
      id: _str(j['id']),
      customerId: _str(c['id']).isNotEmpty ? _str(c['id']) : _str(j['customerId']),
      customerName: i18n(c['name'], lang),
      // FR-M-164: who made the promise (contract 1.64.0 `maker`, else `createdBy` / `createdByName`), staff or office;
      // the owner (the customer's assignee) only when the server says nothing about the maker.
      byName: _str(_obj(j['maker'])['name']).isNotEmpty
          ? _str(_obj(j['maker'])['name'])
          : _str(j['createdByName']).isNotEmpty
              ? _str(j['createdByName'])
              : i18n(_obj(j['owner'])['name'], lang),
      makerId: (_obj(j['maker'])['id'] as String?) ?? j['createdBy'] as String?,
      makerBranchCode: _obj(j['maker'])['branchCode'] as String?,
      ownerId: (_obj(j['owner'])['id'] as String?) ?? j['createdBy'] as String?,
      ownerBranchCode: _obj(j['owner'])['branchCode'] as String?,
      breakCount: _intOrNull(c['breakCount']),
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

  /// FR-M-164: who made the promise; null from a server that does not say (then [byName] is all there is).
  final String? makerId;
  final String? makerBranchCode;

  /// The customer's broken or partly kept promises so far (1.62.0).
  final int? breakCount;
  final String promisedDate;
  final int amountPoisha;
  final int paidPoisha;
  final String status;
  final int attempt;
}

/// A "needs attention" item (`InboxItem`, inbox.view).
class InboxRow {
  const InboxRow({
    required this.id,
    required this.type,
    required this.severity,
    required this.summary,
    this.typeLabel = '',
    this.createdAt,
    this.status = 'open',
    this.link,
    this.staffId,
    this.staffName,
    this.staffBranchCode,
    this.makerId,
    this.makerName,
    this.makerBranchCode,
    this.customerId,
    this.customerName,
    this.customerCode,
    this.amountPoisha,
    this.date,
    this.breakCount,
    this.text,
  });

  factory InboxRow.fromJson(Json j, String lang) {
    final c = _obj(j['context']);
    final staff = _obj(c['staff']);
    final maker = _obj(c['maker']);
    final customer = _obj(c['customer']);
    String? opt(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;
    return InboxRow(
      id: _str(j['id']),
      type: _str(j['type']),
      severity: _str(j['severity']),
      summary: i18n(j['summary'], lang),
      typeLabel: i18n(j['typeLabel'], lang),
      createdAt: _time(j['createdAt']),
      status: (j['status'] as String?) ?? 'open',
      link: opt(j['link']),
      staffId: opt(staff['id']),
      staffName: opt(i18n(staff['name'], lang)),
      staffBranchCode: opt(staff['branchCode']),
      makerId: opt(maker['id']),
      makerName: opt(i18n(maker['name'], lang)),
      makerBranchCode: opt(maker['branchCode']),
      customerId: opt(customer['id']),
      customerName: opt(i18n(customer['name'], lang)),
      customerCode: opt(customer['code']),
      amountPoisha: _intOrNull(c['amountPoisha']),
      date: opt(c['date']),
      breakCount: _intOrNull(c['breakCount']),
      text: opt(c['text']),
    );
  }

  final String id;
  final String type;

  /// low / medium / high / critical.
  final String severity;
  final String summary;

  /// What the item is, in words (1.62.0), instead of the [type] code.
  final String typeLabel;
  final DateTime? createdAt;
  final String status;

  /// The server's path of what the item is about (admin-web's), e.g. `/collections/…`.
  final String? link;

  // Context (1.62.0, every part optional).
  final String? staffId;
  final String? staffName;
  final String? staffBranchCode;

  /// 1.106.0 (FR-M-164): promise.broken: who recorded the promise; [staffId] is who follows it up (the assignee).
  /// Items raised before 1.106.0 have none.
  final String? makerId;
  final String? makerName;
  final String? makerBranchCode;
  bool get hasMaker => makerId != null || makerName != null;

  /// The assignee is someone else than the maker (then both are shown).
  bool get followUpByOther => hasMaker && (staffId != null || staffName != null) && (makerId == null || staffId == null || makerId != staffId);
  final String? customerId;
  final String? customerName;
  final String? customerCode;
  final int? amountPoisha;
  final String? date;
  final int? breakCount;

  /// 1.65.0: `customer.address_request`: the asked-for address (absent for a removal).
  final String? text;

  /// A secondary-address request: the approvals screen decides it.
  bool get isAddressRequest => type == 'customer.address_request';

  int get rank => switch (severity) { 'critical' => 0, 'high' => 1, 'medium' => 2, _ => 3 };

  /// The heading: the type in words, else the summary, else the code.
  String get title => typeLabel.isNotEmpty ? typeLabel : (summary.isNotEmpty ? summary : type);

  /// "Rahim (C-1042)".
  String? get customer => customerName == null ? null : (customerCode == null ? customerName : '$customerName ($customerCode)');

  bool get hasContext => staffId != null || customerId != null || amountPoisha != null || breakCount != null;
}

/// Where a tap on an inbox item goes in the app: the customer it is about, else the staff member, else the admin
/// screen its server link belongs to; null when the app has nothing to open.
String? inboxRoute(InboxRow r) {
  if (r.isAddressRequest) return '/admin/approvals';
  if (r.customerId != null) return '/customers/${r.customerId}';
  if (r.staffId != null) return '/admin/staff/${r.staffId}';
  final link = r.link ?? '';
  if (link.startsWith('/collections')) return '/admin/collections';
  if (link.startsWith('/location-proposals') || link.startsWith('/leave-requests') || link.startsWith('/devices') || link.startsWith('/tags')) return '/admin/approvals';
  if (link.startsWith('/customers/')) return link;
  if (link.startsWith('/users/')) return '/admin/staff/${link.substring('/users/'.length).split('/').first}';
  if (link.startsWith('/cash')) return '/admin/cash';
  if (link.startsWith('/promises')) return '/admin/promises';
  return null;
}

/// How long to snooze an item.
enum SnoozeFor { hour, tomorrow, threeDays }

/// When a snooze ends, from now (UTC) and today's Dhaka date: an hour from now, tomorrow 09:00 Dhaka, or three days
/// on at 09:00 Dhaka (Asia/Dhaka is UTC+6 all year).
DateTime snoozeUntil(SnoozeFor s, DateTime nowUtc, String today) {
  DateTime nineDhaka(int days) {
    final p = today.split('-').map(int.parse).toList();
    return DateTime.utc(p[0], p[1], p[2] + days, 3);
  }

  return switch (s) {
    SnoozeFor.hour => nowUtc.add(const Duration(hours: 1)),
    SnoozeFor.tomorrow => nineDhaka(1),
    SnoozeFor.threeDays => nineDhaka(3),
  };
}

/// A customer who broke promises in the period (`BrokenPromiseReport`, groupBy=customer).
class BrokenByCustomer {
  const BrokenByCustomer({
    required this.customerId,
    required this.customerName,
    required this.customerCode,
    required this.broken,
    required this.partiallyKept,
    required this.promisedPoisha,
    required this.paidPoisha,
    required this.lastDate,
    required this.staff,
    this.breakCountAllTime,
  });

  factory BrokenByCustomer.fromJson(Json j, String lang) {
    final c = _obj(j['customer']);
    final staff = j['staff'];
    return BrokenByCustomer(
      customerId: _str(c['id']),
      customerName: i18n(c['name'], lang),
      customerCode: _str(c['code']),
      breakCountAllTime: _intOrNull(c['breakCount']),
      broken: _int(j['broken']),
      partiallyKept: _int(j['partiallyKept']),
      promisedPoisha: _int(j['promisedPoisha']),
      paidPoisha: _int(j['paidTowardsPoisha']),
      lastDate: _str(j['lastPromisedDate']),
      staff: [
        for (final s in staff is List ? staff : [staff])
          if (s is Json) (id: _str(s['id']), name: i18n(s['name'], lang), branchCode: s['branchCode'] as String?, count: _intOrNull(s['count']) ?? 0),
      ],
    );
  }

  final String customerId;
  final String customerName;
  final String customerCode;
  final int? breakCountAllTime;
  final int broken;
  final int partiallyKept;
  final int promisedPoisha;
  final int paidPoisha;
  final String lastDate;
  final List<({String id, String name, String? branchCode, int count})> staff;

  int get total => broken + partiallyKept;
}

typedef BrokenReport = ({String from, String to, int customers, int broken, int partiallyKept, bool truncated, List<BrokenByCustomer> items});

BrokenReport brokenReportOf(Json j, String lang) {
  final t = _obj(j['totals']);
  return (
    from: _str(j['from']),
    to: _str(j['to']),
    customers: _int(t['customers']),
    broken: _int(t['broken']),
    partiallyKept: _int(t['partiallyKept']),
    truncated: j['truncated'] == true,
    items: [for (final i in (j['items'] as List?) ?? const []) if (i is Json) BrokenByCustomer.fromJson(i, lang)],
  );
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
  const LeaveRow({required this.id, this.userId, required this.userName, required this.type, required this.from, required this.to, required this.days, this.reason, this.overlaps = const [], this.takenDaysThisYear});
  factory LeaveRow.fromJson(Json j) => LeaveRow(
        id: _str(j['id']),
        userId: j['userId'] as String?,
        userName: _str(j['userName']),
        type: _str(j['type']),
        from: _str(j['from']),
        to: _str(j['to']),
        days: _int(j['days']),
        reason: j['reason'] as String?,
        overlaps: [
          for (final o in (j['overlapsWith'] as List?) ?? const [])
            if (o is Map) (userId: o['userId'] as String?, userName: _str(o['userName']), from: _str(o['from']), to: _str(o['to']), status: _str(o['status'])),
        ],
        takenDaysThisYear: (j['takenDaysThisYear'] as num?)?.toInt(),
      );

  /// Contract 1.100.0 (FR-M-156): other pending or approved leave in the same branch on overlapping dates.
  final List<({String? userId, String userName, String from, String to, String status})> overlaps;

  /// Contract 1.100.0: calendar days of the person's other approved leave this year; a count, not a balance (FOS has
  /// no allowance). Null from an older server.
  final int? takenDaysThisYear;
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

/// Where a visit was recorded, as the office reads it (FR-VIS-007, FR-M-108): worst first.
/// [uncertain] and [noPin] come from the server's `pinCheck` (1.96.0, FR-M-143); an older server sends none.
enum VisitPlaceKind { mock, offDuty, none, far, uncertain, noPin, near }

/// One row of `GET /visits` (contract 1.81.0): the point the phone took, the customer pin it was measured to and the
/// distance between them. A point taken off duty is never stored (`geoUnavailableReason: off_duty`).
class AdminVisit {
  const AdminVisit({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerCode,
    required this.userId,
    required this.userName,
    required this.checkInAt,
    required this.outcome,
    this.lat,
    this.lng,
    this.accuracyM,
    this.mock = false,
    this.fixAt,
    this.pinLat,
    this.pinLng,
    this.serverDistanceM,
    this.geoUnavailableReason,
    this.flags = const [],
    this.pinCheck,
  });

  factory AdminVisit.fromJson(Json j, String lang) {
    final c = _obj(j['customer']);
    final u = _obj(j['user']);
    final g = j['geo'] is Json ? j['geo'] as Json : null;
    final pin = j['customerPin'] is Json ? j['customerPin'] as Json : null;
    double? d(Object? v) => (v as num?)?.toDouble();
    return AdminVisit(
      id: _str(j['id']),
      customerId: _str(c['id']).isNotEmpty ? _str(c['id']) : _str(j['customerId']),
      customerName: i18n(c['name'], lang),
      customerCode: _str(c['code']),
      userId: _str(u['id']).isNotEmpty ? _str(u['id']) : _str(j['userId']),
      userName: _str(u['name']).isNotEmpty ? _str(u['name']) : _str(j['userName']),
      checkInAt: _time(j['checkInAt']),
      outcome: _str(j['outcome']),
      lat: d(g?['lat']),
      lng: d(g?['lng']),
      accuracyM: d(g?['accuracyM']),
      mock: g?['mock'] == true,
      fixAt: _time(g?['fixAt']),
      pinLat: d(pin?['lat']),
      pinLng: d(pin?['lng']),
      serverDistanceM: _intOrNull(j['distanceToPinM']),
      geoUnavailableReason: j['geoUnavailableReason'] as String?,
      flags: [for (final f in (j['flags'] as List?) ?? const []) if (f is String) f],
      pinCheck: PinCheck.fromWire(j['pinCheck']),
    );
  }

  final String id;
  final String customerId;
  final String customerName;
  final String customerCode;
  final String userId;
  final String userName;
  final DateTime? checkInAt;
  final String outcome;
  final double? lat;
  final double? lng;
  final double? accuracyM;
  final bool mock;
  final DateTime? fixAt;
  final double? pinLat;
  final double? pinLng;
  final int? serverDistanceM;
  final String? geoUnavailableReason;
  final List<String> flags;

  /// The server's accuracy-aware answer (contract 1.96.0); null from an older server.
  final PinCheck? pinCheck;

  bool get hasPoint => lat != null && lng != null;
  bool get hasPin => pinLat != null && pinLng != null;

  /// The server's distance; worked out here only for an older server that sent none.
  int? get distanceM => serverDistanceM ?? (hasPoint && hasPin ? distanceMeters(lat!, lng!, pinLat!, pinLng!) : null);

  VisitPlaceKind kind({int farM = 300}) {
    if (mock || flags.contains('mock_location')) return VisitPlaceKind.mock;
    if (!hasPoint) return geoUnavailableReason == 'off_duty' || flags.contains('off_duty') ? VisitPlaceKind.offDuty : VisitPlaceKind.none;
    // FR-M-143: the server's pinCheck when it sent one ("no far_from_pin flag" is not "near": no pin, or ±800 m).
    switch (pinCheck) {
      case PinCheck.near:
        return VisitPlaceKind.near;
      case PinCheck.far:
        return VisitPlaceKind.far;
      case PinCheck.uncertain:
        return VisitPlaceKind.uncertain;
      case PinCheck.noPin:
        return VisitPlaceKind.noPin;
      case PinCheck.noLocation:
        return VisitPlaceKind.none;
      case null:
        break;
    }
    final d = distanceM;
    if (flags.contains('far_from_pin') || (d != null && d > farM)) return VisitPlaceKind.far;
    return VisitPlaceKind.near;
  }
}

/// One ERP stage of the whole filter (contract 1.98.0 `totalsByStage`): field figures, never an ERP balance.
typedef StageTotal = ({int poisha, int count});

/// The server's `totalsByStage` (posted = in the ERP, waiting = on the way, problem = stopped); null from an older
/// server. The three are shown apart and never added together (FR-M-154, CLAUDE.md §2.4).
typedef StageTotals = ({StageTotal posted, StageTotal waiting, StageTotal problem});

StageTotals? stageTotalsOf(Object? raw) {
  if (raw is! Map) return null;
  StageTotal one(Object? v) => v is Map ? (poisha: (v['poisha'] as num?)?.toInt() ?? 0, count: (v['count'] as num?)?.toInt() ?? 0) : (poisha: 0, count: 0);
  return (posted: one(raw['posted']), waiting: one(raw['waiting']), problem: one(raw['problem']));
}

/// The ERP stage of one collection, as the contract counts `totalsByStage`; null = counted in none (voided, refunded…).
String? collectionStage(String status) => switch (status) {
      'posted' || 'resolved_posted' => 'posted',
      'received' || 'posting' => 'waiting',
      'conflict' || 'posting_failed' => 'problem',
      _ => null,
    };

/// One collector's rows on this page with their own figures, posted and waiting apart (FR-M-154, UX audit item 21).
class CollectorGroup {
  const CollectorGroup({required this.collectorId, required this.collectorName, required this.rows});
  final String? collectorId;
  final String collectorName;
  final List<AdminCollection> rows;

  int _sum(String stage) => rows.where((r) => collectionStage(r.status) == stage).fold(0, (s, r) => s + r.amountPoisha);
  int get postedPoisha => _sum('posted');
  int get waitingPoisha => _sum('waiting');
  int get problemCount => rows.where((r) => collectionStage(r.status) == 'problem').length;
}

/// The page's rows by collector, the collector with most money on the page first; rows keep their order.
List<CollectorGroup> groupByCollector(List<AdminCollection> rows) {
  final by = <String, List<AdminCollection>>{};
  final names = <String, String>{};
  for (final r in rows) {
    final key = r.collectorId ?? 'name:${r.collectorName}';
    (by[key] ??= []).add(r);
    names[key] = r.collectorName;
  }
  int money(List<AdminCollection> l) => l.fold(0, (s, r) => s + r.amountPoisha);
  final keys = by.keys.toList()..sort((a, b) => money(by[b]!).compareTo(money(by[a]!)));
  return [for (final k in keys) CollectorGroup(collectorId: k.startsWith('name:') ? null : k, collectorName: names[k]!, rows: by[k]!)];
}
