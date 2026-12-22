import 'package:flutter/material.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/journey.dart';

/// Asks how many are travelling (decision 62); null when closed without an
/// answer.
Future<int?> pickPassengers(BuildContext context, int current) =>
    showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: TroskyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TroskyRadii.r24),
        ),
      ),
      builder: (context) => _PassengersSheet(current: current),
    );

class _PassengersSheet extends StatelessWidget {
  const _PassengersSheet({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          TroskySpacing.s20,
          TroskySpacing.s12,
          TroskySpacing.s20,
          TroskySpacing.s20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Center(child: TroskySheetHandle()),
            const SizedBox(height: TroskySpacing.s16),
            Semantics(
              header: true,
              child: Text(
                l10n.passengersTitle,
                style: TroskyTypography.heading22ExtraBold.copyWith(
                  color: TroskyColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s6),
            Text(
              l10n.passengersBody(maxPassengers),
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
            const SizedBox(height: TroskySpacing.s16),
            Wrap(
              spacing: TroskySpacing.s8,
              runSpacing: TroskySpacing.s8,
              children: [
                for (var count = 1; count <= maxPassengers; count++)
                  ChoiceChip(
                    label: Text('$count'),
                    selected: count == current,
                    onSelected: (_) => Navigator.of(context).pop(count),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
