import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../common/form_frame.dart';
import '../l10n/app_localizations.dart';

/// Digits in a TroSky code (`OTP_LENGTH`).
const codeLength = 6;

/// The phone number or email of the account, on the pages that send a code.
class IdentifierField extends StatelessWidget {
  const IdentifierField({
    super.key,
    required this.controller,
    required this.enabled,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FleetField(
      label: l10n.signInIdentifier,
      field: TroskyInputField(
        controller: controller,
        label: l10n.signInIdentifier,
        hintText: l10n.signInIdentifierHint,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        autofillHints: const [
          AutofillHints.username,
          AutofillHints.telephoneNumber,
        ],
        enabled: enabled,
        onSubmitted: onSubmitted,
      ),
    );
  }
}

/// The 6-digit code.
class CodeField extends StatelessWidget {
  const CodeField({
    super.key,
    required this.controller,
    required this.enabled,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FleetField(
      label: l10n.codeLabel,
      field: TroskyInputField(
        controller: controller,
        label: l10n.codeLabel,
        keyboardType: TextInputType.number,
        textInputAction: onSubmitted == null
            ? TextInputAction.next
            : TextInputAction.done,
        autofillHints: const [AutofillHints.oneTimeCode],
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(codeLength),
        ],
        enabled: enabled,
        onSubmitted: onSubmitted,
      ),
    );
  }
}

/// Where the code went, without saying whether the account exists.
class CodeSentNote extends StatelessWidget {
  const CodeSentNote({super.key, required this.target});

  final String target;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: TroskySpacing.s16),
      child: Text(
        AppLocalizations.of(context).codeSent(target),
        style: TroskyTypography.body13Regular.copyWith(
          color: TroskyColors.textSecondary,
        ),
      ),
    ),
  );
}
