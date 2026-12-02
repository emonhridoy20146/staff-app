import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// A password field with a show / hide eye (FR-M-095). TalkBack reads "পাসওয়ার্ড দেখান" / "পাসওয়ার্ড লুকান".
class PasswordField extends StatefulWidget {
  const PasswordField({super.key, required this.controller, required this.label, this.prefixIcon, this.onSubmitted, this.autofillHints, this.textInputAction});
  final TextEditingController controller;
  final String label;
  final Widget? prefixIcon;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: widget.prefixIcon,
        suffixIcon: IconButton(
          tooltip: _obscure ? l.showPassword : l.hidePassword,
          icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}
