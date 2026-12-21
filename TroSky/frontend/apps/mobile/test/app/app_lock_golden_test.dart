@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_lock_gate.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:trosky_ui/trosky_ui.dart';

/// The app lock screen at the design frame, 390 x 844. No Figma frame:
/// derived from the crash screen (decision 53).
void main() {
  for (final sos in [true, false]) {
    testWidgets('app lock screen${sos ? '' : ' without SOS'}, 390 x 844', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: TroskyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AppLockScreen(
            onUnlock: () {},
            onSos: sos ? () {} : null,
            onSignOut: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(AppLockScreen),
        matchesGoldenFile('goldens/app_lock_${sos ? '' : 'no_sos_'}390.png'),
      );
    });
  }
}
