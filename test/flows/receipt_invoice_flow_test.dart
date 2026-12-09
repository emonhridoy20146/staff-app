import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';
import 'package:staff_app/features/collections/src/presentation/collect_success_screen.dart';
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/l10n/app_localizations_bn.dart';
import 'package:staff_app/l10n/app_localizations_en.dart';

import 'helpers.dart';

/// FR-M-105 (owner request 2026-12-09): the receipt shows the invoice's total bill, today's payment and what is
/// due after it (field-calculated at save time, labelled "final when the ERP updates"); Done goes to the customer.
void main() {
  /// The first plan on the phone that still takes money, with its customer.
  Future<PlanRow> openPlan(Harness h) async {
    final db = h.read(databaseProvider);
    final plans = await (db.select(db.plans)..where((p) => p.outstandingPoisha.isBiggerThanValue(200000))).get();
    return plans.first;
  }

  CollectionInput cashOn(PlanRow p, int poisha) => CollectionInput(
        customerId: p.customerId,
        customerName: 'রহিম মিয়া',
        customerCode: 'C-1',
        erpPlanId: p.erpPlanId,
        amountPoisha: poisha,
        method: PaymentMethod.cash,
      );

  group('saved at save time', () {
    late Harness h;
    setUp(() => h = Harness());
    tearDown(() => h.dispose());

    test('the invoice number, total and due before are stored with the collection', () async {
      await h.signIn();
      h.api.offline = true; // stays queued: the ERP never sees it
      final p = await openPlan(h);
      final r = await h.read(recordCollectionProvider).call(cashOn(p, 50000));
      final db = h.read(databaseProvider);
      final row = await (db.select(db.collections)..where((t) => t.clientId.equals(r.clientId))).getSingle();
      expect([row.planInvoiceNo, row.planTotalPoisha, row.planDueBeforePoisha], [p.invoiceNo, p.totalPayablePoisha, p.outstandingPoisha]);
    });

    test('a second collection on the same invoice counts the first one still waiting for the ERP', () async {
      await h.signIn();
      h.api.offline = true;
      final p = await openPlan(h);
      await h.read(recordCollectionProvider).call(cashOn(p, 50000));
      final r2 = await h.read(recordCollectionProvider).call(cashOn(p, 30000));
      final db = h.read(databaseProvider);
      final row = await (db.select(db.collections)..where((t) => t.clientId.equals(r2.clientId))).getSingle();
      expect(row.planDueBeforePoisha, p.outstandingPoisha - 50000);
    });

    test('no invoice chosen: no invoice lines', () async {
      await h.signIn();
      h.api.offline = true;
      final p = await openPlan(h);
      final r = await h.read(recordCollectionProvider).call(CollectionInput(customerId: p.customerId, customerName: 'x', customerCode: 'C', amountPoisha: 10000, method: PaymentMethod.cash));
      final db = h.read(databaseProvider);
      final row = await (db.select(db.collections)..where((t) => t.clientId.equals(r.clientId))).getSingle();
      expect([row.planInvoiceNo, row.planTotalPoisha, row.planDueBeforePoisha], [null, null, null]);
    });
  });

  Future<void> settle(WidgetTester t, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<({Harness h, PlanRow plan, String clientId})> start(WidgetTester t, {String language = 'bn', int poisha = 50000}) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    await t.runAsync(() => h.container.read(uiPrefsProvider.notifier).update(UiPrefs(language: language)));
    h.api.offline = true;
    final plan = await t.runAsync(() => openPlan(h));
    final r = await t.runAsync(() => h.read(recordCollectionProvider).call(cashOn(plan!, poisha)));
    t.view.physicalSize = const Size(412, 2400) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    return (h: h, plan: plan!, clientId: r!.clientId);
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  /// The pages on the root navigator, bottom first (the tab shell, then each pushed page).
  List<String> stack(GoRouter router) => [for (final m in router.routerDelegate.currentConfiguration.matches) m.matchedLocation];

  String lineText(WidgetTester t, String key) {
    final texts = t.widgetList<Text>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text))).map((w) => w.data ?? '').toList();
    return texts.join(' | ');
  }

  for (final lang in ['bn', 'en']) {
    testWidgets('$lang: the receipt shows total bill, paid today and due after with the field-estimate label', (t) async {
      final s = await start(t, language: lang);
      final l = lang == 'bn' ? AppLocalizationsBn() : AppLocalizationsEn();
      final f = s.h.read(fmtProvider);
      s.h.read(routerProvider).go('/today');
      await settle(t, rounds: 4);
      unawaited(s.h.read(routerProvider).push('/receipt/${s.clientId}'));
      await settle(t);
      expect(find.byType(ReceiptCard), findsOneWidget);
      expect(lineText(t, 'receipt-invoice-total'), '${l.receiptInvoiceTotal} | ${f.money(s.plan.totalPayablePoisha)}');
      expect(lineText(t, 'receipt-paid-today'), '${l.receiptPaidToday} | ${f.money(50000)}');
      expect(lineText(t, 'receipt-remaining'), '${l.receiptRemainingAfter} | ${f.money(s.plan.outstandingPoisha - 50000)}');
      expect(find.text(l.receiptRemainingNote), findsOneWidget);
      if (s.plan.invoiceNo != null) expect(find.text(s.plan.invoiceNo!), findsWidgets);
      await close(t, s.h);
    });
  }

  testWidgets('Done when the collection started on the customer page: back to it, not a second copy', (t) async {
    final s = await start(t);
    final router = s.h.read(routerProvider);
    router.go('/today');
    await settle(t, rounds: 4);
    unawaited(router.push('/customers/${s.plan.customerId}'));
    await settle(t);
    unawaited(router.push('/collect/${s.plan.customerId}'));
    await settle(t, rounds: 4);
    unawaited(router.pushReplacement('/collect/success/${s.clientId}'));
    await settle(t);
    expect(find.byType(CollectSuccessScreen), findsOneWidget);

    await t.tap(find.byKey(const Key('receipt-done')));
    await settle(t);
    expect(find.byType(CollectSuccessScreen), findsNothing);
    expect(find.byType(CustomerDetailScreen), findsOneWidget);
    expect(stack(router), hasLength(2));
    expect(stack(router).where((l) => l == '/customers/${s.plan.customerId}'), hasLength(1), reason: 'no duplicate customer page');

    // Android back: the customer page goes back to Today.
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.byType(CustomerDetailScreen), findsNothing);
    expect(stack(router), hasLength(1), reason: 'only the tab shell (Today) is left');
    await close(t, s.h);
  });

  testWidgets('Done when the collection started from the customer picker: the customer page replaces the receipt', (t) async {
    final s = await start(t);
    final router = s.h.read(routerProvider);
    router.go('/today');
    await settle(t, rounds: 4);
    unawaited(router.push('/collect'));
    await settle(t, rounds: 4);
    unawaited(router.pushReplacement('/collect/${s.plan.customerId}'));
    await settle(t, rounds: 4);
    unawaited(router.pushReplacement('/collect/success/${s.clientId}'));
    await settle(t);

    await t.tap(find.byKey(const Key('receipt-done')));
    await settle(t);
    expect(find.byType(CollectSuccessScreen), findsNothing);
    expect(find.byType(CustomerDetailScreen), findsOneWidget);
    expect(stack(router).last, '/customers/${s.plan.customerId}');
    expect(stack(router), hasLength(2), reason: 'Today, then the customer: the picker and the receipt are gone');

    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.byType(CustomerDetailScreen), findsNothing);
    expect(stack(router), hasLength(1), reason: 'only the tab shell (Today) is left');
    await close(t, s.h);
  });
}
