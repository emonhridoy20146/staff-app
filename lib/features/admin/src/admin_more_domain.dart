import '../../../core/api/api_models.dart';
import 'admin_ops_domain.dart' show i18n;

/// Admin phase 3 (FR-M-100): HR quality, feature flags, settings, notices, audit and the ERP link, as read.

int _int(Object? v) => (v as num?)?.toInt() ?? 0;
String _str(Object? v) => v is String ? v : '';
DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;

/// A feature flag (`FeatureFlag`, flag.manage).
class FlagRow {
  const FlagRow({required this.key, required this.defaultEnabled, required this.branchOverrides, this.description, this.lockedReason});
  factory FlagRow.fromJson(Json j) => FlagRow(
        key: _str(j['key']),
        defaultEnabled: j['defaultEnabled'] == true,
        branchOverrides: [for (final o in (j['branchOverrides'] as List?) ?? const []) if (o is Json) o],
        description: j['description'] as String?,
        lockedReason: (j['lockedReason'] as String?)?.trim().isEmpty ?? true ? null : j['lockedReason'] as String,
      );
  final String key;
  final bool defaultEnabled;

  /// Sent back unchanged when the default is switched (the phone does not edit per-branch values).
  final List<Json> branchOverrides;
  final String? description;
  final String? lockedReason;

  bool get locked => lockedReason != null;
  int get branchesOff => branchOverrides.where((o) => o['enabled'] == false).length;
  int get branchesOn => branchOverrides.where((o) => o['enabled'] == true).length;
}

/// The settings as `key → value` lines, nested objects flattened with dots and sorted (read only on the phone).
List<(String, String)> flattenSettings(Json j, [String prefix = '']) {
  final out = <(String, String)>[];
  for (final e in j.entries) {
    final k = prefix.isEmpty ? e.key : '$prefix.${e.key}';
    final v = e.value;
    if (v is Json) {
      out.addAll(flattenSettings(v, k));
    } else if (v is List) {
      out.add((k, v.join(', ')));
    } else {
      out.add((k, '$v'));
    }
  }
  return out..sort((a, b) => a.$1.compareTo(b.$1));
}

/// A notice (`Broadcast`).
class NoticeRow {
  const NoticeRow({required this.id, required this.title, required this.body, required this.byName, required this.requireAck, required this.recipientCount, required this.ackCount, this.createdAt});
  factory NoticeRow.fromJson(Json j, String lang) => NoticeRow(
        id: _str(j['id']),
        title: i18n(j['title'], lang),
        body: i18n(j['body'], lang),
        byName: _str((j['createdBy'] as Json?)?['name']),
        requireAck: j['requireAck'] == true,
        recipientCount: _int(j['recipientCount']),
        ackCount: _int(j['ackCount']),
        createdAt: _time(j['createdAt']),
      );
  final String id;
  final String title;
  final String body;
  final String byName;
  final bool requireAck;
  final int recipientCount;
  final int ackCount;
  final DateTime? createdAt;
}

/// One person a notice went to (`BroadcastRecipients.items`).
class RecipientRow {
  const RecipientRow({required this.userId, required this.name, required this.acked, this.ackedAt});
  factory RecipientRow.fromJson(Json j, String lang) =>
      RecipientRow(userId: _str(j['userId']), name: i18n(j['name'], lang), acked: j['acked'] == true, ackedAt: _time(j['ackedAt']));
  final String userId;
  final String name;
  final bool acked;
  final DateTime? ackedAt;
}

/// A new notice: the Bangla title and body are required (the app's default language); English falls back to them.
({Json title, Json body})? noticeDraft({required String titleBn, required String bodyBn, String titleEn = '', String bodyEn = ''}) {
  final tb = titleBn.trim(), bb = bodyBn.trim();
  if (tb.isEmpty || bb.isEmpty) return null;
  return (
    title: {'bn': tb, 'en': titleEn.trim().isEmpty ? tb : titleEn.trim()},
    body: {'bn': bb, 'en': bodyEn.trim().isEmpty ? bb : bodyEn.trim()},
  );
}

/// One audit entry (`AuditEntry`, audit.view).
class AuditRow {
  const AuditRow({required this.id, required this.action, required this.actorName, required this.entity, required this.entityId, this.at, this.reason});
  factory AuditRow.fromJson(Json j) => AuditRow(
        id: _str(j['id']),
        action: _str(j['action']),
        actorName: _str((j['actor'] as Json?)?['name']),
        entity: _str(j['entity']),
        entityId: _str(j['entityId']),
        at: _time(j['at']),
        reason: (j['reason'] as String?)?.trim().isEmpty ?? true ? null : j['reason'] as String,
      );
  final String id;
  final String action;
  final String actorName;
  final String entity;
  final String entityId;
  final DateTime? at;
  final String? reason;
}

/// HR data quality (`GET /hr/data-quality`, report.view).
class HrQuality {
  const HrQuality({required this.hrSync, required this.unlinked, required this.problems});
  factory HrQuality.fromJson(Json j, String lang) => HrQuality(
        hrSync: j['hrSync'] == true,
        unlinked: [
          for (final u in (j['unlinked'] as List?) ?? const [])
            if (u is Json) (userId: _str(u['userId']), name: i18n(u['name'], lang), code: _str(u['employeeCode']), waiting: _int(u['waitingEvents']), oldest: u['oldestDate'] as String?),
        ],
        problems: [
          for (final p in (j['problems'] as List?) ?? const [])
            if (p is Json) (id: _str(p['id']), kind: _str(p['kind']), userId: _str(p['userId']), date: _str(p['businessDate']), code: _str(p['code']), message: _str(p['message'])),
        ],
      );
  final bool hrSync;
  final List<({String userId, String name, String code, int waiting, String? oldest})> unlinked;
  final List<({String id, String kind, String userId, String date, String code, String message})> problems;
}

/// The ERP link (`ErpStatus`).
class ErpLink {
  const ErpLink({this.mode, this.lastSuccessAt, this.lagSec = 0, this.failures = 0, this.circuit, this.outboxPending = 0, this.outboxFailed = 0});
  factory ErpLink.fromJson(Json j) => ErpLink(
        mode: j['mode'] as String?,
        lastSuccessAt: _time(j['lastSuccessAt']),
        lagSec: _int(j['lagSec']),
        failures: _int(j['consecutiveFailures']),
        circuit: j['circuit'] as String?,
        outboxPending: _int(j['outboxPending']),
        outboxFailed: _int(j['outboxFailed']),
      );
  final String? mode;
  final DateTime? lastSuccessAt;
  final int lagSec;
  final int failures;
  final String? circuit;
  final int outboxPending;
  final int outboxFailed;

  bool get healthy => circuit != 'open' && failures == 0 && outboxFailed == 0;
}

/// One phone's sync (`DeviceSyncState`).
class SyncRow {
  const SyncRow({required this.userName, required this.pending, this.lastSeenAt, this.appVersion, this.lastError});
  factory SyncRow.fromJson(Json j) => SyncRow(
        userName: _str(j['userName']),
        pending: _int(j['pendingReported']),
        lastSeenAt: _time(j['lastSeenAt']) ?? _time(j['lastPullAt']),
        appVersion: j['appVersion'] as String?,
        lastError: (j['lastError'] as String?)?.trim().isEmpty ?? true ? null : j['lastError'] as String,
      );
  final String userName;
  final int pending;
  final DateTime? lastSeenAt;
  final String? appVersion;
  final String? lastError;
}

/// Phones with something stuck first (an error, then most waiting), then by name.
List<SyncRow> sortSync(Iterable<SyncRow> rows) => [...rows]..sort((a, b) {
    final e = (a.lastError == null ? 1 : 0).compareTo(b.lastError == null ? 1 : 0);
    if (e != 0) return e;
    final p = b.pending.compareTo(a.pending);
    return p != 0 ? p : a.userName.compareTo(b.userName);
  });

/// `YYYY-MM` moved by [months].
String shiftMonth(String month, int months) {
  final p = month.split('-').map(int.parse).toList();
  final total = p[0] * 12 + (p[1] - 1) + months;
  return '${total ~/ 12}-${((total % 12) + 1).toString().padLeft(2, '0')}';
}
