import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/location/gps_status.dart';
import 'package:staff_app/core/location/location_gate.dart';
import 'package:staff_app/l10n/app_localizations.dart';

/// FR-M-090: duty needs location "Allow all the time" and GPS on; the gate blocks the app with guided steps.
void main() {
  group('missingGateSteps', () {
    test('everything set: nothing missing', () {
      expect(missingGateSteps((permission: LocationPermission.always, gpsOn: true)), isEmpty);
    });
    test('"while using the app" is not enough: allow all the time', () {
      expect(missingGateSteps((permission: LocationPermission.whileInUse, gpsOn: true)), [LocationGateStep.always]);
    });
    test('no permission: allow, then all the time; GPS off as well', () {
      expect(missingGateSteps((permission: LocationPermission.denied, gpsOn: false)), [LocationGateStep.permission, LocationGateStep.always, LocationGateStep.gps]);
      expect(missingGateSteps((permission: LocationPermission.deniedForever, gpsOn: true)), [LocationGateStep.permission, LocationGateStep.always]);
    });
    test('GPS off only', () {
      expect(missingGateSteps((permission: LocationPermission.always, gpsOn: false)), [LocationGateStep.gps]);
    });
    test('unknown (no platform channel) never blocks', () {
      expect(missingGateSteps((permission: null, gpsOn: null)), isEmpty);
    });
  });

  group('LocationGateScreen', () {
    Future<void> pump(WidgetTester t, LocationGateProbe Function() probe, {String lang = 'en', ThemeMode mode = ThemeMode.light, bool onDuty = true}) async {
      await t.pumpWidget(ProviderScope(
        overrides: [
          locationGateProbeProvider.overrideWithValue(() async => probe()),
          gpsStatusStreamProvider.overrideWithValue(const Stream<bool>.empty()),
        ],
        child: MaterialApp(
          locale: Locale(lang),
          themeMode: mode,
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          home: LocationGateScreen(onDuty: onDuty, child: const Text('app')),
        ),
      ));
      await t.pumpAndSettle();
    }

    testWidgets('off duty: never blocks, even with no permission and GPS off (owner 2026-11-30)', (t) async {
      await pump(t, () => (permission: LocationPermission.denied, gpsOn: false), onDuty: false);
      expect(find.text('app'), findsOneWidget);
      expect(find.byKey(const Key('location-gate')), findsNothing);
    });

    testWidgets('work-in with a step missing: the gate appears at once', (t) async {
      final duty = ValueNotifier(false);
      addTearDown(duty.dispose);
      await t.pumpWidget(ProviderScope(
        overrides: [
          locationGateProbeProvider.overrideWithValue(() async => (permission: LocationPermission.whileInUse, gpsOn: true)),
          gpsStatusStreamProvider.overrideWithValue(const Stream<bool>.empty()),
        ],
        child: MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          home: ValueListenableBuilder<bool>(valueListenable: duty, builder: (_, d, _) => LocationGateScreen(onDuty: d, child: const Text('app'))),
        ),
      ));
      await t.pumpAndSettle();
      expect(find.text('app'), findsOneWidget);
      duty.value = true;
      await t.pumpAndSettle();
      expect(find.byKey(const Key('location-gate')), findsOneWidget);
      duty.value = false; // work-out
      await t.pumpAndSettle();
      expect(find.text('app'), findsOneWidget);
    });

    testWidgets('all set: the app shows', (t) async {
      await pump(t, () => (permission: LocationPermission.always, gpsOn: true));
      expect(find.text('app'), findsOneWidget);
      expect(find.byKey(const Key('location-gate')), findsNothing);
    });

    testWidgets('"while using the app": blocked at step 2 with its button; step 1 done', (t) async {
      await pump(t, () => (permission: LocationPermission.whileInUse, gpsOn: true));
      expect(find.text('app'), findsNothing);
      expect(find.byKey(const Key('location-gate')), findsOneWidget);
      expect(find.text('Allow all the time'), findsOneWidget);
      expect(find.text('Allow location permission'), findsNothing, reason: 'step 1 is done');
      expect(find.bySemanticsLabel(RegExp('Done')), findsWidgets);
    });

    testWidgets('fixed outside the app: the gate opens on resume', (t) async {
      var p = (permission: LocationPermission.always, gpsOn: false);
      await pump(t, () => p);
      expect(find.text('Turn on GPS'), findsOneWidget);
      p = (permission: LocationPermission.always, gpsOn: true);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(find.text('app'), findsOneWidget);
    });

    testWidgets('Bangla, dark, font 1.3: every step readable, buttons at least 48 dp', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(t, () => (permission: LocationPermission.denied, gpsOn: false), lang: 'bn', mode: ThemeMode.dark);
      expect(find.text('ডিউটির জন্য লোকেশন দরকার'), findsOneWidget);
      expect(find.text('লোকেশন অনুমতি দিন'), findsOneWidget);
      await t.scrollUntilVisible(find.text('GPS চালু করুন'), 200);
      expect(find.text('GPS চালু করুন'), findsWidgets);
      for (final b in t.widgetList<FilledButton>(find.byType(FilledButton))) {
        expect(t.getSize(find.byWidget(b)).height, greaterThanOrEqualTo(48));
      }
      expect(t.takeException(), isNull);
    });
  });
}
