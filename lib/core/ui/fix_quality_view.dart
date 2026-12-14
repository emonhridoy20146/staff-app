import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../location/fix_quality.dart';
import '../location/geofence.dart';
import '../location/location_engine.dart';
import '../settings/ui_prefs.dart';
import '../theme/status_colors.dart';
import '../theme/tokens.dart';
import 'common.dart';

/// FR-M-143: how a fix is shown wherever one is used: the grade in words with its ±m, its colour and its icon
/// (never colour alone). An unknown accuracy (none, or the 1 000 m marker) says "accuracy unknown", never "±1 000 m".
/// Nothing here holds a save back: a poor or missing fix is shown, and the record is saved as before.

/// "Location accurate ±12 m", "Location rough ±90 m", "Location poor ±1.5 km" or "Accuracy unknown".
String fixQualityText(AppLocalizations l, Fmt f, GeoFix fix) {
  final a = fix.knownAccuracy;
  final m = a == null ? '' : f.distance(a.round());
  return switch (fix.grade) {
    FixGrade.good => l.fixGood(m),
    FixGrade.weak => l.fixWeak(m),
    FixGrade.poor => l.fixPoor(m),
    FixGrade.unknown => l.fixAccuracyUnknown,
  };
}

BannerTone fixQualityTone(FixGrade g) => g == FixGrade.good ? BannerTone.success : BannerTone.warning;

IconData fixQualityIcon(FixGrade g) => switch (g) {
      FixGrade.good => Icons.gps_fixed_rounded,
      FixGrade.weak => Icons.gps_not_fixed_rounded,
      FixGrade.poor => Icons.location_searching_rounded,
      FixGrade.unknown => Icons.not_listed_location_rounded,
    };

/// The words of a [PinCheck] (the server's `pinCheck`, or the phone's own before it is synced).
String pinCheckLabel(AppLocalizations l, PinCheck p) => switch (p) {
      PinCheck.near => l.pinCheckNear,
      PinCheck.far => l.pinCheckFar,
      PinCheck.uncertain => l.pinCheckUncertain,
      PinCheck.noPin => l.pinCheckNoPin,
      PinCheck.noLocation => l.pinCheckNoLocation,
    };

/// The banner of a screen that records with a [fix] (collect, visit): the grade and, when the customer has a pin,
/// whether the fix is at it (near / far / uncertain, accuracy-aware). A poor or unknown fix adds "you can still
/// save". The caller shows "finding…", "no location" and "off duty" itself.
class FixBanner extends ConsumerWidget {
  const FixBanner({super.key, required this.fix, this.pinLat, this.pinLng, this.radiusM});
  final GeoFix fix;
  final double? pinLat;
  final double? pinLng;
  final int? radiusM;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final grade = fix.grade;
    final quality = fixQualityText(l, f, fix);
    if (fix.mock) {
      return InfoBanner(key: const Key('fix-banner-mock'), icon: Icons.gpp_maybe_rounded, text: '${l.collectGpsMock} · $quality', tone: BannerTone.danger);
    }
    final check = radiusM == null ? PinCheck.noPin : pinCheckFor(fix: fix, pinLat: pinLat, pinLng: pinLng, radiusM: radiusM!);
    final d = check == PinCheck.noPin ? null : distanceMeters(fix.lat, fix.lng, pinLat!, pinLng!);
    final rough = grade == FixGrade.poor || grade == FixGrade.unknown;
    final parts = <String>[
      if (check == PinCheck.far) l.visitFar(f.distance(d!)),
      quality,
      if (check == PinCheck.near) l.pinCheckNear,
      if (check == PinCheck.uncertain) l.pinUncertainNear(f.distance(d!)),
      if (rough) l.fixStillSaves,
    ];
    return InfoBanner(
      key: Key('fix-banner-${grade.name}'),
      icon: check == PinCheck.far ? Icons.wrong_location_rounded : fixQualityIcon(grade),
      text: parts.join(' · '),
      tone: check == PinCheck.far || check == PinCheck.uncertain ? BannerTone.warning : fixQualityTone(grade),
    );
  }
}

/// One small line for sheets and forms (promise): "finding location…", "no location" or the fix's grade, with its
/// icon and colour. [fix] null = no fix to wait for.
class FixQualityLine extends ConsumerWidget {
  const FixQualityLine({super.key, required this.fix});
  final Future<GeoFix?>? fix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    return FutureBuilder<GeoFix?>(
      future: fix,
      builder: (context, snap) {
        final (IconData icon, String text, Color color, String key) = switch (snap) {
          _ when snap.connectionState != ConnectionState.done => (Icons.my_location_rounded, l.collectGpsSearching, cs.onSurfaceVariant, 'searching'),
          AsyncSnapshot(data: null) => (Icons.location_disabled_rounded, l.pinCheckNoLocation, sem.warning.fg, 'none'),
          AsyncSnapshot(data: final GeoFix g) when g.mock => (Icons.gpp_maybe_rounded, '${l.collectGpsMock} · ${fixQualityText(l, f, g)}', sem.danger.fg, 'mock'),
          AsyncSnapshot(data: final GeoFix g) => (
              fixQualityIcon(g.grade),
              fixQualityText(l, f, g),
              g.grade == FixGrade.good ? sem.success.fg : sem.warning.fg,
              g.grade.name,
            ),
        };
        return Row(key: Key('fix-line-$key'), children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: Space.s8),
          Expanded(child: Text(text, style: t.bodyMedium!.copyWith(color: color, fontWeight: FontWeight.w600))),
        ]);
      },
    );
  }
}

/// "Saved · Location accurate ±12 m" for a snack after a save that took [fix]; the plain [saved] text without one.
String savedWithFix(AppLocalizations l, Fmt f, String saved, GeoFix? fix) => fix == null ? saved : '$saved · ${fixQualityText(l, f, fix)}';
