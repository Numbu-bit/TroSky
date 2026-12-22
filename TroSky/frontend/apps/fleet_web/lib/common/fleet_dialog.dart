import 'package:flutter/material.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';
import '../l10n/app_localizations.dart';
import 'fleet_widgets.dart';

/// A form in a dialog: A:Login's white card, a title, the fields, Cancel
/// and the action.
class FleetDialog extends StatelessWidget {
  const FleetDialog({
    super.key,
    required this.title,
    required this.children,
    required this.actionLabel,
    required this.onAction,
    this.busy = false,
  });

  final String title;
  final List<Widget> children;
  final String actionLabel;
  final VoidCallback onAction;
  final bool busy;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: TroskyColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(TroskyRadii.r24),
    ),
    insetPadding: const EdgeInsets.all(TroskySpacing.s16),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: FleetLayout.formWidth),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(TroskySpacing.s28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: TroskyTypography.heading20ExtraBold.copyWith(
                  color: TroskyColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s20),
            ...children,
            Wrap(
              alignment: WrapAlignment.end,
              spacing: TroskySpacing.s8,
              runSpacing: TroskySpacing.s8,
              children: [
                FleetTextButton(
                  label: AppLocalizations.of(context).cancel,
                  color: TroskyColors.textSecondary,
                  onPressed: busy ? null : () => Navigator.of(context).pop(),
                ),
                FleetActionButton(
                  label: actionLabel,
                  loading: busy,
                  onPressed: onAction,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
