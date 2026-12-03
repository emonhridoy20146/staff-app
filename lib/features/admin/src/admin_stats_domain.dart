import '../../../core/api/api_models.dart';
import 'admin_ops_domain.dart' show i18n;

/// A staff member's work in a day or a month (owner request 2026-12-03, contract 1.62.0 FR-REP-012
/// `GET /reports/staff-activity`): visits, collections (field money with what the ERP has and what it does not
/// yet, and the ERP's own figure apart), promises, pins, places, customer edits, attendance, and where the person
/// stands among everyone in scope. Field and ERP money are never added together.

int _int(Object? v) => (v as num?)?.toInt() ?? 0;
String _str(Object? v) => v is String ? v : '';
Json _obj(Object? v) => v is Json ? v : const {};

enum StatsPeriod { day, month }

/// The `date` the report asks for: `YYYY-MM-DD` for a day, `YYYY-MM` for a month.
String statsDateOf(StatsPeriod p, String day) => p == StatsPeriod.day ? day : day.substring(0, 7);

/// A customer promised more than once in the period.
typedef RepeatPromise = ({String customerId, String name, String code, int count, int broken});

/// One person of `StaffActivity.items`.
class StaffStats {
  const StaffStats({
    required this.userId,
    required this.name,
    this.employeeCode,
    this.branchCode,
    this.visits = 0,
    this.uniqueCustomers = 0,
    this.coworkVisits = 0,
    this.promisesMade = 0,
    this.promisesKept = 0,
    this.promisesBroken = 0,
    this.promisesPartial = 0,
    this.repeatPromises = const [],
    this.repeatCustomers = 0,
    this.collectionCount = 0,
    this.collectedPoisha = 0,
    this.postedPoisha = 0,
    this.pendingInErpPoisha = 0,
    this.erpLinked = false,
    this.erpAmountPoisha,
    this.erpFieldAppPoisha,
    this.erpOfficePoisha,
    this.erpSalesPoisha,
    this.erpSalesCount,
    this.pins = const {},
    this.placesCreated = 0,
    this.phonesAdded = 0,
    this.phonesRemoved = 0,
    this.tagRequests = 0,
    this.notes = 0,
    this.distanceKm = 0,
    this.presentDays = 0,
    this.lateDays = 0,
  });

  factory StaffStats.fromJson(Json j, String lang) {
    final u = _obj(j['user']);
    final p = _obj(j['promises']);
    final c = _obj(j['collections']);
    final e = j['erpPosted'] is Json ? j['erpPosted'] as Json : null;
    final edits = _obj(j['customerEdits']);
    return StaffStats(
      userId: _str(u['id']),
      name: i18n(u['name'], lang),
      employeeCode: u['employeeCode'] as String?,
      branchCode: u['branchCode'] as String?,
      visits: _int(j['visits']),
      uniqueCustomers: _int(j['uniqueCustomers']),
      coworkVisits: _int(j['coworkVisits']),
      promisesMade: _int(p['made']),
      promisesKept: _int(p['kept']),
      promisesBroken: _int(p['broken']),
      promisesPartial: _int(p['partiallyKept']),
      repeatPromises: [
        for (final r in (j['repeatPromises'] as List?) ?? const [])
          if (r is Json)
            (customerId: _str(_obj(r['customer'])['id']), name: i18n(_obj(r['customer'])['name'], lang), code: _str(_obj(r['customer'])['code']), count: _int(r['count']), broken: _int(r['broken'])),
      ],
      repeatCustomers: _int(j['repeatCustomers']),
      collectionCount: _int(c['count']),
      collectedPoisha: _int(c['amountPoisha']),
      postedPoisha: _int(c['postedPoisha']),
      pendingInErpPoisha: _int(c['pendingInErpPoisha']),
      erpLinked: j['erpLinked'] == true,
      erpAmountPoisha: e == null ? null : _int(e['amountPoisha']),
      erpFieldAppPoisha: e == null ? null : _int(e['fieldAppPoisha']),
      erpOfficePoisha: e == null ? null : _int(e['officePoisha']),
      erpSalesPoisha: e == null ? null : _int(e['salesPoisha']),
      erpSalesCount: e == null ? null : _int(e['salesCount']),
      pins: {for (final k in const ['proposed', 'approved', 'rejected', 'pending', 'autoApplied', 'setDirectly']) k: _int(_obj(j['pins'])[k])},
      placesCreated: _int(j['placesCreated']),
      phonesAdded: _int(edits['phonesAdded']),
      phonesRemoved: _int(edits['phonesRemoved']),
      tagRequests: _int(edits['tagRequests']),
      notes: _int(edits['notes']),
      distanceKm: (j['distanceKm'] as num?)?.toDouble() ?? 0,
      presentDays: _int(j['presentDays']),
      lateDays: _int(j['lateDays']),
    );
  }

  final String userId;
  final String name;
  final String? employeeCode;
  final String? branchCode;
  final int visits;
  final int uniqueCustomers;
  final int coworkVisits;
  final int promisesMade;
  final int promisesKept;
  final int promisesBroken;
  final int promisesPartial;
  final List<RepeatPromise> repeatPromises;
  final int repeatCustomers;
  final int collectionCount;

  /// Field collections recorded on phones, split into what the ERP has and what it does not yet.
  final int collectedPoisha;
  final int postedPoisha;
  final int pendingInErpPoisha;
  final bool erpLinked;

  /// The ERP's own figures (as of the report's ERP time); null without an ERP employee or an ERP answer.
  final int? erpAmountPoisha;
  final int? erpFieldAppPoisha;
  final int? erpOfficePoisha;
  final int? erpSalesPoisha;
  final int? erpSalesCount;

  /// proposed, approved, rejected, pending, autoApplied, setDirectly.
  final Map<String, int> pins;
  final int placesCreated;
  final int phonesAdded;
  final int phonesRemoved;
  final int tagRequests;
  final int notes;
  final double distanceKm;
  final int presentDays;
  final int lateDays;

  int get pinsTotal => (pins['proposed'] ?? 0) + (pins['setDirectly'] ?? 0);
}

/// `StaffActivity`.
class StaffActivityReport {
  const StaffActivityReport({required this.from, required this.to, required this.items, this.erpAvailable = false, this.erpStale = false, this.erpFetchedAt});

  factory StaffActivityReport.fromJson(Json j, String lang) {
    final erp = _obj(j['erp']);
    return StaffActivityReport(
      from: _str(j['from']),
      to: _str(j['to']),
      erpAvailable: erp['available'] == true,
      erpStale: erp['stale'] == true,
      erpFetchedAt: erp['erpFetchedAt'] is String ? DateTime.tryParse(erp['erpFetchedAt'] as String)?.toUtc() : null,
      items: [for (final i in (j['items'] as List?) ?? const []) if (i is Json) StaffStats.fromJson(i, lang)],
    );
  }

  final String from;
  final String to;
  final bool erpAvailable;
  final bool erpStale;
  final DateTime? erpFetchedAt;
  final List<StaffStats> items;

  StaffStats? of(String userId) => items.where((i) => i.userId == userId).firstOrNull;
}

/// What the ranking orders by.
enum RankBy { collected, visits, promisesKept, uniqueCustomers }

num rankValue(StaffStats s, RankBy by) => switch (by) {
      RankBy.collected => s.collectedPoisha,
      RankBy.visits => s.visits,
      RankBy.promisesKept => s.promisesKept,
      RankBy.uniqueCustomers => s.uniqueCustomers,
    };

/// Everyone by [by], highest first (ties by name), each with their place; equal values share a place
/// (1, 2, 2, 4).
List<({int place, StaffStats s})> ranking(Iterable<StaffStats> all, RankBy by) {
  final sorted = [...all]..sort((a, b) {
      final d = rankValue(b, by).compareTo(rankValue(a, by));
      return d != 0 ? d : a.name.compareTo(b.name);
    });
  final out = <({int place, StaffStats s})>[];
  for (var i = 0; i < sorted.length; i++) {
    final place = i > 0 && rankValue(sorted[i], by) == rankValue(sorted[i - 1], by) ? out[i - 1].place : i + 1;
    out.add((place: place, s: sorted[i]));
  }
  return out;
}

/// The place of [userId] by [by] (1 = top), or null when they are not in the report.
int? placeOf(Iterable<StaffStats> all, String userId, RankBy by) => ranking(all, by).where((r) => r.s.userId == userId).firstOrNull?.place;

/// The drill-down lists behind the counters (`GET /reports/staff-activity/items`).
enum StatsKind { pins, places, phones, tagRequests, notes, repeatPromises }

String statsKindKey(StatsKind k) => switch (k) {
      StatsKind.pins => 'pins',
      StatsKind.places => 'places',
      StatsKind.phones => 'phones',
      StatsKind.tagRequests => 'tag_requests',
      StatsKind.notes => 'notes',
      StatsKind.repeatPromises => 'repeat_promises',
    };

StatsKind? statsKindOf(String? v) => StatsKind.values.where((k) => statsKindKey(k) == v).firstOrNull;

/// One row of a drill-down list.
class StatsItem {
  const StatsItem({required this.id, this.at, this.status, this.customerId, this.customerName, this.customerCode, this.label, this.summary, this.category, this.text, this.count, this.broken});

  factory StatsItem.fromJson(Json j, String lang) {
    final c = _obj(j['customer']);
    String? opt(String s) => s.trim().isEmpty ? null : s.trim();
    return StatsItem(
      id: _str(j['id']),
      at: j['at'] is String ? DateTime.tryParse(j['at'] as String)?.toUtc() : null,
      status: j['status'] as String?,
      customerId: opt(_str(c['id'])),
      customerName: opt(i18n(c['name'], lang)),
      customerCode: opt(_str(c['code'])),
      label: opt(i18n(j['label'], lang)),
      summary: opt(i18n(j['summary'], lang)),
      category: j['category'] as String?,
      text: opt(_str(j['text'])),
      count: (j['count'] as num?)?.toInt(),
      broken: (j['broken'] as num?)?.toInt(),
    );
  }

  final String id;
  final DateTime? at;
  final String? status;
  final String? customerId;
  final String? customerName;
  final String? customerCode;
  final String? label;
  final String? summary;
  final String? category;
  final String? text;
  final int? count;
  final int? broken;

  String? get customer => customerName == null ? null : (customerCode == null ? customerName : '$customerName ($customerCode)');
}
