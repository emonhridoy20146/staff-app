import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/feature/feature_manifest.dart';
import '../../../core/location/location_engine.dart';
import '../../../core/map/app_map.dart';
import '../../../core/map/clustering.dart';
import '../../../core/map/map_config_provider.dart';
import '../../../core/map/map_defaults.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/status_badge.dart';
import '../../../l10n/app_localizations.dart';
import '../../customers/customers.dart';

/// Map of my customers, pins tinted by status (FR-M-006). Tiles need the
/// network; pins and the preview card work offline.
class CustomerMapScreen extends ConsumerStatefulWidget {
  const CustomerMapScreen({super.key});
  @override
  ConsumerState<CustomerMapScreen> createState() => _CustomerMapScreenState();
}

/// Filters offered on the map / list (multi-select; none = everyone).
const mapFilterOptions = [CustomerFilter.dueToday, CustomerFilter.overdue, CustomerFilter.promisedToday, CustomerFilter.tagged, CustomerFilter.badSuggested];

/// Selected map filters; a customer shows when it matches any of them.
final mapFiltersProvider = StateProvider<Set<CustomerFilter>>((ref) => const {});

/// Map or list view (FR-M-024, owner request 2026-11-16).
final mapListModeProvider = StateProvider<bool>((ref) => false);

/// Customers after the map filters. Works offline: everything is local.
List<Customer> applyMapFilters(List<Customer> all, Set<CustomerFilter> filters, String today) =>
    filters.isEmpty ? all : all.where((c) => filters.any((f) => matchesFilter(c, f, today: today))).toList();

/// Nearest first; customers without a pin go last, then by name.
List<Customer> byDistance(List<Customer> list) => [...list]..sort((a, b) {
    final da = a.distanceM, db = b.distanceM;
    if (da != null && db != null) return da.compareTo(db);
    if (da != null) return -1;
    if (db != null) return 1;
    if (a.hasPin != b.hasPin) return a.hasPin ? -1 : 1;
    return a.row.nameBn.compareTo(b.row.nameBn);
  });

/// One customer's pin, worked out once per change of the customers, the filters or the day (FR-M-142): the map
/// no longer recomputes every status and re-sorts a thousand pins on each rebuild.
class CustomerPin {
  const CustomerPin({required this.customer, required this.point, required this.status, required this.rank});
  final Customer customer;
  final LatLng point;

  /// The pin's colour and icon: returned when every invoice was returned (FR-M-085), else the primary status.
  final AppStatus status;

  /// Drawing order: higher = more urgent = drawn later, on top.
  final int rank;
}

/// Urgency of a pin's status: the most urgent pins are drawn last so they sit on top.
const _pinRank = {AppStatus.current: 0, AppStatus.paid: 0, AppStatus.dueToday: 2, AppStatus.overdue: 3, AppStatus.promised: 4, AppStatus.tagged: 1};

/// The pins of [pinned], least urgent first. Each status is computed once, before the sort (not in the comparator);
/// the sort is stable, so equal ranks keep the customers' order.
List<CustomerPin> customerPins(List<Customer> pinned, String today) {
  final pins = [
    for (final c in pinned)
      if (c.hasPin)
        () {
          final st = c.primaryStatus(today);
          return CustomerPin(customer: c, point: LatLng(c.row.lat!, c.row.lng!), status: c.onlyReturned ? AppStatus.returned : st, rank: _pinRank[st] ?? 0);
        }(),
  ];
  final order = List<int>.generate(pins.length, (i) => i)..sort((a, b) {
      final r = pins[a].rank.compareTo(pins[b].rank);
      return r != 0 ? r : a.compareTo(b);
    });
  return [for (final i in order) pins[i]];
}

/// The map's pins after the filters, memoised: recomputed only when the customers, the filters or the day change.
final customerPinsProvider = Provider<List<CustomerPin>>((ref) {
  final today = ref.watch(todayProvider);
  final everyone = ref.watch(branchCustomersProvider).value ?? const <Customer>[];
  final filters = ref.watch(mapFiltersProvider);
  return customerPins(applyMapFilters(everyone, filters, today), today);
});

/// Below this zoom, pins that share a screen cell become one count bubble.
const customerClusterBelowZoom = 16.0;

class _CustomerMapScreenState extends ConsumerState<CustomerMapScreen> {
  final _map = MapController();
  String? _selected;

  /// A fresh GPS reading taken on this screen (owner 2026-12-03): the shared position is refreshed only every
  /// 15 minutes and starts from the phone's last known position, which can be far away; the my-location button
  /// and opening the map read the phone afresh, like the pin screen does.
  GeoFix? _fresh;
  bool _locating = false;
  bool _ready = false;
  bool _touched = false;

  /// Pin markers by customer id, rebuilt only when the pins or the selection change (FR-M-142).
  Map<String, Marker> _markers = const {};
  List<CustomerPin>? _markersOf;
  String? _markersSelected;

  Map<String, Marker> _markersFor(List<CustomerPin> pins) {
    if (identical(pins, _markersOf) && _markersSelected == _selected) return _markers;
    _markersOf = pins;
    _markersSelected = _selected;
    return _markers = {
      for (final p in pins)
        p.customer.id: Marker(
          key: ValueKey('pin-${p.customer.id}'),
          point: p.point,
          width: 48,
          height: 48,
          alignment: Alignment.topCenter,
          // FR-M-085: a customer whose every invoice was returned has a pin in the returned colour that does
          // not open; one with some returned invoices carries the returned mark on its pin.
          child: _Pin(
            status: p.status,
            selected: p.customer.id == _selected,
            returned: p.customer.hasReturned,
            onTap: p.customer.onlyReturned ? null : () => setState(() => _selected = p.customer.id),
          ),
        ),
    };
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
  }

  Future<void> _locate({bool bringHere = false}) async {
    if (_locating) return;
    setState(() => _locating = true);
    final engine = ref.read(locationEngineProvider);
    final fix = await engine.currentFix();
    if (!mounted) return;
    setState(() {
      _fresh = fix ?? _fresh;
      _locating = false;
    });
    final here = _fresh;
    if (here != null && _ready && (bringHere || !_touched)) {
      _map.move(LatLng(here.lat, here.lng), bringHere ? (_map.camera.zoom < 16 ? 16 : _map.camera.zoom) : 15);
    } else if (fix == null && bringHere) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(engine.lastFailureReason == 'location_off' ? AppLocalizations.of(context).gpsStatusOff : AppLocalizations.of(context).mapListNoFix)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final today = ref.watch(todayProvider);
    final everyone = ref.watch(branchCustomersProvider).value ?? const <Customer>[];
    final filters = ref.watch(mapFiltersProvider);
    final listMode = ref.watch(mapListModeProvider);
    final all = applyMapFilters(everyone, filters, today);
    final pins = ref.watch(customerPinsProvider);
    final unpinned = everyone.where((c) => !c.hasPin).toList();
    final access = ref.watch(accessProvider);
    final canPropose = access.can(Perm.customerLocationPropose);
    // The reading taken here wins: the shared one may be the phone's old last known position (owner 2026-12-03).
    final fix = _fresh ?? ref.watch(currentFixProvider).value;
    final maxZoom = ref.watch(activeMapSourceProvider).maxZoom.toDouble();
    final selected = pins.where((p) => p.customer.id == _selected && !p.customer.onlyReturned).firstOrNull?.customer;
    // Layers of other features (map places, FR-PLC-001), each behind its flag and permission.
    final layers = ref.watch(mapLayersProvider);
    final longPress = layers.where((x) => x.onLongPress != null).firstOrNull;

    // My position, else the middle of my pins, else the app's default (Galachipa, a wider view).
    var center = defaultMapCenter;
    var zoom = defaultMapZoom;
    if (fix != null) {
      center = LatLng(fix.lat, fix.lng);
      zoom = 14;
    } else if (pins.isNotEmpty) {
      center = LatLng(pins.map((p) => p.point.latitude).reduce((a, b) => a + b) / pins.length, pins.map((p) => p.point.longitude).reduce((a, b) => a + b) / pins.length);
      zoom = 14;
    }

    final controls = _Controls(
      everyone: everyone,
      shown: listMode ? all.length : pins.length,
      listMode: listMode,
      noPin: unpinned.isNotEmpty && canPropose && !listMode ? _NoPinChip(count: unpinned.length, onTap: () => _showUnpinned(context, unpinned)) : null,
    );

    if (listMode) {
      final list = byDistance(all);
      return Scaffold(
        backgroundColor: cs.surfaceContainerLowest,
        body: SafeArea(
          child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(Space.screen, Space.screen, Space.screen, Space.s8), child: controls),
            if (fix == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s8),
                child: Text(l.mapListNoFix, style: Theme.of(context).textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
              ),
            Expanded(
              child: list.isEmpty
                  ? Center(child: Padding(padding: const EdgeInsets.all(Space.s24), child: Text(l.mapListEmpty, textAlign: TextAlign.center)))
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: Space.s24),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, indent: Space.screen, endIndent: Space.screen),
                      itemBuilder: (_, i) => CustomerTile(customer: list[i], onTap: () => context.push('/customers/${list[i].id}')),
                    ),
            ),
          ]),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          AppMap(
            mapController: _map,
            initialCenter: center,
            initialZoom: zoom,
            interactionOptions: const InteractionOptions(),
            onMapReady: () => _ready = true,
            onPositionChanged: (_, gesture) {
              if (gesture) _touched = true;
            },
            onTap: (_, _) => setState(() => _selected = null),
            onLongPress: longPress == null ? null : (_, p) => longPress.onLongPress!(context, ref, p.latitude, p.longitude),
            attributionPadding: EdgeInsets.only(bottom: selected == null ? 0 : 196 + Space.screen),
            children: [
              for (final x in layers) x.layer(context, ref, MapLayerMode.interactive),
              Builder(builder: (context) {
                final camera = MapCamera.of(context);
                final markers = _markersFor(pins);
                // Zoomed out, pins sharing a screen cell are one count bubble that zooms in when tapped (FR-M-142).
                final clusters = camera.zoom >= customerClusterBelowZoom || pins.length < 2
                    ? null
                    : gridCluster<CustomerPin>(pins, pointOf: (p) => p.point, project: (p) => camera.projectAtZoom(p), cellPx: 56);
                return MarkerLayer(
                  markers: [
                    if (clusters == null)
                      for (final p in pins) markers[p.customer.id]!
                    else ...[
                      for (final c in clusters)
                        if (!c.single)
                          Marker(
                            point: c.center,
                            width: 48,
                            height: 48,
                            child: _ClusterBubble(
                              count: c.items.length,
                              onTap: () => _map.move(c.center, math.min(camera.zoom + 2, maxZoom)),
                            ),
                          ),
                      // Single pins on top, the most urgent last (the order of [pins]).
                      for (final c in clusters)
                        if (c.single) markers[c.items.first.customer.id]!,
                    ],
                    if (fix != null) Marker(point: LatLng(fix.lat, fix.lng), width: 28, height: 28, child: const _MeDot()),
                  ],
                );
              }),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Space.screen),
              child: controls,
            ),
          ),
          if (pins.isEmpty)
            Center(
              child: Card(
                child: Padding(padding: const EdgeInsets.all(Space.s16), child: Text(filters.isEmpty ? l.mapNoPins : l.mapListEmpty)),
              ),
            ),
          Positioned(
            right: Space.screen,
            bottom: (selected == null ? 0 : 196) + Space.screen,
            child: FloatingActionButton.small(
              heroTag: 'my-location',
              tooltip: l.mapMyLocation,
              onPressed: _locating ? null : () => _locate(bringHere: true),
              child: _locating ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location_rounded),
            ),
          ),
          if (selected != null)
            Positioned(
              left: Space.screen,
              right: Space.screen,
              bottom: Space.screen,
              child: _Preview(customer: selected),
            ),
        ],
      ),
    );
  }
}

/// Top controls shared by map and list: view toggle, count, sync chip,
/// multi-select filters (with counts), and the "without location" chip.
class _Controls extends ConsumerWidget {
  const _Controls({required this.everyone, required this.shown, required this.listMode, this.noPin});
  final List<Customer> everyone;
  final int shown;
  final bool listMode;
  final Widget? noPin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final cs = Theme.of(context).colorScheme;
    final today = ref.watch(todayProvider);
    final filters = ref.watch(mapFiltersProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A Wrap, not a Row: on a 412 dp phone the two did not fit side by side (88 px overflow); the sync
        // chip now drops to its own line instead of being cut off.
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: Space.s8, runSpacing: Space.s8, children: [
          Material(
            color: cs.surface,
            elevation: 2,
            borderRadius: const BorderRadius.all(Radius.circular(Radii.full)),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(minimumSize: const Size(48, 48), side: BorderSide.none),
              segments: [
                ButtonSegment(value: false, icon: const Icon(Icons.map_rounded), label: Text(l.mapViewMap)),
                ButtonSegment(value: true, icon: const Icon(Icons.view_list_rounded), label: Text(l.mapViewList)),
              ],
              selected: {listMode},
              onSelectionChanged: (s) => ref.read(mapListModeProvider.notifier).state = s.first,
            ),
          ),
          SyncChip(onTap: () => context.push('/sync')),
        ]),
        const SizedBox(height: Space.s8),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              for (final x in mapFilterOptions)
                Padding(
                  padding: const EdgeInsets.only(right: Space.s8),
                  child: FilterChip(
                    elevation: listMode ? 0 : 2,
                    backgroundColor: cs.surface,
                    selected: filters.contains(x),
                    label: Text('${filterLabel(l, x)} ${f.num(everyone.where((c) => matchesFilter(c, x, today: today)).length)}'),
                    onSelected: (on) {
                      final next = {...filters};
                      on ? next.add(x) : next.remove(x);
                      ref.read(mapFiltersProvider.notifier).state = next;
                    },
                  ),
                ),
              if (filters.isNotEmpty)
                ActionChip(
                  elevation: listMode ? 0 : 2,
                  backgroundColor: cs.surface,
                  avatar: const Icon(Icons.close_rounded, size: 18),
                  label: Text(l.mapFilterClear),
                  onPressed: () => ref.read(mapFiltersProvider.notifier).state = const {},
                ),
            ],
          ),
        ),
        // Owner 2026-12-02: the counts sit tight under the chips, and "no location" is a compact chip beside the pin
        // count instead of a full-width banner below it. A Wrap: at 320 dp / 130 % text the chip drops to the next line.
        const SizedBox(height: Space.s4),
        Wrap(spacing: Space.s8, runSpacing: Space.s4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Material(
            color: cs.surface,
            elevation: listMode ? 0 : 2,
            borderRadius: const BorderRadius.all(Radius.circular(Radii.full)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Sizes.minTarget),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.s16),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                    child: Text(
                      listMode ? l.customersCount(f.num(shown)) : l.mapPinsCount(f.num(shown)),
                      key: const Key('map-count'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ]),
              ),
            ),
          ),
          ?noPin,
        ]),
      ],
    );
  }
}

extension on _CustomerMapScreenState {
  void _showUnpinned(BuildContext context, List<Customer> unpinned) {
    final l = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (_, scroll) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s8),
              child: Text(l.mapNoPinTitle, style: Theme.of(context).textTheme.titleMedium),
            ),
            Expanded(
              child: ListView.builder(
                controller: scroll,
                itemCount: unpinned.length,
                itemBuilder: (_, i) => CustomerTile(
                  customer: unpinned[i],
                  onTap: () {
                    Navigator.of(sheet).pop();
                    openPinCorrection(context, unpinned[i].id);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "N without location" — opens the list to set their pins (FR-CUS-008).
class _NoPinChip extends ConsumerWidget {
  const _NoPinChip({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final st = context.semanticColors.warning;
    final n = ref.watch(fmtProvider).num(count);
    // Compact: "লোকেশন নেই 1184 >" beside the pin count; TalkBack still reads the whole sentence.
    return Semantics(
      button: true,
      label: l.mapNoPinCount(n),
      excludeSemantics: true,
      child: Material(
        key: const Key('map-no-pin'),
        color: st.bg,
        elevation: 2,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.full)),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Sizes.minTarget),
            child: Padding(
              padding: const EdgeInsets.only(left: Space.s12, right: Space.s8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_location_alt_rounded, size: 18, color: st.fg),
                  const SizedBox(width: Space.s4),
                  Flexible(
                    child: Text(
                      l.mapNoPinShort(n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall!.copyWith(color: st.fg),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: st.fg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.status, required this.selected, required this.onTap, this.returned = false});
  final AppStatus status;
  final bool selected;

  /// Null: the pin does not open (FR-M-085, every invoice returned).
  final VoidCallback? onTap;

  /// The customer has an invoice returned in the ERP: the pin carries the returned mark (FR-M-085).
  final bool returned;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final st = context.statusColors.of(status);
    final rt = context.statusColors.of(AppStatus.returned);
    final size = selected ? 44.0 : 34.0;
    return Semantics(
      button: onTap != null,
      label: [
        if (status != AppStatus.returned) statusLabel(l, status),
        if (onTap == null) l.returnedCustomerOnlyA11y else if (returned) l.returnedCustomerMark,
      ].join(', '),
      child: GestureDetector(
        onTap: onTap,
        child: Stack(alignment: Alignment.center, children: [
          AnimatedContainer(
            duration: Motion.fast,
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: st.fg,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: selected ? 4 : 3),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2))],
            ),
            child: Icon(statusIcon(status), size: size * 0.5, color: Colors.white),
          ),
          if (returned && status != AppStatus.returned)
            PositionedDirectional(
              top: 0,
              end: 0,
              child: Container(
                key: const Key('pin-returned-mark'),
                width: 20,
                height: 20,
                decoration: BoxDecoration(color: rt.bg, shape: BoxShape.circle, border: Border.all(color: rt.fg, width: 1.5)),
                child: Icon(statusIcon(AppStatus.returned), size: 12, color: rt.fg),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Several customers' pins in one place, zoomed out: their number; a tap zooms in (FR-M-142).
class _ClusterBubble extends ConsumerWidget {
  const _ClusterBubble({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final n = ref.watch(fmtProvider).num(count);
    return Semantics(
      button: true,
      label: l.mapClusterA11y(n),
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('map-cluster'),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cs.primary,
            shape: BoxShape.circle,
            border: Border.all(color: cs.surface, width: 3),
            boxShadow: Shadows.of(Theme.of(context).brightness, Shadows.md),
          ),
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(Space.s4),
              child: Text(n, style: Theme.of(context).textTheme.titleSmall!.copyWith(color: cs.onPrimary, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ),
    );
  }
}

class _MeDot extends StatelessWidget {
  const _MeDot();
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.2), shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: cs.primary,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
      ),
    );
  }
}

class _Preview extends ConsumerWidget {
  const _Preview({required this.customer});
  final Customer customer;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Material(
      elevation: 6,
      color: Theme.of(context).colorScheme.surface,
      borderRadius: Radii.brXl,
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomerTile(customer: customer, onTap: () => context.push('/customers/${customer.id}')),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.s16, 0, Space.s16, Space.s16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final failed = AppLocalizations.of(context).navigateFailed;
                      final opened = await launchNavigate(customer.row.lat!, customer.row.lng!, customer.nameOf(Localizations.localeOf(context).languageCode));
                      if (!opened && context.mounted) showAppSnack(context, failed, icon: Icons.error_outline_rounded);
                    },
                    icon: const Icon(Icons.directions_rounded),
                    label: Text(l.actionNavigate),
                  ),
                ),
                if (!customer.onlyReturned) const SizedBox(width: Space.s12),
                // FR-M-085: nothing to collect from a customer whose every invoice was returned.
                if (!customer.onlyReturned)
                  Expanded(
                    child: FilledButton.icon(onPressed: () => context.push('/collect/${customer.id}'), icon: const Icon(Icons.payments_rounded), label: Text(l.actionCollect)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
