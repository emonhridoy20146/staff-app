import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/admin/src/admin_user_target_domain.dart';

/// FR-M-139: the pure rules of one staff member's daily field target (contract 1.10.0 `TargetChange`,
/// `PUT /targets/users/{id}`).
void main() {
  Map<String, Object?> change(String id, {String kind = 'set', String from = '2026-11-10', String? at = '2026-11-09T04:00:00Z'}) => {
        'id': id, 'userId': 'u-1', 'branchId': 'br-01', 'kind': kind, 'amountPoisha': kind == 'set' ? 500000 : null, //
        'visits': kind == 'set' ? 12.5 : null, 'effectiveFrom': from, 'reason': 'কারণ', 'setBy': {'id': 'u-sa', 'name': 'অফিস'}, 'setAt': at,
      };

  test('a change is read as the server sent it', () {
    final c = TargetChange.fromJson(change('a'));
    expect((c.kind, c.amountPoisha, c.visits, c.effectiveFrom, c.setByName, c.branchId), ('set', 500000, 12.5, '2026-11-10', 'অফিস', 'br-01'));
    expect(c.cleared, isFalse);
    final x = TargetChange.fromJson(change('b', kind: 'cleared'));
    expect((x.cleared, x.amountPoisha, x.visits), (true, null, null));
    expect(TargetChange.fromJson(change('c', from: '2026-11-16')).isAhead('2026-11-15'), isTrue);
    expect(TargetChange.fromJson(change('c', from: '2026-11-15')).isAhead('2026-11-15'), isFalse);
  });

  test('history newest first, the server order kept on equal or missing times; bad rows left out', () {
    final h = targetHistoryOf([
      change('old', at: '2026-11-01T00:00:00Z'),
      change('new', at: '2026-11-12T00:00:00Z'),
      change('same1', at: '2026-11-05T00:00:00Z'),
      change('same2', at: '2026-11-05T00:00:00Z'),
      'bad',
    ]);
    expect(h.map((c) => c.id), ['new', 'same1', 'same2', 'old']);
    expect(targetHistoryOf(null), isEmpty);
  });

  test('the change set for a later day is the newest one ahead', () {
    final v = UserTargetView(today: null, history: targetHistoryOf([change('a', from: '2026-11-20', at: '2026-11-14T00:00:00Z'), change('b', from: '2026-11-01')]));
    expect(v.aheadOf('2026-11-15')?.id, 'a');
    expect(v.aheadOf('2026-11-20'), isNull);
  });

  test('visits: 0 to 100, whole or with one decimal, Bangla digits too', () {
    expect(parseVisitsInput('25'), 25);
    expect(parseVisitsInput('২২'), 22);
    expect(parseVisitsInput('12.5'), 12.5);
    expect(parseVisitsInput('0'), 0);
    expect(parseVisitsInput('100'), 100);
    expect(parseVisitsInput('100.5'), isNull);
    expect(parseVisitsInput('101'), isNull);
    expect(parseVisitsInput('-1'), isNull);
    expect(parseVisitsInput('1.25'), isNull);
    expect(parseVisitsInput(''), isNull);
  });

  test('prefilled keypad text', () {
    expect(takaInput(5000000), '50000');
    expect(takaInput(550050), '5500.50');
    expect(visitsInput(25), '25');
    expect(visitsInput(12.5), '12.5');
  });

  test('set: amount in poisha (0 or more), visits, a start day of today or later, a reason of 3-300', () {
    TargetForm check({String amount = '5000', String visits = '20', String? from, String reason = 'কারণ লিখলাম'}) =>
        checkTargetForm(amount: amount, visits: visits, from: from, today: '2026-11-15', reason: reason);
    final ok = check(amount: '৫,০০০.৫০');
    expect((ok.error, ok.amountPoisha, ok.visits), (null, 500050, 20.0));
    expect(check(amount: '0').error, isNull, reason: 'a zero target is allowed');
    expect(check(amount: '').error, TargetFormError.amount);
    expect(check(amount: '5.123').error, TargetFormError.amount);
    expect(check(visits: 'x').error, TargetFormError.visits);
    expect(check(from: '2026-11-14').error, TargetFormError.fromPast);
    expect(check(from: '2026-11-15').error, isNull);
    expect(check(from: '2026-12-01').error, isNull);
    expect(check(reason: ' ab ').error, TargetFormError.reason);
    expect(check(reason: 'a' * 301).error, TargetFormError.reason);
    expect(targetReasonValid('abc'), isTrue);
  });
}
