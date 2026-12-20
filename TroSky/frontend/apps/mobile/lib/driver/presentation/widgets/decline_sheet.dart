import 'package:flutter/material.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../l10n/app_localizations.dart';

/// Why the driver turns a booking or a trip down. The backend wants 3–500
/// characters of text for operations to read, so each reason is sent as
/// a fixed English sentence ([declineReasonWire]), whatever language the
/// driver's phone shows.
enum DeclineReason { vehicleFull, runningLate, cantReachPickup, other }

/// What operations reads for [reason]: the same text from every phone.
String declineReasonWire(DeclineReason reason) => switch (reason) {
  DeclineReason.vehicleFull => 'Vehicle is full',
  DeclineReason.runningLate => 'Running late',
  DeclineReason.cantReachPickup => "Can't reach the pickup",
  DeclineReason.other => 'Another reason',
};

String declineReasonLabel(AppLocalizations l10n, DeclineReason reason) =>
    switch (reason) {
      DeclineReason.vehicleFull => l10n.driverDeclineVehicleFull,
      DeclineReason.runningLate => l10n.driverDeclineRunningLate,
      DeclineReason.cantReachPickup => l10n.driverDeclineCantReach,
      DeclineReason.other => l10n.driverDeclineOther,
    };

/// Asks why, then returns the reason's text; null when the driver backs
/// out. [title] says what is being declined.
Future<String?> showDeclineSheet(
  BuildContext context, {
  required String title,
}) => showModalBottomSheet<String>(
  context: context,
  showDragHandle: true,
  backgroundColor: TroskyColors.surface,
  builder: (context) => _DeclineSheet(title: title),
);

class _DeclineSheet extends StatefulWidget {
  const _DeclineSheet({required this.title});

  final String title;

  @override
  State<_DeclineSheet> createState() => _DeclineSheetState();
}

class _DeclineSheetState extends State<_DeclineSheet> {
  DeclineReason? _reason;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          TroskySpacing.s20,
          0,
          TroskySpacing.s20,
          TroskySpacing.s16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                widget.title,
                style: TroskyTypography.heading17Bold.copyWith(
                  color: TroskyColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s4),
            Text(
              l10n.driverDeclineWhy,
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
            const SizedBox(height: TroskySpacing.s8),
            RadioGroup<DeclineReason>(
              groupValue: _reason,
              onChanged: (value) => setState(() => _reason = value),
              child: Column(
                children: [
                  for (final reason in DeclineReason.values)
                    RadioListTile<DeclineReason>(
                      value: reason,
                      contentPadding: EdgeInsets.zero,
                      activeColor: TroskyColors.red,
                      title: Text(
                        declineReasonLabel(l10n, reason),
                        style: TroskyTypography.body14Medium.copyWith(
                          color: TroskyColors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: TroskySpacing.s12),
            TroskyButton(
              label: l10n.driverDeclineConfirm,
              variant: TroskyButtonVariant.danger,
              onPressed: _reason == null
                  ? null
                  : () =>
                        Navigator.of(context).pop(declineReasonWire(_reason!)),
            ),
          ],
        ),
      ),
    );
  }
}
