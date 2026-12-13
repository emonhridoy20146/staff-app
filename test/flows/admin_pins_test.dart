import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/features/admin/src/admin_ops_domain.dart';

import 'helpers.dart';

/// Pin approvals with a map (owner request 2026-12-03): the current pin and the proposed one with the line and
/// distance between them and the accuracy circle; a full review with the photo, method, fake-location warning and
/// note; approve / reject from both.
void main() {
  group('rules', () {
    PinProposal p(Map<String, Object?> j) => PinProposal.fromJson({'id': 'x', 'lat': 22.1626, 'lng': 90.4249, ...j}, 'bn');

    test('the move from the current pin, in metres; none for a first pin', () {
      final moved = p({'customer': {'current': {'lat': 22.1612, 'lng': 90.4231}}});
      expect(moved.hasCurrentPin, isTrue);
      expect(moved.moveM, inInclusiveRange(230, 250));
      expect(p({'customer': {'current': null}}).moveM, isNull);
    });

    test('accuracy is drawn only for a GPS fix; an empty photo id is no photo', () {
      expect(p({'accuracyM': 12}).accuracyCircleM, 12);
      expect(p({'accuracyM': 0}).accuracyCircleM, isNull);
      expect(p({'photoMediaId': ' '}).photoMediaId, isNull);
      expect(p({'photoMediaId': 'md-1'}).photoMediaId, 'md-1');
    });
  });

  group('screens', () {
    Future<void> settle(WidgetTester t, {int rounds = 12}) async {
      for (var i = 0; i < rounds; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    Future<Harness> open(WidgetTester t, String route) async {
      final h = Harness();
      h.api.admin.enabled = true;
      await t.runAsync(h.signIn);
      t.view.physicalSize = const Size(412, 2400) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
      await settle(t);
      h.read(routerProvider).go(route);
      await settle(t);
      return h;
    }

    Future<void> close(WidgetTester t, Harness h) async {
      await t.pumpWidget(const SizedBox.shrink());
      h.container.dispose();
      await t.pump(const Duration(milliseconds: 50));
    }

    testWidgets('each correction shows its map: current and proposed pins, the move and the accuracy', (t) async {
      final h = await open(t, '/admin/approvals');
      final first = find.byKey(const Key('pin-preview-lp-1'));
      expect(first, findsOneWidget);
      expect(find.descendant(of: first, matching: find.byKey(const Key('pin-current'))), findsOneWidget);
      expect(find.descendant(of: first, matching: find.byKey(const Key('pin-proposed'))), findsOneWidget);
      expect(find.descendant(of: first, matching: find.byKey(const Key('map-attribution'))), findsOneWidget);
      expect(find.descendant(of: first, matching: find.textContaining('সরবে')), findsOneWidget);
      expect(find.descendant(of: first, matching: find.textContaining('সঠিকতা ±12')), findsOneWidget);
      final second = find.byKey(const Key('pin-preview-lp-2'));
      expect(find.descendant(of: second, matching: find.byKey(const Key('pin-current'))), findsNothing, reason: 'the customer had no pin');
      expect(find.descendant(of: second, matching: find.text('প্রথম লোকেশন')), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t, h);
    });

    testWidgets('the review: photo link asked, method, note; approve sends and goes back', (t) async {
      final h = await open(t, '/admin/approvals');
      await t.tap(find.byKey(const Key('pin-preview-lp-1')));
      await settle(t);
      expect(find.byKey(const Key('pin-review-map')), findsOneWidget);
      expect(find.text('দরজায় দাঁড়িয়ে GPS'), findsOneWidget);
      expect(find.byKey(const Key('pin-note')), findsOneWidget);
      expect(h.api.requestLog, contains('GET /media/md-pin-1/url'));
      expect(find.byKey(const Key('pin-mock')), findsNothing);
      await t.tap(find.byKey(const Key('admin-approve-review-lp-1')));
      await settle(t, rounds: 3);
      expect(find.textContaining('সরবে'), findsWidgets, reason: 'the confirmation names the move');
      await t.tap(find.byKey(const Key('admin-decision-confirm')));
      await settle(t);
      expect(h.api.admin.decisions, ['location-proposals lp-1 approve']);
      expect(find.byKey(const Key('pin-review-map')), findsNothing, reason: 'back on the list');
      expect(find.byKey(const Key('pin-preview-lp-1')), findsNothing);
      await close(t, h);
    });

    testWidgets('a pin picked with a fake location is flagged; reject needs a reason', (t) async {
      final h = await open(t, '/admin/pins/lp-2');
      expect(find.byKey(const Key('pin-mock')), findsOneWidget);
      expect(find.text('ম্যাপে বাছা'), findsOneWidget);
      await t.tap(find.byKey(const Key('admin-reject-review-lp-2')));
      await settle(t, rounds: 3);
      await t.enterText(find.byKey(const Key('admin-decision-reason')), 'ভুয়া লোকেশন');
      await t.tap(find.byKey(const Key('admin-decision-confirm')));
      await settle(t);
      expect(h.api.admin.decisions, ['location-proposals lp-2 reject']);
      await close(t, h);
    });
  });
}
