import 'dart:async';
import 'dart:io';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/app/app.dart';
import 'package:staff_app/app/router.dart';
import 'package:staff_app/core/map/map_config.dart';
import 'package:staff_app/core/map/map_config_provider.dart';
import 'package:staff_app/core/api/fake/fake_field_api.dart';
import 'package:staff_app/features/customers/customers.dart';
import 'package:staff_app/features/map/src/map_screen.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;

import 'helpers.dart';

/// FR-M-142: every map is the one AppMap: the server's map config (OSM in the demo), attribution always shown,
/// a 404 / unusable config falls back to today's map, the fallback notice, the memoised pins, Settings → offline
/// map, and navigation trying turn-by-turn first.
void main() {
  Future<void> settle(WidgetTester t, {int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Harness> open(WidgetTester t, {void Function(FakeFieldApi api)? setUpApi}) async {
    final h = Harness();
    setUpApi?.call(h.api);
    await t.runAsync(h.signIn);
    t.view.physicalSize = const Size(412, 892) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(container: h.container, child: const FieldApp(watchConnectivity: false)));
    await settle(t, rounds: 10);
    return h;
  }

  Future<void> close(WidgetTester t, Harness h) async {
    await t.pumpWidget(const SizedBox.shrink());
    h.container.dispose();
    await t.pump(const Duration(milliseconds: 50));
  }

  final attribution = find.byKey(const Key('map-attribution'));
  const osmBn = 'ম্যাপ তথ্য © OpenStreetMap';

  testWidgets('the customer map asks for the map config at sign-in and shows its attribution', (t) async {
    final h = await open(t);
    expect(h.api.requestLog.where((r) => r == 'GET /maps/config'), isNotEmpty);
    h.read(routerProvider).go('/map');
    await settle(t);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(attribution, findsOneWidget);
    expect(find.descendant(of: attribution, matching: find.text(osmBn)), findsOneWidget);
    expect(find.byKey(const Key('map-fallback-notice')), findsNothing);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('a server without /maps/config (404): the map is today\'s OSM map, with attribution', (t) async {
    final h = await open(t, setUpApi: (api) => api.mapConfigStatus = 404);
    expect(h.read(serverMapConfigProvider), isNull);
    expect(h.read(mapConfigProvider).primary, MapSource.osm);
    h.read(routerProvider).go('/map');
    await settle(t);
    expect(find.descendant(of: attribution, matching: find.text(osmBn)), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('another service: its attribution; when its tiles fail, the notice and the OSM attribution', (t) async {
    final h = await open(t, setUpApi: (api) {
      api.mapConfigAnswer = {
        ...demoMapConfig('app'),
        'configuredProvider': 'maptiler',
        'provider': 'maptiler',
        'tileUrl': 'https://api.maptiler.com/maps/streets/{z}/{x}/{y}.png?key=pub',
        'attribution': '© MapTiler © OpenStreetMap contributors',
        'maxZoom': 20,
      };
    });
    expect(h.read(mapConfigProvider).primary.provider, MapProviderId.maptiler);
    h.read(routerProvider).go('/map');
    await settle(t);
    expect(find.descendant(of: attribution, matching: find.text('© MapTiler © OpenStreetMap contributors')), findsOneWidget);
    expect(t.widget<FlutterMap>(find.byType(FlutterMap)).options.maxZoom, 20, reason: 'L6: max zoom from the config');

    h.read(mapFallbackActiveProvider.notifier).state = true;
    await settle(t, rounds: 2);
    expect(find.text('মানচিত্র সেবা পাওয়া যাচ্ছে না, বিকল্প মানচিত্র দেখানো হচ্ছে'), findsOneWidget);
    expect(find.descendant(of: attribution, matching: find.text(osmBn)), findsOneWidget);
    expect(t.widget<FlutterMap>(find.byType(FlutterMap)).options.maxZoom, 19);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('pins are worked out once: a change of view or selection does not recompute them', (t) async {
    final h = await open(t);
    h.read(routerProvider).go('/map');
    await settle(t);
    final pins = h.read(customerPinsProvider);
    expect(pins, isNotEmpty);
    final today = h.read(todayProvider);
    // Least urgent first, each pin with the status the customer shows.
    for (var i = 1; i < pins.length; i++) {
      expect(pins[i].rank, greaterThanOrEqualTo(pins[i - 1].rank));
    }
    for (final p in pins) {
      expect(p.status, p.customer.onlyReturned ? isNotNull : p.customer.primaryStatus(today));
    }
    h.read(mapListModeProvider.notifier).state = true;
    await settle(t, rounds: 2);
    h.read(mapListModeProvider.notifier).state = false;
    await settle(t, rounds: 2);
    expect(identical(h.read(customerPinsProvider), pins), isTrue);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  testWidgets('Settings → offline map: size and clear; "Download my area" only where the config allows it', (t) async {
    final h = await open(t);
    t.view.physicalSize = const Size(412, 2600) * 2;
    unawaited(h.read(routerProvider).push('/settings'));
    await settle(t);
    final row = find.byKey(const ValueKey('settings-offline-map'));
    expect(find.descendant(of: row, matching: find.text('অফলাইন মানচিত্র')), findsOneWidget);
    await t.tap(row);
    await settle(t);
    expect(find.byKey(const Key('offline-map-used')), findsOneWidget);
    expect(find.byKey(const Key('offline-map-clear')), findsOneWidget);
    expect(t.getSize(find.byKey(const Key('offline-map-clear'))).height, greaterThanOrEqualTo(48));
    // The demo draws OSM: never saved in bulk.
    expect(find.byKey(const Key('offline-map-not-allowed')), findsOneWidget);
    expect(find.byKey(const Key('offline-map-download')), findsNothing);

    h.api.mapConfigAnswer = {
      ...demoMapConfig('app'),
      'provider': 'maptiler',
      'tileUrl': 'https://api.maptiler.com/maps/streets/{z}/{x}/{y}.png?key=pub',
      'attribution': '© MapTiler',
      'offline': {'allowed': true, 'maxAreaKm2': 5000, 'maxZoom': 14},
    };
    await t.runAsync(() => h.read(serverMapConfigProvider.notifier).refresh(force: true));
    await settle(t, rounds: 3);
    expect(find.byKey(const Key('offline-map-download-card')), findsOneWidget);
    expect(find.byKey(const Key('offline-map-estimate')), findsOneWidget);
    expect(t.takeException(), isNull);
    await close(t, h);
  });

  test('navigation: turn-by-turn first, then geo:, then the web; false when nothing opened', () async {
    final tried = <String>[];
    Future<bool> refuseAll(Uri u, {LaunchMode mode = LaunchMode.platformDefault}) async {
      tried.add(u.scheme);
      if (u.scheme == 'geo') throw const OSError('ACTIVITY_NOT_FOUND');
      return false;
    }

    expect(await launchNavigate(22.1, 90.4, 'X', launch: refuseAll), isFalse);
    expect(tried, ['google.navigation', 'geo', 'https']);

    tried.clear();
    Future<bool> google(Uri u, {LaunchMode mode = LaunchMode.platformDefault}) async {
      tried.add(u.toString());
      return true;
    }

    expect(await launchNavigate(22.1, 90.4, 'X', launch: google), isTrue);
    expect(tried, ['google.navigation:q=22.1,90.4']);
  });
}
