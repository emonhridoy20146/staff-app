import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../theme/status_colors.dart';
import '../theme/tokens.dart';

/// A small spinner for inside a button while its action runs (FR-M-096). The button itself is disabled meanwhile,
/// so a second tap does nothing. It takes the button's foreground colour.
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        key: const Key('button-spinner'),
        dimension: size,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color),
      );
}

/// A button label that becomes "spinner + label" while [busy].
class BusyLabel extends StatelessWidget {
  const BusyLabel({super.key, required this.busy, required this.label});
  final bool busy;
  final String label;

  @override
  Widget build(BuildContext context) => busy
      ? Row(mainAxisSize: MainAxisSize.min, children: [
          const ButtonSpinner(size: 18),
          const SizedBox(width: Space.s8),
          Flexible(child: Text(label)),
        ])
      : Text(label);
}

/// Runs [task] behind a blocking overlay that says [message] with a spinner (FR-M-096): nothing behind it can be
/// tapped, the back button does nothing, and the screen never looks frozen. When [succeeded] says the result is good,
/// the spinner becomes a tick with [doneMessage] for [tickFor] before the overlay closes. Returns the task's result;
/// the overlay is always closed, also when the task throws.
Future<T> runBlocking<T>(
  BuildContext context, {
  required String message,
  required Future<T> Function() task,
  String? doneMessage,
  bool Function(T result)? succeeded,
  Duration tickFor = const Duration(milliseconds: 700),
}) async {
  final done = ValueNotifier<bool>(false);
  final nav = Navigator.of(context, rootNavigator: true);
  var open = true;
  unawaited(showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => PopScope(canPop: false, child: _BlockingDialog(message: message, doneMessage: doneMessage ?? message, done: done)),
  ).whenComplete(() => open = false));
  try {
    final r = await task();
    if (succeeded?.call(r) ?? false) {
      done.value = true;
      await Future<void>.delayed(tickFor);
    }
    return r;
  } finally {
    if (open && nav.mounted) nav.pop();
    done.dispose();
  }
}

class _BlockingDialog extends StatelessWidget {
  const _BlockingDialog({required this.message, required this.doneMessage, required this.done});
  final String message;
  final String doneMessage;
  final ValueListenable<bool> done;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ValueListenableBuilder<bool>(
      valueListenable: done,
      builder: (context, ok, _) => AlertDialog(
        key: Key(ok ? 'blocking-done' : 'blocking-busy'),
        content: Semantics(
          liveRegion: true,
          child: Row(children: [
            SizedBox.square(
              dimension: 32,
              child: ok
                  ? Icon(Icons.check_circle_rounded, size: 32, color: context.semanticColors.success.fg)
                  : const CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: Space.s16),
            Expanded(child: Text(ok ? doneMessage : message, style: t.bodyLarge)),
          ]),
        ),
      ),
    );
  }
}
