import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../customer_providers.dart';
import '../domain/customer.dart';
import '../domain/work_marks.dart';

/// Four small marks on a customer row (FR-M-038): visited, money, promise
/// and map pin, for the current month, in every filter. A mark that is "on"
/// has its status colour and icon; one that is "off" is a grey outline. Each
/// has its meaning in words for TalkBack (never colour alone).
class WorkMarksRow extends ConsumerWidget {
  const WorkMarksRow({super.key, required this.customer, this.large = false});
  final Customer customer;

  /// The Home row's bigger marks (owner request 2026-11-23): 32 dp boxes with 20 dp icons instead of 22/14.
  final bool large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final m = workMarksFor(ref, customer);
    final sc = context.statusColors;
    final sem = context.semanticColors;
    // On a narrow row (Today, with its action button) the four marks shrink
    // a little instead of running over the edge.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
      _Mark(
        large: large,
        on: m.visit != VisitMark.none,
        style: m.visit == VisitMark.today ? sem.success : sem.info,
        icon: Icons.directions_walk_rounded,
        label: switch (m.visit) { VisitMark.today => l.marksVisitToday, VisitMark.month => l.marksVisitMonth, VisitMark.none => l.marksVisitNone },
      ),
      // FR-M-086: money of this month that was not for the current promise (paid earlier, then a new promise; or
      // the latest promise broken / partly kept) is drawn muted, never the calm green.
      _Mark(
        large: large,
        on: m.money != MoneyMark.none,
        muted: m.moneyMuted,
        style: sc.of(m.money == MoneyMark.pending ? AppStatus.pending : AppStatus.paid),
        icon: m.money == MoneyMark.pending ? Icons.cloud_upload_outlined : Icons.payments_rounded,
        label: [
          switch (m.money) { MoneyMark.paid => l.marksPaid, MoneyMark.pending => l.marksPending, MoneyMark.none => l.marksPaidNone },
          if (m.moneyMuted) l.marksPaidEarlier,
        ].join(', '),
      ),
      _Mark(
        large: large,
        on: m.promise != PromiseMark.none,
        style: switch (m.promise) {
          PromiseMark.broken => sem.danger,
          PromiseMark.partial => sem.warning,
          _ => sc.of(AppStatus.promised),
        },
        icon: switch (m.promise) {
          PromiseMark.broken => Icons.heart_broken_rounded,
          PromiseMark.partial => Icons.incomplete_circle_rounded,
          _ => Icons.handshake_rounded,
        },
        label: switch (m.promise) {
          PromiseMark.open => l.marksPromiseOpen,
          PromiseMark.broken => l.marksPromiseBroken,
          PromiseMark.partial => l.marksPromisePartial,
          PromiseMark.none => l.marksPromiseNone,
        },
      ),
      _Mark(
        large: large,
        on: true,
        style: m.pin ? sem.success : sem.danger,
        icon: m.pin ? Icons.location_on_rounded : Icons.location_off_rounded,
        label: m.pin ? l.marksPinSet : l.marksPinMissing,
      ),
    ]),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.on, required this.style, required this.icon, required this.label, this.large = false, this.muted = false});
  final bool large;
  final bool on;

  /// On, but quiet: the neutral container with the icon in the outline colour and a hairline (FR-M-086).
  final bool muted;
  final StatusStyle style;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: label,
      child: Container(
        key: large ? const ValueKey('work-mark-large') : null,
        width: large ? 32 : 22,
        height: large ? 32 : 22,
        margin: EdgeInsetsDirectional.only(end: large ? Space.s8 : Space.s4),
        decoration: BoxDecoration(
          color: on ? (muted ? cs.surfaceContainerHigh : style.bg) : null,
          borderRadius: Radii.brSm,
          border: on && !muted ? null : Border.all(color: cs.outlineVariant),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: large ? 20 : 14, color: on ? (muted ? cs.onSurfaceVariant : style.fg) : cs.outline),
      ),
    );
  }
}
