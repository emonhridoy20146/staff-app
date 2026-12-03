import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_models.dart';
import '../../../core/api/field_api.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/providers.dart';
import '../../hr/hr.dart' show HrMonth, PayslipMonth, HrPerformance;
import 'admin_data.dart';
import 'admin_domain.dart';
import 'admin_more_domain.dart';

/// Admin phase 3 (FR-M-100, ADR-M55): HR and payroll per staff member, HR data quality, settings,
/// notices, the audit log and the ERP link. Online only; every figure is the server's (the ERP's for HR).

String _lang(Ref ref) => ref.watch(languageCodeProvider);

/// One staff member's ERP month: attendance (attendance.view), payslip (payroll.view), target (target.view). A
/// part without its key, or refused, is left out; the screen still shows the others.
typedef StaffHr = ({HrMonth? attendance, PayslipMonth? payslips, HrPerformance? performance});
typedef StaffHrAsk = ({String userId, String month});

final adminStaffHrProvider = FutureProvider.autoDispose.family<AdminResult<StaffHr>, StaffHrAsk>((ref, ask) {
  final a = ref.watch(accessProvider);
  return ref.watch(adminServiceProvider).read<StaffHr>('hr.${ask.userId}.${ask.month}', (api) async {
    Future<T?> part<T>(String key, Future<Json> Function() f, T Function(Json) parse) async {
      if (!a.can(key)) return null;
      try {
        return parse(await f());
      } on ApiException catch (e) {
        if (e.isOffline) rethrow; // a 5xx or timeout (e.g. 503 ERP_UNAVAILABLE) leaves only this part out
        return null;
      }
    }

    final att = part(Perm.attendanceView, () => api.hrUserAttendance(ask.userId, ask.month), HrMonth.fromJson);
    final pay = part(Perm.payrollView, () => api.userPayslips(ask.userId, ask.month), PayslipMonth.fromJson);
    final perf = part(Perm.targetView, () => api.hrUserPerformance(ask.userId, ask.month), HrPerformance.fromJson);
    // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
    await Future.wait<Object?>([att, pay, perf]);
    return (attendance: await att, payslips: await pay, performance: await perf);
  });
});

final adminHrQualityProvider = FutureProvider.autoDispose<AdminResult<HrQuality>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  final lang = _lang(ref);
  return ref.watch(adminServiceProvider).read('hrq.$branch.$lang', (api) async => HrQuality.fromJson(await api.hrDataQuality(branchId: branch), lang));
});

final adminSettingsProvider = FutureProvider.autoDispose<AdminResult<List<(String, String)>>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  return ref.watch(adminServiceProvider).read('settings.$branch', (api) async => flattenSettings(await api.settings(branchId: branch)));
});

final adminNoticesProvider = FutureProvider.autoDispose<AdminResult<List<NoticeRow>>>((ref) {
  final lang = _lang(ref);
  return ref.watch(adminServiceProvider).read('notices.$lang', (api) async {
    final p = await api.broadcasts();
    return [for (final j in (p['items'] as List?) ?? const []) if (j is Json) NoticeRow.fromJson(j, lang)];
  });
});

final adminRecipientsProvider = FutureProvider.autoDispose.family<AdminResult<List<RecipientRow>>, String>((ref, id) {
  final lang = _lang(ref);
  return ref.watch(adminServiceProvider).read('recipients.$id.$lang', (api) async {
    final p = await api.broadcastRecipients(id);
    // Not read first, as the contract sends them.
    return [for (final j in (p['items'] as List?) ?? const []) if (j is Json) RecipientRow.fromJson(j, lang)];
  });
});

final adminAuditProvider = FutureProvider.autoDispose.family<AdminResult<List<AuditRow>>, String>((ref, date) {
  final branch = ref.watch(adminBranchProvider);
  return ref.watch(adminServiceProvider).read('audit.$branch.$date', (api) async {
    final p = await api.audit(branchId: branch, from: date, to: date);
    return [for (final j in (p['items'] as List?) ?? const []) if (j is Json) AuditRow.fromJson(j)];
  });
});

typedef SystemState = ({ErpLink erp, List<SyncRow> phones});

final adminSystemProvider = FutureProvider.autoDispose<AdminResult<SystemState>>((ref) {
  final branch = ref.watch(adminBranchProvider);
  return ref.watch(adminServiceProvider).read<SystemState>('system.$branch', (api) async {
    final erp = api.erpStatus();
    final phones = api.syncHealth(branchId: branch);
    // Wait for every request together: awaiting them one by one leaves a later failure unhandled.
    await Future.wait<Object?>([erp, phones]);
    return (erp: ErpLink.fromJson(await erp), phones: sortSync([for (final j in await phones) SyncRow.fromJson(j)]));
  });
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
