import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/customers/customers.dart';

import 'helpers.dart';

/// Who promised and who paid (owner request 2026-12-03, contract 1.64.0 FR-PRM-009): "promised by" comes from the
/// latest promise's `maker` (not an older open promise), the owner is named when someone else made it, and the
/// full history (`GET /customers/{id}/promise-history`) says who collected each payment and who entered it in the
/// ERP. An older server without that route still shows the history.
void main() {
  test('the latest promise reads maker and owner', () {
    final c = PromiseCycleLatest.fromJson({
      'id': 'p', 'promisedDate': '2026-11-10', 'createdBy': 'u1', 'createdByName': 'old',
      'maker': {'id': 'u2', 'name': 'Karim', 'branchCode': 'B-03'}, 'owner': {'id': 'u3', 'name': 'Rakib', 'branchCode': null},
    })!;
    expect((c.maker!.name, c.maker!.branchCode, c.owner!.name, c.owner!.branchCode), ('Karim', 'B-03', 'Rakib', null));
    expect(PromiseCycleLatest.fromJson(c.toJson())!.maker!.id, 'u2', reason: 'kept through the stored column');
  });

  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> start(WidgetTester t, {Future<void> Function(Harness h)? setup}) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    if (setup != null) await t.runAsync(() => setup(h));
    t.view.physicalSize = const Size(412, 2400) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  /// c-1013's latest promise: made by a colleague (maker) for the signed-in user's customer (owner).
  Future<void> madeByColleague(Harness h) async {
    final db = h.read(databaseProvider);
    final row = await (db.select(db.customers)..where((c) => c.serverId.equals('c-1013'))).getSingle();
    final cycle = jsonDecode(row.promiseCycleJson!) as Map<String, dynamic>;
    final latest = Map<String, dynamic>.of(cycle['latest'] as Map<String, dynamic>)
      ..['createdByName'] = 'পুরনো নাম'
      ..['maker'] = {'id': 'u-fs-099', 'name': 'করিম উদ্দিন', 'branchCode': 'PTK02'}
      ..['owner'] = {'id': 'u-fs-014', 'name': 'রাকিব হাসান', 'branchCode': 'BRL01'};
    await (db.update(db.customers)..where((c) => c.serverId.equals('c-1013'))).write(CustomersCompanion(promiseCycleJson: Value(jsonEncode({...cycle, 'latest': latest}))));
  }

  testWidgets('the Promise screen names the maker with their own branch, and the owner when different', (t) async {
    final h = await start(t, setup: madeByColleague);
    h.read(routerProvider).go('/promises');
    await settle(t);
    final row = find.byKey(const ValueKey('promise-row-c-1013'));
    expect(find.descendant(of: row, matching: find.textContaining('করিম উদ্দিন · PTK02')), findsOneWidget);
    expect(find.descendant(of: row, matching: find.textContaining('পুরনো নাম')), findsNothing, reason: 'maker wins over createdByName');
    expect(find.descendant(of: row, matching: find.textContaining('রাকিব হাসান · BRL01 এর গ্রাহক')), findsOneWidget);
    await close(t, h);
  });

  testWidgets('full history: who made it, who collected, pending in ERP, the ERP payment and who entered it', (t) async {
    final h = await start(t);
    h.api.addServerPromise({
      'id': 'srv-w1', 'customerId': 'c-1013', 'status': 'partially_kept', 'createdDate': '2026-11-03', 'promisedDate': '2026-11-06', 'promisedAmountPoisha': 150000,
      'paidTowardsPoisha': 50000, 'createdBy': 'u-fs-099', 'createdByName': 'করিম উদ্দিন', 'attempt': 1, 'createdAt': '2026-11-03T05:00:00.000Z',
    });
    h.api.promiseOutcomes['srv-w1'] = {
      'collections': [
        {'id': 'col-1', 'amountPoisha': 20000, 'at': '2026-11-04T05:00:00Z', 'date': '2026-11-04', 'status': 'received', 'inErp': false, 'collector': {'id': 'u-fs-020', 'name': 'সজীব আহমেদ', 'branchCode': 'BRL01'}},
      ],
      'erpPayments': [
        {
          'id': 'erp-9', 'amountPoisha': 30000, 'date': '2026-11-05', 'receiptNo': 'R-77', 'source': 'field', 'fieldCollectionId': 'col-0', //
          'collector': {'id': 'u-fs-020', 'name': 'সজীব আহমেদ', 'branchCode': 'BRL01'},
          'registeredBy': {'name': 'Office Clerk', 'employeeCode': 'E-12', 'erpEmployeeId': '12', 'userId': null, 'branchCode': null},
        },
      ],
    };
    h.read(routerProvider).go('/promises/history/c-1013');
    await settle(t);
    final tile = find.byKey(const ValueKey('promise-history-srv-w1'));
    expect(tile, findsOneWidget);
    expect(find.descendant(of: tile, matching: find.textContaining('করিম উদ্দিন · BRL01')), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.textContaining('নিয়েছেন সজীব আহমেদ · BRL01 · ERP তে বাকি')), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.textContaining('ERP তে তুলেছেন Office Clerk · E-12')), findsOneWidget);
    expect(h.api.promiseHistoryCalls, greaterThan(0));
    await close(t, h);
  });

  testWidgets('an older server without the 1.64.0 route: the history still comes from GET /promises', (t) async {
    final h = await start(t);
    h.api.promiseHistoryV164 = false;
    h.api.addServerPromise({
      'id': 'srv-o1', 'customerId': 'c-1013', 'status': 'broken', 'createdDate': '2026-11-03', 'promisedDate': '2026-11-06', 'promisedAmountPoisha': 150000,
      'paidTowardsPoisha': 0, 'createdByName': 'করিম উদ্দিন', 'attempt': 1, 'createdAt': '2026-11-03T05:00:00.000Z',
    });
    h.read(routerProvider).go('/promises/history/c-1013');
    await settle(t);
    expect(h.api.requestLog, contains('GET /customers/c-1013/promise-history'));
    expect(h.api.requestLog, contains(startsWith('GET /promises')));
    expect(find.byKey(const ValueKey('promise-history-srv-o1')), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });
}
