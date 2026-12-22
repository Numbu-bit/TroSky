import 'package:flutter/material.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../l10n/app_localizations.dart';
import 'form_frame.dart';

/// The backend's password rule (`PASSWORD_*` settings): at least 8
/// characters with a capital letter, a small letter and a number.
bool meetsPasswordRule(String password) =>
    password.length >= 8 &&
    password.length <= 128 &&
    password.contains(RegExp('[A-Z]')) &&
    password.contains(RegExp('[a-z]')) &&
    password.contains(RegExp('[0-9]'));

/// A password with its label above it and "Show" / "Hide" at its end, as
/// in the TroSky app.
class FleetPasswordField extends StatefulWidget {
  const FleetPasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.helper,
    this.autofillHint = AutofillHints.password,
    this.enabled = true,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;
  final String autofillHint;
  final bool enabled;

  /// Set on the form's last field.
  final ValueChanged<String>? onSubmitted;

  @override
  State<FleetPasswordField> createState() => _FleetPasswordFieldState();
}

class _FleetPasswordFieldState extends State<FleetPasswordField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) => FleetField(
    label: widget.label,
    field: TroskyInputField(
      controller: widget.controller,
      label: widget.label,
      helperText: widget.helper,
      obscureText: !_shown,
      textInputAction: widget.onSubmitted == null
          ? TextInputAction.next
          : TextInputAction.done,
      autofillHints: [widget.autofillHint],
      enabled: widget.enabled,
      onSubmitted: widget.onSubmitted,
      suffix: _ShowHide(
        shown: _shown,
        onPressed: () => setState(() => _shown = !_shown),
      ),
    ),
  );
}

/// "Show" / "Hide" at the end of the password, as in the TroSky app.
class _ShowHide extends StatelessWidget {
  const _ShowHide({required this.shown, required this.onPressed});

  final bool shown;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = shown ? l10n.signInHidePassword : l10n.signInShowPassword;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TroskyTypography.body13SemiBold.copyWith(
                color: TroskyColors.greenDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
