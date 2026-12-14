import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:staff_app/core/format/digits.dart';
import 'package:staff_app/core/location/fix_quality.dart';
import 'package:staff_app/core/location/geofence.dart';
import 'package:staff_app/core/location/location_engine.dart';
import 'package:staff_app/core/location/tracking/filters.dart' as filters;
import 'package:staff_app/core/settings/ui_prefs.dart';
import 'package:staff_app/core/ui/fix_quality_view.dart';
import 'package:staff_app/l10n/app_localizations_bn.dart';
import 'package:staff_app/l10n/app_localizations_en.dart';

/// FR-M-143 (plan B, GPS audit 2026-12-13): fixes are graded and shown with their accuracy; "near the pin" takes the
/// accuracy into account; an unknown accuracy is never shown as ±1 000 m.
void main() {
  final at = DateTime.utc(2026, 12, 13, 4);
  GeoFix fix(double acc, {double lat = 22.7010, double lng = 90.3530}) => GeoFix(lat: lat, lng: lng, accuracyM: acc, fixAt: at);

  group('grade', () {
    test('good ≤ 50 m, weak ≤ 150 m, poor above', () {
      expect(fixGradeOf(3), FixGrade.good);
      expect(fixGradeOf(50), FixGrade.good);
      expect(fixGradeOf(50.1), FixGrade.weak);
      expect(fixGradeOf(150), FixGrade.weak);
      expect(fixGradeOf(150.1), FixGrade.poor);
      expect(fixGradeOf(1500), FixGrade.poor);
      expect(fixGradeOf(999), FixGrade.poor);
      expect(fixGradeOf(1001), FixGrade.poor);
    });

    test('unknown: no accuracy, not a number, 0 (Android: none) or the 1 000 m marker of a point without one', () {
      for (final a in <double?>[null, double.nan, double.infinity, 0, -1, unknownAccuracyM]) {
        expect(fixGradeOf(a), FixGrade.unknown, reason: '$a');
        expect(knownAccuracyM(a), isNull, reason: '$a');
      }
      expect(filters.unknownAccuracyM, unknownAccuracyM, reason: 'tracking and grading share one marker (ADR-M64)');
      expect(fix(unknownAccuracyM).grade, FixGrade.unknown);
      expect(fix(unknownAccuracyM).knownAccuracy, isNull);
      expect(fix(12).isGood, isTrue);
      expect(fix(80).isGood, isFalse);
    });

    test('the unknown marker is never shown as ±1 000 m, in either language', () {
      for (final (l, lang) in [(AppLocalizationsBn(), 'bn'), (AppLocalizationsEn(), 'en')]) {
        for (final digits in DigitStyle.values) {
          final f = Fmt(lang, digits);
          final text = fixQualityText(l, f, fix(unknownAccuracyM));
          expect(text, l.fixAccuracyUnknown);
          expect(text, isNot(matches(RegExp(r'[±0-9০-৯]'))), reason: text);
          expect(fixQualityText(l, f, fix(0)), l.fixAccuracyUnknown);
        }
      }
      expect(AppLocalizationsBn().fixAccuracyUnknown, 'নির্ভুলতা অজানা');
      expect(AppLocalizationsEn().fixAccuracyUnknown, 'Accuracy unknown');
    });

    test('a real accuracy is shown with ± and the grade in words', () {
      final l = AppLocalizationsEn();
      const f = Fmt('en', DigitStyle.latin);
      expect(fixQualityText(l, f, fix(12)), 'Location accurate ±12 m');
      expect(fixQualityText(l, f, fix(90)), 'Location rough ±90 m');
      expect(fixQualityText(l, f, fix(1500)), 'Location poor ±1.5 km');
      expect(fixQualityText(AppLocalizationsBn(), const Fmt('bn', DigitStyle.bangla), fix(12)), 'অবস্থান নির্ভুল ±১২ মি');
      expect(savedWithFix(l, f, 'Saved', fix(90)), 'Saved · Location rough ±90 m');
      expect(savedWithFix(l, f, 'Saved', null), 'Saved');
    });
  });

  group('best fix', () {
    test('a known, smaller accuracy wins; unknown loses to any known one', () {
      expect(betterAccuracy(10, 40), isTrue);
      expect(betterAccuracy(40, 10), isFalse);
      expect(betterAccuracy(400, unknownAccuracyM), isTrue);
      expect(betterAccuracy(unknownAccuracyM, 400), isFalse);
      expect(betterAccuracy(null, null), isFalse);
      final a = fix(120);
      expect(betterFix(null, a), same(a));
      expect(betterFix(a, fix(300)), same(a));
      final b = fix(20);
      expect(betterFix(a, b), same(b));
      expect(betterFix(a, fix(120)), same(a), reason: 'a tie keeps the first');
    });

    testWidgets('a good first fix is taken at once', (t) async {
      final c = StreamController<GeoFix>();
      GeoFix? got;
      var done = false;
      unawaited(bestFixWithin(c.stream, const Duration(seconds: 20)).then((f) {
        got = f;
        done = true;
      }));
      await t.pump(const Duration(seconds: 2));
      c.add(fix(8));
      await t.pump();
      expect(done, isTrue);
      expect(got!.accuracyM, 8);
      expect(c.hasListener, isFalse, reason: 'stops listening');
    });

    testWidgets('a weak first fix: keeps listening and returns the best one, never after the timeout', (t) async {
      final c = StreamController<GeoFix>();
      GeoFix? got;
      var done = false;
      unawaited(bestFixWithin(c.stream, const Duration(seconds: 10)).then((f) {
        got = f;
        done = true;
      }));
      await t.pump(const Duration(seconds: 1));
      c.add(fix(400));
      await t.pump(const Duration(seconds: 2));
      c.add(fix(unknownAccuracyM));
      await t.pump(const Duration(seconds: 2));
      c.add(fix(120));
      await t.pump(const Duration(seconds: 2));
      c.add(fix(200));
      await t.pump(const Duration(milliseconds: 2900));
      expect(done, isFalse, reason: 'still within the 10 s');
      await t.pump(const Duration(milliseconds: 100));
      expect(done, isTrue, reason: 'exactly at the timeout, not later');
      expect(got!.accuracyM, 120);
    });

    testWidgets('a weak fix, then a good one: the good one at once', (t) async {
      final c = StreamController<GeoFix>();
      GeoFix? got;
      unawaited(bestFixWithin(c.stream, const Duration(seconds: 20)).then((f) => got = f));
      c.add(fix(140));
      await t.pump(const Duration(seconds: 3));
      expect(got, isNull);
      c.add(fix(30));
      await t.pump();
      expect(got!.accuracyM, 30);
    });

    testWidgets('no fix in time: null (the engine then falls back to a recent last known one)', (t) async {
      final c = StreamController<GeoFix>();
      GeoFix? got;
      var done = false;
      unawaited(bestFixWithin(c.stream, const Duration(seconds: 8)).then((f) {
        got = f;
        done = true;
      }));
      await t.pump(const Duration(seconds: 8));
      expect(done, isTrue);
      expect(got, isNull);
    });

    testWidgets('an error after a fix keeps the fix; an error before any is passed on', (t) async {
      final c = StreamController<GeoFix>();
      GeoFix? got;
      unawaited(bestFixWithin(c.stream, const Duration(seconds: 20)).then((f) => got = f));
      c.add(fix(300));
      c.addError(TimeoutException('later request'));
      await t.pump();
      expect(got!.accuracyM, 300);

      final d = StreamController<GeoFix>();
      Object? error;
      unawaited(bestFixWithin(d.stream, const Duration(seconds: 20)).catchError((Object e) {
        error = e;
        return null;
      }));
      d.addError(TimeoutException('no fix'));
      await t.pump();
      expect(error, isA<TimeoutException>());
    });
  });

  group('near the pin', () {
    test('near only when distance + accuracy ≤ radius; far only when distance − accuracy > radius; else uncertain', () {
      PinCheck check(int d, double? acc, {int r = 150}) => pinCheckOf(hasFix: true, distanceM: d, accuracyM: acc, radiusM: r);
      expect(check(100, 20), PinCheck.near);
      expect(check(130, 20), PinCheck.near);
      expect(check(131, 20), PinCheck.uncertain, reason: 'the far edge of the fix is outside');
      expect(check(100, 800), PinCheck.uncertain, reason: 'close, but ±800 m');
      expect(check(400, 20), PinCheck.far);
      expect(check(400, 250), PinCheck.uncertain, reason: '400 − 250 is inside');
      expect(check(900, 50, r: 300), PinCheck.far);
      expect(check(400, 150, r: 300), PinCheck.uncertain);
      expect(check(250, 800, r: 300), PinCheck.uncertain);
      expect(check(100, null), PinCheck.uncertain, reason: 'no accuracy: cannot tell');
      expect(check(100, unknownAccuracyM), PinCheck.uncertain, reason: 'the marker is not ±1 000 m');
      expect(check(5000, unknownAccuracyM), PinCheck.uncertain);
    });

    test('no fix → no_location; no pin → no_pin', () {
      expect(pinCheckOf(hasFix: false, distanceM: 10, accuracyM: 5, radiusM: 150), PinCheck.noLocation);
      expect(pinCheckOf(hasFix: true, distanceM: null, accuracyM: 5, radiusM: 150), PinCheck.noPin);
      expect(pinCheckFor(fix: null, pinLat: 22.7, pinLng: 90.35, radiusM: 150), PinCheck.noLocation);
      expect(pinCheckFor(fix: fix(5), pinLat: null, pinLng: null, radiusM: 150), PinCheck.noPin);
    });

    test('from a fix and a pin: about 110 m north', () {
      expect(pinCheckFor(fix: fix(8, lat: 22.7020), pinLat: 22.7010, pinLng: 90.3530, radiusM: 150), PinCheck.near);
      expect(pinCheckFor(fix: fix(60, lat: 22.7020), pinLat: 22.7010, pinLng: 90.3530, radiusM: 150), PinCheck.uncertain);
      // about 1.1 km north
      expect(pinCheckFor(fix: fix(60, lat: 22.7110), pinLat: 22.7010, pinLng: 90.3530, radiusM: 150), PinCheck.far);
    });

    test('the far-from-pin question is never asked more often than before', () {
      // Asked exactly when the plain distance is beyond the radius, as before; "uncertain" only changes its words.
      for (final acc in [5.0, 100.0, 900.0, unknownAccuracyM]) {
        for (final lat in [22.7010, 22.7020, 22.7030, 22.7110]) {
          final f = fix(acc, lat: lat);
          final asked = farFromPinM(fix: f, pinLat: 22.7010, pinLng: 90.3530, radiusM: 150) != null;
          final d = distanceMeters(lat, 90.3530, 22.7010, 90.3530);
          expect(asked, d > 150, reason: 'acc $acc, d $d');
          if (pinCheckFor(fix: f, pinLat: 22.7010, pinLng: 90.3530, radiusM: 150) == PinCheck.far) expect(asked, isTrue);
        }
      }
    });

    test('the contract values (1.96.0) both ways; an unknown value is no answer', () {
      expect({for (final p in PinCheck.values) p.wire}, {'no_location', 'no_pin', 'near', 'far', 'uncertain'});
      for (final p in PinCheck.values) {
        expect(PinCheck.fromWire(p.wire), p);
      }
      expect(PinCheck.fromWire('somewhere'), isNull);
      expect(PinCheck.fromWire(null), isNull);
      final l = AppLocalizationsEn();
      expect(PinCheck.values.map((p) => pinCheckLabel(l, p)).toSet(), hasLength(5));
    });
  });

  group('payload', () {
    test('a fix is sent as the contract GeoFix: accuracyM and fixAt (not capturedAt)', () {
      final j = fix(1500).toJson();
      expect(j, {'lat': 22.7010, 'lng': 90.3530, 'accuracyM': 1500.0, 'mock': false, 'fixAt': '2026-12-13T04:00:00.000Z'});
      expect(geoFields(fix(1500), null), {'geo': j});
      expect(geoFields(null, 'timeout'), {'geo': null, 'geoUnavailableReason': 'timeout'});
    });
  });
}
