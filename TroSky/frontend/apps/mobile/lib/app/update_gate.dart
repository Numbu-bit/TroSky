import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import 'app_update.dart';

/// Shows "Update TroSky" in place of the whole app when this build is no
/// longer supported (decision 48). Otherwise shows [child], also while the
/// check runs: the app never waits on it.
class UpdateGate extends ConsumerWidget {
  const UpdateGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(appUpdateProvider).value) {
        final RequiredUpdate update => UpdateRequiredScreen(
          storeUrl: update.storeUrl,
        ),
        null => child,
      };
}

/// Derived from the crash screen (same layout, tokens and button):
/// title, one line, and "Update" to the store page.
class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({super.key, this.storeUrl});

  final Uri? storeUrl;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final url = storeUrl;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(TroskySpacing.s24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.updateRequiredTitle,
                      textAlign: TextAlign.center,
                      style: TroskyTypography.heading20Bold.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: TroskySpacing.s8),
                  Text(
                    url == null
                        ? l10n.updateRequiredNoLink
                        : l10n.updateRequiredBody,
                    textAlign: TextAlign.center,
                    style: TroskyTypography.body14Regular.copyWith(
                      color: TroskyColors.textSecondary,
                    ),
                  ),
                  if (url != null) ...[
                    const SizedBox(height: TroskySpacing.s16),
                    TroskyButton(
                      label: l10n.updateRequiredAction,
                      variant: TroskyButtonVariant.primary,
                      onPressed: () =>
                          launchUrl(url, mode: LaunchMode.externalApplication),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
