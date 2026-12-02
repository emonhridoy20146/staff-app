import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_actions.dart';
import 'admin_more_screens.dart';
import 'admin_domain.dart';
import 'admin_ops_data.dart';
import 'admin_ops_domain.dart';
import 'admin_ops_screens.dart';
import 'admin_widgets.dart';

/// Admin phase 2, operations (FR-M-099): customer and staff lookup, approvals, staff details, targets.

// ── Lookup ──────────────────────────────────────────────────────────────────

/// Search customers and staff on the server (`GET /search`). A customer opens the app's own customer page (the
/// office user's phone holds every customer in scope); a staff member opens the staff page.
class AdminLookupScreen extends ConsumerStatefulWidget {
  const AdminLookupScreen({super.key});

  @override
  ConsumerState<AdminLookupScreen> createState() => _AdminLookupScreenState();
}

class _AdminLookupScreenState extends ConsumerState<AdminLookupScreen> {
  final _q = TextEditingController();
  String? _asked;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _search() {
    if (!searchQueryValid(_q.text)) return;
    setState(() => _asked = _q.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final asked = _asked;
    return AdminGate(
      title: l.adminLookupTitle,
      anyOf: const [Perm.customerView, Perm.userView],
      builder: (context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, Space.s8),
          child: TextField(
            key: const Key('admin-lookup-field'),
            controller: _q,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText: l.adminLookupHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(key: const Key('admin-lookup-go'), tooltip: l.adminLookupTitle, icon: const Icon(Icons.arrow_forward_rounded), onPressed: _search),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(
          child: asked == null
              ? Padding(padding: const EdgeInsets.all(Space.s16), child: Text(l.adminLookupHelp))
              : AdminBody<List<SearchHit>>(
                  value: ref.watch(adminSearchProvider(asked)),
                  onRetry: () => ref.invalidate(adminSearchProvider(asked)),
                  builder: (hits) => [
                    if (hits.isEmpty)
                      emptyLine(l.adminNothingHere, key: const Key('admin-lookup-empty'))
                    else
                      RowsCard(children: [
                        for (final h in hits)
                          ListTile(
                            key: Key('admin-hit-${h.type}-${h.id}'),
                            leading: Icon(h.type == 'user' ? Icons.badge_rounded : Icons.person_rounded),
                            title: Text(h.title),
                            subtitle: Text([h.subtitle, if (h.onlyReturned) l.adminOnlyReturned].where((s) => s.isNotEmpty).join(' · ')),
                            onTap: switch (h.type) {
                              'customer' when !h.onlyReturned => () => context.push('/customers/${h.id}'),
                              'user' => () => context.push('/admin/staff/${h.id}'),
                              _ => null,
                            },
                          ),
                      ]),
                  ],
                ),
        ),
      ]),
    );
  }
}

// ── Approvals ───────────────────────────────────────────────────────────────

/// Everything waiting for an office decision that the contract lets the phone decide: leave, pin corrections,
/// staff tags and new phones. Each part shows only with its key; approve needs a tap and a confirmation, reject a
/// reason too.
class AdminApprovalsScreen extends ConsumerWidget {
  const AdminApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final a = ref.watch(accessProvider);
    return AdminGate(
      title: l.adminApprovalsTitle,
      anyOf: const [Perm.attendanceManage, Perm.customerLocationApprove, Perm.tagApprove, Perm.deviceManage],
      builder: (context) => PullToRefresh(
        onRefresh: () async {
          ref.invalidate(adminLeaveProvider);
          ref.invalidate(adminPinsProvider);
          ref.invalidate(adminTagReviewProvider);
          ref.invalidate(adminDevicesProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s32),
          children: [
            if (a.can(Perm.attendanceManage)) const _LeavePart(),
            if (a.can(Perm.customerLocationApprove)) const _PinsPart(),
            if (a.can(Perm.tagApprove)) const _TagsPart(),
            if (a.can(Perm.deviceManage)) const _DevicesPart(),
          ],
        ),
      ),
    );
  }
}

/// One part of the approvals screen: header with count, then rows, an error line, or "nothing waiting".
class _Part<T extends Object> extends ConsumerWidget {
  const _Part({required this.title, required this.value, required this.onRetry, required this.count, required this.rows});
  final String title;
  final AsyncValue<AdminResult<T>> value;
  final VoidCallback onRetry;
  final int Function(T) count;
  final List<Widget> Function(T) rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final r = value.value;
    final data = r?.data;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(title, count: data == null ? null : f.num(count(data))),
      if (r == null)
        const Padding(padding: EdgeInsets.all(Space.s16), child: Center(child: CircularProgressIndicator()))
      else if (data == null)
        InfoBanner(icon: adminErrorIcon(r.error!), tone: BannerTone.warning, text: adminErrorText(l, r.failure!), onTap: onRetry)
      else ...[
        if (r.failure != null) AdminStateLine(result: r),
        if (count(data) == 0) emptyLine(l.adminNothingWaiting) else RowsCard(children: rows(data)),
      ],
    ]);
  }
}

/// Approve / reject buttons of one row (48 dp).
class _DecideButtons extends StatelessWidget {
  const _DecideButtons({required this.id, required this.onApprove, this.onReject});
  final String id;
  final VoidCallback onApprove;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.s16, 0, Space.s16, Space.s8),
      child: Row(children: [
        if (onReject != null) ...[
          Expanded(child: SizedBox(height: 48, child: OutlinedButton(key: Key('admin-reject-$id'), onPressed: onReject, child: Text(l.actionReject)))),
          const SizedBox(width: Space.s8),
        ],
        Expanded(child: SizedBox(height: 48, child: FilledButton(key: Key('admin-approve-$id'), onPressed: onApprove, child: Text(l.adminApprove)))),
      ]),
    );
  }
}

Future<void> _decide(
  BuildContext context,
  WidgetRef ref, {
  required bool approve,
  required String title,
  required List<String> details,
  required Future<AdminFailure?> Function(String? reason) send,
  required VoidCallback refresh,
}) async {
  final l = AppLocalizations.of(context);
  final reason = await askDecision(context, title: title, details: details, confirmLabel: approve ? l.adminApprove : l.actionReject, reasonRequired: !approve, danger: !approve);
  if (reason == null || !context.mounted) return;
  if (await runDecision(context, ref, () => send(approve ? null : reason), done: approve ? l.adminApproved : l.adminRejected)) refresh();
}

class _LeavePart extends ConsumerWidget {
  const _LeavePart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final svc = ref.read(adminOpsServiceProvider);
    return _Part<List<LeaveRow>>(
      title: l.adminLeaveTitle,
      value: ref.watch(adminLeaveProvider),
      onRetry: () => ref.invalidate(adminLeaveProvider),
      count: (r) => r.length,
      rows: (rows) => [
        for (final r in rows)
          Column(key: Key('admin-leave-${r.id}'), children: [
            ListTile(
              title: Text(r.userName),
              subtitle: Text([l.adminLeaveDates(f.date(r.from), f.date(r.to), f.num(r.days)), leaveTypeLabel(l, r.type), if (r.reason != null && r.reason!.isNotEmpty) r.reason!].join(' · ')),
            ),
            _DecideButtons(
                id: r.id,
                onApprove: () => _decide(context, ref, approve: true, title: l.adminLeaveTitle, details: [r.userName, l.adminLeaveDates(f.date(r.from), f.date(r.to), f.num(r.days))], send: (_) => svc.decideLeave(r.id, approve: true), refresh: () => ref.invalidate(adminLeaveProvider)),
                onReject: () => _decide(context, ref, approve: false, title: l.adminLeaveTitle, details: [r.userName, l.adminLeaveDates(f.date(r.from), f.date(r.to), f.num(r.days))], send: (why) => svc.decideLeave(r.id, approve: false, reason: why), refresh: () => ref.invalidate(adminLeaveProvider)),
              ),
          ]),
      ],
    );
  }
}

String leaveTypeLabel(AppLocalizations l, String t) => switch (t) {
      'casual' => l.adminLeaveCasual,
      'sick' => l.adminLeaveSick,
      _ => l.adminLeaveOther,
    };

class _PinsPart extends ConsumerWidget {
  const _PinsPart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final svc = ref.read(adminOpsServiceProvider);
    return _Part<List<PinProposal>>(
      title: l.adminPinApprovals,
      value: ref.watch(adminPinsProvider),
      onRetry: () => ref.invalidate(adminPinsProvider),
      count: (r) => r.length,
      rows: (rows) => [
        for (final p in rows)
          Column(key: Key('admin-pin-${p.id}'), children: [
            ListTile(
              title: Text(p.customerName),
              subtitle: Text([
                p.proposerName,
                if (p.deviceDistanceM != null) l.adminPinDistance(f.distance(p.deviceDistanceM!)),
                if (p.deviceMock) l.adminMock,
                if (!p.hasCurrentPin) l.adminPinFirst,
                if (p.note != null && p.note!.isNotEmpty) p.note!,
              ].join(' · ')),
              trailing: const Icon(Icons.map_rounded),
              onTap: p.customerId.isEmpty ? null : () => context.push('/customers/${p.customerId}'),
            ),
            _DecideButtons(
              id: p.id,
              onApprove: () => _decide(context, ref, approve: true, title: l.adminPinApprovals, details: [p.customerName, p.proposerName], send: (_) => svc.decidePin(p.id, approve: true), refresh: () => ref.invalidate(adminPinsProvider)),
              onReject: () => _decide(context, ref, approve: false, title: l.adminPinApprovals, details: [p.customerName, p.proposerName], send: (why) => svc.decidePin(p.id, approve: false, reason: why), refresh: () => ref.invalidate(adminPinsProvider)),
            ),
          ]),
      ],
    );
  }
}

class _TagsPart extends ConsumerWidget {
  const _TagsPart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final svc = ref.read(adminOpsServiceProvider);
    return _Part<List<TagReview>>(
      title: l.adminTagsTitle,
      value: ref.watch(adminTagReviewProvider),
      onRetry: () => ref.invalidate(adminTagReviewProvider),
      count: (r) => r.length,
      rows: (rows) => [
        for (final t in rows)
          Column(key: Key('admin-tag-${t.eventId}'), children: [
            ListTile(
              title: Text(t.customerName),
              subtitle: Text([
                t.kind == 'balance_cleared' ? l.adminTagCleared : l.adminTagAsked(t.requestedBy),
                if (t.reason != null && t.reason!.isNotEmpty) t.reason!,
                l.adminOutstanding(f.money(t.outstandingPoisha)),
              ].join(' · ')),
              onTap: t.customerId.isEmpty ? null : () => context.push('/customers/${t.customerId}'),
            ),
            _DecideButtons(
              id: t.eventId,
              onApprove: () => _decide(context, ref, approve: true, title: l.adminTagsTitle, details: [t.customerName], send: (_) => svc.decideTag(t.eventId, approve: true), refresh: () => ref.invalidate(adminTagReviewProvider)),
              onReject: () => _decide(context, ref, approve: false, title: l.adminTagsTitle, details: [t.customerName], send: (why) => svc.decideTag(t.eventId, approve: false, reason: why), refresh: () => ref.invalidate(adminTagReviewProvider)),
            ),
          ]),
      ],
    );
  }
}

class _DevicesPart extends ConsumerWidget {
  const _DevicesPart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final svc = ref.read(adminOpsServiceProvider);
    return _Part<({List<DeviceRow> pending, Map<String, String> names})>(
      title: l.adminDevicesTitle,
      value: ref.watch(adminDevicesProvider),
      onRetry: () => ref.invalidate(adminDevicesProvider),
      count: (d) => d.pending.length,
      rows: (d) => [
        for (final dev in d.pending)
          Column(key: Key('admin-device-${dev.id}'), children: [
            ListTile(
              title: Text(d.names[dev.userId] ?? dev.userId),
              subtitle: Text([
                dev.model,
                if (dev.androidVersion != null) 'Android ${dev.androidVersion}',
                if (dev.likelyReinstall) l.adminDeviceReinstall,
                if (dev.rooted || dev.emulator) l.adminDeviceUnsafe,
                if (dev.lastSeenAt != null) f.dateTime(dev.lastSeenAt!),
              ].join(' · ')),
            ),
            _DecideButtons(
              id: dev.id,
              onApprove: () => _decide(
                context,
                ref,
                approve: true,
                title: l.adminDevicesTitle,
                details: [d.names[dev.userId] ?? dev.userId, dev.model, l.adminDeviceApproveNote],
                send: (_) => svc.approveDevice(dev.id),
                refresh: () => ref.invalidate(adminDevicesProvider),
              ),
            ),
          ]),
      ],
    );
  }
}

// ── Staff ───────────────────────────────────────────────────────────────────

String roleLabel(AppLocalizations l, String r) => switch (r) {
      'super_admin' => l.adminRoleSuperAdmin,
      'area_manager' => l.adminRoleAreaManager,
      'branch_manager' => l.adminRoleBranchManager,
      'field_staff' => l.adminRoleFieldStaff,
      'viewer' => l.adminRoleViewer,
      _ => r,
    };

class AdminStaffScreen extends ConsumerStatefulWidget {
  const AdminStaffScreen({super.key});

  @override
  ConsumerState<AdminStaffScreen> createState() => _AdminStaffScreenState();
}

class _AdminStaffScreenState extends ConsumerState<AdminStaffScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AdminGate(
      title: l.adminStaffTitle,
      anyOf: const [Perm.userView],
      builder: (context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.s8, Space.screen, 0),
          child: TextField(
            key: const Key('admin-staff-filter'),
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(hintText: l.adminStaffFilterHint, prefixIcon: const Icon(Icons.filter_list_rounded), border: const OutlineInputBorder()),
          ),
        ),
        Expanded(
          child: PullToRefresh(
            onRefresh: () => ref.refresh(adminStaffProvider.future),
            child: AdminBody<List<StaffUser>>(
              value: ref.watch(adminStaffProvider),
              onRetry: () => ref.invalidate(adminStaffProvider),
              builder: (all) {
                final rows = filterStaff(all, _q);
                return [
                  if (rows.isEmpty)
                    emptyLine(l.adminNothingHere)
                  else
                    RowsCard(children: [
                      for (final u in rows)
                        ListTile(
                          key: Key('admin-staff-${u.id}'),
                          title: Text(u.name),
                          subtitle: Text([roleLabel(l, u.role), ?u.employeeCode, if (!u.active) l.adminInactive].join(' · ')),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.push('/admin/staff/${u.id}'),
                        ),
                    ]),
                ];
              },
            ),
          ),
        ),
      ]),
    );
  }
}

class AdminStaffDetailScreen extends ConsumerWidget {
  const AdminStaffDetailScreen({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final a = ref.watch(accessProvider);
    final today = ref.read(clockProvider).businessDate();
    return AdminGate(
      title: l.adminStaffTitle,
      anyOf: const [Perm.userView],
      builder: (context) => PullToRefresh(
        onRefresh: () => ref.refresh(adminStaffDetailProvider(userId).future),
        child: AdminBody<StaffDetail>(
          value: ref.watch(adminStaffDetailProvider(userId)),
          onRetry: () => ref.invalidate(adminStaffDetailProvider(userId)),
          builder: (d) {
            final u = d.user;
            final h = d.health;
            return [
              AppCard(
                key: const Key('admin-staff-card'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u.name, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: Space.s8),
                  KeyValueRow(label: l.adminRole, value: Text(roleLabel(l, u.role))),
                  if (u.employeeCode != null) KeyValueRow(label: l.adminEmployeeCode, value: Text(u.employeeCode!)),
                  if (u.phone != null) KeyValueRow(label: l.adminPhone, value: Text(u.phone!)),
                  KeyValueRow(label: l.adminDayStatus, value: Text(u.active ? l.adminActive : l.adminInactive)),
                  if (u.cashLimitPoisha != null) KeyValueRow(label: l.adminCashLimitLabel, value: Text(f.money(u.cashLimitPoisha!))),
                  if (u.lastLoginAt != null) KeyValueRow(label: l.adminLastLogin, value: Text(f.dateTime(u.lastLoginAt!))),
                ]),
              ),
              if (a.can(Perm.attendanceView) || a.can(Perm.payrollView) || a.can(Perm.targetView)) ...[
                const SizedBox(height: Space.s8),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    key: const Key('admin-staff-hr'),
                    icon: const Icon(Icons.badge_rounded),
                    label: Text(l.adminHrTitle),
                    onPressed: () => context.push(Uri(path: '/admin/staff/${u.id}/hr', queryParameters: {'name': u.name}).toString()),
                  ),
                ),
              ],
              if (a.can(Perm.attendanceView)) ...[
                const SizedBox(height: Space.s8),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    key: const Key('admin-staff-today'),
                    icon: const Icon(Icons.how_to_reg_rounded),
                    label: Text(l.adminBoardTitle),
                    onPressed: () => context.push(Uri(path: '/admin/attendance/${u.id}/$today', queryParameters: {'name': u.name}).toString()),
                  ),
                ),
              ],
              if (a.can(Perm.userManage)) ...[
                SectionHeader(l.adminAccountTitle),
                StaffAccountActions(userId: u.id, name: u.name, active: u.active, onChanged: () => ref.invalidate(adminStaffDetailProvider(userId))),
              ],
              if (h != null) ...[
                SectionHeader(l.adminPhoneHealth),
                AppCard(
                  key: const Key('admin-staff-health'),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    KeyValueRow(label: l.adminAppVersion, value: Text(h.appVersion ?? '—')),
                    KeyValueRow(label: l.adminLastSync, value: Text(h.lastSyncAt == null ? '—' : f.dateTime(h.lastSyncAt!))),
                    KeyValueRow(label: l.adminWaitingOnPhone, value: Text(l.adminWaitingCounts(f.num(h.outboxPending), f.num(h.mediaPending)))),
                    if (h.mediaFailed > 0) KeyValueRow(label: l.adminPhotosFailed, value: Text(f.num(h.mediaFailed))),
                    if (h.gpsOn != null) KeyValueRow(label: 'GPS', value: Text(h.gpsOn! ? l.adminOn : l.adminTrackGpsOff)),
                    if (h.locationPermission != null) KeyValueRow(label: l.adminLocationPermission, value: Text(h.locationPermission!)),
                    if (h.batteryOptimized == true) Text(l.adminTrackBattery),
                    if (h.lastError != null) Text(h.lastError!, style: Theme.of(context).textTheme.bodySmall),
                  ]),
                ),
              ],
              if (d.devices.isNotEmpty) ...[
                SectionHeader(l.adminDevicesTitle),
                RowsCard(children: [
                  for (final dev in d.devices)
                    ListTile(
                      title: Text(dev.model),
                      subtitle: Text([deviceStatusLabel(l, dev.status), if (dev.appVersion != null) dev.appVersion!, if (dev.lastSeenAt != null) f.dateTime(dev.lastSeenAt!)].join(' · ')),
                      trailing: dev.status == 'active' && a.can(Perm.deviceManage)
                          ? IconButton(
                              key: Key('admin-unbind-${dev.id}'),
                              tooltip: l.adminUnbind,
                              icon: const Icon(Icons.link_off_rounded),
                              onPressed: () => unbindDevice(context, ref, deviceId: dev.id, name: u.name, model: dev.model, onDone: () => ref.invalidate(adminStaffDetailProvider(userId))),
                            )
                          : null,
                    ),
                ]),
              ],
            ];
          },
        ),
      ),
    );
  }
}

String deviceStatusLabel(AppLocalizations l, String s) => switch (s) {
      'active' => l.adminActive,
      'pending_approval' => l.adminDevicePending,
      'unbound' => l.adminDeviceUnbound,
      _ => s,
    };

// ── Targets ─────────────────────────────────────────────────────────────────

class AdminTargetsScreen extends ConsumerWidget {
  const AdminTargetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final today = ref.read(clockProvider).businessDate();
    return AdminGate(
      title: l.adminTargetsTitle,
      anyOf: const [Perm.targetView],
      builder: (context) => PullToRefresh(
        onRefresh: () => ref.refresh(adminTargetsProvider(today).future),
        child: AdminBody<List<TargetRow>>(
          value: ref.watch(adminTargetsProvider(today)),
          onRetry: () => ref.invalidate(adminTargetsProvider(today)),
          builder: (rows) => [
            Text(l.adminTargetsNote, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Space.s8),
            if (rows.isEmpty)
              emptyLine(l.adminNothingHere)
            else
              RowsCard(children: [
                for (final t in rows)
                  ListTile(
                    key: Key('admin-target-${t.userId}'),
                    title: Text(t.name),
                    subtitle: Text(!t.workingDay ? l.adminDayOff : [l.adminVisitsTarget(f.dec(t.visits)), t.personal ? l.adminTargetPersonal : l.adminTargetBranch].join(' · ')),
                    trailing: Text(t.workingDay ? f.money(t.amountPoisha) : '—'),
                  ),
              ]),
          ],
        ),
      ),
    );
  }
}
