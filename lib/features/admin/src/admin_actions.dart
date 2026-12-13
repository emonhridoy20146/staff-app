import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/ui/busy.dart';
import 'admin_data.dart' show adminSummaryProvider;
import 'admin_domain.dart';
import 'admin_ops_domain.dart';
import 'admin_widgets.dart';

/// The dialogs of office decisions (FR-M-099): every one names what it decides, a reason is asked where the
/// server needs one, and nothing is sent before the admin confirms.

/// Asks for a confirmation, with a reason field when [reasonRequired]. Returns the reason ('' without a field) or
/// null when cancelled. [details] are shown above the field (amount, customer, person, dates). [reasonOptional] shows
/// the field without requiring it; [reasonLabel], [reasonError], [reasonValid] and [reasonMax] fit it to a note that
/// is not an override reason (FR-M-136: a request's note is 1–1000 characters).
Future<String?> askDecision(
  BuildContext context, {
  required String title,
  required List<String> details,
  required String confirmLabel,
  bool reasonRequired = false,
  bool danger = false,
  bool reasonOptional = false,
  String? reasonLabel,
  String? reasonError,
  bool Function(String reason) reasonValid = actionReasonValid,
  int reasonMax = 500,
}) {
  return showDialog<String>(
    context: context,
    builder: (c) => _DecisionDialog(
      title: title,
      details: details,
      confirmLabel: confirmLabel,
      reasonRequired: reasonRequired,
      danger: danger,
      reasonOptional: reasonOptional,
      reasonLabel: reasonLabel,
      reasonError: reasonError,
      reasonValid: reasonValid,
      reasonMax: reasonMax,
    ),
  );
}

class _DecisionDialog extends StatefulWidget {
  const _DecisionDialog({
    required this.title,
    required this.details,
    required this.confirmLabel,
    required this.reasonRequired,
    required this.danger,
    required this.reasonOptional,
    required this.reasonLabel,
    required this.reasonError,
    required this.reasonValid,
    required this.reasonMax,
  });
  final String title;
  final List<String> details;
  final String confirmLabel;
  final bool reasonRequired;
  final bool danger;
  final bool reasonOptional;
  final String? reasonLabel;
  final String? reasonError;
  final bool Function(String reason) reasonValid;
  final int reasonMax;

  @override
  State<_DecisionDialog> createState() => _DecisionDialogState();
}

class _DecisionDialogState extends State<_DecisionDialog> {
  final _reason = TextEditingController();
  bool _error = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _confirm() {
    if (widget.reasonRequired && !widget.reasonValid(_reason.text)) {
      setState(() => _error = true);
      return;
    }
    Navigator.of(context).pop(_reason.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final d in widget.details) Padding(padding: const EdgeInsets.only(bottom: Space.s4), child: Text(d, key: const Key('admin-decision-detail'))),
          if (widget.reasonRequired || widget.reasonOptional) ...[
            const SizedBox(height: Space.s8),
            TextField(
              key: const Key('admin-decision-reason'),
              controller: _reason,
              minLines: 2,
              maxLines: 4,
              maxLength: widget.reasonMax,
              onChanged: (_) {
                if (_error) setState(() => _error = !widget.reasonValid(_reason.text));
              },
              decoration: InputDecoration(
                labelText: widget.reasonLabel ?? l.adminOverrideReason,
                errorText: _error ? (widget.reasonError ?? l.adminOverrideReasonError) : null,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.actionCancel)),
        FilledButton(
          key: const Key('admin-decision-confirm'),
          style: widget.danger ? FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError) : null,
          onPressed: _confirm,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Runs a decision and tells the admin how it went; true when the server accepted it.
Future<bool> runDecision(BuildContext context, WidgetRef ref, Future<AdminFailure?> Function() send, {required String done}) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  // FR-M-122: nothing could be tapped while it is sent (a second "reset password" made a second password, a
  // second approve met ALREADY_DECIDED); the wait is shown, not a frozen screen.
  final failure = await runBlocking<AdminFailure?>(context, message: l.adminSending, task: send);
  if (failure == null) {
    messenger.showSnackBar(SnackBar(content: Text(done)));
    // The hub's counts (approvals, inbox, collections) change with every decision.
    ref.invalidate(adminSummaryProvider);
    return true;
  }
  // A refusal is said in a dialog: most decisions are sent from a bottom sheet that stays open when they fail, and
  // a snack bar is drawn by the page under the sheet, where nobody sees it (study 2026-12-12: a void or a
  // conflict decision that failed looked as if nothing had happened).
  if (context.mounted) {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('admin-decision-failed'),
        icon: const Icon(Icons.error_outline_rounded),
        content: Text(adminActionFailureText(l, failure)),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.actionUnderstood))],
      ),
    );
  }
  return false;
}

/// Why an office action was refused, in words.
String adminActionFailureText(AppLocalizations l, AdminFailure f) => switch ((f.error, f.rule)) {
      (AdminError.offline, _) => l.adminOfflineAction,
      (AdminError.server, _) => l.adminServerAction,
      (AdminError.refused, 'ALREADY_DECIDED') => l.adminRuleAlreadyDecided,
      (AdminError.refused, 'CANNOT_DECIDE_OWN_LEAVE') => l.adminRuleOwnLeave,
      // Tasks (FR-M-135, contract 1.20.0).
      (AdminError.refused, 'TASK_OPEN') => l.adminRuleTaskOpen,
      (AdminError.refused, 'TASK_RESOLVED') => l.adminRuleTaskResolved,
      (AdminError.refused, 'TASK_CANCELLED') => l.adminRuleTaskCancelled,
      (AdminError.refused, 'TASK_CHANGED') => l.adminRuleTaskChanged,
      (AdminError.refused, 'TASK_INVALID_ASSIGNEE') => l.adminRuleTaskAssignee,
      (AdminError.refused, 'TASK_DUE_IN_PAST') => l.adminRuleTaskDuePast,
      (AdminError.refused, 'REASON_REQUIRED') => l.adminRuleReasonRequired,
      // Staff requests (FR-M-136, contract 1.48.0).
      (AdminError.refused, 'REQUEST_CLOSED') => l.adminRuleRequestClosed,
      (AdminError.refused, 'REQUEST_RESOLVED') => l.adminRuleRequestResolved,
      (AdminError.refused, 'REQUEST_OPEN') => l.adminRuleRequestOpen,
      (AdminError.refused, 'REQUEST_INVALID_TARGET') => l.adminRuleRequestTarget,
      // Moving customers (FR-M-138).
      (AdminError.refused, 'ASSIGNMENT_CHANGED') => l.adminRuleAssignmentChanged,
      // A staff member's daily target (FR-M-139).
      (AdminError.refused, 'TARGET_IN_PAST') => l.adminRuleTargetPast,
      (AdminError.refused, 'TARGET_NO_STAFF') => l.adminRuleTargetNoStaff,
      (AdminError.refused, final String rule) => l.adminRuleRefused(f.message ?? rule),
      // An action, not a load: nothing was changed.
      (AdminError.refused, _) || (AdminError.failed, _) => l.adminActionFailed,
      _ => adminErrorText(l, f),
    };

/// Approve / reject buttons of one row (48 dp). Each callback answers whether the server took the decision; once it
/// did, the row says so and its buttons are gone (FR-M-122): the list is asked again, but its first answer is the
/// cached one from before, so the decided row stood there with live buttons and a second tap met ALREADY_DECIDED.
class AdminDecideButtons extends StatefulWidget {
  const AdminDecideButtons({super.key, required this.id, required this.onApprove, this.onReject});
  final String id;
  final Future<bool> Function() onApprove;
  final Future<bool> Function()? onReject;

  @override
  State<AdminDecideButtons> createState() => _AdminDecideButtonsState();
}

class _AdminDecideButtonsState extends State<AdminDecideButtons> {
  bool? _approved;

  Future<void> _run(bool approve) async {
    final ok = await (approve ? widget.onApprove() : widget.onReject!());
    if (ok && mounted) setState(() => _approved = approve);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final approved = _approved;
    if (approved != null) {
      return Padding(
        key: Key('admin-decided-${widget.id}'),
        padding: const EdgeInsets.fromLTRB(Space.s16, 0, Space.s16, Space.s12),
        child: Row(children: [
          Icon(approved ? Icons.check_circle_rounded : Icons.cancel_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: Space.s8),
          Expanded(child: Text(approved ? l.adminApproved : l.adminRejected, style: Theme.of(context).textTheme.bodyLarge)),
        ]),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.s16, 0, Space.s16, Space.s8),
      child: Row(children: [
        if (widget.onReject != null) ...[
          Expanded(child: SizedBox(height: 48, child: OutlinedButton(key: Key('admin-reject-${widget.id}'), onPressed: () => _run(false), child: Text(l.actionReject)))),
          const SizedBox(width: Space.s8),
        ],
        Expanded(child: SizedBox(height: 48, child: FilledButton(key: Key('admin-approve-${widget.id}'), onPressed: () => _run(true), child: Text(l.adminApprove)))),
      ]),
    );
  }
}

/// True when the server took the decision.
Future<bool> adminDecide(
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
  if (reason == null || !context.mounted) return false;
  final ok = await runDecision(context, ref, () => send(approve ? null : reason), done: approve ? l.adminApproved : l.adminRejected);
  if (ok) refresh();
  return ok;
}
