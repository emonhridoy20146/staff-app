import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';

/// FR-M-161 (contract 1.97.0 `GET /geocode/reverse`): the address the server suggests for a pin point, in the user's
/// language when it has one, rounded to 4 decimals (~11 m, the server's own cache key). Null when the feature is off,
/// the user may not propose pins, the phone is offline, the server is older (404) or anything fails: the pin screen
/// then simply shows no address. A suggestion only; nothing is stored.
final pinAddressProvider = FutureProvider.autoDispose.family<String?, ({double lat, double lng, String lang})>((ref, p) async {
  if (!ref.watch(accessProvider).can(Perm.customerLocationPropose)) return null;
  try {
    final j = await ref.watch(fieldApiProvider).reverseGeocode(lat: p.lat, lng: p.lng);
    if (j['available'] != true) return null;
    final a = j['address'];
    if (a is! Map) return null;
    String? text(Object? v) => (v is String && v.trim().isNotEmpty) ? v.trim() : null;
    return p.lang == 'bn' ? (text(a['lineBn']) ?? text(a['line'])) : (text(a['line']) ?? text(a['lineBn']));
  } catch (_) {
    return null;
  }
});

/// The point a lookup is asked for: 4 decimals, like the server's cache.
({double lat, double lng}) roundedPoint(double lat, double lng) => (lat: (lat * 1e4).roundToDouble() / 1e4, lng: (lng * 1e4).roundToDouble() / 1e4);
