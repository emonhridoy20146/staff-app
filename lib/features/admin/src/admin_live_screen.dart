import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_widgets.dart';

/// Live staff (FR-M-098): the last position of every staff member on a map (`GET /location/latest`,
/// location.view) and the tracking health of everyone on duty now (`GET /tracking/status`, location.view or
/// attendance.view), problems first. Read online; a pull fetches again.
class AdminLiveScreen extends ConsumerWidget {
  const AdminLiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final access = ref.watch(accessProvider);
    final allowed = access.can(Perm.locationView) || access.can(Perm.attendanceView);
    return Scaffold(
      appBar: AppBar(title: Text(l.adminLiveTitle)),
      body: !allowed
          ? AdminErrorView(failure: const AdminFailure(AdminError.forbidden), onRetry: () {})
          : PullToRefresh(
              onRefresh: () => ref.refresh(adminLiveProvider.future),
              child: AdminBody<LiveStaff>(
                value: ref.watch(adminLiveProvider),
                onRetry: () => ref.invalidate(adminLiveProvider),
                builder: (live) => [
                  if (access.can(Perm.locationView)) ...[
                    _LiveMap(locations: live.locations),
                    const SizedBox(height: Space.cardGap),
                  ],
                  _TrackingList(rows: live.tracking),
                  if (access.can(Perm.locationView)) _LocationList(locations: live.locations),
                ],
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

class _LiveMap extends ConsumerWidget {
  const _LiveMap({required this.locations});
  final List<StaffLocation> locations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiles = ref.watch(tileConfigProvider);
    final tilesOn = ref.watch(mapTilesEnabledProvider);
    final cs = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    final points = [for (final s in locations) if (s.lat != 0 || s.lng != 0) s];
    final bounds = points.length >= 2 ? LatLngBounds.fromPoints([for (final s in points) LatLng(s.lat, s.lng)]) : null;
    return Semantics(
      label: l.adminMapLabel(ref.watch(fmtProvider).num(points.length)),
      child: ClipRRect(
        borderRadius: Radii.brMd,
        child: SizedBox(
          height: 260,
          child: FlutterMap(
            options: MapOptions(
              initialCenter: points.isEmpty ? defaultMapCenter : LatLng(points.first.lat, points.first.lng),
              initialZoom: points.isEmpty ? defaultMapZoom : 14,
              initialCameraFit: bounds == null ? null : CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(Space.s32)),
              maxZoom: tiles.maxZoom.toDouble(),
              backgroundColor: cs.surfaceContainer,
            ),
            children: [
              if (tilesOn) TileLayer(urlTemplate: tiles.urlTemplate, subdomains: tiles.subdomains, userAgentPackageName: 'bd.howlader.field.staff'),
              MarkerLayer(markers: [
                for (final s in points)
                  Marker(
                    point: LatLng(s.lat, s.lng),
                    width: 48,
                    height: 48,
                    child: Tooltip(
                      message: s.name,
                      child: Icon(Icons.person_pin_circle_rounded, size: 36, color: freshnessColor(context, s.freshness)),
                    ),
                  ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrackingList extends ConsumerWidget {
  const _TrackingList({required this.rows});
  final List<TrackingRow> rows;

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
      title: Text(row.name),
      subtitle: Text(lines.join(' · ')),
    );
  }
}

class _LocationList extends ConsumerWidget {
  const _LocationList({required this.locations});
  final List<StaffLocation> locations;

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

class _LocationTile extends ConsumerWidget {
  const _LocationTile({required this.s});
  final StaffLocation s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final pct = s.batteryPercent;
    final lines = [
      freshnessLabel(l, s.freshness),
      if (s.recordedAt != null) f.time(s.recordedAt!),
      if (s.onBreak) l.dutyOnBreak,
      if (pct != null) l.adminBattery(f.pct(pct / 100)),
      if (s.mock) l.adminMock,
      if (s.lowAccuracy) l.adminApprox,
      if (s.fromAttendance) l.adminFromAttendance,
      l.adminTodayWork(f.num(s.todayVisits), f.money(s.todayCollectedPoisha)),
    ];
    return ListTile(
      key: Key('admin-loc-${s.userId}'),
      minVerticalPadding: Space.s8,
      leading: Icon(Icons.person_pin_circle_rounded, color: freshnessColor(context, s.freshness)),
      title: Text(s.name),
      subtitle: Text(lines.join(' · ')),
    );
  }
}
