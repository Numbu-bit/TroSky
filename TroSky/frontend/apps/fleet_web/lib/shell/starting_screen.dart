import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../l10n/app_localizations.dart';

/// While the session starts: the sign-in page's navy, nothing else. With
/// the session in memory only this lasts a frame.
class StartingScreen extends StatelessWidget {
  const StartingScreen({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: TroskySystemUi.lightIcons,
    child: Semantics(
      label: AppLocalizations.of(context).loading,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: TroskyGradients.adminLogin),
        child: const SizedBox.expand(),
      ),
    ),
  );
}
