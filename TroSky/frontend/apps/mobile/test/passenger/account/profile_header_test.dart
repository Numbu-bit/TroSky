// The passenger Profile's navy header runs up behind the status bar, as
// the driver Profile's does (owner's phone test, 16 Dec 2026: a light
// strip showed above it).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/account/presentation/profile_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../helpers/fakes.dart';

Future<void> _openProfile(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  UserResponse? user,
}) async {
  setScreenSize(tester, size);
  tester.view.padding = const FakeViewPadding(top: 24);
  addTearDown(tester.view.resetPadding);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionControllerProvider.overrideWith(
          () => FakeSessionController(signedIn: true, user: user),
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
    expect(find.text('Verified'), findsNothing);
  });

  testWidgets('a long name and an unverified email at 1.3x text: one line', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _openProfile(
      tester,
      size: const Size(360, 640),
      user: UserResponse(
        id: '2f6b1c0e-7d3a-4b8e-9c1a-5e2f7a9b3c41',
        phoneNumber: MockBackend.passengerPhone,
        email: 'ama.mensah@example.com',
        isActive: true,
        phoneVerified: false,
        emailVerified: false,
        roles: const ['passenger'],
        createdAt: DateTime.utc(2026, 7),
        profile: const UserProfileResponse(
          fullName: 'Nana Ama Serwaa Mensah-Bonsu Asantewaa',
          preferredLanguage: 'en',
          ghanaCardVerified: false,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('N'), findsOneWidget);
    expect(find.text('ama.mensah@example.com'), findsNothing);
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
