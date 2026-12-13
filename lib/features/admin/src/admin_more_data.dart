import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../hr/hr.dart' show HrMonth, PayslipMonth, HrPerformance;
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_catalog_domain.dart';
import 'admin_more_domain.dart';
import 'admin_ops_data.dart' show allPages;

/// Admin phase 3 (FR-M-100, ADR-M55): HR and payroll per staff member, HR data quality, settings,
/// notices, the audit log and the ERP link. Online only; every figure is the server's (the ERP's for HR).

String _lang(Ref ref) => ref.watch(languageCodeProvider);

List<Json> _items(Object? page) => [for (final j in ((page as Map?)?['items'] as List?) ?? const []) if (j is Json) j];

/// One staff member's ERP month: attendance (attendance.view), payslip (payroll.view), target (target.view). A
/// part without its key, or refused, is left out; the screen still shows the others.
typedef StaffHr = ({HrMonth? attendance, PayslipMonth? payslips, HrPerformance? performance});
typedef StaffHrAsk = ({String userId, String month});

final adminStaffHrProvider = StreamProvider.autoDispose.family<AdminResult<StaffHr>, StaffHrAsk>((ref, ask) {
  final a = ref.watch(accessProvider);
  final keys = [Perm.attendanceView, Perm.payrollView, Perm.targetView].where(a.can).join(',');
  return adminStream<StaffHr>(
    ref,
    'hr.${ask.userId}.${ask.month}.$keys',
    (api, p) async {
      Future<Json?> part(String key, Future<Json> Function() f) async {
        if (!a.can(key)) return null;
        try {
          return await f();
        } on ApiException catch (e) {
          if (e.isOffline) rethrow; // a 5xx or timeout (e.g. 503 ERP_UNAVAILABLE) leaves only this part out
          return null;
        }
      }

      final att = part(Perm.attendanceView, () => api.hrUserAttendance(ask.userId, ask.month));
      final pay = part(Perm.payrollView, () => api.userPayslips(ask.userId, ask.month));
      final perf = part(Perm.targetView, () => api.hrUserPerformance(ask.userId, ask.month));
      // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
      await Future.wait<Object?>([att, pay, perf]);
      return {'attendance': await att, 'payslips': await pay, 'performance': await perf};
    },
    (raw) {
      final m = raw as Json;
      T? parse<T>(Object? v, T Function(Json) f) => v is Json ? f(v) : null;
      return (
        attendance: parse(m['attendance'], HrMonth.fromJson),
        payslips: parse(m['payslips'], PayslipMonth.fromJson),
        performance: parse(m['performance'], HrPerformance.fromJson),
      );
    },
  );
});

final adminHrQualityProvider = StreamProvider.autoDispose<AdminResult<HrQuality>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return adminStream<HrQuality>(ref, 'hrq.$branch', (api, _) => api.hrDataQuality(branchId: branch), (raw) => HrQuality.fromJson(raw as Json, lang));
});

/// Settings in words (contract 1.61.0 `GET /settings/catalog`): grouped, labelled, the value in force for the
/// branch and where it comes from. Read only on the phone.
final adminSettingsProvider = StreamProvider.autoDispose<AdminResult<SettingsCatalogView>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return adminStream<SettingsCatalogView>(ref, 'settings.catalog.$branch', (api, _) => api.settingsCatalog(branchId: branch), (raw) => SettingsCatalogView.fromJson(raw as Json, lang));
});

final adminNoticesProvider = StreamProvider.autoDispose<AdminResult<List<NoticeRow>>>((ref) {
  final lang = _lang(ref);
  // FR-M-131: every page (30 a page), not the first only.
  return adminStream<List<NoticeRow>>(ref, 'notices', (api, _) => allPages((c) => api.broadcasts(cursor: c)), (raw) => [for (final j in _items(raw)) NoticeRow.fromJson(j, lang)]);
});

final adminRecipientsProvider = StreamProvider.autoDispose.family<AdminResult<List<RecipientRow>>, String>((ref, id) {
  final lang = _lang(ref);
  // Not read first, as the contract sends them.
  return adminStream<List<RecipientRow>>(ref, 'recipients.$id', (api, _) => api.broadcastRecipients(id), (raw) => [for (final j in _items(raw)) RecipientRow.fromJson(j, lang)]);
});

typedef AuditAsk = ({String date, String? group});

/// One day of the audit log, optionally one catalog group (`GET /audit?from&to&group`), each entry in words.
final adminAuditProvider = StreamProvider.autoDispose.family<AdminResult<List<AuditItem>>, AuditAsk>((ref, ask) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return adminStream<List<AuditItem>>(
    ref,
    'audit.$branch.${ask.date}.${ask.group ?? 'all'}',
    (api, _) => api.audit(branchId: branch, from: ask.date, to: ask.date, group: ask.group),
    (raw) => [for (final j in _items(raw)) AuditItem.fromJson(j, lang)],
  );
});

/// The audit catalog's groups, for the filter chips (`GET /audit/catalog`).
final adminAuditGroupsProvider = StreamProvider.autoDispose<AdminResult<List<CatalogGroupLabel>>>((ref) {
  final lang = _lang(ref);
  return adminStream<List<CatalogGroupLabel>>(ref, 'audit.catalog', (api, _) => api.auditCatalog(), (raw) => auditGroupsOf(raw as Json, lang));
});

typedef SystemState = ({ErpLink erp, List<SyncRow> phones});

final adminSystemProvider = StreamProvider.autoDispose<AdminResult<SystemState>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  return adminStream<SystemState>(
    ref,
    'system.$branch',
    (api, _) async {
      final erp = api.erpStatus();
      final phones = api.syncHealth(branchId: branch);
      // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
      await Future.wait<Object?>([erp, phones]);
      return {'erp': await erp, 'phones': await phones};
    },
    (raw) {
      final m = raw as Json;
      return (erp: ErpLink.fromJson(m['erp'] as Json), phones: sortSync([for (final j in (m['phones'] as List?) ?? const []) if (j is Json) SyncRow.fromJson(j)]));
    },
  );
});

/// The office actions of phase 3. Each answers null when the server accepted it, else why not. Never throws.
class AdminMoreService {
  AdminMoreService(this._ref);
  final Ref _ref;
  FieldApi get _api => _ref.read(fieldApiProvider);

  Future<AdminFailure?> _run(Future<void> Function(FieldApi api) f) async {
    final svc = _ref.read(adminServiceProvider);
    try {
      await f(_api);
      svc.report(null);
      return null;
    } catch (e) {
      svc.report(e);
      return adminFailureOf(e);
    }
  }

  Future<AdminFailure?> sendNotice({required Json title, required Json body, required bool requireAck}) =>
      _run((api) => api.createBroadcast(title: title, body: body, requireAck: requireAck));

  Future<AdminFailure?> setUserActive(String id, {required bool active, String? reason}) => _run((api) => api.setUserActive(id, active: active, reason: reason?.trim()));

  /// The temporary password (shown once), or why it failed.
  Future<(String?, AdminFailure?)> resetPassword(String id) async {
    final svc = _ref.read(adminServiceProvider);
    try {
      final pw = await _api.resetPassword(id);
      svc.report(null);
      return (pw, null);
    } catch (e) {
      svc.report(e);
      return (null, adminFailureOf(e));
    }
  }

  Future<AdminFailure?> unbindDevice(String id, String reason) => _run((api) => api.unbindDevice(id, reason: reason.trim()));

  Future<AdminFailure?> erpSyncNow() => _run((api) => api.erpSyncNow());
}

final adminMoreServiceProvider = Provider<AdminMoreService>(AdminMoreService.new);
