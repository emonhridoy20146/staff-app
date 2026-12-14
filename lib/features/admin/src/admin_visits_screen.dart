import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/location/fix_quality.dart' show knownAccuracyM;
import '../../../core/location/geofence.dart' show geofenceRadiusM;
import '../../../core/map/app_map.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_domain.dart' show shiftDate;
import 'admin_ops_data.dart';
import 'admin_ops_domain.dart';
import 'admin_ops_screens.dart' show AdminGate, RowsCard, emptyLine;
import 'admin_widgets.dart';

/// FR-M-108 (contract 1.81.0, field-api FR-VIS-007): the visits of a day, of everyone in scope or of one staff member,
/// each saying where it was recorded — the distance from the customer's pin, or why there is no point (off duty,
/// no GPS, fake GPS). A visit opens a sheet with a small map of the visit point and the pin, and the day's route.
/// Online only like every admin screen (ADR-M08 exception).
class AdminVisitsScreen extends ConsumerStatefulWidget {
  const AdminVisitsScreen({super.key, this.userId, this.name, this.date});
  final String? userId;
  final String? name;
  final String? date;

  @override
  ConsumerState<AdminVisitsScreen> createState() => _AdminVisitsScreenState();
}

class _AdminVisitsScreenState extends ConsumerState<AdminVisitsScreen> {
  late String _date = widget.date ?? ref.read(clockProvider).businessDate();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final today = ref.read(clockProvider).businessDate();
    final ask = (userId: widget.userId, date: _date);
    return AdminGate(
      title: widget.name == null ? l.adminVisitsTitle : l.adminVisitsOf(widget.name!),
      anyOf: const [Perm.visitView],
      builder: (context) => Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(key: const Key('admin-visits-prev'), tooltip: l.adminPrevDay, icon: const Icon(Icons.chevron_left_rounded), onPressed: () => setState(() => _date = shiftDate(_date, -1))),
              Flexible(
                child: Text(_date == today ? l.adminTodayDate(f.date(_date)) : f.date(_date, withYear: true), style: Theme.of(context).textTheme.titleSmall, textAlign: TextAlign.center),
              ),
              IconButton(
                key: const Key('admin-visits-next'),
                tooltip: l.adminNextDay,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: _date.compareTo(today) >= 0 ? null : () => setState(() => _date = shiftDate(_date, 1)),
              ),
            ],
          ),
          Expanded(
            child: PullToRefresh(
              onRefresh: () => adminRefresh(ref, adminVisitsProvider(ask)),
              child: AdminBody<List<AdminVisit>>(
                value: ref.watch(adminVisitsProvider(ask)),
                onRetry: () => ref.invalidate(adminVisitsProvider(ask)),
                builder: (rows) => [
                  SectionHeader(l.adminVisitsTitle, count: f.num(rows.length)),
                  if (rows.isEmpty)
                    emptyLine(l.adminNothingHere, key: const Key('admin-visits-empty'))
                  else
                    RowsCard(
                      children: [for (final v in rows) _VisitTile(v: v, date: _date, showStaff: widget.userId == null)],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The colour and icon of a [VisitPlaceKind]; text always goes with it (status = colour + icon + label).
({IconData icon, Color color}) visitPlaceLook(BuildContext context, VisitPlaceKind k) {
  final sem = context.semanticColors;
  final cs = Theme.of(context).colorScheme;
  return switch (k) {
    VisitPlaceKind.near => (icon: Icons.where_to_vote_rounded, color: sem.success.fg),
    VisitPlaceKind.far => (icon: Icons.wrong_location_rounded, color: sem.warning.fg),
    VisitPlaceKind.uncertain => (icon: Icons.not_listed_location_rounded, color: sem.warning.fg),
    VisitPlaceKind.noPin => (icon: Icons.location_on_outlined, color: cs.onSurfaceVariant),
    VisitPlaceKind.mock => (icon: Icons.gpp_maybe_rounded, color: sem.danger.fg),
    VisitPlaceKind.offDuty => (icon: Icons.work_off_rounded, color: cs.onSurfaceVariant),
    VisitPlaceKind.none => (icon: Icons.location_disabled_rounded, color: cs.onSurfaceVariant),
  };
}

/// "দূরত্ব ১২০ মি" when there is a point and a pin; otherwise what is known.
String visitPlaceText(AppLocalizations l, Fmt f, AdminVisit v, VisitPlaceKind k) => switch (k) {
  VisitPlaceKind.mock => l.adminVisitMock,
  VisitPlaceKind.offDuty => l.adminVisitOffDuty,
  VisitPlaceKind.none => l.adminVisitNoPoint,
  VisitPlaceKind.noPin => l.adminVisitNoPin,
  // FR-M-143: the distance with the fix's ±m (or "accuracy unknown"), and that it cannot be told.
  VisitPlaceKind.uncertain when v.distanceM != null && knownAccuracyM(v.accuracyM) != null =>
    l.adminVisitUncertain(f.distance(v.distanceM!), f.distance(knownAccuracyM(v.accuracyM)!.round())),
  VisitPlaceKind.uncertain => l.pinCheckUncertain,
  _ => v.distanceM != null ? l.adminVisitDistance(f.distance(v.distanceM!)) : l.adminVisitNoPin,
};

class _VisitTile extends ConsumerWidget {
  const _VisitTile({required this.v, required this.date, required this.showStaff});
  final AdminVisit v;
  final String date;
  final bool showStaff;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final k = v.kind(farM: geofenceRadiusM(ref.watch(serverSettingsProvider)).round());
    final look = visitPlaceLook(context, k);
    return ListTile(
      key: Key('admin-visit-${v.id}'),
      minVerticalPadding: Space.s8,
      leading: Icon(look.icon, color: look.color),
      title: Text(v.customerName.isEmpty ? v.customerCode : v.customerName),
      subtitle: Text([if (showStaff && v.userName.isNotEmpty) v.userName, if (v.checkInAt != null) f.time(v.checkInAt!), visitPlaceText(l, f, v, k)].join(' · ')),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => AdminVisitSheet(v: v, date: date),
      ),
    );
  }
}

/// One visit: the map snippet (visit point and customer pin joined by a dashed line), the distance as text, and
/// where to go next (the customer, the staff member's route of that day).
class AdminVisitSheet extends ConsumerWidget {
  const AdminVisitSheet({super.key, required this.v, required this.date});
  final AdminVisit v;
  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final access = ref.watch(accessProvider);
    final k = v.kind(farM: geofenceRadiusM(ref.watch(serverSettingsProvider)).round());
    final look = visitPlaceLook(context, k);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(v.customerName.isEmpty ? v.customerCode : v.customerName, style: t.titleMedium),
            Text([v.userName, if (v.checkInAt != null) f.dateTime(v.checkInAt!)].where((s) => s.isNotEmpty).join(' · '), style: t.bodyMedium),
            const SizedBox(height: Space.s12),
            if (v.hasPoint || v.hasPin) ...[VisitPlaceMap(v: v, pointColor: look.color), const SizedBox(height: Space.s8)],
            Row(
              children: [
                Icon(look.icon, color: look.color, size: 20),
                const SizedBox(width: Space.s8),
                Expanded(
                  child: Text(
                    visitPlaceText(l, f, v, k),
                    key: const Key('admin-visit-place'),
                    style: t.bodyLarge!.copyWith(color: look.color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (v.hasPoint) ...[
              const SizedBox(height: Space.s4),
              Text(
                // FR-M-143: an unknown accuracy (none, or the 1 000 m marker) is said, never shown as a number.
                [
                  if (knownAccuracyM(v.accuracyM) case final a?) l.adminVisitAccuracy(f.distance(a.round())) else l.fixAccuracyUnknown,
                  if (v.fixAt != null) l.adminVisitFixAt(f.time(v.fixAt!)),
                ].join(' · '),
                style: t.bodyMedium!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: Space.s12),
            Wrap(
              spacing: Space.s8,
              runSpacing: Space.s8,
              children: [
                if (v.customerId.isNotEmpty)
                  OutlinedButton.icon(
                    key: const Key('admin-visit-customer'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.push('/customers/${v.customerId}');
                    },
                    icon: const Icon(Icons.person_rounded),
                    label: Text(l.adminVisitOpenCustomer),
                  ),
                if (access.can(Perm.locationHistoryView) && v.userId.isNotEmpty)
                  FilledButton.icon(
                    key: const Key('admin-visit-route'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.push(Uri(path: '/admin/live/${v.userId}/route', queryParameters: {'name': v.userName, 'date': date}).toString());
                    },
                    icon: const Icon(Icons.map_rounded),
                    label: Text(l.adminVisitOpenMap),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The visit point (filled, coloured by its verdict) and the customer pin (hollow), joined by a dashed line.
class VisitPlaceMap extends ConsumerWidget {
  const VisitPlaceMap({super.key, required this.v, required this.pointColor});
  final AdminVisit v;
  final Color pointColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final point = v.hasPoint ? LatLng(v.lat!, v.lng!) : null;
    final pin = v.hasPin ? LatLng(v.pinLat!, v.pinLng!) : null;
    final all = [?point, ?pin];
    return Semantics(
      label: l.adminVisitMapLabel,
      child: ClipRRect(
        key: const Key('admin-visit-map'),
        borderRadius: Radii.brMd,
        child: SizedBox(
          height: 200,
          child: AppMap(
            initialCenter: all.first,
            initialZoom: 17,
            initialCameraFit: all.length < 2 ? null : CameraFit.bounds(bounds: LatLngBounds.fromPoints(all), padding: const EdgeInsets.all(48), maxZoom: 18),
            children: [
              if (point != null && pin != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [point, pin],
                      color: cs.onSurfaceVariant,
                      strokeWidth: 2,
                      pattern: StrokePattern.dashed(segments: const [6, 6]),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (pin != null)
                    Marker(
                      point: pin,
                      width: 24,
                      height: 24,
                      child: Tooltip(
                        message: l.adminVisitPin,
                        child: Container(
                          decoration: BoxDecoration(
                            color: cs.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: cs.onSurfaceVariant, width: 3),
                          ),
                        ),
                      ),
                    ),
                  if (point != null)
                    Marker(
                      point: point,
                      width: 24,
                      height: 24,
                      child: Tooltip(
                        message: l.adminVisitPoint,
                        child: Container(
                          decoration: BoxDecoration(
                            color: pointColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: cs.surface, width: 3),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
