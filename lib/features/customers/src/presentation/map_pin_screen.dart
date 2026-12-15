import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/feature/feature_manifest.dart';
import '../../../../core/location/location_engine.dart';
import '../../../../core/map/app_map.dart';
import '../../../../core/map/map_defaults.dart';
import '../../../../core/media/media.dart';
import '../../../../core/providers.dart';
import '../../../../core/settings/ui_prefs.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/ui/busy.dart';
import '../../../../core/ui/common.dart';
import '../../../../core/ui/fix_quality_view.dart';
import '../../../../l10n/app_localizations.dart';
import '../customer_providers.dart';
import '../domain/customer.dart';
import '../domain/map_pin.dart';
import '../pin_address.dart';
import '../pin_correction.dart';

/// Set or move a customer's pin (FR-CUS-008, FR-CUS-011), ride-app style:
/// the pin stays in the middle and the map moves under it. Starts at the
/// customer's pin, else at the phone's position, else at the app's default
/// (Galachipa). Map places show as landmarks. Works offline (the pin is
/// saved and sent later); only the map tiles need the network.
class MapPinScreen extends ConsumerStatefulWidget {
  const MapPinScreen({super.key, required this.customerId});
  final String customerId;
  @override
  ConsumerState<MapPinScreen> createState() => _MapPinScreenState();
}

class _MapPinScreenState extends ConsumerState<MapPinScreen> {
  final _map = MapController();
  final _note = TextEditingController();
  LatLng? _start;

  /// Where the pin points. A notifier, not state (FR-M-142): the map moving under the pin rebuilds only the
  /// panel and the send button, not the map with its layers on every frame.
  final _point = ValueNotifier<LatLng?>(null);
  bool _ready = false;
  bool _moving = false;
  bool _touched = false;
  bool _locating = true;
  GeoFix? _phone;
  Uint8List? _photo;
  bool _busy = false;

  /// FR-M-161: the point whose address is asked for, once the pin has stood still for a moment (the server allows 30
  /// lookups a minute, so a drag never asks for every frame).
  final _addressAt = ValueNotifier<({double lat, double lng})?>(null);
  Timer? _addressWait;

  void _pinMoved() {
    _addressWait?.cancel();
    final p = _point.value ?? _start;
    if (p == null) return;
    _addressWait = Timer(const Duration(milliseconds: 800), () {
      if (mounted) _addressAt.value = roundedPoint(p.latitude, p.longitude);
    });
  }

  @override
  void initState() {
    super.initState();
    _point.addListener(_pinMoved);
    unawaited(_locate());
  }

  @override
  void dispose() {
    _addressWait?.cancel();
    _point.removeListener(_pinMoved);
    _note.dispose();
    _point.dispose();
    _addressAt.dispose();
    super.dispose();
  }

  /// Fresh fix of the phone. Brings the map there when asked (my-location
  /// button), or on first open for a customer without a pin until the staff
  /// has moved the map themself.
  Future<void> _locate({bool bringHere = false}) async {
    setState(() => _locating = true);
    final fix = await ref.read(locationEngineProvider).currentFix();
    if (!mounted) return;
    setState(() {
      _phone = fix ?? _phone;
      _locating = false;
    });
    _jumpToPhone(always: bringHere);
  }

  void _jumpToPhone({bool always = false}) {
    final fix = _phone;
    final c = ref.read(customerProvider(widget.customerId)).value;
    if (fix != null && _ready && (always || (!_touched && c != null && !c.hasPin))) _go(LatLng(fix.lat, fix.lng));
  }

  void _go(LatLng p, {double? zoom}) {
    _map.move(p, zoom ?? (_map.camera.zoom < 17 ? 18 : _map.camera.zoom));
    _point.value = p;
  }

  Future<void> _takePhoto() async {
    final bytes = await ref.read(photoCapturerProvider).capture(context);
    if (bytes != null) setState(() => _photo = bytes);
  }

  Future<void> _typeCoords() async {
    final p = await showDialog<({double lat, double lng})>(context: context, builder: (_) => const _CoordsDialog());
    if (p != null && mounted) {
      _touched = true;
      _go(LatLng(p.lat, p.lng), zoom: 18);
    }
  }

  void _onEvent(MapEvent e) {
    final moving = switch (e) {
      MapEventMoveStart() || MapEventFlingAnimationStart() || MapEventDoubleTapZoomStart() => true,
      MapEventMoveEnd() || MapEventFlingAnimationEnd() || MapEventFlingAnimationNotStarted() || MapEventDoubleTapZoomEnd() => false,
      _ => _moving,
    };
    if (moving != _moving) setState(() => _moving = moving);
  }

  Future<void> _send(Customer c, LatLng p, MapPinCheck check) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    await ref.read(pinCorrectionServiceProvider).record(customer: c, lat: p.latitude, lng: p.longitude, phone: _phone, photo: _photo, note: _note.text);
    if (!mounted) return;
    showAppSnack(context, check.appliesAtOnce ? l.pinSentApplied : l.pinSent);
    // Opened from a link (nothing under it): show the customer instead.
    context.canPop() ? context.pop() : context.go('/customers/${c.id}');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = ref.watch(fmtProvider);
    final lang = Localizations.localeOf(context).languageCode;
    final policy = ref.watch(staffPinApprovalProvider);
    final approver = ref.watch(canApprovePinsProvider);
    final c = ref.watch(customerProvider(widget.customerId)).value;
    if (c == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final old = c.hasPin ? LatLng(c.row.lat!, c.row.lng!) : null;
    final start = _start ??= old ?? (_phone != null ? LatLng(_phone!.lat, _phone!.lng) : null) ?? defaultMapCenter;
    // FR-M-161: the starting point gets its address too, without waiting for the pin to move.
    if (_addressAt.value == null && _addressWait == null) WidgetsBinding.instance.addPostFrameCallback((_) => _pinMoved());
    MapPinCheck checkAt(LatLng p) => checkMapPin(lat: p.latitude, lng: p.longitude, phone: _phone, customerHasUsablePin: c.pinUsable, policy: policy, canApprove: approver);

    return Scaffold(
      appBar: AppBar(
        title: Text(c.hasPin ? l.actionCorrectLocation : l.actionSetLocation),
        actions: [IconButton(tooltip: l.pinTypeCoords, onPressed: _typeCoords, icon: const Icon(Icons.edit_location_alt_rounded))],
      ),
      body: LayoutBuilder(
        builder: (context, box) => Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Semantics(
                    label: l.pinMapLabel,
                    child: AppMap(
                      mapController: _map,
                      initialCenter: start,
                      initialZoom: old != null || _phone != null ? 18 : defaultMapZoom,
                      onMapReady: () {
                        _ready = true;
                        _jumpToPhone();
                      },
                      onMapEvent: _onEvent,
                      onPositionChanged: (camera, gesture) {
                        if (gesture) _touched = true;
                        _point.value = camera.center;
                      },
                      onTap: (_, at) {
                        _touched = true;
                        _go(at, zoom: _map.camera.zoom);
                      },
                      children: [
                        // Landmarks of other features (map places) help find the spot; reference only, so a tap still moves the pin.
                        for (final x in ref.watch(mapLayersProvider)) x.layer(context, ref, MapLayerMode.reference),
                        MarkerLayer(
                          markers: [
                            if (old != null) Marker(point: old, width: 24, height: 24, child: const _OldPin()),
                            if (_phone != null) Marker(point: LatLng(_phone!.lat, _phone!.lng), width: 28, height: 28, child: const _PhoneDot()),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // The pin itself: fixed in the middle, its tip on the map centre.
                  IgnorePointer(
                    child: Center(child: _CentrePin(lifted: _moving)),
                  ),
                  Positioned(
                    right: Space.screen,
                    bottom: Space.screen,
                    child: FloatingActionButton.small(
                      heroTag: 'pin-my-location',
                      tooltip: l.mapMyLocation,
                      onPressed: _locating ? null : () => _locate(bringHere: true),
                      child: _locating ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location_rounded),
                    ),
                  ),
                ],
              ),
            ),
            ValueListenableBuilder<LatLng?>(
              valueListenable: _point,
              builder: (context, at, _) {
                final p = at ?? start;
                final check = checkAt(p);
                final movedM = old == null ? null : distanceMeters(old.latitude, old.longitude, p.latitude, p.longitude);
                return ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: box.maxHeight * 0.45),
                  child: Material(
                    color: cs.surface,
                    elevation: 4,
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(Space.screen, Space.s12, Space.screen, Space.s8),
                      children: [
                        Text(c.nameOf(lang), style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: Space.s4),
                        Text(l.pinIntro, style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
                        const SizedBox(height: Space.s8),
                        Semantics(
                          liveRegion: true,
                          label: '${l.pinAt} ${formatCoords(p.latitude, p.longitude)}',
                          excludeSemantics: true,
                          child: Row(
                            children: [
                              Icon(Icons.location_on_rounded, size: 20, color: cs.primary),
                              const SizedBox(width: Space.s8),
                              Text(formatCoords(p.latitude, p.longitude), style: t.bodyMedium!.copyWith(fontFamily: AppTheme.monoFamily)),
                            ],
                          ),
                        ),
                        if (movedM != null) Text(l.pinDistanceFromOld(f.distance(movedM)), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                        Text(
                          _locating && _phone == null
                              ? l.collectGpsSearching
                              : check.phoneDistanceM == null
                              ? l.pinPhoneUnknown
                              // FR-M-143: with the phone fix's grade and ±m (never "±1 000 m" for an unknown accuracy).
                              : '${check.farFromPhone ? l.pinPhoneFar(f.distance(check.phoneDistanceM!)) : l.pinPhoneDistance(f.distance(check.phoneDistanceM!))} · ${fixQualityText(l, f, _phone!)}',
                          style: t.bodySmall!.copyWith(color: check.farFromPhone ? context.semanticColors.warning.fg : cs.onSurfaceVariant),
                        ),
                        // FR-M-161: the address the server suggests for this point (a suggestion; nothing is stored).
                        ValueListenableBuilder(
                          valueListenable: _addressAt,
                          builder: (context, at, _) {
                            if (at == null) return const SizedBox.shrink();
                            final line = ref.watch(pinAddressProvider((lat: at.lat, lng: at.lng, lang: lang))).value;
                            if (line == null) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: Space.s4),
                              child: Row(key: const Key('pin-address'), crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Icon(Icons.place_outlined, size: 18, color: cs.onSurfaceVariant),
                                const SizedBox(width: Space.s4),
                                Expanded(child: Text(l.pinAddressSuggestion(line), style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant))),
                              ]),
                            );
                          },
                        ),
                        const SizedBox(height: Space.s8),
                        if (check.outside)
                          InfoBanner(icon: Icons.wrong_location_rounded, tone: BannerTone.danger, text: l.pinOutside)
                        else if (check.phoneMock)
                          InfoBanner(icon: Icons.gpp_maybe_rounded, tone: BannerTone.warning, text: l.pinPhoneMock)
                        else
                          InfoBanner(
                            icon: check.appliesAtOnce ? Icons.bolt_rounded : Icons.verified_user_rounded,
                            tone: check.appliesAtOnce ? BannerTone.success : BannerTone.info,
                            text: !check.appliesAtOnce ? l.pinNeedsManager : (approver ? l.pinWillApplyApprover : l.pinWillApply),
                          ),
                        const SizedBox(height: Space.s8),
                        Row(
                          children: [
                            if (_photo != null) ...[
                              ClipRRect(
                                borderRadius: Radii.brMd,
                                child: Image.memory(_photo!, width: 48, height: 48, fit: BoxFit.cover),
                              ),
                              const SizedBox(width: Space.s8),
                            ],
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _takePhoto,
                                icon: Icon(_photo == null ? Icons.photo_camera_rounded : Icons.refresh_rounded),
                                label: Text(_photo == null ? l.pinPhotoOptional : l.visitRetake, maxLines: 1, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.s8),
                        TextField(
                          controller: _note,
                          maxLines: 1,
                          maxLength: 500,
                          decoration: InputDecoration(hintText: l.pinNoteHint, labelText: l.actionNote, counterText: ''),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s16),
          child: ValueListenableBuilder<LatLng?>(
            valueListenable: _point,
            builder: (context, at, _) {
              final p = at ?? start;
              final check = checkAt(p);
              return FilledButton.icon(
                icon: Icon(check.appliesAtOnce ? Icons.add_location_alt_rounded : Icons.send_rounded),
                onPressed: !check.canSend || _busy ? null : () => _send(c, p, check),
                label: BusyLabel(busy: _busy, label: check.appliesAtOnce ? l.pinSubmitApply : l.pinSubmit),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Fixed centre pin; lifts while the map moves (its shadow dot stays on the
/// point, so the exact spot is always visible).
class _CentrePin extends StatelessWidget {
  const _CentrePin({required this.lifted});
  final bool lifted;
  static const _size = 48.0;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduce = MediaQuery.of(context).disableAnimations;
    return SizedBox(
      width: _size,
      height: _size * 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: lifted ? 10 : 6,
            height: lifted ? 10 : 6,
            decoration: BoxDecoration(
              color: cs.onSurface.withValues(alpha: lifted ? 0.25 : 0.45),
              shape: BoxShape.circle,
            ),
          ),
          AnimatedPositioned(
            duration: reduce ? Duration.zero : const Duration(milliseconds: 150),
            top: lifted ? -8 : 0,
            child: Icon(
              Icons.location_on_rounded,
              size: _size,
              color: cs.primary,
              shadows: [Shadow(blurRadius: 4, offset: const Offset(0, 2), color: cs.shadow.withValues(alpha: 0.25))],
            ),
          ),
        ],
      ),
    );
  }
}

/// The customer's pin as it is now, hollow, for comparison.
class _OldPin extends StatelessWidget {
  const _OldPin();
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.onSurfaceVariant.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: Border.all(color: cs.onSurfaceVariant, width: 2.5),
      ),
    );
  }
}

/// Where the phone is.
class _PhoneDot extends StatelessWidget {
  const _PhoneDot();
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(color: cs.secondary.withValues(alpha: 0.2), shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: cs.secondary,
          shape: BoxShape.circle,
          border: Border.all(color: cs.surface, width: 2),
        ),
      ),
    );
  }
}

/// Coordinates typed or pasted (e.g. a location the customer shared).
class _CoordsDialog extends StatefulWidget {
  const _CoordsDialog();
  @override
  State<_CoordsDialog> createState() => _CoordsDialogState();
}

class _CoordsDialogState extends State<_CoordsDialog> {
  final _text = TextEditingController();
  bool _error = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _go() {
    final p = parseCoords(_text.text);
    if (p == null) return setState(() => _error = true);
    Navigator.of(context).pop(p);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) setState(() => (_text.text = data!.text!, _error = false));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.pinTypeCoords),
      content: TextField(
        controller: _text,
        autofocus: true,
        keyboardType: TextInputType.text,
        onChanged: (_) => _error ? setState(() => _error = false) : null,
        onSubmitted: (_) => _go(),
        decoration: InputDecoration(
          hintText: '22.70123, 90.37011',
          helperText: l.pinTypeCoordsHelp,
          helperMaxLines: 2,
          errorText: _error ? l.pinTypeCoordsError : null,
          suffixIcon: IconButton(tooltip: MaterialLocalizations.of(context).pasteButtonLabel, onPressed: _paste, icon: const Icon(Icons.content_paste_rounded)),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        FilledButton(onPressed: _go, child: Text(l.pinGo)),
      ],
    );
  }
}
