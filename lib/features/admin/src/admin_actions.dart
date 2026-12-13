import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/tokens.dart';
import '../../../l10n/app_localizations.dart';
import 'admin_domain.dart';
import 'admin_ops_domain.dart';
import 'admin_widgets.dart';

/// The dialogs of office decisions (FR-M-099): every one names what it decides, a reason is asked where the
/// server needs one, and nothing is sent before the admin confirms.

/// Asks for a confirmation, with a reason field when [reasonRequired]. Returns the reason ('' without a field) or
/// null when cancelled. [details] are shown above the field (amount, customer, person, dates).
Future<String?> askDecision(
  BuildContext context, {
  required String title,
  required List<String> details,
  required String confirmLabel,
  bool reasonRequired = false,
  bool danger = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (c) => _DecisionDialog(title: title, details: details, confirmLabel: confirmLabel, reasonRequired: reasonRequired, danger: danger),
  );
}

class _DecisionDialog extends StatefulWidget {
  const _DecisionDialog({required this.title, required this.details, required this.confirmLabel, required this.reasonRequired, required this.danger});
  final String title;
  final List<String> details;
  final String confirmLabel;
  final bool reasonRequired;
  final bool danger;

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
    if (widget.reasonRequired && !actionReasonValid(_reason.text)) {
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
          if (widget.reasonRequired) ...[
            const SizedBox(height: Space.s8),
            TextField(
              key: const Key('admin-decision-reason'),
              controller: _reason,
              minLines: 2,
              maxLines: 4,
              maxLength: 500,
              onChanged: (_) {
                if (_error) setState(() => _error = !actionReasonValid(_reason.text));
              },
              decoration: InputDecoration(labelText: l.adminOverrideReason, errorText: _error ? l.adminOverrideReasonError : null, border: const OutlineInputBorder()),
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
  final failure = await send();
  if (failure == null) {
    messenger.showSnackBar(SnackBar(content: Text(done)));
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
      (AdminError.refused, final String rule) => l.adminRuleRefused(f.message ?? rule),
      // An action, not a load: nothing was changed.
      (AdminError.refused, _) || (AdminError.failed, _) => l.adminActionFailed,
      _ => adminErrorText(l, f),
    };

/// Approve / reject buttons of one row (48 dp).
class AdminDecideButtons extends StatelessWidget {
  const AdminDecideButtons({super.key, required this.id, required this.onApprove, this.onReject});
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

Future<void> adminDecide(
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
