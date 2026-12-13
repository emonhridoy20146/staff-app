import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:staff_app/core/location/action_location.dart';
import 'package:staff_app/core/location/location_engine.dart';
import 'package:staff_app/core/providers.dart';
import 'package:staff_app/l10n/app_localizations.dart';

/// FR-M-090 (contract 1.58.0 `tracking.requireLocationForActions`, field-api FR-LOC-018): a visit, collection,
/// promise or prospect needs a location fix when the office asks for it.
void main() {
  final fix = GeoFix(lat: 22.7, lng: 90.35, accuracyM: 9, fixAt: DateTime.utc(2026, 11, 30, 5));

  group('requiresLocationForActions', () {
    test('on by default, also when an older server does not send it', () {
      expect(requiresLocationForActions(const {}), isTrue);
      expect(requiresLocationForActions(const {'tracking.requireLocationForActions': true}), isTrue);
    });
    test('off only when the office turned it off', () {
      expect(requiresLocationForActions(const {'tracking.requireLocationForActions': false}), isFalse);
    });
  });

  group('actionLocationBlock', () {
    test('a fix always goes ahead', () {
      expect(actionLocationBlock(required: true, fix: fix, reason: null), isNull);
    });
    test('setting off: no fix goes ahead (sent with geoUnavailableReason)', () {
      expect(actionLocationBlock(required: false, fix: null, reason: 'location_off'), isNull);
    });
    test('setting on: the reason says what to fix', () {
      expect(actionLocationBlock(required: true, fix: null, reason: 'location_off'), ActionLocationBlock.locationOff);
      expect(actionLocationBlock(required: true, fix: null, reason: 'permission_denied'), ActionLocationBlock.permissionDenied);
      expect(actionLocationBlock(required: true, fix: null, reason: 'timeout'), ActionLocationBlock.noFix);
      expect(actionLocationBlock(required: true, fix: null, reason: 'no_fix'), ActionLocationBlock.noFix);
      expect(actionLocationBlock(required: true, fix: null, reason: null), ActionLocationBlock.noFix);
    });
  });

  group('allowActionWithFix (dialog)', () {
    Future<List<bool>> pump(WidgetTester t, {required Map<String, dynamic> settings, required GeoFix? fix, String? reason, String lang = 'en'}) async {
      final results = <bool>[];
      await t.pumpWidget(ProviderScope(
        overrides: [
          serverSettingsProvider.overrideWith((ref) => settings),
          locationEngineProvider.overrideWithValue(FakeLocationEngine(noFix: fix == null)),
        ],
        child: MaterialApp(
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async => results.add(await allowActionWithFix(context, ref, fix, reason: reason)),
                  child: const Text('save'),
                ),
              ),
            ),
          ),
        ),
      ));
      await t.tap(find.text('save'));
      await t.pumpAndSettle();
      return results;
    }

    testWidgets('with a fix: saved, no dialog', (t) async {
      final r = await pump(t, settings: const {}, fix: fix);
      expect(r, [true]);
      expect(find.byKey(const Key('action-location-dialog')), findsNothing);
    });

    testWidgets('GPS off: held back, the dialog offers the one-tap GPS switch', (t) async {
      final r = await pump(t, settings: const {}, fix: null, reason: 'location_off');
      expect(find.byKey(const Key('action-location-dialog')), findsOneWidget);
      expect(find.text('GPS is off. Turn it on, then save again.'), findsOneWidget);
      expect(find.text('Turn on GPS'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(r, [false]);
    });

    testWidgets('no permission (Bangla): held back, the dialog asks for the permission', (t) async {
      final r = await pump(t, settings: const {}, fix: null, reason: 'permission_denied', lang: 'bn');
      expect(find.text('অ্যাপের লোকেশন ব্যবহারের অনুমতি নেই। অনুমতি দিয়ে আবার সেভ করুন।'), findsOneWidget);
      await t.tap(find.text('বাতিল'));
      await t.pumpAndSettle();
      expect(r, [false]);
    });

    testWidgets('setting off: saved without a fix', (t) async {
      final r = await pump(t, settings: const {'tracking.requireLocationForActions': false}, fix: null, reason: 'location_off');
      expect(r, [true]);
      expect(find.byKey(const Key('action-location-dialog')), findsNothing);
    });
  });

  test('a last known position stands in for a late fix only when it is at most 2 minutes old (FR-M-119)', () {
    final now = DateTime.utc(2026, 12, 12, 10);
    expect(isRecentFix(now.subtract(const Duration(seconds: 30)), now), isTrue);
    expect(isRecentFix(now.subtract(const Duration(minutes: 2)), now), isTrue);
    expect(isRecentFix(now.subtract(const Duration(minutes: 3)), now), isFalse);
    expect(isRecentFix(now.subtract(const Duration(hours: 5)), now), isFalse, reason: 'where the phone was this morning');
    expect(isRecentFix(now.add(const Duration(seconds: 20)), now), isTrue);
  });
}
