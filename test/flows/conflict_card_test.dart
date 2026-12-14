import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/api/api_models.dart';
import 'package:staff_app/core/db/app_database.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/features/collections/collections.dart';
import 'package:staff_app/features/collections/src/application/record_collection.dart';
import 'package:staff_app/features/sync/src/sync_centre.dart' show conflictHintText;
import 'package:staff_app/l10n/app_localizations_bn.dart';
import 'package:staff_app/l10n/app_localizations_en.dart';

import 'helpers.dart';

/// FR-M-148 (UX audit item 7, contract 1.100.0): a collection in conflict says what happens next
/// (`resolutionHint`), when the office was alerted (`notifiedAt`) and, always, to keep the receipt and not collect
/// again. An older server's conflict (no hint) reads as before; an unknown hint shows its raw key.
void main() {
  final bn = AppLocalizationsBn();
  final en = AppLocalizationsEn();

  group('rules', () {
    test('every hint has its words; unknown = raw key; none = the line from before', () {
      expect(conflictHintText(en, 'manager_review'), en.syncConflictHintManagerReview);
      expect(conflictHintText(en, 'office_fix'), en.syncConflictHintOfficeFix);
      expect(conflictHintText(bn, 'sent_for_approval'), bn.syncConflictHintSentForApproval);
      expect(conflictHintText(en, 'a_future_hint'), 'a_future_hint');
      expect(conflictHintText(bn, null), bn.syncProblemManager);
    });

    test('the push answer keeps the hint and the alert time; an older server sends neither', () {
      final r = SyncPushResult.fromJson({
        'mutationId': 'm-1', 'result': 'conflict', 'status': 'conflict', //
        'conflict': {'code': 'X', 'message': {'bn': 'ক', 'en': 'x'}, 'resolutionHint': 'office_fix', 'notifiedAt': '2026-12-14T05:00:00+06:00'},
      });
      expect(r.conflictHint, 'office_fix');
      expect(r.conflictNotifiedAt, DateTime.utc(2026, 12, 13, 23));
      final old = SyncPushResult.fromJson({'mutationId': 'm-2', 'result': 'conflict', 'conflict': {'code': 'X', 'message': {'bn': 'ক', 'en': 'x'}}});
      expect([old.conflictHint, old.conflictNotifiedAt], [null, null]);
    });
  });

  Future<void> settle(WidgetTester t, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<(Harness, String)> conflictOnPhone(WidgetTester t, {required String lang, bool dark = false, double scale = 1.0}) async {
    final h = Harness();
    late String id;
    await t.runAsync(() async {
      await h.signIn();
      await h.read(uiPrefsProvider.notifier).update(UiPrefs(language: lang, themeMode: dark ? ThemeMode.dark : ThemeMode.light));
      // c-1008: the fake office already took this installment (ALREADY_PAID_OFFICE, manager_review).
      final r = await h.read(recordCollectionProvider).call(const CollectionInput(customerId: 'c-1008', customerName: 'Test', customerCode: 'T-1', amountPoisha: 120000, method: PaymentMethod.cash));
      await h.read(syncEngineProvider).kick();
      id = r.clientId;
    });
    t.view.physicalSize = const Size(412, 1800) * 2;
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t, rounds: 10);
    unawaited(h.read(routerProvider).push('/sync'));
    await settle(t);
    return (h, id);
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 5));
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('the card says what happens next, when the office was alerted, and to keep the receipt', (t) async {
    final (h, _) = await conflictOnPhone(t, lang: 'en');
    expect(find.text(en.syncConflictHintManagerReview), findsOneWidget);
    expect(find.byKey(const Key('conflict-notified')), findsOneWidget);
    expect(find.textContaining('Office alerted: '), findsOneWidget);
    expect(find.text(en.syncConflictKeepReceipt), findsOneWidget);
    expect(find.text(en.syncProblemManager), findsNothing, reason: 'the hint replaces the old line');
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('an older server (no hint, no alert time): the line from before, and still keep the receipt', (t) async {
    final (h, id) = await conflictOnPhone(t, lang: 'bn', dark: true, scale: 1.3);
    await t.runAsync(() async {
      final db = h.read(databaseProvider);
      await (db.update(db.collections)..where((c) => c.clientId.equals(id))).write(const CollectionsCompanion(conflictHint: Value(null), conflictNotifiedAt: Value(null)));
    });
    await settle(t);
    expect(find.text(bn.syncProblemManager), findsOneWidget);
    expect(find.byKey(const Key('conflict-notified')), findsNothing);
    expect(find.text(bn.syncConflictKeepReceipt), findsOneWidget);

    await t.runAsync(() async {
      final db = h.read(databaseProvider);
      await (db.update(db.collections)..where((c) => c.clientId.equals(id))).write(const CollectionsCompanion(conflictHint: Value('a_future_hint')));
    });
    await settle(t);
    expect(find.text('a_future_hint'), findsOneWidget, reason: 'an unknown hint is shown as its raw key (contract)');
    expect(t.takeException(), isNull);
    await close(t, h);
  });
}
