// The Terms and Privacy line under Create account (decision 64).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/entry/auth/presentation/widgets/sign_up_legal_line.dart';
import 'package:mobile/l10n/app_localizations.dart';

void main() {
  test('off until the pages are published', () {
    expect(signUpLegalLineEnabled, isFalse);
  });

  testWidgets('links to both pages, and fits at 1.3x on 320 px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SignUpLegalLine()),
        ),
      ),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(SignUpLegalLine)),
    );
    expect(find.text(l10n.aboutTerms, findRichText: true), findsOneWidget);
    expect(find.text(l10n.aboutPrivacy, findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
