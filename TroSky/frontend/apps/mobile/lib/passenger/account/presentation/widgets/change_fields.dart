// The parts Change email (P-24) and Change phone number share.

import 'package:flutter/material.dart';
import 'package:trosky_ui/trosky_ui.dart';

/// What the account uses now, read-only.
class ChangeCurrentValue extends StatelessWidget {
  const ChangeCurrentValue({
    super.key,
    required this.label,
    required this.value,
  });
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(TroskySpacing.s12),
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TroskyTypography.body14SemiBold.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// The current password, with a show/hide toggle.
class ChangePasswordField extends StatelessWidget {
  const ChangePasswordField({
    super.key,
    required this.controller,
    required this.labelText,
    required this.obscured,
    required this.onToggle,
    required this.obscuredSemantics,
    required this.showSemantics,
    required this.hideSemantics,
    this.errorText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String labelText;
  final bool obscured;
  final VoidCallback onToggle;
  final String obscuredSemantics;
  final String showSemantics;
  final String hideSemantics;
  final String? errorText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      obscureText: obscured,
      enableSuggestions: false,
      autocorrect: false,
      autofillHints: const [AutofillHints.password],
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: labelText,
        errorText: errorText,
        suffixIcon: Semantics(
          button: true,
          label: obscured ? showSemantics : hideSemantics,
          child: IconButton(
            iconSize: 22,
            onPressed: onToggle,
            icon: Icon(
              obscured
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
        ),
      ),
    );
    if (!obscured) return field;
    return Semantics(label: obscuredSemantics, child: field);
  }
}

/// What went wrong, above the form.
class ChangeBanner extends StatelessWidget {
  const ChangeBanner({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(TroskySpacing.s12),
        decoration: BoxDecoration(
          color: TroskyColors.redA10,
          borderRadius: BorderRadius.circular(TroskyRadii.r12),
          border: Border.all(color: TroskyColors.red),
        ),
        child: Text(
          message,
          style: TroskyTypography.body14Regular.copyWith(
            color: TroskyColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
