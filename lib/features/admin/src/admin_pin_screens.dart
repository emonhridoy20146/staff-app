import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_actions.dart';
import 'admin_data.dart';
import 'admin_ops_data.dart';
import 'admin_ops_domain.dart';
import 'admin_ops_screens.dart' show AdminGate;
import 'admin_widgets.dart';

/// Pin approvals with a map (owner request 2026-12-03, FR-M-099 amended): every waiting correction shows where the
/// customer's pin is now (grey) and where staff put it (brand colour), the line between them with the distance, and
/// the phone's accuracy circle; a tap opens the full review with the photo, method, mock flag and note, where it is
/// approved or rejected.

String pinMethodLabel(AppLocalizations l, String m) => switch (m) {
      'gps' => l.adminPinMethodGps,
      'map' => l.adminPinMethodMap,
      _ => m,
    };

/// A 5-minute link to a proposal's photo (`GET /media/{id}/url`), or null when it cannot be had.
final adminMediaUrlProvider = FutureProvider.autoDispose.family<String?, String>((ref, id) async {
  final svc = ref.watch(adminServiceProvider);
  try {
    final url = await ref.read(fieldApiProvider).mediaUrl(id);
    svc.report(null);
    return url;
  } catch (e) {
    svc.report(e);
    return null;
  }
});

/// The current pin (grey), the proposed one (brand), the line and distance between them, and the accuracy circle.
class PinCompareMap extends ConsumerWidget {
  const PinCompareMap({super.key, required this.p, this.height = 180, this.interactive = false});
  final PinProposal p;
  final double height;
  final bool interactive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final cs = Theme.of(context).colorScheme;
    final tiles = ref.watch(tileConfigProvider);
    final tilesOn = ref.watch(mapTilesEnabledProvider);
    final proposed = LatLng(p.lat, p.lng);
    final current = p.hasCurrentPin ? LatLng(p.currentLat!, p.currentLng!) : null;
    final move = p.moveM;
    final fit = current == null
        ? null
        : CameraFit.bounds(bounds: LatLngBounds.fromPoints([proposed, current]), padding: const EdgeInsets.fromLTRB(56, 72, 120, 56), maxZoom: 18);
    final label = [
      if (move != null) l.adminPinMove(f.distance(move)) else l.adminPinFirst,
      if (p.accuracyCircleM != null) l.adminPinAccuracy(f.distance(p.accuracyCircleM!.round())),
    ].join(' · ');
    return Semantics(
      label: '${l.adminPinApprovals}: ${p.customerName}. $label',
      excludeSemantics: !interactive,
      child: ClipRRect(
        borderRadius: Radii.brMd,
        child: SizedBox(
          height: height,
          child: Stack(children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: proposed,
                initialZoom: 17,
                initialCameraFit: fit,
                maxZoom: tiles.maxZoom.toDouble(),
                backgroundColor: cs.surfaceContainer,
                interactionOptions: InteractionOptions(flags: interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none),
              ),
              children: [
                if (tilesOn) TileLayer(urlTemplate: tiles.urlTemplate, subdomains: tiles.subdomains, userAgentPackageName: 'bd.howlader.field.staff'),
                if (p.accuracyCircleM != null)
                  CircleLayer(circles: [
                    CircleMarker(
                      point: proposed,
                      radius: p.accuracyCircleM!,
                      useRadiusInMeter: true,
                      color: cs.primary.withValues(alpha: 0.12),
                      borderColor: cs.primary.withValues(alpha: 0.5),
                      borderStrokeWidth: 1,
                    ),
                  ]),
                if (current != null)
                  PolylineLayer(polylines: [
                    Polyline(points: [current, proposed], color: cs.onSurfaceVariant, strokeWidth: 2, pattern: StrokePattern.dashed(segments: const [6, 4])),
                  ]),
                MarkerLayer(markers: [
                  if (current != null)
                    Marker(point: current, width: 40, height: 40, alignment: Alignment.topCenter, child: Icon(Icons.location_on_rounded, key: const Key('pin-current'), size: 36, color: cs.outline)),
                  Marker(point: proposed, width: 44, height: 44, alignment: Alignment.topCenter, child: Icon(Icons.location_on_rounded, key: const Key('pin-proposed'), size: 40, color: cs.primary)),
                ]),
              ],
            ),
            Positioned(
              left: Space.s8,
              bottom: Space.s8,
              child: _MapChip(text: label),
            ),
            Positioned(
              right: Space.s8,
              top: Space.s8,
              child: _Legend(hasCurrent: current != null),
            ),
          ]),
        ),
      ),
    );
  }
}

class _MapChip extends StatelessWidget {
  const _MapChip({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s4),
      decoration: BoxDecoration(color: cs.surface.withValues(alpha: 0.92), borderRadius: Radii.brMd),
      child: Text(text, key: const Key('pin-move-label'), style: Theme.of(context).textTheme.labelMedium),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.hasCurrent});
  final bool hasCurrent;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme.labelSmall;
    Widget dot(Color c, String s) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: Space.s4),
          Text(s, style: t),
        ]);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s4),
      decoration: BoxDecoration(color: cs.surface.withValues(alpha: 0.92), borderRadius: Radii.brMd),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        if (hasCurrent) dot(cs.outline, l.adminPinCurrent),
        dot(cs.primary, l.adminPinProposed),
      ]),
    );
  }
}

/// One waiting correction on the approvals screen: the map, who and how, and approve / reject. A tap on the map or
/// the title opens the full review.
class PinProposalCard extends ConsumerWidget {
  const PinProposalCard({super.key, required this.p});
  final PinProposal p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final svc = ref.read(adminOpsServiceProvider);
    void open() => context.push('/admin/pins/${p.id}');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ListTile(
        title: Text(p.customerName),
        subtitle: Text([
          p.proposerName,
          pinMethodLabel(l, p.method),
          if (p.deviceDistanceM != null && p.deviceDistanceM! > 0) l.adminPinDistance(f.distance(p.deviceDistanceM!)),
          if (p.deviceMock) l.adminMock,
          if (p.photoMediaId != null) l.adminPinHasPhoto,
        ].join(' · ')),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: open,
      ),
      if (p.hasPoint)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.s16),
          child: GestureDetector(key: Key('pin-preview-${p.id}'), behavior: HitTestBehavior.opaque, onTap: open, child: AbsorbPointer(child: PinCompareMap(p: p))),
        ),
      const SizedBox(height: Space.s8),
      AdminDecideButtons(
        id: p.id,
        onApprove: () => adminDecide(context, ref, approve: true, title: l.adminPinApprovals, details: _details(l, f, p), send: (_) => svc.decidePin(p.id, approve: true), refresh: () => ref.invalidate(adminPinsProvider)),
        onReject: () => adminDecide(context, ref, approve: false, title: l.adminPinApprovals, details: _details(l, f, p), send: (why) => svc.decidePin(p.id, approve: false, reason: why), refresh: () => ref.invalidate(adminPinsProvider)),
      ),
    ]);
  }
}

List<String> _details(AppLocalizations l, Fmt f, PinProposal p) => [
      p.customerName,
      p.proposerName,
      if (p.moveM != null) l.adminPinMove(f.distance(p.moveM!)) else l.adminPinFirst,
    ];

/// The full review of one correction: a large map (pan and zoom), the photo, how it was picked, how sure the phone
/// was, a fake-location warning, the note, and approve / reject at the bottom. Opened from the approvals list; the
/// row comes from the same cached list.
class AdminPinReviewScreen extends ConsumerWidget {
  const AdminPinReviewScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return AdminGate(
      title: l.adminPinReviewTitle,
      anyOf: const [Perm.customerLocationApprove],
      builder: (context) {
        final r = ref.watch(adminPinsProvider).value;
        final p = r?.data?.where((x) => x.id == id).firstOrNull;
        if (r == null || (r.data == null && r.failure == null)) return const AdminLoading();
        if (p == null) {
          return r.failure != null
              ? AdminErrorView(failure: r.failure!, onRetry: () => ref.invalidate(adminPinsProvider))
              : EmptyState(key: const Key('pin-gone'), icon: Icons.task_alt_rounded, title: l.adminNothingWaiting, body: l.adminPinDecided);
        }
        return _Review(p: p);
      },
    );
  }
}

class _Review extends ConsumerWidget {
  const _Review({required this.p});
  final PinProposal p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final svc = ref.read(adminOpsServiceProvider);
    void after() {
      ref.invalidate(adminPinsProvider);
      if (context.canPop()) context.pop();
    }

    return Column(children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s16),
          children: [
            Text(p.customerName, style: t.titleMedium),
            if (p.customerCode.isNotEmpty) Text(p.customerCode, style: t.bodyMedium),
            const SizedBox(height: Space.s8),
            if (p.hasPoint) PinCompareMap(key: const Key('pin-review-map'), p: p, height: 320, interactive: true) else InfoBanner(icon: Icons.location_off_rounded, tone: BannerTone.warning, text: l.adminPinNoPoint),
            if (p.deviceMock) ...[
              const SizedBox(height: Space.s8),
              InfoBanner(key: const Key('pin-mock'), icon: Icons.gpp_maybe_rounded, tone: BannerTone.danger, text: l.adminPinMockWarn),
            ],
            const SizedBox(height: Space.cardGap),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                KeyValueRow(label: l.adminPinBy, value: Text(p.proposerName)),
                if (p.createdAt != null) KeyValueRow(label: l.adminRecordedAt, value: Text(f.dateTime(p.createdAt!))),
                KeyValueRow(label: l.adminMethod, value: Text(pinMethodLabel(l, p.method))),
                if (p.accuracyCircleM != null) KeyValueRow(label: l.adminPinAccuracyLabel, value: Text('±${f.distance(p.accuracyCircleM!.round())}')),
                if (p.deviceDistanceM != null && p.deviceDistanceM! > 0) KeyValueRow(label: l.adminPinPhoneAway, value: Text(f.distance(p.deviceDistanceM!))),
                KeyValueRow(label: l.adminPinMoveLabel, value: Text(p.moveM == null ? l.adminPinFirst : f.distance(p.moveM!))),
                if (p.autoApplied) Padding(padding: const EdgeInsets.only(top: Space.s4), child: Text(l.adminPinAutoApplied, style: t.bodySmall)),
                if (p.note != null && p.note!.trim().isNotEmpty) ...[
                  const Divider(height: Space.s24),
                  Text(p.note!, key: const Key('pin-note')),
                ],
              ]),
            ),
            if (p.photoMediaId != null) ...[
              SectionHeader(l.adminPinPhoto),
              _Photo(mediaId: p.photoMediaId!),
            ],
            if (p.customerId.isNotEmpty) ...[
              const SizedBox(height: Space.s8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(onPressed: () => context.push('/customers/${p.customerId}'), icon: const Icon(Icons.person_rounded), label: Text(l.adminPinOpenCustomer)),
              ),
            ],
          ],
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: Space.s8),
          child: AdminDecideButtons(
            id: 'review-${p.id}',
            onApprove: () => adminDecide(context, ref, approve: true, title: l.adminPinApprovals, details: _details(l, f, p), send: (_) => svc.decidePin(p.id, approve: true), refresh: after),
            onReject: () => adminDecide(context, ref, approve: false, title: l.adminPinApprovals, details: _details(l, f, p), send: (why) => svc.decidePin(p.id, approve: false, reason: why), refresh: after),
          ),
        ),
      ),
    ]);
  }
}

class _Photo extends ConsumerWidget {
  const _Photo({required this.mediaId});
  final String mediaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final url = ref.watch(adminMediaUrlProvider(mediaId));
    Widget box(Widget child) => ClipRRect(
          borderRadius: Radii.brMd,
          child: Container(height: 220, color: cs.surfaceContainer, alignment: Alignment.center, child: child),
        );
    return switch (url) {
      AsyncData(value: final String u) => box(Image.network(
          u,
          key: const Key('pin-photo'),
          fit: BoxFit.cover,
          width: double.infinity,
          semanticLabel: l.adminPinPhoto,
          errorBuilder: (_, _, _) => Text(l.adminPinPhotoFailed, key: const Key('pin-photo-failed')),
          loadingBuilder: (_, child, progress) => progress == null ? child : const CircularProgressIndicator(),
        )),
      AsyncLoading() => box(const CircularProgressIndicator()),
      _ => box(Text(l.adminPinPhotoFailed, key: const Key('pin-photo-failed'))),
    };
  }
}
