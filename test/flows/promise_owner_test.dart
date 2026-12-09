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
import 'package:staff_app/features/promises/src/promises.dart' show promiseMakerLabel;
import 'package:staff_app/l10n/app_localizations_bn.dart';

import 'helpers.dart';

/// Owner request 2026-12-03 (staff side): every broken list and the promise history say who made the promise
/// ("আমি" for my own, else "Name · branch code"); the broken list covers every customer of the branch on the phone,
/// a colleague's too; the customer page shows the open invoices' numbers highlighted near the top.
void main() {
  final l = AppLocalizationsBn();

  test('the maker: me by id or made here; else name · code, never twice; nobody known → null', () {
    expect(promiseMakerLabel(l, makerId: 'u1', makerName: 'Karim', myId: 'u1', branchCode: 'B-03'), 'আমি');
    expect(promiseMakerLabel(l, mine: true, makerName: 'x'), 'আমি');
    expect(promiseMakerLabel(l, makerId: 'u2', makerName: 'Karim', myId: 'u1', branchCode: 'B-03'), 'Karim · B-03');
    expect(promiseMakerLabel(l, makerId: 'u2', makerName: 'Karim · B-03', myId: 'u1', branchCode: 'B-03'), 'Karim · B-03');
    expect(promiseMakerLabel(l, makerName: 'Karim'), 'Karim');
    expect(promiseMakerLabel(l, makerId: 'u2', myId: 'u1'), isNull);
  });

  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  /// c-1013 becomes a colleague's customer whose latest promise, made by the colleague, broke.
  Future<void> colleagueBroke(Harness h) async {
    final db = h.read(databaseProvider);
    final row = await (db.select(db.customers)..where((c) => c.serverId.equals('c-1013'))).getSingle();
    final cycle = jsonDecode(row.promiseCycleJson!) as Map<String, dynamic>;
    final latest = Map<String, dynamic>.of(cycle['latest'] as Map<String, dynamic>)
      ..['createdBy'] = 'u-fs-099'
      ..['createdByName'] = 'করিম উদ্দিন'
      ..['maker'] = {'id': 'u-fs-099', 'name': 'করিম উদ্দিন', 'branchCode': 'BRL01'};
    await (db.update(db.customers)..where((c) => c.serverId.equals('c-1013'))).write(
      CustomersCompanion(assigneeId: const Value('u-fs-099'), promiseCycleJson: Value(jsonEncode({...cycle, 'latest': latest}))),
    );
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

  testWidgets('a colleague\'s customer with a broken promise is on my broken list, naming the colleague · branch', (t) async {
    final h = await start(t, setup: colleagueBroke);
    final ids = [for (final c in h.read(brokenPromiseCustomersProvider).value!) c.id];
    expect(ids, contains('c-1013'), reason: 'not only my own customers');
    h.read(routerProvider).go('/promises');
    await settle(t);
    final row = find.byKey(const ValueKey('promise-row-c-1013'));
    expect(find.descendant(of: row, matching: find.textContaining('করিম উদ্দিন · BRL01')), findsOneWidget);
    final mine = find.byKey(const ValueKey('promise-row-c-1017'));
    expect(find.descendant(of: mine, matching: find.textContaining('আমি')), findsOneWidget);
    await close(t, h);
  });

  // The broken list moved from Home to the Promise screen's broken tab (owner request 2026-12-09).
  testWidgets('the broken list (Promise screen) names the maker too', (t) async {
    final h = await start(t, setup: colleagueBroke);
    h.read(routerProvider).go('/promises');
    await settle(t);
    expect(find.textContaining('করিম উদ্দিন · BRL01'), findsWidgets);
    await close(t, h);
  });

  testWidgets('the customer page: open invoice numbers highlighted under the name; the history says who', (t) async {
    final h = await start(t, setup: colleagueBroke);
    final c = (await t.runAsync(() => h.read(customerRepositoryProvider).watchOne('c-1013').first))!;
    expect(c.invoiceNos, isNotEmpty);
    h.read(routerProvider).go('/customers/c-1013');
    await settle(t);
    expect(find.byKey(const Key('header-invoices')), findsOneWidget);
    for (final no in c.invoiceNos) {
      expect(find.byKey(Key('header-invoice-$no')), findsOneWidget);
    }
    expect(find.bySemanticsLabel('ইনভয়েস ${c.invoiceNos.first}'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('promise-history-section')), 300);
    expect(find.descendant(of: find.byKey(const Key('promise-history-section')), matching: find.textContaining('করিম উদ্দিন · BRL01')), findsOneWidget);
    await close(t, h);
  });
}
