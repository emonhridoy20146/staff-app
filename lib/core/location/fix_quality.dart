/// FR-M-143 (plan B, GPS audit 2026-12-13): how good a location fix is, and whether it was taken at the customer's
/// pin. Pure rules, no Flutter: the screens show the grade in words with its colour and icon, never colour alone,
/// and a poor or missing fix never blocks a save (owner rule).
library;

/// FR-M-141 (M3, ADR-M64): the accuracy of a point that had none. The contract requires an accuracy, so it is sent
/// as this rough value (kept for the live map only, never "perfect" 0.0); the same value as the native side
/// (`PointBuffer.UNKNOWN_ACCURACY_M`). It is a marker, not a measurement: it is never shown as "±1 000 m".
const unknownAccuracyM = 1000.0;

/// Up to this many metres a fix is good: inside a typical shop front.
const goodFixM = 50.0;

/// Up to this many metres a fix is weak (indoors, a cheap GPS); above it, poor.
const weakFixM = 150.0;

/// How good a fix is. [unknown]: the phone gave no accuracy (or the [unknownAccuracyM] marker).
enum FixGrade { good, weak, poor, unknown }

/// True when [accuracyM] is not a real measurement: missing, not a number, zero or less (Android reports 0.0 when it
/// has none) or the [unknownAccuracyM] marker.
bool isUnknownAccuracy(double? accuracyM) =>
    accuracyM == null || !accuracyM.isFinite || accuracyM <= 0 || accuracyM == unknownAccuracyM;

/// The accuracy as a real number of metres, or null when it is unknown ([isUnknownAccuracy]).
double? knownAccuracyM(double? accuracyM) => isUnknownAccuracy(accuracyM) ? null : accuracyM;

/// good ≤ 50 m, weak ≤ 150 m, poor > 150 m, otherwise unknown.
FixGrade fixGradeOf(double? accuracyM) {
  final a = knownAccuracyM(accuracyM);
  if (a == null) return FixGrade.unknown;
  if (a <= goodFixM) return FixGrade.good;
  if (a <= weakFixM) return FixGrade.weak;
  return FixGrade.poor;
}

/// Orders accuracies best first: a known one beats an unknown one, a smaller one beats a larger one. True when [a]
/// is strictly better than [b].
bool betterAccuracy(double? a, double? b) {
  final ka = knownAccuracyM(a);
  final kb = knownAccuracyM(b);
  if (ka == null) return false;
  if (kb == null) return true;
  return ka < kb;
}

/// The contract's `pinCheck` (1.96.0, FR-VIS-008): the one answer to "recorded at the customer's pin?".
enum PinCheck {
  noLocation('no_location'),
  noPin('no_pin'),
  near('near'),
  far('far'),
  uncertain('uncertain');

  const PinCheck(this.wire);
  final String wire;

  /// The value the server sent; null for none or an unknown value (a newer server).
  static PinCheck? fromWire(Object? v) {
    for (final p in values) {
      if (p.wire == v) return p;
    }
    return null;
  }
}

/// The phone's own answer before the server's: [PinCheck.near] only when even the far edge of the fix is inside
/// ([distanceM] + accuracy ≤ [radiusM]), [PinCheck.far] only when even the near edge is outside ([distanceM] −
/// accuracy > [radiusM]), otherwise [PinCheck.uncertain]; an unknown accuracy is always uncertain. [hasFix] false
/// → no_location; no [distanceM] (the customer has no pin) → no_pin. Used to say it, never to block.
PinCheck pinCheckOf({required bool hasFix, required int? distanceM, required double? accuracyM, required int radiusM}) {
  if (!hasFix) return PinCheck.noLocation;
  if (distanceM == null) return PinCheck.noPin;
  final a = knownAccuracyM(accuracyM);
  if (a == null) return PinCheck.uncertain;
  if (distanceM - a > radiusM) return PinCheck.far;
  if (distanceM + a <= radiusM) return PinCheck.near;
  return PinCheck.uncertain;
}
