import '../settings/duty_settings.dart';
import 'fix_quality.dart';
import 'location_engine.dart';

export 'fix_quality.dart' show PinCheck;

/// The radius around a customer's pin inside which work counts as "at the
/// customer" (server setting `collections.geofenceM`, the same number the
/// server uses for its `far_from_pin` flag; 150 m until the server says).
int geofenceRadiusM(Map<String, dynamic> settings) => geofenceRadiusOf(settings);

/// How far the phone is from the customer's pin when it is outside the
/// geofence; null when it is inside, when there is no fix, or when the
/// customer has no pin (FR-M-043). Used to warn, never to block: money
/// collected at the shop or on the road must still be recorded. FR-M-143: the far-from-pin question is asked in
/// exactly the same cases as before (never stricter); when the fix is too rough to be sure ([pinCheckFor] says
/// uncertain) the question shows the fix's ±m with the distance.
int? farFromPinM({required GeoFix? fix, required double? pinLat, required double? pinLng, required int radiusM}) {
  if (fix == null || pinLat == null || pinLng == null) return null;
  final d = distanceMeters(fix.lat, fix.lng, pinLat, pinLng);
  return d > radiusM ? d : null;
}

/// FR-M-143: the phone's [PinCheck] for [fix] against the customer's pin ([pinCheckOf]: accuracy-aware). Shown next
/// to the fix; the server's own `pinCheck` (contract 1.96.0) replaces it once the record is synced.
PinCheck pinCheckFor({required GeoFix? fix, required double? pinLat, required double? pinLng, required int radiusM}) => pinCheckOf(
      hasFix: fix != null,
      distanceM: fix == null || pinLat == null || pinLng == null ? null : distanceMeters(fix.lat, fix.lng, pinLat, pinLng),
      accuracyM: fix?.accuracyM,
      radiusM: radiusM,
    );
