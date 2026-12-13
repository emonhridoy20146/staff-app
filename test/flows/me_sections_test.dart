import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';

import 'helpers.dart';

/// FR-M-133 (owner report 2026-12-13 "the Me tab looks messy"): a profile card, then headed sections in a fixed
/// order, the app's own rows, Office tools only for an admin, and sign-out last.
void main() {
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> openMe(WidgetTester t, {bool admin = false}) async {
    final h = Harness();
    h.api.admin.enabled = admin;
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 4000) * 2; // the whole Me list is built
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    h.read(routerProvider).go('/me');
    await settle(t);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  double top(WidgetTester t, String key) => t.getTopLeft(find.byKey(ValueKey(key), skipOffstage: false)).dy;

  testWidgets('profile first, sections in order, each entry under its heading, sign-out last', (t) async {
    final h = await openMe(t);
    final order = ['me-profile', 'me-section-work', 'me-attendance', 'me-section-money', 'me-cash', 'me-section-notices', 'me-notices', 'me-section-data', 'me-sync', 'me-section-tracking', 'me-tracking', 'me-section-app', 'me-language', 'me-settings', 'me-logout'];
    for (final k in order) {
      expect(find.byKey(ValueKey(k), skipOffstage: false), findsOneWidget, reason: k);
    }
    final ys = [for (final k in order) top(t, k)];
    for (var i = 1; i < ys.length; i++) {
      expect(ys[i], greaterThan(ys[i - 1]), reason: '${order[i]} comes after ${order[i - 1]}');
    }
    expect(find.byKey(const ValueKey('me-section-office'), skipOffstage: false), findsNothing, reason: 'field staff: no Office tools');
    expect(find.descendant(of: find.byKey(const ValueKey('me-branch')), matching: find.text('বরিশাল সদর')), findsOneWidget, reason: 'the branch by name');
    expect(t.getSize(find.byKey(const ValueKey('me-logout'), skipOffstage: false)).height, greaterThanOrEqualTo(48));
    expect(find.text('লিডারবোর্ড', skipOffstage: false), anyOf(findsNothing, findsOneWidget), reason: 'never listed twice');
    await close(t, h);
  });

  testWidgets('an admin gets Office tools that open the Admin tab', (t) async {
    final h = await openMe(t, admin: true);
    expect(top(t, 'me-section-office'), greaterThan(top(t, 'me-section-app')));
    expect(top(t, 'me-logout'), greaterThan(top(t, 'me-admin')));
    await t.tap(find.byKey(const ValueKey('me-admin')));
    await settle(t);
    expect(h.read(routerProvider).routerDelegate.currentConfiguration.uri.path, '/admin');
    await close(t, h);
  });
}
