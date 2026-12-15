import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/permissions/permission_service.dart';

import 'helpers.dart';

/// FR-M-160 (UX audit item 16): "দল আজ" on Home for a holder of report.view: each person's visits and field money,
/// ERP-posted and pending apart; nothing for field staff, nothing on a 403. The branch work list stays on Home.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 10}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> start(WidgetTester t, {bool manager = true, bool deny = false}) async {
    final h = Harness();
    h.api.admin.enabled = manager;
    if (deny) h.api.admin.denied.add('report.view');
    await t.runAsync(h.signIn);
    if (manager) {
      final a = h.read(accessProvider);
      h.read(accessProvider.notifier).set(permissions: {...a.permissions, Perm.reportView});
    }
    t.view.physicalSize = const Size(412, 2400) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t, rounds: 14);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 5));
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('a manager sees the team\'s day; a row opens that person\'s figures; the work list stays', (t) async {
    final h = await start(t);
    final card = find.byKey(const Key('team-today-card'));
    expect(card, findsOneWidget);
    expect(find.descendant(of: card, matching: find.textContaining('ERP তে জমা')), findsWidgets);
    expect(find.byKey(const Key('home-work-counts')), findsOneWidget, reason: 'Home keeps the branch work');
    final row = find.descendant(of: card, matching: find.byWidgetPredicate((w) => w is InkWell && (w.key as ValueKey<String>?)?.value.startsWith('team-today-u-') == true));
    expect(row, findsWidgets);
    expect(t.getSize(row.first).height, greaterThanOrEqualTo(48));
    await t.ensureVisible(row.first);
    await t.tap(row.first);
    await settle(t);
    expect(h.read(routerProvider).routerDelegate.currentConfiguration.last.matchedLocation, startsWith('/admin/staff/'));
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('field staff (no report.view): no card', (t) async {
    final h = await start(t, manager: false);
    expect(find.byKey(const Key('team-today-card')), findsNothing);
    await close(t, h);
  });

  testWidgets('the server refuses (403): no card, Home as before', (t) async {
    final h = await start(t, deny: true);
    expect(find.byKey(const Key('team-today-card')), findsNothing);
    expect(find.byKey(const Key('home-work-counts')), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });
}
