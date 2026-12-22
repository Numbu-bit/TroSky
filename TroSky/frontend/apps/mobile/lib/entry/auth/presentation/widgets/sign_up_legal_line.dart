import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/telemetry.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../passenger/account/presentation/about_screen.dart'
    show websitePage;

/// Off until the website's Terms and Privacy pages are published: nobody
/// can agree to a page that isn't there. `SIGN_UP_LEGAL_ENABLED=true`
/// switches it on.
const bool signUpLegalLineEnabled = bool.fromEnvironment(
  'SIGN_UP_LEGAL_ENABLED',
);

/// "By creating an account you agree to..." with links to both pages, under
/// Create account.
class SignUpLegalLine extends ConsumerWidget {
  const SignUpLegalLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void open(String event, String path) {
      ref.read(telemetryProvider).emit(TelemetryEvent(event));
      launchUrl(websitePage(ref.read(envProvider), path)).ignore();
    }

    return Column(
      children: [
        Text(
          l10n.signUpLegalIntro,
          textAlign: TextAlign.center,
          style: TroskyTypography.body12Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: TroskySpacing.s16,
          children: [
            TroskyTextLink(
              prompt: '',
              action: l10n.aboutTerms,
              onPressed: () => open('about_terms_tapped', '/terms'),
            ),
            TroskyTextLink(
              prompt: '',
              action: l10n.aboutPrivacy,
              onPressed: () => open('about_privacy_tapped', '/privacy'),
            ),
          ],
        ),
      ],
    );
  }
}
