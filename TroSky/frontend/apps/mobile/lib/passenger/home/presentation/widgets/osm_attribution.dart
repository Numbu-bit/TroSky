import 'dart:async';

import 'package:flutter/material.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// "© OpenStreetMap contributors", required on every map using its data
/// (decision 13). Opens the copyright page.
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});

  static final Uri copyright = Uri.parse(
    'https://www.openstreetmap.org/copyright',
  );

  static const String text = '© OpenStreetMap contributors';

  static void _open() =>
      unawaited(launchUrl(copyright, mode: LaunchMode.externalApplication));

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: text,
      onTap: _open,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _open,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: TroskySpacing.s4,
            vertical: TroskySpacing.s1,
          ),
          decoration: BoxDecoration(
            color: TroskyColors.whiteA85,
            borderRadius: BorderRadius.circular(TroskyRadii.r4),
          ),
          child: Text(
            text,
            style: TroskyTypography.body10Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
