import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/status_colors.dart';
import '../theme/tokens.dart';
import 'action_location.dart';
import 'gps_status.dart';

/// What must still be done before the app (and duty) can be used (FR-M-090). Duty needs location permission
/// "Allow all the time" (so the native service keeps sending while the screen is off or the app is closed), precise
/// location (FR-M-144: with "approximate" every point is off by up to a few kilometres, so pins and distances are
/// useless) and the location switch on.
enum LocationGateStep { permission, precise, always, gps }

/// The phone's location state as the gate sees it; null = unknown (no platform channel, e.g. tests): unknown
/// never blocks. [precise] false = the user allowed only approximate location (Android 12+).
typedef LocationGateProbe = ({LocationPermission? permission, bool? gpsOn, bool? precise});

/// Pure rule (unit-tested): the steps still missing, in the order the staff member does them.
List<LocationGateStep> missingGateSteps(LocationGateProbe p) => [
      if (p.permission == LocationPermission.denied ||
          p.permission == LocationPermission.deniedForever ||
          p.permission == LocationPermission.unableToDetermine)
        LocationGateStep.permission,
      if (p.precise == false) LocationGateStep.precise,
      if (p.permission != null && p.permission != LocationPermission.always) LocationGateStep.always,
      if (p.gpsOn == false) LocationGateStep.gps,
    ];

/// Reads permission and the location switch; tests override it.
final locationGateProbeProvider = Provider<Future<LocationGateProbe> Function()>((ref) => () async {
      LocationPermission? perm;
      bool? gps;
      bool? precise;
      try {
        perm = await Geolocator.checkPermission();
      } catch (_) {}
      try {
        gps = await Geolocator.isLocationServiceEnabled();
      } catch (_) {}
      // Only asked once some location is allowed; with none, step 1 comes first anyway.
      if (perm == LocationPermission.whileInUse || perm == LocationPermission.always) {
        try {
          precise = await Geolocator.getLocationAccuracy() == LocationAccuracyStatus.precise;
        } catch (_) {}
      }
      return (permission: perm, gpsOn: gps, precise: precise);
    });

/// Blocks the entire app until location permission is "Allow all the time" and GPS is on (FR-M-090), with guided
/// steps: each step says what to press, and the gate opens by itself once everything is done. Shown over the app
/// shell once the user is signed in. It only reads the phone's settings; it never takes a location itself.
///
/// Owner decision 2026-11-30: it blocks **only while on duty** ([onDuty]: on duty or on a break). Off duty the app
/// is never blocked (CLAUDE.md §2.6: no location is needed off duty); after work-in the gate appears at once if a
/// step is missing.
class LocationGateScreen extends ConsumerStatefulWidget {
  const LocationGateScreen({super.key, required this.onDuty, required this.child});
  final bool onDuty;
  final Widget child;

  @override
  ConsumerState<LocationGateScreen> createState() => _LocationGateScreenState();
}

class _LocationGateScreenState extends ConsumerState<LocationGateScreen> with WidgetsBindingObserver {
  List<LocationGateStep> _missing = const [];
  bool _checking = false;
  int _alwaysTries = 0;
  int _preciseTries = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void didUpdateWidget(LocationGateScreen old) {
    super.didUpdateWidget(old);
    // Work-in: check again now, so a step changed while off duty is seen at once.
    if (widget.onDuty && !old.onDuty) _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (_checking) return;
    _checking = true;
    try {
      final missing = missingGateSteps(await ref.read(locationGateProbeProvider)());
      if (mounted) setState(() => _missing = missing);
    } catch (_) {
    } finally {
      _checking = false;
    }
  }

  Future<void> _allowLocation() async {
    await requestLocationPermission();
    await _check();
  }

  /// Android 11+ shows "Allow all the time" only on the app's permission screen: the first tap asks Android (which
  /// opens that screen or a dialog), later taps open the app's settings directly.
  Future<void> _allowAlways() async {
    _alwaysTries++;
    try {
      final r = _alwaysTries == 1 ? await Geolocator.requestPermission() : null;
      if (r != LocationPermission.always) await Geolocator.openAppSettings();
    } catch (_) {}
    await _check();
  }

  /// FR-M-144: Android 12+ offers "precise" again when the app asks while only "approximate" is allowed; when it
  /// does not (asked before, or "Don't ask again"), the app's settings open, where the guide says what to switch on.
  Future<void> _allowPrecise() async {
    _preciseTries++;
    try {
      if (_preciseTries == 1) await Geolocator.requestPermission();
      final now = await Geolocator.getLocationAccuracy();
      if (now != LocationAccuracyStatus.precise) await Geolocator.openAppSettings();
    } catch (_) {}
    await _check();
  }

  Future<void> _turnOnGps() async {
    await turnOnGps();
    await _check();
  }

  @override
  Widget build(BuildContext context) {
    // The location switch is followed live, so turning GPS on opens the gate without a tap.
    ref.listen(gpsEnabledProvider, (_, _) => _check());
    if (!widget.onDuty || _missing.isEmpty) return widget.child;

    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final next = _missing.first;
    return Scaffold(
      key: const Key('location-gate'),
      backgroundColor: cs.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.s24),
          children: [
            const SizedBox(height: Space.s16),
            Icon(Icons.location_off_rounded, size: 64, color: cs.error),
            const SizedBox(height: Space.s16),
            Text(l.locationGateDutyTitle, style: t.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: Space.s8),
            Text(l.locationGateDutyBody, style: t.bodyLarge!.copyWith(color: cs.onSurfaceVariant), textAlign: TextAlign.center),
            const SizedBox(height: Space.s24),
            _GateStepTile(
              key: const Key('gate-step-permission'),
              title: l.locationGateStepPermission,
              hint: l.locationGateStepPermissionHint,
              done: !_missing.contains(LocationGateStep.permission),
              action: next == LocationGateStep.permission ? (label: l.locationGatePermission, icon: Icons.location_on_rounded, onPressed: _allowLocation) : null,
            ),
            // FR-M-144: shown only while approximate location is all that is allowed, so the numbered steps stay as
            // the staff know them.
            if (_missing.contains(LocationGateStep.precise))
              _GateStepTile(
                key: const Key('gate-step-precise'),
                title: l.locationGateStepPrecise,
                hint: l.locationGateStepPreciseHint,
                done: false,
                action: next == LocationGateStep.precise ? (label: l.locationGateAllowPrecise, icon: Icons.my_location_rounded, onPressed: _allowPrecise) : null,
              ),
            _GateStepTile(
              key: const Key('gate-step-always'),
              title: l.locationGateStepAlways,
              hint: l.locationGateStepAlwaysHint,
              done: !_missing.contains(LocationGateStep.always),
              action: next == LocationGateStep.always ? (label: l.locationGateAllowAlways, icon: Icons.share_location_rounded, onPressed: _allowAlways) : null,
            ),
            _GateStepTile(
              key: const Key('gate-step-gps'),
              title: l.locationGateStepGps,
              hint: l.locationGateStepGpsHint,
              done: !_missing.contains(LocationGateStep.gps),
              // GPS can be turned on at any time, also before the permission steps.
              action: _missing.contains(LocationGateStep.gps) ? (label: l.gpsTurnOn, icon: Icons.gps_fixed_rounded, onPressed: _turnOnGps) : null,
            ),
            const SizedBox(height: Space.s16),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _check,
                label: Text(l.locationGateRetry),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GateStepTile extends StatelessWidget {
  const _GateStepTile({super.key, required this.title, required this.hint, required this.done, this.action});
  final String title;
  final String hint;
  final bool done;
  final ({String label, IconData icon, Future<void> Function() onPressed})? action;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    final a = action;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s12),
      child: Container(
        padding: const EdgeInsets.all(Space.s16),
        decoration: BoxDecoration(color: done ? sem.success.bg : cs.surfaceContainer, borderRadius: Radii.brLg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MergeSemantics(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                label: done ? l.locationGateStepDone : l.locationGateStepTodo,
                child: ExcludeSemantics(
                  child: Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: done ? sem.success.fg : cs.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: Space.s12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: t.titleMedium),
                  if (!done) ...[
                    const SizedBox(height: Space.s4),
                    Text(hint, style: t.bodyLarge!.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ]),
              ),
            ]),
          ),
          if (!done && a != null) ...[
            const SizedBox(height: Space.s12),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              icon: Icon(a.icon),
              onPressed: a.onPressed,
              label: Text(a.label),
            ),
          ],
        ]),
      ),
    );
  }
}
