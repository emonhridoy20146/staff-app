import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Permission keys used by the app. Every key must exist in the master
/// catalog (field-api docs/02-requirements.md §3) — `tool/check_permissions.dart`
/// verifies this in CI. Hidden ≠ secure: the server re-checks every call.
abstract final class Perm {
  static const customerView = 'customer.view';
  static const customerLocationPropose = 'customer.location.propose';
  static const customerLocationApprove = 'customer.location.approve';
  static const customerPhoneManage = 'customer.phone.manage';

  /// Change or remove an extra phone number directly (super admin only); everyone else asks through a request.
  static const customerPhoneChange = 'customer.phone.change';
  static const tagView = 'tag.view';
  static const tagSet = 'tag.set';
  static const collectionRecord = 'collection.record';
  static const collectionView = 'collection.view';
  static const cashView = 'cash.view';
  static const cashDepositRecord = 'cash.deposit.record';
  static const visitRecord = 'visit.record';
  static const visitView = 'visit.view';
  static const noteCreate = 'note.create';
  static const noteView = 'note.view';
  static const promiseCreate = 'promise.create';
  static const promiseView = 'promise.view';
  static const attendanceRecord = 'attendance.record';
  static const leaveRequest = 'leave.request';
  static const handoverRequest = 'handover.request';
  static const coworkUse = 'cowork.use';
  static const placeView = 'place.view';
  static const placeCreate = 'place.create';

  /// Office users (super admin, branch manager): move any place at once, no request (`place_edit` with location, contract 1.43.0).
  static const placeManage = 'place.manage';

  /// Possible customers (contract 1.45.0, FR-M-073): field staff create and see their own.
  static const prospectCreate = 'prospect.create';
  static const prospectView = 'prospect.view';

  /// Staff requests (contract 1.48.0, FR-M-075): report, tell or ask the area manager or the super admin.
  static const requestCreate = 'request.create';

  /// The office side of requests (contract 1.48.0, FR-M-136): see the branches' requests and comment; work the area
  /// manager queue (forward, assign, resolve, close, reopen); work the super admin queue.
  static const requestView = 'request.view';
  static const requestManage = 'request.manage';
  static const requestImportantManage = 'request.important.manage';

  /// The customer's secondary address (contract 1.65.0, FR-CUS-025, FR-M-101): field staff add it once and ask to
  /// change or remove it; approvers decide requests; the office sets or removes it at once.
  static const customerAddressRequest = 'customer.address.request';
  static const customerAddressApprove = 'customer.address.approve';
  static const customerAddressManage = 'customer.address.manage';

  /// Admin in the app (FR-M-098, ADR-M55): office keys (super admin by default; master catalog §3.1). Any of
  /// the admin feature's `adminKeys` opens the Admin tab; each screen and action checks its own key and handles 403.
  static const reportView = 'report.view';
  static const locationView = 'location.view';
  static const attendanceView = 'attendance.view';
  static const attendanceOverride = 'attendance.override';
  static const userView = 'user.view';

  /// Route history and stops of a staff member (owner request 2026-12-03, live staff sheet).
  static const locationHistoryView = 'location.history.view';

  /// Admin phase 2, operations (FR-M-099).
  static const collectionVoid = 'collection.void';
  static const collectionResolve = 'collection.resolve';
  static const inboxView = 'inbox.view';
  static const tagApprove = 'tag.approve';
  static const deviceManage = 'device.manage';
  static const targetView = 'target.view';
  static const targetManage = 'target.manage';
  static const attendanceManage = 'attendance.manage';

  /// Admin phase 3 (FR-M-100).
  static const payrollView = 'payroll.view';
  static const settingsManage = 'settings.manage';
  static const notificationBroadcast = 'notification.broadcast';
  static const auditView = 'audit.view';
  static const userManage = 'user.manage';
  static const erpSync = 'erp.sync';
  // Tasks from the office (contract 1.20.0, FR-M-135): see and give / verify / reject / cancel.
  static const taskView = 'task.view';
  static const taskManage = 'task.manage';
  // Assignments (FR-ASG-002/003, FR-M-138): see who holds which customers; move customers to another staff member.
  static const assignmentView = 'assignment.view';
  static const assignmentManage = 'assignment.manage';

  static const all = [
    customerView, customerLocationPropose, customerLocationApprove, customerPhoneManage, tagView, tagSet, collectionRecord, collectionView, //
    cashView, cashDepositRecord, visitRecord, visitView, noteCreate, noteView, promiseCreate,
    promiseView, attendanceRecord, leaveRequest, handoverRequest, coworkUse, placeView, placeCreate, placeManage,
    prospectCreate, prospectView, requestCreate, reportView, locationView, attendanceView, attendanceOverride, userView, locationHistoryView,
    collectionVoid, collectionResolve, inboxView, tagApprove, deviceManage, targetView, attendanceManage,
    payrollView, settingsManage, notificationBroadcast, auditView, userManage, erpSync, targetManage,
    customerAddressRequest, customerAddressApprove, customerAddressManage, customerPhoneChange, taskView, taskManage,
    requestView, requestManage, requestImportantManage, assignmentView, assignmentManage,
  ];
}

/// Effective permission keys + feature flags from the server snapshot
/// (login and every pull). Flags default OFF until the server says ON.
@immutable
class AccessSnapshot {
  const AccessSnapshot({this.permissions = const {}, this.flags = const {}});
  final Set<String> permissions;
  final Map<String, bool> flags;

  bool can(String key) => permissions.contains(key);
  bool flag(String? key) => key == null || (flags[key] ?? false);

  AccessSnapshot copyWith({Set<String>? permissions, Map<String, bool>? flags}) =>
      AccessSnapshot(permissions: permissions ?? this.permissions, flags: flags ?? this.flags);
}

class AccessController extends Notifier<AccessSnapshot> {
  @override
  AccessSnapshot build() => const AccessSnapshot();

  void set({Iterable<String>? permissions, Map<String, bool>? flags}) {
    state = state.copyWith(permissions: permissions?.toSet(), flags: flags);
  }

  void clear() => state = const AccessSnapshot();
}

final accessProvider = NotifierProvider<AccessController, AccessSnapshot>(AccessController.new);

/// Shows [child] only when the user holds [permission] (and [flag] is on).
class Can extends ConsumerWidget {
  const Can({super.key, required this.permission, this.flag, required this.child, this.otherwise});
  final String permission;
  final String? flag;
  final Widget child;
  final Widget? otherwise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(accessProvider);
    return a.can(permission) && a.flag(flag) ? child : (otherwise ?? const SizedBox.shrink());
  }
}
