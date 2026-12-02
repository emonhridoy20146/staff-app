import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/admin/src/admin_more_domain.dart';

/// Admin phase 3 (FR-M-100): the pure rules of the HR, flags, settings, notices, audit and ERP screens.
void main() {
  test('settings are flattened with dots and sorted', () {
    expect(flattenSettings({'b': 1, 'a': {'y': true, 'x': [1, 2]}}), [('a.x', '1, 2'), ('a.y', 'true'), ('b', '1')]);
  });

  test('a notice needs the Bangla title and body; English falls back to them', () {
    expect(noticeDraft(titleBn: ' ', bodyBn: 'x'), isNull);
    final d = noticeDraft(titleBn: 'শিরোনাম', bodyBn: 'বার্তা', titleEn: 'Title')!;
    expect(d.title, {'bn': 'শিরোনাম', 'en': 'Title'});
    expect(d.body, {'bn': 'বার্তা', 'en': 'বার্তা'});
  });

  test('flags: locked ones and branch counts', () {
    final f = FlagRow.fromJson({'key': 'module.x', 'defaultEnabled': true, 'branchOverrides': [{'branchId': 'a', 'enabled': false}, {'branchId': 'b', 'enabled': true}], 'lockedReason': ' '});
    expect((f.locked, f.branchesOff, f.branchesOn), (false, 1, 1));
    expect(FlagRow.fromJson({'key': 'k', 'lockedReason': 'reserved'}).locked, isTrue);
  });

  test('phones with an error first, then most waiting', () {
    final rows = sortSync([
      SyncRow.fromJson({'userName': 'ক', 'pendingReported': 9}),
      SyncRow.fromJson({'userName': 'খ', 'pendingReported': 0, 'lastError': 'x'}),
      SyncRow.fromJson({'userName': 'গ', 'pendingReported': 2}),
    ]);
    expect(rows.map((r) => r.userName), ['খ', 'ক', 'গ']);
  });

  test('ERP link health and month shifting across years', () {
    expect(ErpLink.fromJson({'circuit': 'closed'}).healthy, isTrue);
    expect(ErpLink.fromJson({'circuit': 'open'}).healthy, isFalse);
    expect(ErpLink.fromJson({'outboxFailed': 1}).healthy, isFalse);
    expect(shiftMonth('2026-01', -1), '2025-12');
    expect(shiftMonth('2026-12', 1), '2027-01');
  });

  test('HR quality and audit rows', () {
    final q = HrQuality.fromJson({'hrSync': false, 'unlinked': [{'userId': 'u', 'name': {'bn': 'নাঈম'}, 'employeeCode': 'FS', 'waitingEvents': 3}], 'problems': []}, 'bn');
    expect((q.hrSync, q.unlinked.single.name, q.unlinked.single.waiting), (false, 'নাঈম', 3));
    final a = AuditRow.fromJson({'id': '1', 'action': 'flag.set', 'actor': {'name': 'A'}, 'reason': ''});
    expect((a.actorName, a.reason), ('A', null));
  });
}
