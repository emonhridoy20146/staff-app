import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';

import 'helpers.dart';

/// FR-M-151 (UX audit item 6): one sync chip says the whole state (all sent · offline with what waits on this phone ·
/// problems, also when offline) and is a 48 dp target at text 1.3, while the pill keeps its look.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 10}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  CollectionInput cash(String customerId) =>
      CollectionInput(customerId: customerId, customerName: 'Test', customerCode: 'T-1', amountPoisha: 120000, method: PaymentMethod.cash);

  Future<Harness> start(WidgetTester t, Future<void> Function(Harness h) before) async {
    final h = Harness();
    await t.runAsync(() async {
      await h.signIn();
      await before(h);
    });
    t.view.physicalSize = const Size(360, 800) * 2;
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 5));
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  String chipWords(WidgetTester t) => t.getSemantics(find.byKey(const Key('sync-chip'))).label;

  testWidgets('offline with a collection saved: "অফলাইন · ফোনে 1টি" (the digits the user picked), a 48 dp target at text 1.3', (t) async {
    final h = await start(t, (h) async {
      h.api.offline = true;
      await h.read(recordCollectionProvider).call(cash('c-1001'));
      await h.read(syncEngineProvider).kick();
    });
    expect(chipWords(t), 'অফলাইন · ফোনে 1টি');
    expect(t.getSize(find.byKey(const Key('sync-chip'))).height, greaterThanOrEqualTo(48));
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('a problem while offline: the chip says both', (t) async {
    final h = await start(t, (h) async {
      // c-1008: the fake office already took this installment, so the collection comes back as a conflict.
      await h.read(recordCollectionProvider).call(cash('c-1008'));
      await h.read(syncEngineProvider).kick();
      h.api.offline = true;
      await h.read(syncEngineProvider).kick();
    });
    expect(chipWords(t), '1টি সমস্যা · অফলাইন', reason: 'TalkBack hears both');
    final chip = find.byKey(const Key('sync-chip'));
    expect(find.descendant(of: chip, matching: find.text('1টি সমস্যা')), findsOneWidget);
    expect(find.descendant(of: chip, matching: find.byIcon(Icons.cloud_off_rounded)), findsOneWidget, reason: 'offline as an icon; the top bar says it in words');
    expect(find.text('অফলাইন'), findsWidgets, reason: 'the top bar mark');
    expect(t.takeException(), isNull);
    await close(t, h);
  });
}
