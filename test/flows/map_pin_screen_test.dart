import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/features/places/src/places_ui.dart';

import 'helpers.dart';

/// The ride-app style pin screen (FR-CUS-011): the map moves under a fixed
/// pin, typed coordinates jump there, and "Set pin" saves a map proposal.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 10}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  final coords = find.byWidgetPredicate((w) => w is Text && RegExp(r'^\d+\.\d{5}, \d+\.\d{5}$').hasMatch(w.data ?? ''));
  String shown(WidgetTester t) => t.widget<Text>(coords).data!;

  testWidgets('drag the map, type coordinates, set the pin of a customer without a location', (t) async {
    final h = Harness();
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 892) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    h.read(routerProvider).go('/customers/c-1010');
    await settle(t);
    await t.tap(find.text('লোকেশন দিন').first);
    await settle(t);

    expect(find.byType(FlutterMap), findsOneWidget);
    final start = shown(t);
    expect(find.byKey(const Key('map-attribution')), findsWidgets, reason: 'FR-M-142: attribution on every map');
    await t.drag(find.byType(FlutterMap), const Offset(-120, 80));
    await settle(t, rounds: 4);
    expect(shown(t), isNot(start), reason: 'the point under the pin follows the map');

    // Coordinates shared by the customer, longitude first by mistake.
    await t.tap(find.byIcon(Icons.edit_location_alt_rounded));
    await settle(t, rounds: 3);
    await t.enterText(find.byType(TextField).last, 'nonsense');
    await t.tap(find.text('যান'));
    await settle(t, rounds: 3);
    expect(find.text('এই কো-অর্ডিনেট পড়া যায়নি।'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, '90.36002, 22.71001');
    await t.tap(find.text('যান'));
    await settle(t, rounds: 4);
    expect(shown(t), '22.71001, 90.36002');
    expect(find.text('এই কাস্টমারের লোকেশন নেই: পাঠানোর সাথে সাথে পিন বসে যাবে।'), findsOneWidget);

    await t.tap(find.text('পিন বসান'));
    await settle(t);
    expect(find.byType(FlutterMap), findsNothing, reason: 'back on the customer');
    final rows = await t.runAsync(() {
      final db = h.read(databaseProvider);
      return db.select(db.locationProposals).get();
    });
    expect(rows!.single.customerId, 'c-1010');
    expect(rows.single.method, 'map');
    expect(rows.single.lat, closeTo(22.71001, 1e-6));
    expect(rows.single.lng, closeTo(90.36002, 1e-6));
    expect(rows.single.deviceGeoJson, isNotNull, reason: 'where the phone was goes along');

    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });

  testWidgets('places show on the pin screen as landmarks, for reference only', (t) async {
    final h = Harness();
    // Next to where the phone is (the pin screen zooms to 18 there): close enough for the name.
    h.api.addPlace('pl-7', name: 'নাথুল্লাবাদ মসজিদ', icon: 'mosque', lat: 22.7107, lng: 90.3499);
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 892) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    h.read(routerProvider).go('/customers/c-1010');
    await settle(t);
    await t.tap(find.text('লোকেশন দিন').first);
    await settle(t);

    expect(find.byType(PlaceMarker), findsOneWidget);
    expect(find.text('নাথুল্লাবাদ মসজিদ'), findsOneWidget, reason: 'zoomed in: icon and name');
    expect(find.byIcon(Icons.mosque_rounded), findsOneWidget);
    // Reference only: no details sheet; a tap on it still moves the pin there.
    expect(find.descendant(of: find.byType(PlaceMarker), matching: find.byType(GestureDetector)), findsNothing);
    final before = shown(t);
    await t.tap(find.text('নাথুল্লাবাদ মসজিদ'), warnIfMissed: false);
    await settle(t, rounds: 4);
    expect(find.byType(BottomSheet), findsNothing);
    expect(shown(t), isNot(before), reason: 'the tap went to the map');

    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  });

  Future<void> openPinOfPinnedCustomer(WidgetTester t, Harness h) async {
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 892) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t);
    final c = (await t.runAsync(() => h.read(customerRepositoryProvider).watchAll().first))!.firstWhere((c) => c.pinUsable);
    h.read(routerProvider).go('/customers/${c.id}/pin');
    await settle(t);
    expect(find.byType(FlutterMap), findsOneWidget);
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  testWidgets('FR-M-161: the server\'s address for the pin point shows once the pin rests; off = nothing', (t) async {
    final h = Harness();
    await openPinOfPinnedCustomer(t, h);
    await settle(t, rounds: 12);
    expect(find.byKey(const Key('pin-address')), findsOneWidget);
    expect(find.textContaining('সদর রোড, বরিশাল'), findsOneWidget);
    expect(h.api.requestLog.where((r) => r.startsWith('GET /geocode/reverse')).length, lessThanOrEqualTo(2), reason: 'asked when the pin rests, not every frame');
    await close(t, h);
  });

  testWidgets('FR-M-161: suggestions turned off: no address line, the screen as before', (t) async {
    final h = Harness();
    h.api.geocodeAvailable = false;
    await openPinOfPinnedCustomer(t, h);
    await settle(t, rounds: 12);
    expect(find.byKey(const Key('pin-address')), findsNothing);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('a user who can approve pins sees "Set pin" and no manager step, even for a customer with a pin', (t) async {
    final h = Harness();
    h.api.staffPinApproval = 'always';
    h.api.pinApprover = true;
    await openPinOfPinnedCustomer(t, h);

    expect(find.text('পিন বসান'), findsOneWidget);
    expect(find.text('অনুমোদনের জন্য পাঠান'), findsNothing);
    expect(find.text('আপনি পিন অনুমোদন করতে পারেন: পাঠানোর সাথে সাথে পিন বসে যাবে।'), findsOneWidget);
    expect(find.text('নতুন পিন বসার আগে ম্যানেজার দেখে নেবেন।'), findsNothing);

    await t.tap(find.text('পিন বসান'));
    await settle(t, rounds: 3);
    expect(find.text('সেভ হয়েছে। পাঠানোর সাথে সাথে পিন বসে যাবে।'), findsOneWidget);
    await close(t, h);
  });

  testWidgets('field staff moving an existing pin send it for approval', (t) async {
    final h = Harness();
    await openPinOfPinnedCustomer(t, h);

    expect(find.text('অনুমোদনের জন্য পাঠান'), findsOneWidget);
    expect(find.text('পিন বসান'), findsNothing);
    expect(find.text('নতুন পিন বসার আগে ম্যানেজার দেখে নেবেন।'), findsOneWidget);

    await t.tap(find.text('অনুমোদনের জন্য পাঠান'));
    await settle(t, rounds: 3);
    expect(find.text('পাঠানো হয়েছে। ম্যানেজার অনুমোদন দিলে পিন বদলাবে।'), findsOneWidget);
    await close(t, h);
  });
}
