@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/crash_screen.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:trosky_ui/trosky_ui.dart';

/// The crash screen at the design frame, 390 x 844. No Figma frame: it
/// reuses the ticket screen's offline state.
void main() {
  testWidgets('crash screen, 390 x 844', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: TroskyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CrashScreen(onRetry: () {}),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(CrashScreen),
      matchesGoldenFile('goldens/crash_screen_390.png'),
    );
  });
}
