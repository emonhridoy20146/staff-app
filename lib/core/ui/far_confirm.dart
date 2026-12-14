import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../location/fix_quality.dart';
import '../location/location_engine.dart';
import '../settings/ui_prefs.dart';

/// Asks the user to confirm work that is being recorded far from the
/// customer's pin (FR-M-043). It never blocks: "record anyway" saves it, and
/// the office sees the distance. Returns true to go on.
///
/// FR-M-143: asked in the same cases as before. When the fix is too rough to be sure it is far ([uncertain]), the
/// same words say "about" the distance with the fix's [accuracy] (null = unknown accuracy, never "±1 000 m").
Future<bool> confirmFarFromPin(BuildContext context, {required String distance, bool uncertain = false, String? accuracy}) async {
  final l = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      icon: const Icon(Icons.wrong_location_rounded),
      title: Text(l.farTitle),
      content: Text(!uncertain ? l.farBody(distance) : (accuracy == null ? l.farBodyUnknown(distance) : l.farBodyRough(distance, accuracy))),
      actions: [
        TextButton(onPressed: () => Navigator.of(d).pop(false), child: Text(l.actionBack)),
        FilledButton(onPressed: () => Navigator.of(d).pop(true), child: Text(l.farConfirm)),
      ],
    ),
  );
  return ok == true;
}

/// [confirmFarFromPin] for a [fix] that is [distanceM] from the pin (from [farFromPinM]): "about … ±m" when the fix
/// cannot say for sure that it is outside [radiusM] (FR-M-143).
Future<bool> confirmFarFromPinFor(BuildContext context, Fmt f, {required GeoFix fix, required int distanceM, required int radiusM}) {
  final uncertain = pinCheckOf(hasFix: true, distanceM: distanceM, accuracyM: fix.accuracyM, radiusM: radiusM) == PinCheck.uncertain;
  final a = fix.knownAccuracy;
  return confirmFarFromPin(context, distance: f.distance(distanceM), uncertain: uncertain, accuracy: a == null ? null : f.distance(a.round()));
}
