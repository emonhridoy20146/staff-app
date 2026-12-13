import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/map/map_defaults.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import '../../customers/customers.dart' show launchCall;
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_ops_data.dart';
import 'admin_widgets.dart';

/// Live staff (FR-M-098, owner request 2026-12-03): every staff member's last position on a map as an avatar with
/// "Name · branch" (close ones grouped into a count that zooms in on tap), a legend, the tracking health of everyone
/// on duty with problems first, and their last locations. A tap on a marker or a row opens the person: last seen,
/// battery, accuracy and fake GPS, today's visits and collections, call, their page, attendance today and today's
/// route. The screen asks the server again every minute while it is open; a pull asks at once.
class AdminLiveScreen extends ConsumerStatefulWidget {
  const AdminLiveScreen({super.key});

  /// How often an open live screen asks again.
  static const autoRefresh = Duration(seconds: 60);

  @override
  ConsumerState<AdminLiveScreen> createState() => _AdminLiveScreenState();
}

class _AdminLiveScreenState extends ConsumerState<AdminLiveScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(AdminLiveScreen.autoRefresh, (_) {
      if (mounted) ref.invalidate(adminLiveProvider);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final access = ref.watch(accessProvider);
    final allowed = access.can(Perm.locationView) || access.can(Perm.attendanceView);
    return Scaffold(
      appBar: AppBar(title: Text(l.adminLiveTitle)),
      body: !allowed
          ? AdminErrorView(failure: const AdminFailure(AdminError.forbidden), onRetry: () {})
          : PullToRefresh(
              onRefresh: () => adminRefresh(ref, adminLiveProvider),
              child: AdminBody<LiveStaff>(
                value: ref.watch(adminLiveProvider),
                onRetry: () => ref.invalidate(adminLiveProvider),
                builder: (live) {
                  final branchOf = {for (final r in live.tracking) if (r.branchId != null) r.userId: r.branchId!};
                  return [
                    Text(l.adminLiveAutoRefresh, key: const Key('admin-live-auto'), style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: Space.s8),
                    if (access.can(Perm.locationView)) ...[
                      LiveStaffMap(locations: live.locations, branchOf: branchOf),
                      const SizedBox(height: Space.cardGap),
                    ],
                    _TrackingList(rows: live.tracking, live: live),
                    if (access.can(Perm.locationView)) _LocationList(locations: live.locations, live: live),
                  ];
                },
              ),
            ),
    );
  }
}

Color freshnessColor(BuildContext context, Freshness f) {
  final sem = context.semanticColors;
  return switch (f) {
    Freshness.fresh => sem.success.fg,
    Freshness.stale => sem.warning.fg,
    Freshness.lost => sem.danger.fg,
  };
}

String freshnessLabel(AppLocalizations l, Freshness f) => switch (f) {
      Freshness.fresh => l.adminFresh,
      Freshness.stale => l.adminStale,
      Freshness.lost => l.adminLost,
    };

String trackingLabel(AppLocalizations l, TrackingRow r) => switch (r.state) {
      TrackingState.ok => l.adminTrackOk,
      TrackingState.gpsOff => l.adminTrackGpsOff,
      TrackingState.permissionDenied => l.adminTrackPermission,
      TrackingState.trackingLost => l.adminTrackLost,
      TrackingState.batteryOptimized => l.adminTrackBattery,
      TrackingState.oldApp => l.adminTrackOldApp,
      TrackingState.unknown => r.rawState,
    };

IconData trackingIcon(TrackingState s) => switch (s) {
      TrackingState.ok => Icons.gps_fixed_rounded,
      TrackingState.gpsOff => Icons.gps_off_rounded,
      TrackingState.permissionDenied => Icons.location_disabled_rounded,
      TrackingState.trackingLost => Icons.signal_cellular_connected_no_internet_0_bar_rounded,
      TrackingState.batteryOptimized => Icons.battery_alert_rounded,
      TrackingState.oldApp => Icons.system_update_rounded,
      TrackingState.unknown => Icons.help_outline_rounded,
    };

/// A group of markers close together on screen at the current zoom.
class _Cluster {
  _Cluster(this.first) : members = [first];
  final StaffLocation first;
  final List<StaffLocation> members;
  LatLng get center => LatLng(members.map((s) => s.lat).reduce((a, b) => a + b) / members.length, members.map((s) => s.lng).reduce((a, b) => a + b) / members.length);
}

/// Groups [points] whose markers would overlap (closer than [radiusPx] on screen) at the camera's zoom.
List<_Cluster> _cluster(MapCamera camera, List<StaffLocation> points, {double radiusPx = 56}) {
  final out = <_Cluster>[];
  final pos = <_Cluster, Offset>{};
  for (final s in points) {
    final p = camera.projectAtZoom(LatLng(s.lat, s.lng));
    _Cluster? hit;
    for (final c in out) {
      if ((pos[c]! - p).distance < radiusPx) {
        hit = c;
        break;
      }
    }
    if (hit == null) {
      final c = _Cluster(s);
      out.add(c);
      pos[c] = p;
    } else {
      hit.members.add(s);
    }
  }
  return out;
}

/// The live map: avatars with "Name · branch", grouped when close, a legend and "show everyone".
class LiveStaffMap extends ConsumerStatefulWidget {
  const LiveStaffMap({super.key, required this.locations, this.branchOf = const {}, this.height = 300});
  final List<StaffLocation> locations;

  /// userId → branch id (from the tracking rows), for the branch code in the label.
  final Map<String, String> branchOf;
  final double height;

  @override
  ConsumerState<LiveStaffMap> createState() => _LiveStaffMapState();
}

class _LiveStaffMapState extends ConsumerState<LiveStaffMap> {
  final _map = MapController();

  List<StaffLocation> get _points => [for (final s in widget.locations) if (s.lat != 0 || s.lng != 0) s];

  CameraFit? _fitAll() {
    final pts = _points;
    if (pts.length < 2) return null;
    // The marker stands above its point (avatar + label, 74 dp) and its label is 150 dp wide: room for both.
    return CameraFit.bounds(bounds: LatLngBounds.fromPoints([for (final s in pts) LatLng(s.lat, s.lng)]), padding: const EdgeInsets.fromLTRB(80, 92, 80, 64), maxZoom: 16);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final cs = Theme.of(context).colorScheme;
    final tiles = ref.watch(tileConfigProvider);
    final tilesOn = ref.watch(mapTilesEnabledProvider);
    final codes = ref.watch(adminBranchCodesProvider);
    final pts = _points;
    return Semantics(
      label: l.adminMapLabel(f.num(pts.length)),
      child: ClipRRect(
        borderRadius: Radii.brMd,
        child: SizedBox(
          height: widget.height,
          child: Stack(children: [
            FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: pts.isEmpty ? defaultMapCenter : LatLng(pts.first.lat, pts.first.lng),
                initialZoom: pts.isEmpty ? defaultMapZoom : 14,
                initialCameraFit: _fitAll(),
                maxZoom: tiles.maxZoom.toDouble(),
                backgroundColor: cs.surfaceContainer,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              ),
              children: [
                if (tilesOn) TileLayer(urlTemplate: tiles.urlTemplate, subdomains: tiles.subdomains, userAgentPackageName: 'bd.howlader.field.staff'),
                Builder(builder: (context) {
                  final camera = MapCamera.of(context);
                  final clusters = _cluster(camera, pts);
                  return MarkerLayer(markers: [
                    for (final c in clusters)
                      if (c.members.length == 1)
                        Marker(
                          point: LatLng(c.first.lat, c.first.lng),
                          width: 150,
                          height: 74,
                          alignment: Alignment.topCenter,
                          child: _StaffMarker(s: c.first, code: codes[widget.branchOf[c.first.userId]]),
                        )
                      else
                        Marker(
                          point: c.center,
                          width: 48,
                          height: 48,
                          child: _ClusterMarker(
                            count: c.members.length,
                            onTap: () => _map.move(c.center, math.min(camera.zoom + 2, tiles.maxZoom.toDouble())),
                          ),
                        ),
                  ]);
                }),
              ],
            ),
            const Positioned(left: Space.s8, bottom: Space.s8, child: _FreshnessLegend()),
            if (pts.length > 1)
              Positioned(
                right: Space.s8,
                bottom: Space.s8,
                child: Material(
                  color: cs.surface,
                  shape: const CircleBorder(),
                  elevation: 1,
                  child: IconButton(
                    key: const Key('admin-live-fit'),
                    tooltip: l.adminLiveShowAll,
                    icon: const Icon(Icons.fit_screen_rounded),
                    onPressed: () {
                      final fit = _fitAll();
                      if (fit != null) _map.fitCamera(fit);
                    },
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _StaffMarker extends ConsumerWidget {
  const _StaffMarker({required this.s, this.code});
  final StaffLocation s;
  final String? code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final ring = freshnessColor(context, s.freshness);
    final label = ref.watch(adminStaffLabelProvider)(s.userId, s.name, code: s.branchCode ?? code);
    return Semantics(
      button: true,
      label: '$label, ${freshnessLabel(l, s.freshness)}',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('admin-marker-${s.userId}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => showStaffSheet(context, userId: s.userId, name: s.name),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              shape: BoxShape.circle,
              border: Border.all(color: ring, width: 3),
            ),
            child: Text(initialsOf(s.name), style: Theme.of(context).textTheme.labelLarge!.copyWith(color: cs.onPrimaryContainer, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 2),
          Container(
            constraints: const BoxConstraints(maxWidth: 150),
            padding: const EdgeInsets.symmetric(horizontal: Space.s4 + 2, vertical: 1),
            decoration: BoxDecoration(color: cs.surface.withValues(alpha: 0.94), borderRadius: Radii.brMd),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: cs.onSurface)),
          ),
        ]),
      ),
    );
  }
}

class _ClusterMarker extends StatelessWidget {
  const _ClusterMarker({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l.adminLiveCluster('$count'),
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('admin-cluster'),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle, border: Border.all(color: cs.onPrimary, width: 2)),
          child: Text('$count', style: Theme.of(context).textTheme.labelLarge!.copyWith(color: cs.onPrimary, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

class _FreshnessLegend extends StatelessWidget {
  const _FreshnessLegend();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme.labelSmall;
    Widget item(Freshness f) => Padding(
          padding: const EdgeInsets.only(right: Space.s8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: freshnessColor(context, f), width: 3))),
            const SizedBox(width: Space.s4),
            Text(freshnessLabel(l, f), style: t),
          ]),
        );
    return Container(
      key: const Key('admin-live-legend'),
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s4),
      decoration: BoxDecoration(color: cs.surface.withValues(alpha: 0.94), borderRadius: Radii.brMd),
      child: Row(mainAxisSize: MainAxisSize.min, children: [for (final f in Freshness.values) item(f)]),
    );
  }
}

class _TrackingList extends ConsumerWidget {
  const _TrackingList({required this.rows, required this.live});
  final List<TrackingRow> rows;
  final LiveStaff live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final problems = rows.where((r) => !r.healthy).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(l.adminTrackingTitle, count: f.num(rows.length)),
      if (rows.isEmpty)
        Text(l.adminNoOneOnDuty, key: const Key('admin-no-duty'))
      else ...[
        if (problems == 0)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s8),
            child: InfoBanner(icon: Icons.verified_rounded, tone: BannerTone.success, text: l.adminTrackingAllOk),
          ),
        Card(
          margin: EdgeInsets.zero,
          child: Column(children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
              _TrackingTile(row: rows[i]),
            ],
          ]),
        ),
      ],
    ]);
  }
}

class _TrackingTile extends ConsumerWidget {
  const _TrackingTile({required this.row});
  final TrackingRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final sem = context.semanticColors;
    final color = row.healthy ? sem.success.fg : sem.danger.fg;
    final lines = [
      trackingLabel(l, row),
      if (row.onBreak) l.dutyOnBreak,
      if (row.incidentSince != null) l.adminSince(f.time(row.incidentSince!)),
      if (row.lastSignalAt != null) l.adminLastSignal(f.time(row.lastSignalAt!)),
    ];
    return ListTile(
      key: Key('admin-track-${row.userId}'),
      minVerticalPadding: Space.s8,
      leading: Icon(trackingIcon(row.state), color: color),
      title: Text(ref.watch(adminStaffLabelProvider)(row.userId, row.name, code: row.branchCode)),
      subtitle: Text(lines.join(' · ')),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => showStaffSheet(context, userId: row.userId, name: row.name),
    );
  }
}

class _LocationList extends ConsumerWidget {
  const _LocationList({required this.locations, required this.live});
  final List<StaffLocation> locations;
  final LiveStaff live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final sorted = [...locations]..sort((a, b) => a.name.compareTo(b.name));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(l.adminLocationsTitle, count: f.num(sorted.length)),
      if (sorted.isEmpty)
        Text(l.adminLiveMapEmpty)
      else
        Card(
          margin: EdgeInsets.zero,
          child: Column(children: [
            for (var i = 0; i < sorted.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
              _LocationTile(s: sorted[i]),
            ],
          ]),
        ),
    ]);
  }
}

List<String> _locationLines(AppLocalizations l, Fmt f, StaffLocation s) {
  final pct = s.batteryPercent;
  return [
    freshnessLabel(l, s.freshness),
    if (s.recordedAt != null) f.time(s.recordedAt!),
    if (s.onBreak) l.dutyOnBreak,
    if (pct != null) l.adminBattery(f.pct(pct / 100)),
    if (s.mock) l.adminMock,
    if (s.lowAccuracy) l.adminApprox,
    if (s.fromAttendance) l.adminFromAttendance,
  ];
}

class _LocationTile extends ConsumerWidget {
  const _LocationTile({required this.s});
  final StaffLocation s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final lines = [..._locationLines(l, f, s), l.adminTodayWork(f.num(s.todayVisits), f.money(s.todayCollectedPoisha))];
    return ListTile(
      key: Key('admin-loc-${s.userId}'),
      minVerticalPadding: Space.s8,
      leading: Icon(Icons.person_pin_circle_rounded, color: freshnessColor(context, s.freshness)),
      title: Text(ref.watch(adminStaffLabelProvider)(s.userId, s.name, code: s.branchCode)),
      subtitle: Text(lines.join(' · ')),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => showStaffSheet(context, userId: s.userId, name: s.name),
    );
  }
}

/// The person behind a marker or a row: last seen, battery, accuracy and fake GPS, today's visits and money,
/// tracking health, and what to do next (call, their page, attendance today, today's route).
Future<void> showStaffSheet(BuildContext context, {required String userId, required String name}) =>
    showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => StaffLiveSheet(userId: userId, name: name));

class StaffLiveSheet extends ConsumerWidget {
  const StaffLiveSheet({super.key, required this.userId, required this.name});
  final String userId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final access = ref.watch(accessProvider);
    final live = ref.watch(adminLiveProvider).value?.data;
    final s = live?.locations.where((x) => x.userId == userId).firstOrNull;
    final tr = live?.tracking.where((x) => x.userId == userId).firstOrNull;
    final today = ref.read(clockProvider).businessDate();
    final phone = access.can(Perm.userView) ? ref.watch(adminStaffDetailProvider(userId)).value?.data?.user.phone : null;
    return SafeArea(
      child: SingleChildScrollView(
        key: Key('admin-staff-sheet-$userId'),
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            CircleAvatar(radius: 24, child: Text(initialsOf(name))),
            const SizedBox(width: Space.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ref.watch(adminStaffLabelProvider)(userId, name, code: s?.branchCode ?? tr?.branchCode), style: t.titleMedium),
                if (s != null)
                  Text(
                    [freshnessLabel(l, s.freshness), if (s.recordedAt != null) l.adminLastSeen(f.time(s.recordedAt!))].join(' · '),
                    style: t.bodyMedium!.copyWith(color: freshnessColor(context, s.freshness)),
                  ),
              ]),
            ),
          ]),
          const SizedBox(height: Space.s12),
          if (s != null)
            AppCard(
              child: Column(children: [
                if (s.batteryPercent != null) KeyValueRow(label: l.adminBatteryLabel, value: Text(f.pct(s.batteryPercent! / 100))),
                if (s.accuracyM != null) KeyValueRow(label: l.adminPinAccuracyLabel, value: Text('±${f.distance(s.accuracyM!.round())}')),
                KeyValueRow(label: l.adminVisitsToday, value: Text(f.num(s.todayVisits))),
                KeyValueRow(label: l.adminCollectedToday, value: Text(f.money(s.todayCollectedPoisha))),
                if (s.mock) Padding(padding: const EdgeInsets.only(top: Space.s4), child: InfoBanner(icon: Icons.gpp_maybe_rounded, tone: BannerTone.danger, text: l.adminLiveMockWarn)),
                if (s.lowAccuracy || s.fromAttendance) Padding(padding: const EdgeInsets.only(top: Space.s4), child: Text([if (s.lowAccuracy) l.adminApprox, if (s.fromAttendance) l.adminFromAttendance].join(' · '), style: t.bodySmall)),
              ]),
            ),
          if (tr != null) ...[
            const SizedBox(height: Space.s8),
            InfoBanner(
              icon: trackingIcon(tr.state),
              tone: tr.healthy ? BannerTone.success : BannerTone.danger,
              text: [trackingLabel(l, tr), if (tr.lastSignalAt != null) l.adminLastSignal(f.time(tr.lastSignalAt!))].join(' · '),
            ),
          ],
          const SizedBox(height: Space.s12),
          Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
            if (phone != null && phone.isNotEmpty)
              FilledButton.icon(key: const Key('admin-sheet-call'), onPressed: () => launchCall(phone), icon: const Icon(Icons.call_rounded), label: Text(l.adminCall)),
            if (access.can(Perm.userView))
              OutlinedButton.icon(
                key: const Key('admin-sheet-staff'),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push('/admin/staff/$userId');
                },
                icon: const Icon(Icons.badge_rounded),
                label: Text(l.adminStaffTitle),
              ),
            if (access.can(Perm.attendanceView))
              OutlinedButton.icon(
                key: const Key('admin-sheet-attendance'),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(Uri(path: '/admin/attendance/$userId/$today', queryParameters: {'name': name}).toString());
                },
                icon: const Icon(Icons.how_to_reg_rounded),
                label: Text(l.adminBoardTitle),
              ),
            if (access.can(Perm.visitView))
              OutlinedButton.icon(
                key: const Key('admin-sheet-visits'),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(Uri(path: '/admin/visits', queryParameters: {'userId': userId, 'name': name}).toString());
                },
                icon: const Icon(Icons.where_to_vote_rounded),
                label: Text(l.adminStaffVisitsToday),
              ),
            if (access.can(Perm.locationHistoryView))
              OutlinedButton.icon(
                key: const Key('admin-sheet-route'),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(Uri(path: '/admin/live/$userId/route', queryParameters: {'name': name}).toString());
                },
                icon: const Icon(Icons.route_rounded),
                label: Text(l.adminRouteToday),
              ),
          ]),
        ]),
      ),
    );
  }
}

/// One staff member's route of a day (location.history.view): the line, numbered stops with the customer when
/// known and a tick where a visit was recorded, and the stops as a list. Earlier days by the arrows.
class AdminRouteScreen extends ConsumerStatefulWidget {
  const AdminRouteScreen({super.key, required this.userId, this.name, this.date});
  final String userId;
  final String? name;
  final String? date;

  @override
  ConsumerState<AdminRouteScreen> createState() => _AdminRouteScreenState();
}

class _AdminRouteScreenState extends ConsumerState<AdminRouteScreen> {
  late String _date = widget.date ?? ref.read(clockProvider).businessDate();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final today = ref.read(clockProvider).businessDate();
    final ask = (userId: widget.userId, date: _date);
    final allowed = ref.watch(accessProvider).can(Perm.locationHistoryView);
    return Scaffold(
      appBar: AppBar(title: Text(widget.name ?? l.adminRouteToday)),
      body: !allowed
          ? AdminErrorView(failure: const AdminFailure(AdminError.forbidden), onRetry: () {})
          : Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(key: const Key('admin-day-prev'), tooltip: l.adminPrevDay, icon: const Icon(Icons.chevron_left_rounded), onPressed: () => setState(() => _date = shiftDate(_date, -1))),
                Flexible(child: Text(_date == today ? l.adminTodayDate(f.date(_date)) : f.date(_date, withYear: true), style: Theme.of(context).textTheme.titleSmall, textAlign: TextAlign.center)),
                IconButton(
                  key: const Key('admin-day-next'),
                  tooltip: l.adminNextDay,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: _date.compareTo(today) >= 0 ? null : () => setState(() => _date = shiftDate(_date, 1)),
                ),
              ]),
              Expanded(
                child: PullToRefresh(
                  onRefresh: () => adminRefresh(ref, adminRouteProvider(ask)),
                  child: AdminBody<StaffRoute>(
                    value: ref.watch(adminRouteProvider(ask)),
                    onRetry: () => ref.invalidate(adminRouteProvider(ask)),
                    builder: (r) => r.isEmpty
                        ? [
                            EmptyState(key: const Key('admin-route-empty'), icon: Icons.route_rounded, title: l.adminRouteEmpty, body: ''),
                            if (r.gaps != null) ..._gapsSection(context, l, f, r.gaps!),
                          ]
                        : [
                            _RouteMap(route: r),
                            SectionHeader(l.adminRouteStops, count: f.num(r.stops.length)),
                            if (r.stops.isNotEmpty)
                              Card(
                                margin: EdgeInsets.zero,
                                child: Column(children: [
                                  for (var i = 0; i < r.stops.length; i++) ...[
                                    if (i > 0) const Divider(height: 1, indent: Space.s16, endIndent: Space.s16),
                                    _StopTile(n: i + 1, s: r.stops[i]),
                                  ],
                                ]),
                              ),
                            if (r.gaps != null) ..._gapsSection(context, l, f, r.gaps!),
                          ],
                  ),
                ),
              ),
            ]),
    );
  }
}

/// FR-M-134: when the GPS was off or nothing came from the phone during duty, each with its times.
List<Widget> _gapsSection(BuildContext context, AppLocalizations l, Fmt f, TrackingGaps g) {
  final sem = context.semanticColors;
  final t = Theme.of(context).textTheme;
  return [
    SectionHeader(l.adminGapsTitle, count: f.num(g.intervals.length)),
    Card(
      key: const Key('admin-route-gaps'),
      margin: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.s16, Space.s12, Space.s16, Space.s4),
          child: Text(l.adminGapsTotal(f.minutes(g.gpsOffMin), f.minutes(g.silentMin)), style: t.titleSmall),
        ),
        if (g.intervals.isEmpty)
          Padding(padding: const EdgeInsets.fromLTRB(Space.s16, Space.s4, Space.s16, Space.s12), child: Text(l.adminGapsNone, style: t.bodyMedium))
        else
          for (final i in g.intervals)
            ListTile(
              minTileHeight: 56,
              leading: Icon(
                i.kind == 'gps_off' ? Icons.location_disabled_rounded : Icons.portable_wifi_off_rounded,
                color: i.kind == 'gps_off' ? sem.danger.fg : sem.warning.fg,
              ),
              title: Text(i.kind == 'gps_off' ? (i.reason == 'permission_denied' ? l.adminGapPermission : l.adminGapGpsOff) : l.adminGapSilent),
              subtitle: Text([
                '${f.time(i.from)} – ${i.open ? l.adminGapStill : (i.to == null ? '' : f.time(i.to!))}',
                f.minutes(i.minutes),
              ].join(' · ')),
            ),
      ]),
    ),
  ];
}

class _RouteMap extends ConsumerWidget {
  const _RouteMap({required this.route});
  final StaffRoute route;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tiles = ref.watch(tileConfigProvider);
    final tilesOn = ref.watch(mapTilesEnabledProvider);
    final line = [for (final (lat, lng) in route.points) LatLng(lat, lng)];
    final all = [...line, for (final s in route.stops) LatLng(s.lat, s.lng)];
    return ClipRRect(
      key: const Key('admin-route-map'),
      borderRadius: Radii.brMd,
      child: SizedBox(
        height: 320,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: all.isEmpty ? defaultMapCenter : all.first,
            initialZoom: 15,
            initialCameraFit: all.length < 2 ? null : CameraFit.bounds(bounds: LatLngBounds.fromPoints(all), padding: const EdgeInsets.all(40), maxZoom: 17),
            maxZoom: tiles.maxZoom.toDouble(),
            backgroundColor: cs.surfaceContainer,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
          ),
          children: [
            if (tilesOn) TileLayer(urlTemplate: tiles.urlTemplate, subdomains: tiles.subdomains, userAgentPackageName: 'bd.howlader.field.staff'),
            if (line.length > 1) PolylineLayer(polylines: [Polyline(points: line, color: cs.primary, strokeWidth: 4)]),
            MarkerLayer(markers: [
              for (var i = 0; i < route.stops.length; i++)
                Marker(
                  point: LatLng(route.stops[i].lat, route.stops[i].lng),
                  width: 28,
                  height: 28,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: route.stops[i].visited ? context.semanticColors.success.fg : cs.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: route.stops[i].visited ? cs.surface : cs.primary, width: 2),
                    ),
                    child: Text('${i + 1}', style: Theme.of(context).textTheme.labelSmall!.copyWith(color: route.stops[i].visited ? cs.surface : cs.primary, fontWeight: FontWeight.w700)),
                  ),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _StopTile extends ConsumerWidget {
  const _StopTile({required this.n, required this.s});
  final int n;
  final RouteStop s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final sem = context.semanticColors;
    return ListTile(
      key: Key('admin-stop-$n'),
      leading: CircleAvatar(radius: 14, backgroundColor: s.visited ? sem.success.bg : null, child: Text('$n', style: Theme.of(context).textTheme.labelMedium)),
      title: Text(s.customerName?.trim().isNotEmpty ?? false ? s.customerName! : l.adminRouteStopUnknown),
      subtitle: Text([
        if (s.start != null && s.end != null) '${f.time(s.start!)} – ${f.time(s.end!)}',
        f.minutes(s.dwellMin),
        if (s.distanceToPinM != null) l.adminRouteFromPin(f.distance(s.distanceToPinM!)),
        if (s.visited) l.adminRouteVisited,
      ].join(' · ')),
      onTap: s.customerId == null ? null : () => context.push('/customers/${s.customerId}'),
    );
  }
}
