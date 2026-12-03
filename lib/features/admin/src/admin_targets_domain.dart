import '../../../core/api/api_models.dart';
import 'admin_ops_domain.dart' show i18n;

/// Targets (owner request 2026-12-03, contract 1.62.0 FR-HR-012): the monthly ERP sales and collection targets of
/// everyone in scope with their achievement and the share of the month gone, and the field (FOS) month to date.
/// ERP and field money are never added together; both are the server's figures, not recomputed.

int _int(Object? v) => (v as num?)?.toInt() ?? 0;
int? _intOrNull(Object? v) => (v as num?)?.toInt();
double? _dbl(Object? v) => (v as num?)?.toDouble();
String _str(Object? v) => v is String ? v : '';

/// How a person stands against the share of the month gone.
enum Pace { ahead, onPace, behind, noTarget }

/// Ahead when at least 10 points over the share of the month gone, behind when more than 10 under, else on pace;
/// no target when there is no achievement figure.
Pace paceOf(double? pct, double expectedPct) {
  if (pct == null) return Pace.noTarget;
  final d = pct - expectedPct;
  if (d >= 10) return Pace.ahead;
  if (d < -10) return Pace.behind;
  return Pace.onPace;
}

/// The bar's fill: 0..1 (an achievement over 100 % fills it).
double barOf(double? pct) => pct == null ? 0 : (pct / 100).clamp(0.0, 1.0);

/// One person of `HrTeamPerformance.items`.
class TeamPerfRow {
  const TeamPerfRow({
    required this.userId,
    required this.name,
    required this.linked,
    this.employeeCode,
    this.branchCode,
    this.role,
    this.salesTargetPoisha,
    this.collectionTargetPoisha,
    this.salesPoisha = 0,
    this.collectionsPoisha = 0,
    this.salesPct,
    this.collectionPct,
    this.fosTargetToDatePoisha,
    this.fosCollectedPoisha,
    this.fosAmountAchievement,
    this.fosVisitAchievement,
  });

  factory TeamPerfRow.fromJson(Json j, String lang) {
    final u = (j['user'] as Json?) ?? const {};
    final fos = j['fos'] as Json?;
    return TeamPerfRow(
      userId: _str(u['id']),
      name: i18n(u['name'], lang),
      employeeCode: u['employeeCode'] as String?,
      branchCode: u['branchCode'] as String?,
      role: u['role'] as String?,
      linked: j['linked'] == true,
      salesTargetPoisha: _intOrNull(j['salesTargetPoisha']),
      collectionTargetPoisha: _intOrNull(j['collectionTargetPoisha']),
      salesPoisha: _int(j['salesPoisha']),
      collectionsPoisha: _int(j['collectionsPoisha']),
      salesPct: _dbl(j['salesAchievementPct']),
      collectionPct: _dbl(j['collectionAchievementPct']),
      fosTargetToDatePoisha: fos == null ? null : _intOrNull(fos['targetToDatePoisha']),
      fosCollectedPoisha: fos == null ? null : _intOrNull(fos['collectedPoisha']),
      fosAmountAchievement: fos == null ? null : _dbl(fos['amountAchievement']),
      fosVisitAchievement: fos == null ? null : _dbl(fos['visitAchievement']),
    );
  }

  final String userId;
  final String name;
  final String? employeeCode;
  final String? branchCode;
  final String? role;

  /// Has an ERP employee; without one the ERP figures are empty and no target can be set.
  final bool linked;
  final int? salesTargetPoisha;
  final int? collectionTargetPoisha;
  final int salesPoisha;
  final int collectionsPoisha;
  final double? salesPct;
  final double? collectionPct;

  /// Field month to date (null for a future month or a non-field role).
  final int? fosTargetToDatePoisha;
  final int? fosCollectedPoisha;

  /// Ratios (1.0 = 100 %), null without a target.
  final double? fosAmountAchievement;
  final double? fosVisitAchievement;

  bool get hasErpTarget => salesTargetPoisha != null || collectionTargetPoisha != null;
  bool get hasFos => fosTargetToDatePoisha != null || fosCollectedPoisha != null;
  double? get fosPct => fosAmountAchievement == null ? null : fosAmountAchievement! * 100;
}

/// `HrTeamPerformance`.
class TeamPerf {
  const TeamPerf({required this.month, required this.expectedPct, required this.stale, required this.items, this.erpFetchedAt});

  factory TeamPerf.fromJson(Json j, String lang) => TeamPerf(
        month: _str(j['month']),
        expectedPct: _dbl(j['expectedToDatePct']) ?? 0,
        stale: j['stale'] == true,
        erpFetchedAt: j['erpFetchedAt'] is String ? DateTime.tryParse(j['erpFetchedAt'] as String)?.toUtc() : null,
        items: [for (final i in (j['items'] as List?) ?? const []) if (i is Json) TeamPerfRow.fromJson(i, lang)]
          ..sort((a, b) {
            // Linked people with a target first, the furthest behind on collection on top; then the rest by name.
            final ta = a.linked && a.hasErpTarget ? 0 : 1;
            final tb = b.linked && b.hasErpTarget ? 0 : 1;
            if (ta != tb) return ta.compareTo(tb);
            if (ta == 0) {
              final p = (a.collectionPct ?? 1e9).compareTo(b.collectionPct ?? 1e9);
              if (p != 0) return p;
            }
            return a.name.compareTo(b.name);
          }),
      );

  final String month;

  /// Share of the month gone, 0..100 (the "expected by today" marker).
  final double expectedPct;
  final bool stale;
  final DateTime? erpFetchedAt;
  final List<TeamPerfRow> items;

  int get linkedCount => items.where((i) => i.linked).length;
  int get behindCount => items.where((i) => paceOf(i.collectionPct, expectedPct) == Pace.behind).length;
}

/// The `PUT /hr/targets` item for one person: both null removes the target.
Json targetItem(String userId, {int? salesPoisha, int? collectionPoisha, String? notes}) => {
      'userId': userId,
      'salesTargetPoisha': salesPoisha,
      'collectionTargetPoisha': collectionPoisha,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };

/// How one person came out of `PUT /hr/targets` (`saved`, `not_found`, `not_linked`).
String? targetResultOf(Json answer, String userId) {
  for (final r in (answer['results'] as List?) ?? const []) {
    if (r is Json && r['userId'] == userId) return r['status'] as String?;
  }
  return null;
}

/// The share of [month] gone by [today] (Dhaka dates), 0..100: a past month 100, a future one 0, this month the days
/// so far including today. Used where the server does not send `expectedToDatePct` (one person's HR card).
double monthSharePct(String month, String today) {
  final cur = today.substring(0, 7);
  if (month.compareTo(cur) < 0) return 100;
  if (month.compareTo(cur) > 0) return 0;
  final p = month.split('-').map(int.parse).toList();
  final days = DateTime.utc(p[0], p[1] + 1, 0).day;
  return int.parse(today.substring(8)) / days * 100;
}
