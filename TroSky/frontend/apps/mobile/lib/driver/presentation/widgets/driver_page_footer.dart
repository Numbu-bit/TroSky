import 'package:flutter/material.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../application/driver_history.dart';

/// Under a list that loads more: "Show more", a progress line while it
/// does, or that it failed with the button still there. Nothing at the end
/// of the list.
class DriverPageFooter extends StatelessWidget {
  const DriverPageFooter({super.key, required this.page, required this.onMore});

  final DriverPage<Object?> page;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    if (!page.hasMore) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        if (page.moreFailure != null)
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.driverTripsMoreFailed,
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
          ),
        TextButton(
          onPressed: page.loadingMore ? null : onMore,
          style: TextButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            foregroundColor: TroskyColors.textGreen,
          ),
          child: page.loadingMore
              ? const LinearProgressIndicator(
                  minHeight: 3,
                  color: TroskyColors.green,
                  backgroundColor: TroskyColors.greenA10,
                )
              : Text(l10n.driverTripsMore),
        ),
      ],
    );
  }
}
