import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/customers/src/domain/customer.dart';
import 'package:staff_app/features/admin/src/admin_ops_data.dart' show adminOpsServiceProvider;
import 'package:staff_app/features/customers/src/domain/secondary_address.dart';
import 'package:staff_app/features/customers/src/secondary_address_service.dart';

import 'helpers.dart';

/// FR-M-101 (contract 1.65.0, FR-CUS-025, ADR-081): a customer's secondary address, offline-first through the
/// `customer_secondary_address` mutation; requests decided by an approver; the office's direct change. Fake server.
void main() {
  late Harness h;
  setUp(() => h = Harness());
  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await h.dispose();
  });

  AppDatabase db() => h.read(databaseProvider);
  Future<Customer> customer(String id) async => Customer((await (db().select(db().customers)..where((c) => c.serverId.equals(id))).getSingle()));
  Future<List<OutboxRow>> outbox() => (db().select(db().outbox)..where((o) => o.entity.equals('customer_secondary_address'))).get();
  SecondaryAddressService svc() => h.read(secondaryAddressServiceProvider);

  test('added offline: shows at once as waiting, survives a pull, goes out once with its clientId and comes back as added', () async {
    await h.signIn();
    h.api.offline = true;
    expect(await svc().add(customerId: 'c-1001', text: '  পুরান বাজার,\n মসজিদের পাশে '), isTrue);
    var c = await customer('c-1001');
    expect([c.secondaryAddress!.text, c.secondaryAddress!.local, c.secondaryAddress!.by!.name], ['পুরান বাজার, মসজিদের পাশে', true, 'রাকিব হাসান']);
    expect(c.address, isNot(c.secondaryAddress!.text), reason: 'the ERP address is never changed');
    expect(c.row.searchText, contains('মসজিদের'), reason: 'found by the new address before the next pull');
    final m = (await outbox()).single;
    final p = jsonDecode(m.payloadJson) as Map;
    expect([m.op, p['action'], p['clientId'], p['text']], ['create', 'set', m.mutationId, 'পুরান বাজার, মসজিদের পাশে']);
    expect(await svc().add(customerId: 'c-1001', text: 'আরেকটা'), isFalse, reason: 'one address, not a list');

    // A pull while the mutation waits keeps the local address.
    h.api.offline = false;
    h.api.touchCustomer('c-1001');
    h.api.transientRejects = 1;
    await h.read(syncEngineProvider).syncNow();
    expect((await customer('c-1001')).secondaryAddress!.local, isTrue);
    expect((await outbox()).single.state, 'pending');

    await h.read(syncEngineProvider).syncNow();
    c = await customer('c-1001');
    expect([c.secondaryAddress!.text, c.secondaryAddress!.local, c.secondaryAddress!.addedBy!.branchCode], ['পুরান বাজার, মসজিদের পাশে', false, 'BR01']);
    expect(h.api.addressChanges.where((r) => r['mode'] == 'add'), hasLength(1));
    expect((await outbox()).single.state, 'done');
    expect(c.row.searchText, contains('মসজিদের'));
  });

  test('ask to change offline: the current address stays with the request under it; approved, the new text shows', () async {
    await h.signIn();
    h.api.setSecondaryAddress('c-1002', 'স্কুলের পেছনে');
    await h.read(syncEngineProvider).syncNow();
    expect((await customer('c-1002')).secondaryAddress!.by!.name, 'তানভীর ইসলাম');

    h.api.offline = true;
    expect(await svc().request(customerId: 'c-1002', text: 'নতুন বাজার রোড', reason: 'abc'), isFalse, reason: 'a reason needs 5 characters');
    expect(await svc().request(customerId: 'c-1002', text: 'নতুন বাজার রোড', reason: 'বাসা বদলেছে'), isTrue);
    var c = await customer('c-1002');
    expect([c.secondaryAddress!.text, c.secondaryAddressPending!.text, c.secondaryAddressPending!.local], ['স্কুলের পেছনে', 'নতুন বাজার রোড', true]);
    expect(jsonDecode((await outbox()).single.payloadJson), containsPair('action', 'edit'));
    expect((await outbox()).single.op, 'update');

    h.api.offline = false;
    await h.read(syncEngineProvider).syncNow();
    c = await customer('c-1002');
    final rid = c.secondaryAddressPending!.requestId!;
    expect([c.secondaryAddress!.text, c.secondaryAddressPending!.local, c.secondaryAddressPending!.reason], ['স্কুলের পেছনে', false, 'বাসা বদলেছে']);

    // The approver decides (admin-web or the app); the customer comes back changed.
    h.api.admin.enabled = true;
    final ops = h.read(adminOpsServiceProvider);
    final req = AddressChange(id: rid, customerId: 'c-1002', kind: 'edit', mode: 'request', status: 'pending', text: 'নতুন বাজার রোড');
    expect(await ops.decideAddress(req, approve: true), isNull);
    c = await customer('c-1002');
    expect([c.secondaryAddress!.text, c.secondaryAddress!.updatedBy!.name, c.secondaryAddressPending], ['নতুন বাজার রোড', 'রাকিব হাসান', null]);
    expect(await ops.decideAddress(req, approve: true), isNotNull, reason: 'already decided (409)');
  });

  test('added offline after a colleague added one: kept as a request (offline conflict), nothing to retry', () async {
    await h.signIn();
    h.api.offline = true;
    expect(await svc().add(customerId: 'c-1003', text: 'আমার লেখা ঠিকানা'), isTrue);
    h.api.setSecondaryAddress('c-1003', 'সহকর্মীর ঠিকানা');
    h.api.offline = false;
    await h.read(syncEngineProvider).syncNow();
    final c = await customer('c-1003');
    expect(c.secondaryAddress!.text, 'সহকর্মীর ঠিকানা');
    expect([c.secondaryAddressPending!.text, c.secondaryAddressPending!.offlineConflict, c.secondaryAddressPending!.local], ['আমার লেখা ঠিকানা', true, false]);
    final m = (await outbox()).single;
    expect([m.state, m.result, m.lastError], ['done', 'conflict', 'SECONDARY_ADDRESS_EXISTS']);
  });

  test("someone else's request is open: mine is refused, stays in Problems, and the local request goes", () async {
    await h.signIn();
    h.api.setSecondaryAddress('c-1004', 'পুরান ঠিকানা');
    h.api.requestSecondaryAddress('c-1004', text: 'সহকর্মীর অনুরোধ');
    await h.read(syncEngineProvider).syncNow();
    var c = await customer('c-1004');
    expect(c.secondaryAddressPending!.text, 'সহকর্মীর অনুরোধ');
    expect(await svc().request(customerId: 'c-1004', reason: 'ঠিকানা ভুল'), isFalse, reason: 'a request is already open');

    // Asked before the colleague's request reached the phone.
    await (db().update(db().customers)..where((c) => c.serverId.equals('c-1004'))).write(const CustomersCompanion(secondaryAddressPendingJson: Value(null)));
    h.api.offline = true;
    expect(await svc().request(customerId: 'c-1004', reason: 'ঠিকানা ভুল'), isTrue);
    h.api.offline = false;
    await h.read(syncEngineProvider).syncNow();
    final m = (await outbox()).single;
    expect([m.state, m.lastError?.startsWith('INVALID_STATE')], ['failed', true]);
    c = await customer('c-1004');
    expect(c.secondaryAddressPending?.local ?? false, isFalse);
  });

  test("an office user adds, edits and removes it at once, offline-first, no approval; a staff request is superseded", () async {
    await h.signIn();
    h.api.admin.enabled = true; // super admin: customer.address.manage
    h.api.offline = true;
    expect(await svc().manage(customerId: 'c-1005', text: 'অফিসের প্রথম ঠিকানা'), isTrue, reason: 'adding needs no reason');
    var c = await customer('c-1005');
    expect([c.secondaryAddress!.text, c.secondaryAddress!.local, c.secondaryAddress!.fromOffice, c.secondaryAddressPending], ['অফিসের প্রথম ঠিকানা', true, true, null]);
    h.api.offline = false;
    await h.read(syncEngineProvider).syncNow();
    c = await customer('c-1005');
    expect([c.secondaryAddress!.text, c.secondaryAddress!.local], ['অফিসের প্রথম ঠিকানা', false]);

    // A staff member asks to change it; the office edits it directly instead.
    final rid = h.api.requestSecondaryAddress('c-1005', text: 'চাওয়া ঠিকানা');
    await h.read(syncEngineProvider).syncNow();
    expect((await customer('c-1005')).secondaryAddressPending!.requestId, rid);
    expect(await svc().manage(customerId: 'c-1005', text: 'অফিসের ঠিকানা'), isFalse, reason: 'changing an address needs a reason');
    h.api.offline = true;
    expect(await svc().manage(customerId: 'c-1005', text: 'অফিসের ঠিকানা', reason: 'অফিস যাচাই করেছে'), isTrue);
    c = await customer('c-1005');
    expect([c.secondaryAddress!.text, c.secondaryAddressPending], ['অফিসের ঠিকানা', null], reason: 'saved at once, no approval step');
    final m = (await outbox()).last;
    expect([m.op, (jsonDecode(m.payloadJson) as Map)['action']], ['update', 'edit']);
    h.api.offline = false;
    await h.read(syncEngineProvider).syncNow();
    c = await customer('c-1005');
    expect([c.secondaryAddress!.text, c.secondaryAddress!.local, c.secondaryAddress!.fromOffice, c.secondaryAddressPending], ['অফিসের ঠিকানা', false, true, null]);
    expect((await outbox()).last.result, 'applied');
    expect(h.api.addressChanges.firstWhere((r) => r['id'] == rid)['status'], 'superseded');

    expect(await svc().manage(customerId: 'c-1005', reason: 'গ্রাহক চলে গেছে'), isTrue);
    expect((await customer('c-1005')).secondaryAddress, isNull, reason: 'gone at once');
    await h.read(syncEngineProvider).syncNow();
    expect((await customer('c-1005')).secondaryAddress, isNull);
    final history = await h.read(addressHistoryProvider('c-1005').future);
    expect([for (final x in history) '${x.kind}/${x.mode}/${x.status}'], ['remove/direct/applied', 'edit/direct/applied', 'edit/request/superseded', 'set/add/applied']);
  });

  test('a refused office change puts back the address it replaced', () async {
    await h.signIn();
    h.api.admin.enabled = true;
    h.api.setSecondaryAddress('c-1006', 'আগের ঠিকানা');
    await h.read(syncEngineProvider).syncNow();
    h.api.offline = true;
    expect(await svc().manage(customerId: 'c-1006', reason: 'ভুল ঠিকানা ছিল'), isTrue);
    expect((await customer('c-1006')).secondaryAddress, isNull);
    h.api.admin.denied.add('customer.address.manage'); // the key was taken away meanwhile: a request now…
    h.api.requestSecondaryAddress('c-1006', text: 'অন্যের অনুরোধ'); // …and someone else's is open: refused
    h.api.offline = false;
    await h.read(syncEngineProvider).syncNow();
    final c = await customer('c-1006');
    expect(c.secondaryAddress!.text, 'আগের ঠিকানা');
    expect((await outbox()).single.state, 'failed', reason: 'kept in Problems');
  });
}
