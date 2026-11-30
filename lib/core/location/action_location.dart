import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../providers.dart';
import 'location_engine.dart';
import 'tracking/native_tracking_service.dart';

/// `tracking.requireLocationForActions` (contract 1.58.0, FR-LOC-018, FR-M-090): a visit, collection, promise or
/// prospect needs a location fix. Default true, also when an older server does not send it (owner: "nothing without
/// location"). The server never refuses a record without one (field-api ADR-018); it flags it `no_location`.
bool requiresLocationForActions(Map<String, dynamic> settings) => settings['tracking.requireLocationForActions'] != false;

/// Why an action is held back for want of a location; null = go ahead.
enum ActionLocationBlock { locationOff, permissionDenied, noFix }

/// Pure rule (unit-tested): with a fix, or when the setting is off, nothing blocks; otherwise the engine's
/// `GeoUnavailableReason` says what the staff member must do.
ActionLocationBlock? actionLocationBlock({required bool required, required GeoFix? fix, required String? reason}) {
  if (fix != null || !required) return null;
  return switch (reason) {
    'location_off' => ActionLocationBlock.locationOff,
    'permission_denied' => ActionLocationBlock.permissionDenied,
    _ => ActionLocationBlock.noFix,
  };
}

String actionLocationMessage(AppLocalizations l, ActionLocationBlock b) => switch (b) {
      ActionLocationBlock.locationOff => l.actionLocationOff,
      ActionLocationBlock.permissionDenied => l.actionLocationPermission,
      ActionLocationBlock.noFix => l.actionLocationNoFix,
    };

/// Checks [fix] before an action is saved. True = save (with [fix], or without when the setting is off: the payload
/// then carries `geoUnavailableReason`). False = held back: a dialog said why and offered the way to fix it; the
/// caller asks for a new fix before the next try.
Future<bool> allowActionWithFix(BuildContext context, WidgetRef ref, GeoFix? fix, {String? reason}) async {
  final block = actionLocationBlock(
    required: requiresLocationForActions(ref.read(serverSettingsProvider)),
    fix: fix,
    reason: reason ?? ref.read(locationEngineProvider).lastFailureReason,
  );
  if (block == null) return true;
  if (context.mounted) await showActionLocationDialog(context, block);
  return false;
}

/// "Location needed" with the one step that fixes it: the one-tap GPS dialog, the app's permission screen, or
/// simply trying again in the open.
Future<void> showActionLocationDialog(BuildContext context, ActionLocationBlock block) async {
  final l = AppLocalizations.of(context);
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      key: const Key('action-location-dialog'),
      icon: const Icon(Icons.location_off_rounded),
      title: Text(l.actionLocationTitle),
      content: Text(actionLocationMessage(l, block)),
      actions: [
        TextButton(onPressed: () => Navigator.of(c).pop(), child: Text(l.actionCancel)),
        switch (block) {
          ActionLocationBlock.locationOff => FilledButton.icon(
              icon: const Icon(Icons.gps_fixed_rounded),
              onPressed: () async {
                Navigator.of(c).pop();
                await turnOnGps();
              },
              label: Text(l.gpsTurnOn),
            ),
          ActionLocationBlock.permissionDenied => FilledButton(
              onPressed: () async {
                Navigator.of(c).pop();
                await requestLocationPermission();
              },
              child: Text(l.locationGatePermission),
            ),
          ActionLocationBlock.noFix => FilledButton(onPressed: () => Navigator.of(c).pop(), child: Text(l.actionRetry)),
        },
      ],
    ),
  );
}

/// The one-tap "turn on location" dialog (Google Play services), else the location settings screen.
Future<void> turnOnGps() async {
  final on = await NativeTrackingService.requestGpsEnable();
  if (on == null) {
    try {
      await Geolocator.openLocationSettings();
    } catch (_) {}
  }
}

/// Asks for location permission; a permission blocked for good opens the app's settings screen.
Future<void> requestLocationPermission() async {
  try {
    final perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
    } else {
      await Geolocator.requestPermission();
    }
  } catch (_) {}
}
