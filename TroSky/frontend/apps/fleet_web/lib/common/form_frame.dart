import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';
import '../l10n/app_localizations.dart';

/// A:Login's page: the navy gradient, the logo pill, a title and a line
/// under it, and a white card holding the form.
class FleetFormFrame extends StatelessWidget {
  const FleetFormFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
  });

  final String title;
  final String subtitle;
  final Widget child;

  /// Under the card, on the navy: a note or a link.
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: BoxDecoration(gradient: TroskyGradients.adminLogin),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(TroskySpacing.s24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: FleetLayout.formWidth,
              ),
              child: Column(
                children: [
                  const _LogoPill(),
                  const SizedBox(height: TroskySpacing.s16),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TroskyTypography.heading22ExtraBold.copyWith(
                        color: TroskyColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: TroskySpacing.s6),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TroskyTypography.body13Regular.copyWith(
                      // A:Login's 45 % white doesn't reach 4.5:1 on the
                      // navy; 70 % does.
                      color: TroskyColors.whiteA70,
                    ),
                  ),
                  const SizedBox(height: TroskySpacing.s32),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: TroskyColors.surface,
                      borderRadius: BorderRadius.circular(TroskyRadii.r24),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(TroskySpacing.s28),
                      child: child,
                    ),
                  ),
                  if (footer != null) ...[
                    const SizedBox(height: TroskySpacing.s20),
                    footer!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _LogoPill extends StatelessWidget {
  const _LogoPill();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: TroskyColors.surface,
      borderRadius: BorderRadius.circular(TroskyRadii.r14),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s10,
        TroskySpacing.s8,
        TroskySpacing.s16,
        TroskySpacing.s8,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const TroskyLogo.mark(height: 36),
          const SizedBox(width: TroskySpacing.s10),
          Text(
            AppLocalizations.of(context).brand,
            style: TroskyTypography.heading18ExtraBoldLsNeg0p3px.copyWith(
              color: TroskyColors.green,
            ),
          ),
        ],
      ),
    ),
  );
}

/// A form field with A:Login's label above it.
class FleetField extends StatelessWidget {
  const FleetField({super.key, required this.label, required this.field});

  final String label;
  final Widget field;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: TroskySpacing.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: SectionLabel(label.toUpperCase())),
        const SizedBox(height: TroskySpacing.s8),
        field,
      ],
    ),
  );
}

/// An error under a form, in red text that reads at AA.
class FleetFormError extends StatelessWidget {
  const FleetFormError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: TroskySpacing.s12),
      child: Text(
        text,
        style: TroskyTypography.body13Medium.copyWith(
          color: TroskyColors.redDark,
        ),
      ),
    ),
  );
}

/// [TroskyInputField] with a length limit, for the console's forms.
class FleetInput extends StatelessWidget {
  const FleetInput({
    super.key,
    required this.controller,
    required this.label,
    required this.max,
    this.hint,
    this.helper,
    this.caps = TextCapitalization.none,
    this.keyboard,
    this.formatters = const [],
    this.enabled = true,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final int max;
  final String? hint;
  final String? helper;
  final TextCapitalization caps;
  final TextInputType? keyboard;
  final List<TextInputFormatter> formatters;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => TroskyInputField(
    controller: controller,
    label: label,
    hintText: hint,
    helperText: helper,
    textCapitalization: caps,
    keyboardType: keyboard,
    inputFormatters: [...formatters, LengthLimitingTextInputFormatter(max)],
    enabled: enabled,
    textInputAction: onSubmitted == null
        ? TextInputAction.next
        : TextInputAction.done,
    onSubmitted: onSubmitted,
  );
}
