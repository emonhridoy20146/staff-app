import '../../../core/api/api_models.dart';
import '../../../core/format/money.dart';
import '../../../core/format/digits.dart';
import 'admin_ops_domain.dart' show TargetRow;

/// One staff member's daily field target in the Admin tab (FR-M-139, contract 1.10.0): what is in force today
/// (personal or the branch default), every personal change (`TargetChange`, newest first), and the checks of setting
/// a personal target (`PUT /targets/users/{id}`) or going back to the branch default (`POST …/clear`). Pure parsing
/// and rules; no I/O. Not the monthly ERP target (`PUT /hr/targets`), which is a different thing.

String _str(Object? v) => v == null ? '' : '$v';
String? _strOrNull(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;

/// The most visits a day's target may ask (`visits` maximum).
const maxTargetVisits = 100;

/// The reason's length, as the server checks it (`reason` minLength / maxLength).
const minTargetReason = 3;
const maxTargetReason = 300;

/// One personal target change (`TargetChange`).
class TargetChange {
  const TargetChange({required this.id, required this.kind, required this.effectiveFrom, this.amountPoisha, this.visits, this.reason = '', this.setByName = '', this.setAt, this.branchId});
  factory TargetChange.fromJson(Json j) => TargetChange(
        id: _str(j['id']),
        kind: _str(j['kind']),
        amountPoisha: (j['amountPoisha'] as num?)?.toInt(),
        visits: (j['visits'] as num?)?.toDouble(),
        effectiveFrom: _str(j['effectiveFrom']),
        reason: _str(j['reason']),
        setByName: _str((j['setBy'] as Map?)?['name']),
        setAt: _time(j['setAt']),
        branchId: _strOrNull(j['branchId']),
      );

  final String id;

  /// set or cleared (back to the branch default).
  final String kind;
  final int? amountPoisha;
  final double? visits;

  /// Dhaka date `YYYY-MM-DD` it applies from.
  final String effectiveFrom;
  final String reason;
  final String setByName;
  final DateTime? setAt;
  final String? branchId;

  bool get cleared => kind == 'cleared';

  /// It applies from a later day than [today]: today's target is still the earlier one.
  bool isAhead(String today) => effectiveFrom.compareTo(today) > 0;
}

/// The changes newest first (the server's order; kept on equal times), unreadable ones left out.
List<TargetChange> targetHistoryOf(Object? raw) {
  final rows = [for (final j in (raw as List?) ?? const []) if (j is Json) TargetChange.fromJson(j)];
  final indexed = rows.indexed.toList()
    ..sort((a, b) {
      final at = a.$2.setAt, bt = b.$2.setAt;
      if (at == null || bt == null || at == bt) return a.$1 - b.$1;
      return bt.compareTo(at);
    });
  return [for (final e in indexed) e.$2];
}

/// What the screen shows of one person: today's target (null when the branch's list does not have them), the
/// branch default, and the history.
class UserTargetView {
  const UserTargetView({required this.today, required this.history, this.defaultAmountPoisha, this.defaultVisits});
  final TargetRow? today;
  final int? defaultAmountPoisha;
  final double? defaultVisits;
  final List<TargetChange> history;

  /// The next change that is set for a later day, if any (the newest one).
  TargetChange? aheadOf(String date) => history.where((c) => c.isAhead(date)).firstOrNull;
}

/// Parses the visits keypad input (Bangla or Latin digits): 0–[maxTargetVisits], whole or with one decimal (a
/// co-work visit counts as a half). Null when it is not a number in range.
double? parseVisitsInput(String input) {
  final s = toLatinDigits(input.trim());
  if (!RegExp(r'^\d{1,3}(\.\d)?$').hasMatch(s)) return null;
  final v = double.parse(s);
  return v > maxTargetVisits ? null : v;
}

/// The keypad text of an amount in poisha ("5000", "5000.5"), for a prefilled field.
String takaInput(int poisha) => poisha % 100 == 0 ? '${poisha ~/ 100}' : (poisha / 100).toStringAsFixed(2);

/// The keypad text of visits ("25", "12.5").
String visitsInput(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

/// Why a target cannot be sent yet.
enum TargetFormError { amount, visits, fromPast, reason }

/// A checked target: the amount in poisha and the visits, or the first thing that is wrong.
typedef TargetForm = ({int amountPoisha, double visits, TargetFormError? error});

/// The checks of "set a target", as the server makes them: an amount of 0 or more (taka, up to two decimals), visits
/// 0–100, a start date of today or later (Dhaka; null = today) and a reason of 3–300 characters after trimming.
TargetForm checkTargetForm({required String amount, required String visits, required String? from, required String today, required String reason}) {
  final a = parseMoneyInput(amount);
  final v = parseVisitsInput(visits);
  final error = a == null
      ? TargetFormError.amount
      : v == null
          ? TargetFormError.visits
          : (from != null && from.compareTo(today) < 0)
              ? TargetFormError.fromPast
              : !targetReasonValid(reason)
                  ? TargetFormError.reason
                  : null;
  return (amountPoisha: a ?? 0, visits: v ?? 0, error: error);
}

/// A reason the server takes: 3–300 characters after trimming.
bool targetReasonValid(String reason) {
  final r = reason.trim();
  return r.length >= minTargetReason && r.length <= maxTargetReason;
}
