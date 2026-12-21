@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/update_gate.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:trosky_ui/trosky_ui.dart';

/// S-12 "Update TroSky" at the design frame, 390 x 844. No Figma frame:
/// it reuses the crash screen's layout (decision 48).
void main() {
  Future<void> pump(WidgetTester tester, Uri? storeUrl) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: TroskyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: UpdateRequiredScreen(storeUrl: storeUrl),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('update screen with a store link, 390 x 844', (tester) async {
    await pump(
      tester,
      Uri.parse('https://play.google.com/store/apps/details?id=com.trosky.app'),
    );
    await expectLater(
      find.byType(UpdateRequiredScreen),
      matchesGoldenFile('goldens/update_required_390.png'),
    );
  });

  testWidgets('update screen without a store link, 390 x 844', (tester) async {
    await pump(tester, null);
    await expectLater(
      find.byType(UpdateRequiredScreen),
      matchesGoldenFile('goldens/update_required_no_link_390.png'),
    );
  });
}
