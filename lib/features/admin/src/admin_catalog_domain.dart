import '../../../core/api/api_models.dart';
import 'admin_ops_domain.dart' show i18n;

/// Readable settings and audit (contract 1.61.0, FR-SET-004 / FR-AUD-005; owner request 2026-12-03): the server's
/// catalogs give every setting and every audit action a bn/en label, a group and words for the value, so the phone
/// never shows a raw key or code.

String _str(Object? v) => v is String ? v : '';
DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;

/// A catalog group (`CatalogGroup`): key and label in the app's language.
typedef CatalogGroupLabel = ({String key, String label});

List<CatalogGroupLabel> _groups(Object? raw, String lang) => [
      for (final g in (raw as List?) ?? const [])
        if (g is Json) (key: _str(g['key']), label: i18n(g['label'], lang).isEmpty ? _str(g['key']) : i18n(g['label'], lang)),
    ];

/// Where a setting's value in force comes from.
enum SettingSource { byDefault, global, branch }

SettingSource _source(Object? v) => switch (v) {
      'branch' => SettingSource.branch,
      'global' => SettingSource.global,
      _ => SettingSource.byDefault,
    };

/// One setting (`SettingsCatalogItem`) as read.
class SettingItem {
  const SettingItem({
    required this.key,
    required this.group,
    required this.label,
    required this.help,
    required this.formatted,
    required this.defaultFormatted,
    required this.source,
    this.unit,
    this.min,
    this.max,
    this.options = const [],
    this.sensitive = false,
    this.deprecated = false,
    this.branchOverridable = false,
    this.exposeToApp = false,
    this.updatedAt,
  });

  factory SettingItem.fromJson(Json j, String lang) => SettingItem(
        key: _str(j['key']),
        group: _str(j['group']),
        label: i18n(j['label'], lang).isEmpty ? _str(j['key']) : i18n(j['label'], lang),
        help: i18n(j['help'], lang),
        formatted: i18n(j['formatted'], lang),
        defaultFormatted: i18n(j['defaultFormatted'], lang),
        source: _source(j['source']),
        unit: j['unit'] as String?,
        min: (j['min'] as num?)?.toDouble(),
        max: (j['max'] as num?)?.toDouble(),
        options: [
          for (final o in (j['options'] as List?) ?? const [])
            if (o is Json) i18n(o['label'], lang).isEmpty ? _str(o['value']) : i18n(o['label'], lang),
        ],
        sensitive: j['sensitive'] == true,
        deprecated: j['deprecated'] == true,
        branchOverridable: j['branchOverridable'] == true,
        exposeToApp: j['exposeToApp'] == true,
        updatedAt: _time(j['updatedAt']),
      );

  final String key;
  final String group;
  final String label;
  final String help;

  /// The value in force in words ("৳50,000", "30 মিনিট", "চালু"); "Hidden" for a sensitive one without the key.
  final String formatted;
  final String defaultFormatted;
  final SettingSource source;
  final String? unit;
  final double? min;
  final double? max;

  /// The option labels of an enum setting.
  final List<String> options;
  final bool sensitive;
  final bool deprecated;
  final bool branchOverridable;
  final bool exposeToApp;
  final DateTime? updatedAt;

  /// Changed from the manifest default (a global or a branch value is in force).
  bool get changed => source != SettingSource.byDefault;

  bool matches(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return true;
    return label.toLowerCase().contains(s) || help.toLowerCase().contains(s) || key.toLowerCase().contains(s) || formatted.toLowerCase().contains(s);
  }
}

/// The settings catalog in display order: each group with its items (deprecated ones last), empty groups left out.
class SettingsCatalogView {
  const SettingsCatalogView({required this.branchId, required this.groups, required this.items});

  factory SettingsCatalogView.fromJson(Json j, String lang) => SettingsCatalogView(
        branchId: j['branchId'] as String?,
        groups: _groups(j['groups'], lang),
        items: [for (final i in (j['items'] as List?) ?? const []) if (i is Json) SettingItem.fromJson(i, lang)],
      );

  final String? branchId;
  final List<CatalogGroupLabel> groups;
  final List<SettingItem> items;

  /// Sections for a search: the catalog's group order, then any group it does not list (by key), items with the
  /// deprecated ones last; groups without a match left out.
  List<(CatalogGroupLabel, List<SettingItem>)> sections(String query) {
    final order = [...groups, for (final k in {for (final i in items) i.group}) if (!groups.any((g) => g.key == k)) (key: k, label: k)];
    return [
      for (final g in order)
        if (items.where((i) => i.group == g.key && i.matches(query)).toList() case final list when list.isNotEmpty)
          (g, [...list.where((i) => !i.deprecated), ...list.where((i) => i.deprecated)]),
    ];
  }
}

/// The audit catalog's groups (filter chips); actions are labelled by the server on each entry.
List<CatalogGroupLabel> auditGroupsOf(Json j, String lang) => _groups(j['groups'], lang);

/// One line of a before / after: a field, its old and new value as text, and whether it changed.
typedef AuditDiffLine = ({String field, String? before, String? after, bool changed});

String? _show(Object? v) {
  if (v == null) return null;
  if (v is Map || v is List) return v.toString();
  return '$v';
}

/// Before / after as lines: every field in either, changed ones first, then the rest (by name).
List<AuditDiffLine> auditDiff(Json? before, Json? after) {
  final keys = {...?before?.keys, ...?after?.keys}.toList()..sort();
  final lines = [
    for (final k in keys) (field: k, before: _show(before?[k]), after: _show(after?[k]), changed: _show(before?[k]) != _show(after?[k])),
  ];
  return [...lines.where((l) => l.changed), ...lines.where((l) => !l.changed)];
}

/// An audit entry (`AuditEntry`, 1.61.0 fields): the action in words, the actor with their branch code, the target
/// with its code, and a one-line summary from the server.
class AuditItem {
  const AuditItem({
    required this.id,
    required this.action,
    required this.label,
    required this.group,
    required this.actorName,
    required this.summary,
    this.actorBranchCode,
    this.actorRole,
    this.targetName,
    this.targetCode,
    this.entity = '',
    this.at,
    this.reason,
    this.before,
    this.after,
  });

  factory AuditItem.fromJson(Json j, String lang) {
    final actor = (j['actor'] as Json?) ?? const {};
    final target = j['target'] as Json?;
    final label = i18n(j['label'], lang);
    final reason = (j['reason'] as String?)?.trim();
    return AuditItem(
      id: _str(j['id']),
      action: _str(j['action']),
      label: label.isEmpty ? _str(j['action']) : label,
      group: (j['group'] as String?) ?? 'other',
      actorName: _str(actor['name']),
      actorRole: actor['role'] as String?,
      actorBranchCode: (actor['branchCode'] as String?)?.trim().isEmpty ?? true ? null : actor['branchCode'] as String,
      summary: i18n(j['summary'], lang),
      targetName: target == null ? null : (i18n(target['name'], lang).isEmpty ? null : i18n(target['name'], lang)),
      // A setting's "code" is its key: the label says it, the raw key is not shown.
      targetCode: target?['type'] == 'setting' ? null : target?['code'] as String?,
      entity: _str(j['entity']),
      at: _time(j['at']),
      reason: reason == null || reason.isEmpty ? null : reason,
      before: j['before'] as Json?,
      after: j['after'] as Json?,
    );
  }

  final String id;
  final String action;

  /// The action in words ("হাজিরা বদলানো হয়েছে"), from the catalog via the server.
  final String label;
  final String group;
  final String actorName;
  final String? actorRole;
  final String? actorBranchCode;

  /// One line from the server, e.g. "Setting changed: Cash in hand limit: ৳50,000 → ৳60,000".
  final String summary;
  final String? targetName;
  final String? targetCode;
  final String entity;
  final DateTime? at;
  final String? reason;
  final Json? before;
  final Json? after;

  /// "অফিস অ্যাডমিন · HQ" — the actor with their home branch code.
  String get actor => [actorName, ?actorBranchCode].where((s) => s.isNotEmpty).join(' · ');

  /// "Sajib Ahmed (FS021)" — the target, or null when the server names none.
  String? get target => targetName == null ? null : (targetCode == null || targetCode!.isEmpty ? targetName : '$targetName ($targetCode)');

  bool get hasDiff => (before?.isNotEmpty ?? false) || (after?.isNotEmpty ?? false);
}
