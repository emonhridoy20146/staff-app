import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/customers/customers.dart' show myCustomerUserIdProvider;
import 'package:staff_app/features/customers/src/new_assignments.dart' show newAssignmentsRoute;

import 'helpers.dart';

/// FR-M-121: "N new" opens exactly those N; a customer that is not on the phone can be fetched.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 10}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> open(WidgetTester t, String route, {Future<void> Function(Harness h)? before}) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    if (before != null) await t.runAsync(() => before(h));
    t.view.physicalSize = const Size(412, 1600) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    unawaited(h.read(routerProvider).push(route));
    await settle(t);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('the new-assignments screen lists only the customers noted as newly mine', (t) async {
    late List<String> mine;
    final h = await open(t, newAssignmentsRoute, before: (h) async {
      final db = h.read(databaseProvider);
      final me = h.read(myCustomerUserIdProvider);
      mine = [for (final r in await db.select(db.customers).get()) if (r.assigneeId == me) r.serverId];
      await db.kvSet('assigned_to_me/${mine.first}', jsonEncode(h.clock.nowUtc().subtract(const Duration(hours: 2)).toIso8601String()));
    });
    expect(mine.length, greaterThan(1), reason: 'the seed has several customers of mine');
    expect(find.byKey(ValueKey('new-assignment-${mine.first}')), findsOneWidget);
    for (final other in mine.skip(1)) {
      expect(find.byKey(ValueKey('new-assignment-$other')), findsNothing);
    }
    await close(t, h);
  });

  testWidgets('a customer that is not on the phone: says so and offers to fetch it; refused = no longer mine', (t) async {
    final h = await open(t, '/customers/c-not-here');
    expect(find.byKey(const Key('customer-not-on-phone')), findsOneWidget);
    expect(find.text('এই গ্রাহক এই ফোনে নেই'), findsOneWidget);
    await t.tap(find.text('এখনই আনুন'));
    await settle(t);
    expect(find.text('এই গ্রাহক এখন আপনার তালিকায় নেই।'), findsOneWidget);
    await close(t, h);
  });
}
