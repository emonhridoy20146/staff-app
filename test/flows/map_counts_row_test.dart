import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';

import 'helpers.dart';

/// Owner 2026-12-02: "লোকেশন নেই N >" is a compact chip beside "ম্যাপে N জন", on one row tight under the filter
/// chips; it fits (or wraps) at 320 dp and 130 % text, keeps a 48 dp target and opens the same list.
void main() {
  for (final (width, scale) in [(412.0, 1.0), (320.0, 1.3)]) {
    testWidgets('${width.toInt()} dp, text $scale: the chip fits, keeps 48 dp and opens the list', (t) async {
      final h = Harness();
      await t.runAsync(h.signIn);
      t.view.physicalSize = Size(width, 800) * 2;
      t.view.devicePixelRatio = 2;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 100));
        }
      }

      await settle();
      h.read(routerProvider).go('/map');
      await settle();
      final chip = find.byKey(const Key('map-no-pin'));
      expect(chip, findsOneWidget);
      expect(find.textContaining('লোকেশন নেই '), findsOneWidget);
      expect(t.getSize(chip).height, greaterThanOrEqualTo(48));
      final count = t.getRect(find.byKey(const Key('map-count')));
      final c = t.getRect(chip);
      expect(c.right, lessThanOrEqualTo(width));
      // Flow tests draw text with the square test font, so whether the two share a row is checked on the real-font
      // screenshot (07-map); here: the chip is never cut off and sits right under or beside the count.
      expect(c.top, lessThanOrEqualTo(count.bottom + 16 + 8));
      expect(find.bySemanticsLabel(RegExp(r'জনের লোকেশন নেই$')), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.tap(chip);
      await settle();
      expect(find.text('লোকেশন নেই এমন কাস্টমার'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      h.container.dispose();
      await t.pump(const Duration(milliseconds: 50));
    });
  }
}
