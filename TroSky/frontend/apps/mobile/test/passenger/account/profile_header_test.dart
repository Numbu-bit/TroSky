// The passenger Profile's navy header runs up behind the status bar, as
// the driver Profile's does (owner's phone test, 16 Dec 2026: a light
// strip showed above it).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/account/presentation/profile_screen.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../helpers/fakes.dart';

Future<void> _openProfile(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  setScreenSize(tester, size);
  tester.view.padding = const FakeViewPadding(top: 24);
  addTearDown(tester.view.resetPadding);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionControllerProvider.overrideWith(
          () => FakeSessionController(signedIn: true),
        ),
      ],
      child: MaterialApp(
        theme: TroskyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ProfileScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the navy header fills the status bar', (tester) async {
    await _openProfile(tester);
    final header = find.byKey(const Key('profileHeader'));
    expect(tester.getTopLeft(header).dy, 0);
    // The avatar sits below the status bar, not under it.
    expect(tester.getTopLeft(find.text('P')).dy, greaterThan(24));
    // Compact: the phone and email are on Personal information instead.
    expect(tester.getSize(header).height, lessThan(140));
    expect(find.textContaining('+233'), findsNothing);
    expect(find.text('Unverified'), findsNothing);
  });

  testWidgets('scrolled, nothing light slides under the status bar', (
    tester,
  ) async {
    await _openProfile(tester, size: const Size(360, 640));
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    final header = find.byKey(const Key('profileHeader'));
    expect(tester.getTopLeft(header).dy, 0);
    final listTop = tester.getTopLeft(find.byType(ListView)).dy;
    expect(listTop, tester.getBottomLeft(header).dy);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile, 390 px with a status bar', tags: ['golden'], (
    tester,
  ) async {
    await _openProfile(tester);
    await expectLater(
      find.byType(ProfileScreen),
      matchesGoldenFile('goldens/profile_header_390.png'),
    );
  });
}
