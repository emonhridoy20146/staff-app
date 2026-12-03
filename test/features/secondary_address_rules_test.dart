import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/features/customers/src/domain/promise_cycle.dart' show PersonRef;
import 'package:staff_app/features/customers/src/domain/secondary_address.dart';

/// FR-M-101 (contract 1.65.0, FR-CUS-025): the secondary address rules the phone applies before the server does.
void main() {
  test('text is one trimmed line, 1–500 characters', () {
    expect(normalizeAddressText('  বাজার রোড,\n  ২ নং   গলি  '), 'বাজার রোড, ২ নং গলি');
    expect(checkAddressText('   \n '), AddressTextError.empty);
    expect(checkAddressText('a' * 500), isNull);
    expect(checkAddressText('a' * 501), AddressTextError.tooLong);
    // Only the kept characters count: runs of spaces become one.
    expect(checkAddressText('${'a' * 250}      ${'b' * 249}'), isNull);
  });

  test('a reason is 5–500 characters after trimming', () {
    expect(checkAddressReason('  বাসা  '), AddressReasonError.tooShort);
    expect(checkAddressReason('বাসা বদল'), isNull);
    expect(checkAddressReason('x' * 501), AddressReasonError.tooLong);
  });

  test('actions: add only while there is none and nothing is open; change or remove only with no open request', () {
    const a = SecondaryAddress(text: 'x');
    const p = SecondaryAddressPending(kind: 'edit', text: 'y', reason: 'moved');
    expect(addressActions(current: null, pending: null, canRequest: true), {AddressAction.add});
    expect(addressActions(current: null, pending: p, canRequest: true), isEmpty);
    expect(addressActions(current: a, pending: null, canRequest: true), {AddressAction.requestEdit, AddressAction.requestRemove});
    expect(addressActions(current: a, pending: p, canRequest: true), isEmpty);
    expect(addressActions(current: null, pending: null, canRequest: false), isEmpty);
  });

  test('the contract shapes round-trip; who typed the text now shown is the last changer', () {
    final a = SecondaryAddress.fromJson({
      'text': ' পুরান বাজার ',
      'addedBy': {'id': 'u1', 'name': 'রাকিব', 'branchCode': 'BR01'},
      'addedAt': '2026-12-01T04:00:00Z',
      'updatedBy': {'id': 'u2', 'name': 'সজীব', 'branchCode': 'BR02'},
      'updatedAt': '2026-12-02T04:00:00Z',
      'source': 'office',
    })!;
    expect([a.text, a.by!.name, a.by!.branchCode, a.fromOffice, a.local], ['পুরান বাজার', 'সজীব', 'BR02', true, false]);
    expect(SecondaryAddress.decode(a.encode())!.at, DateTime.utc(2026, 12, 2, 4));
    expect(SecondaryAddress.fromJson({'text': '  '}), isNull);
    expect(SecondaryAddress.fromJson(null), isNull);

    final p = SecondaryAddressPending.fromJson({'requestId': 'ar-1', 'kind': 'remove', 'text': null, 'reason': 'ভুল ঠিকানা', 'offlineConflict': false})!;
    expect([p.remove, p.requestId, p.text], [true, 'ar-1', null]);
    expect(SecondaryAddressPending.fromJson({'kind': 'other'}), isNull);
    expect(SecondaryAddressPending.decode(const SecondaryAddressPending(kind: 'edit', text: 't', reason: 'r', local: true).encode())!.local, isTrue);
  });

  test('a pull keeps a local value while its mutation waits, else takes the server; an older server keeps what we had', () {
    final local = const SecondaryAddress(text: 'mine', local: true).encode();
    final server = {'text': 'theirs', 'addedBy': {'id': 'u2', 'name': 'B'}, 'source': 'field'};
    expect(mergeAddressJson(server: null, serverHasKey: true, stored: local, localWaiting: true, isPending: false), local);
    expect(SecondaryAddress.decode(mergeAddressJson(server: server, serverHasKey: true, stored: local, localWaiting: false, isPending: false))!.text, 'theirs');
    final synced = const SecondaryAddress(text: 'kept').encode();
    expect(mergeAddressJson(server: null, serverHasKey: false, stored: synced, localWaiting: false, isPending: false), synced);
    expect(mergeAddressJson(server: null, serverHasKey: false, stored: local, localWaiting: false, isPending: false), isNull);
    expect(mergeAddressJson(server: null, serverHasKey: true, stored: synced, localWaiting: false, isPending: false), isNull);
  });

  test('approval-list items carry the customer and both addresses', () {
    final items = AddressChange.listOf({
      'items': [
        {
          'id': 'ar-3',
          'customerId': 'c-1',
          'kind': 'edit',
          'mode': 'request',
          'text': 'নতুন',
          'previousText': 'পুরান',
          'reason': 'বাসা বদল',
          'offlineConflict': true,
          'source': 'field',
          'status': 'pending',
          'requestedBy': {'id': 'u1', 'name': 'রাকিব', 'branchCode': 'BR01'},
          'requestedAt': '2026-12-03T05:00:00Z',
          'customer': {'id': 'c-1', 'name': {'bn': 'করিম', 'en': 'Karim'}, 'code': 'C-1', 'address': 'ERP ঠিকানা', 'secondaryAddress': 'পুরান'},
        },
        {'no': 'id'},
      ],
    });
    expect(items, hasLength(1));
    final r = items.single;
    expect([r.pending, r.offlineConflict, r.customerName!.en, r.customerCode, r.customerErpAddress, r.customerSecondary, r.requestedBy!.branchCode],
        [true, true, 'Karim', 'C-1', 'ERP ঠিকানা', 'পুরান', 'BR01']);
    expect(const PersonRef(id: 'x', name: 'y').branchCode, isNull);
  });
}
