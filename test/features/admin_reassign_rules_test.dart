import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/admin/src/admin_ops_domain.dart' show StaffUser;
import 'package:staff_app/features/admin/src/admin_reassign_domain.dart';

/// FR-M-138: the pure rules of moving customers to another staff member (`POST /assignments/bulk`).
void main() {
  test('a customer row is read in the app language', () {
    final j = {'id': 'c-1', 'code': 'C-1', 'name': {'bn': 'আব্দুল করিম', 'en': 'Abdul Karim'}, 'totalOutstandingPoisha': 1250000, 'areaName': {'bn': 'বাজার', 'en': 'Bazar'}};
    final bn = MoveCustomer.fromJson(j, 'bn');
    expect((bn.name, bn.code, bn.outstandingPoisha, bn.areaName), ('আব্দুল করিম', 'C-1', 1250000, 'বাজার'));
    expect(MoveCustomer.fromJson(j, 'en').name, 'Abdul Karim');
    final bare = MoveCustomer.fromJson({'id': 'c-2', 'name': 'Plain'}, 'bn');
    expect((bare.name, bare.outstandingPoisha, bare.areaName), ('Plain', 0, ''));
  });

  test('the filter matches name or code, ignoring case', () {
    final all = [const MoveCustomer(id: 'a', name: 'Abdul Karim', code: 'C-10'), const MoveCustomer(id: 'b', name: 'Fatema', code: 'C-22')];
    expect(filterMoveCustomers(all, 'karim').map((c) => c.id), ['a']);
    expect(filterMoveCustomers(all, 'c-22').map((c) => c.id), ['b']);
    expect(filterMoveCustomers(all, '  '), all);
  });

  test('receivers are active field staff, never the person the customers come from', () {
    final all = [
      const StaffUser(id: 'u-1', name: 'A', role: 'field_staff', active: true),
      const StaffUser(id: 'u-2', name: 'B', role: 'field_staff', active: true),
      const StaffUser(id: 'u-3', name: 'C', role: 'field_staff', active: false),
      const StaffUser(id: 'u-4', name: 'D', role: 'branch_manager', active: true),
    ];
    expect(moveReceivers(all, 'u-1').map((u) => u.id), ['u-2']);
  });

  test('checks: one to 1000 customers, a receiver who is not the same person, a reason of 3 to 300 characters', () {
    MoveFormError? check({int count = 2, String? to = 'u-2', String reason = 'এলাকা বদল'}) => checkMoveForm(count: count, fromUserId: 'u-1', toUserId: to, reason: reason);
    expect(check(), isNull);
    expect(check(count: 0), MoveFormError.noCustomers);
    expect(check(count: 1001), MoveFormError.tooMany);
    expect(check(count: 1000), isNull);
    expect(check(to: null), MoveFormError.noReceiver);
    expect(check(to: 'u-1'), MoveFormError.sameReceiver);
    expect(check(reason: ' ab '), MoveFormError.reasonShort);
    expect(check(reason: 'abc'), isNull);
    expect(check(reason: 'a' * 301), MoveFormError.reasonShort);
  });

  test("the server's answer, missing figures as zero", () {
    final r = MoveResult.fromJson({'assigned': 4, 'skipped': 1});
    expect((r.assigned, r.skipped), (4, 1));
    expect(MoveResult.fromJson(null).assigned, 0);
  });

  test('what is sent: the picked ids in the order of the list, none that left it', () {
    const all = [MoveCustomer(id: 'a', name: 'A'), MoveCustomer(id: 'b', name: 'B'), MoveCustomer(id: 'c', name: 'C')];
    expect(pickedInOrder(all, {'c', 'a', 'gone'}), ['a', 'c']);
  });
}
