import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/admin/src/admin_ops_data.dart' show allPages, filterStaff;
import 'package:staff_app/features/admin/src/admin_ops_domain.dart';

/// Admin phase 2, operations (FR-M-099): the pure rules of the office lists.
void main() {
  test('I18nText in the app language, falling back', () {
    expect(i18n({'bn': 'করিম', 'en': 'Karim'}, 'en'), 'Karim');
    expect(i18n({'bn': 'করিম', 'en': ' '}, 'en'), 'করিম');
    expect(i18n('plain', 'bn'), 'plain');
    expect(i18n(null, 'bn'), '');
  });

  test('a collection is pending in ERP and voidable only before it is posted; conflicts are marked', () {
    AdminCollection c(String status) => AdminCollection.fromJson({'id': 'x', 'status': status, 'amountPoisha': 100}, 'bn');
    expect(c('received').pendingInErp, isTrue);
    expect(c('received').voidable, isTrue);
    expect(c('posted').voidable, isFalse);
    expect(c('resolved_posted').pendingInErp, isFalse);
    expect(c('conflict').isConflict, isTrue);
    expect(c('posting_failed').isConflict, isTrue);
  });

  test('a conflict carries its message in the app language', () {
    final c = AdminCollection.fromJson({
      'id': 'x', 'status': 'conflict', 'amountPoisha': 120000, //
      'customer': {'id': 'c', 'name': {'bn': 'জসিম', 'en': 'Jasim'}, 'code': 'C-1'},
      'conflict': {'code': 'PLAN_SETTLED', 'message': {'bn': 'আগেই শোধ', 'en': 'Already paid'}},
    }, 'en');
    expect((c.customerName, c.conflictCode, c.conflictMessage), ('Jasim', 'PLAN_SETTLED', 'Already paid'));
  });

  test('resolve actions map to the contract keys (post_to_plan stays on admin-web)', () {
    expect(ResolveAction.values.map(resolveActionKey), ['retry_post', 'post_as_advance', 'refund', 'void']);
  });

  test('reasons need 5 characters; search needs 2', () {
    expect(actionReasonValid(' abcd '), isFalse);
    expect(actionReasonValid('ভুল এন্ট্রি'), isTrue);
    expect(searchQueryValid(' a '), isFalse);
    expect(searchQueryValid('রা'), isTrue);
  });

  test('cash: most first; inbox: most severe, then newest', () {
    final cash = sortCash([
      CashPositionRow.fromJson({'userId': 'a', 'onHandPoisha': 10}),
      CashPositionRow.fromJson({'userId': 'b', 'onHandPoisha': 30}),
    ]);
    expect(cash.map((c) => c.userId), ['b', 'a']);
    final inbox = sortInbox([
      InboxRow.fromJson({'id': '1', 'severity': 'low', 'createdAt': '2026-11-15T05:00:00Z'}, 'bn'),
      InboxRow.fromJson({'id': '2', 'severity': 'high', 'createdAt': '2026-11-14T05:00:00Z'}, 'bn'),
      InboxRow.fromJson({'id': '3', 'severity': 'high', 'createdAt': '2026-11-15T05:00:00Z'}, 'bn'),
      InboxRow.fromJson({'id': '4', 'severity': 'critical'}, 'bn'),
    ]);
    expect(inbox.map((i) => i.id), ['4', '3', '2', '1']);
  });

  test('devices waiting for approval; staff filter by name, phone or code', () {
    expect(DeviceRow.fromJson({'status': 'pending_approval'}).pending, isTrue);
    expect(DeviceRow.fromJson({'status': 'active'}).pending, isFalse);
    final all = [
      StaffUser.fromJson({'id': '1', 'name': {'bn': 'সজীব'}, 'phone': '01711', 'employeeCode': 'FS021', 'role': 'field_staff'}, 'bn'),
      StaffUser.fromJson({'id': '2', 'name': {'bn': 'মিতু'}, 'phone': '01822', 'employeeCode': 'FS022', 'role': 'field_staff', 'active': false}, 'bn'),
    ];
    expect(filterStaff(all, 'মিতু').map((u) => u.id), ['2']);
    expect(filterStaff(all, '0171').map((u) => u.id), ['1']);
    expect(filterStaff(all, 'fs022').map((u) => u.id), ['2']);
    expect(filterStaff(all, '').length, 2);
    expect(all[1].active, isFalse);
  });

  test('targets: a day off has no target; personal vs branch', () {
    final off = TargetRow.fromJson({'userId': 'u', 'name': 'x', 'amountPoisha': 0, 'visits': 0, 'source': 'branch', 'workingDay': false});
    final mine = TargetRow.fromJson({'userId': 'u', 'name': 'x', 'amountPoisha': 5000000, 'visits': 25, 'source': 'personal', 'workingDay': true});
    expect((off.workingDay, mine.personal, mine.visits), (false, true, 25.0));
  });

  test('FR-M-129: every page of a list is read, in order; the cursor stays only when the page cap was not enough', () async {
    final asked = <String?>[];
    Future<Map<String, dynamic>> pages(String? c) async {
      asked.add(c);
      final n = c == null ? 0 : int.parse(c);
      return {'items': [n, n + 1], 'nextCursor': n < 4 ? '${n + 2}' : null, 'counts': {'open': 6}};
    }

    final all = await allPages(pages);
    expect(all['items'], [0, 1, 2, 3, 4, 5]);
    expect(asked, [null, '2', '4']);
    expect(all['nextCursor'], isNull);
    expect(all['counts'], {'open': 6}, reason: 'the other fields of the last page are kept');

    final capped = await allPages(pages, maxPages: 2);
    expect(capped['items'], [0, 1, 2, 3]);
    expect(capped['nextCursor'], '4');
  });
}
