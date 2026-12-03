import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../../core/settings/ui_prefs.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/ui/common.dart';
import '../../../core/ui/refreshable.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_catalog_domain.dart';
import 'admin_domain.dart';
import 'admin_more_data.dart';
import 'admin_ops_screens.dart' show AdminGate, RowsCard, emptyLine;
import 'admin_widgets.dart';

/// Readable settings and audit (owner request 2026-12-03, contract 1.61.0): labels, groups and values in words from
/// the server's catalogs, never a raw key or code on the first look.

// ── Settings ────────────────────────────────────────────────────────────────

/// Settings grouped as the server orders them, each with its label, the value in force in words and where it comes
/// from (default / all branches / this branch), a search, and a sheet with the help, default, bounds and options.
/// Read only: each setting has its own validated form on admin-web.
class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  final _q = TextEditingController();
  bool _changedOnly = false;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AdminGate(
      title: l.adminSettingsTitle,
      anyOf: const [Perm.settingsManage],
      builder: (context) => PullToRefresh(
        onRefresh: () => adminRefresh(ref, adminSettingsProvider),
        child: AdminBody<SettingsCatalogView>(
          value: ref.watch(adminSettingsProvider),
          onRetry: () => ref.invalidate(adminSettingsProvider),
          builder: (cat) {
            final sections = [
              for (final (g, items) in cat.sections(_q.text))
                if (_changedOnly ? items.where((i) => i.changed).toList() : items case final list when list.isNotEmpty) (g, list),
            ];
            return [
              InfoBanner(icon: Icons.computer_rounded, tone: BannerTone.info, text: l.adminSettingsReadOnly),
              const SizedBox(height: Space.s12),
              TextField(
                key: const Key('admin-settings-search'),
                controller: _q,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: l.adminSettingsSearch,
                  border: const OutlineInputBorder(),
                  suffixIcon: _q.text.isEmpty
                      ? null
                      : IconButton(tooltip: l.actionClear, icon: const Icon(Icons.close_rounded), onPressed: () => setState(_q.clear)),
                ),
              ),
              const SizedBox(height: Space.s8),
              Align(
                alignment: Alignment.centerLeft,
                child: FilterChip(
                  key: const Key('admin-settings-changed'),
                  label: Text(l.adminSettingsChangedOnly),
                  selected: _changedOnly,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (v) => setState(() => _changedOnly = v),
                ),
              ),
              if (sections.isEmpty) emptyLine(l.adminNothingHere, key: const Key('admin-settings-none')),
              for (final (g, items) in sections) ...[
                SectionHeader(g.label, count: ref.watch(fmtProvider).num(items.length)),
                RowsCard(children: [for (final i in items) _SettingTile(item: i)]),
              ],
            ];
          },
        ),
      ),
    );
  }
}

String settingSourceLabel(AppLocalizations l, SettingSource s) => switch (s) {
      SettingSource.byDefault => l.adminSettingDefault,
      SettingSource.global => l.adminSettingGlobal,
      SettingSource.branch => l.adminSettingBranch,
    };

class _SettingTile extends StatelessWidget {
  const _SettingTile({required this.item});
  final SettingItem item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final muted = item.deprecated ? cs.onSurfaceVariant : null;
    return ListTile(
      key: Key('admin-setting-${item.key}'),
      title: Text(item.label, style: t.bodyLarge!.copyWith(color: muted)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: Space.s4),
        child: Wrap(spacing: Space.s8, runSpacing: Space.s4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          _Pill(text: settingSourceLabel(l, item.source), tone: item.source == SettingSource.byDefault ? null : context.semanticColors.info),
          if (item.deprecated) _Pill(text: l.adminSettingDeprecated, tone: null),
        ]),
      ),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 140),
        child: Text(
          item.formatted.isEmpty ? '—' : item.formatted,
          key: Key('admin-setting-value-${item.key}'),
          textAlign: TextAlign.end,
          style: t.titleSmall!.copyWith(color: muted, fontStyle: item.sensitive ? FontStyle.italic : null),
        ),
      ),
      onTap: () => showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => SettingSheet(item: item)),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.tone});
  final String text;
  final StatusStyle? tone;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = tone?.fg ?? cs.onSurfaceVariant;
    final bg = tone?.bg ?? cs.surfaceContainerHighest;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s8, vertical: Space.s2),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.brXs),
      child: Text(text, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: fg)),
    );
  }
}

/// One setting in full: label, help, the value in force and its source, the default, bounds and options, when it
/// last changed, and the key (small, for someone looking it up on admin-web).
class SettingSheet extends ConsumerWidget {
  const SettingSheet({super.key, required this.item});
  final SettingItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    String n(double v) => f.num(v == v.roundToDouble() ? v.toInt() : v);
    final bounds = switch ((item.min, item.max)) {
      (final lo?, final hi?) => l.adminSettingBetween(n(lo), n(hi)),
      (final lo?, null) => l.adminSettingAtLeast(n(lo)),
      (null, final hi?) => l.adminSettingAtMost(n(hi)),
      _ => null,
    };
    return SafeArea(
      child: SingleChildScrollView(
        key: Key('admin-setting-sheet-${item.key}'),
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(item.label, style: t.titleLarge),
          if (item.help.isNotEmpty) ...[
            const SizedBox(height: Space.s8),
            Text(item.help, style: t.bodyLarge),
          ],
          const SizedBox(height: Space.s16),
          AppCard(
            child: Column(children: [
              KeyValueRow(label: l.adminSettingNow, value: Text(item.formatted.isEmpty ? '—' : item.formatted, style: t.titleMedium)),
              KeyValueRow(label: l.adminSettingFrom, value: Text(settingSourceLabel(l, item.source))),
              if (item.defaultFormatted.isNotEmpty) KeyValueRow(label: l.adminSettingDefaultValue, value: Text(item.defaultFormatted)),
              if (bounds != null) KeyValueRow(label: l.adminSettingAllowed, value: Text(bounds)),
              if (item.options.isNotEmpty) KeyValueRow(label: l.adminSettingOptions, value: Text(item.options.join(' · '))),
              KeyValueRow(label: l.adminSettingPerBranch, value: Text(item.branchOverridable ? l.adminYes : l.adminNo)),
              if (item.updatedAt != null) KeyValueRow(label: l.adminSettingUpdated, value: Text(f.dateTime(item.updatedAt!))),
            ]),
          ),
          if (item.deprecated) ...[
            const SizedBox(height: Space.s8),
            InfoBanner(icon: Icons.history_toggle_off_rounded, tone: BannerTone.warning, text: l.adminSettingDeprecatedNote),
          ],
          const SizedBox(height: Space.s12),
          SelectableText(item.key, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
        ]),
      ),
    );
  }
}

// ── Audit ───────────────────────────────────────────────────────────────────

/// The audit log of one Dhaka day: group chips from the catalog, each entry as "what happened" (the action in
/// words), who (name · branch code) → about whom (name and code), the server's one-line summary and the time; a tap
/// opens the before / after with the changed fields first.
class AdminAuditScreen extends ConsumerStatefulWidget {
  const AdminAuditScreen({super.key});

  @override
  ConsumerState<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends ConsumerState<AdminAuditScreen> {
  late String _date = ref.read(clockProvider).businessDate();
  String? _group;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final today = ref.read(clockProvider).businessDate();
    return AdminGate(
      title: l.adminAuditTitle,
      anyOf: const [Perm.auditView],
      builder: (context) {
        final ask = (date: _date, group: _group);
        final groups = ref.watch(adminAuditGroupsProvider).value?.data ?? const [];
        return Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(key: const Key('admin-day-prev'), tooltip: l.adminPrevDay, icon: const Icon(Icons.chevron_left_rounded), onPressed: () => setState(() => _date = shiftDate(_date, -1))),
            Text(_date == today ? l.adminTodayDate(f.date(_date)) : f.date(_date, withYear: true), style: Theme.of(context).textTheme.titleSmall),
            IconButton(
              key: const Key('admin-day-next'),
              tooltip: l.adminNextDay,
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: _date.compareTo(today) >= 0 ? null : () => setState(() => _date = shiftDate(_date, 1)),
            ),
          ]),
          if (groups.isNotEmpty)
            SizedBox(
              height: 56,
              child: ListView(
                key: const Key('admin-audit-groups'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                children: [
                  for (final g in [(key: null, label: l.adminAuditAll), ...groups.map((g) => (key: g.key, label: g.label))])
                    Padding(
                      padding: const EdgeInsets.only(right: Space.s8),
                      child: ChoiceChip(
                        key: Key('admin-audit-group-${g.key ?? 'all'}'),
                        label: Text(g.label),
                        selected: _group == g.key,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) => setState(() => _group = g.key),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: PullToRefresh(
              onRefresh: () => adminRefresh(ref, adminAuditProvider(ask)),
              child: AdminBody<List<AuditItem>>(
                value: ref.watch(adminAuditProvider(ask)),
                onRetry: () => ref.invalidate(adminAuditProvider(ask)),
                builder: (rows) => [
                  if (rows.isEmpty)
                    emptyLine(l.adminNothingHere, key: const Key('admin-audit-empty'))
                  else
                    RowsCard(children: [for (final a in rows) _AuditTile(a: a)]),
                ],
              ),
            ),
          ),
        ]);
      },
    );
  }
}

class _AuditTile extends ConsumerWidget {
  const _AuditTile({required this.a});
  final AuditItem a;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final who = a.target == null ? a.actor : l.adminAuditWhoTarget(a.actor, a.target!);
    return ListTile(
      key: Key('admin-audit-${a.id}'),
      leading: Icon(auditGroupIcon(a.group), color: cs.primary),
      title: Text(a.label),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(who, style: t.bodyMedium),
        if (a.summary.isNotEmpty && a.summary != a.label) Text(a.summary, style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis),
      ]),
      trailing: a.at == null ? null : Text(f.time(a.at!), style: t.bodySmall),
      onTap: () => showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => AuditSheet(a: a)),
    );
  }
}

/// An icon per catalog group; an unknown group gets the generic one.
IconData auditGroupIcon(String group) => switch (group) {
      'attendance' => Icons.how_to_reg_rounded,
      'collections' || 'money' || 'cash' => Icons.payments_rounded,
      'customers' => Icons.storefront_rounded,
      'users' || 'staff' || 'rbac' || 'access' => Icons.badge_rounded,
      'settings' || 'flags' || 'system' => Icons.tune_rounded,
      'devices' => Icons.smartphone_rounded,
      'hr' || 'targets' => Icons.flag_rounded,
      'notifications' || 'broadcasts' => Icons.campaign_rounded,
      'erp' || 'sync' => Icons.sync_rounded,
      _ => Icons.history_rounded,
    };

/// One audit entry in full: what, who → whom, when, the reason, and the before / after with changed fields first.
class AuditSheet extends ConsumerWidget {
  const AuditSheet({super.key, required this.a});
  final AuditItem a;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = ref.watch(fmtProvider);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sem = context.semanticColors;
    final diff = auditDiff(a.before, a.after);
    return SafeArea(
      child: SingleChildScrollView(
        key: Key('admin-audit-sheet-${a.id}'),
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.s24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(a.label, style: t.titleLarge),
          if (a.summary.isNotEmpty && a.summary != a.label) ...[
            const SizedBox(height: Space.s8),
            Text(a.summary, style: t.bodyLarge),
          ],
          const SizedBox(height: Space.s12),
          AppCard(
            child: Column(children: [
              KeyValueRow(label: l.adminAuditBy, value: Text(a.actor)),
              if (a.target != null) KeyValueRow(label: l.adminAuditAbout, value: Text(a.target!)),
              if (a.at != null) KeyValueRow(label: l.adminAuditWhen, value: Text(f.dateTime(a.at!))),
              if (a.reason != null) KeyValueRow(label: l.adminReasonLabel, value: Text(a.reason!)),
            ]),
          ),
          if (diff.isNotEmpty) ...[
            SectionHeader(l.adminAuditChanges),
            AppCard(
              key: const Key('admin-audit-diff'),
              padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s8),
              child: Column(children: [
                for (var i = 0; i < diff.length; i++) ...[
                  if (i > 0) const Divider(height: Space.s16),
                  Semantics(
                    container: true,
                    label: l.adminAuditDiffLine(diff[i].field, diff[i].before ?? '—', diff[i].after ?? '—'),
                    excludeSemantics: true,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(diff[i].field, style: t.labelMedium!.copyWith(color: cs.onSurfaceVariant)),
                      const SizedBox(height: Space.s2),
                      if (diff[i].changed)
                        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: Space.s4, children: [
                          Text(diff[i].before ?? '—', style: t.bodyMedium!.copyWith(color: sem.danger.fg, decoration: TextDecoration.lineThrough)),
                          Icon(Icons.arrow_forward_rounded, size: 16, color: cs.onSurfaceVariant),
                          Text(diff[i].after ?? '—', style: t.bodyMedium!.copyWith(color: sem.success.fg, fontWeight: FontWeight.w600)),
                        ])
                      else
                        Text(diff[i].after ?? diff[i].before ?? '—', style: t.bodyMedium!.copyWith(color: cs.onSurfaceVariant)),
                    ]),
                  ),
                ],
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}
