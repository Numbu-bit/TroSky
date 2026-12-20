import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:mobile/passenger/trips/presentation/ticket_screen.dart';

UserResponse _user({required bool verified, bool withProfile = true}) =>
    UserResponse(
      id: 'u1',
      phoneNumber: '+233244123456',
      isActive: true,
      phoneVerified: true,
      emailVerified: false,
      roles: const ['passenger'],
      createdAt: DateTime.utc(2026, 12, 1),
      profile: withProfile
          ? UserProfileResponse(
              fullName: 'Ama Owusu',
              preferredLanguage: 'en',
              ghanaCardVerified: verified,
            )
          : null,
    );

BookingPassengerResponse _seat({String name = 'Ama Owusu', String? phone}) =>
    BookingPassengerResponse(
      id: 'p1',
      seatId: '3A',
      fullName: name,
      phoneNumber: phone,
    );

void main() {
  group('ticketShowsGhanaCardVerified', () {
    test('verified account holder matched by phone gets the badge', () {
      expect(
        ticketShowsGhanaCardVerified(
          _seat(phone: '+233244123456'),
          _user(verified: true),
        ),
        isTrue,
      );
    });

    test('verified account holder matched by name gets the badge', () {
      expect(
        ticketShowsGhanaCardVerified(
          _seat(name: '  ama owusu '),
          _user(verified: true),
        ),
        isTrue,
      );
    });

    test('unverified account never gets the badge', () {
      expect(
        ticketShowsGhanaCardVerified(
          _seat(phone: '+233244123456'),
          _user(verified: false),
        ),
        isFalse,
      );
    });

    test('another passenger on the booking does not get the badge', () {
      expect(
        ticketShowsGhanaCardVerified(
          _seat(name: 'Kofi Mensah', phone: '+233201112222'),
          _user(verified: true),
        ),
        isFalse,
      );
      expect(
        ticketShowsGhanaCardVerified(
          _seat(name: 'Kofi Mensah'),
          _user(verified: true),
        ),
        isFalse,
      );
    });

    test('no passenger, user or profile means no badge', () {
      expect(
        ticketShowsGhanaCardVerified(null, _user(verified: true)),
        isFalse,
      );
      expect(ticketShowsGhanaCardVerified(_seat(), null), isFalse);
      expect(
        ticketShowsGhanaCardVerified(
          _seat(),
          _user(verified: true, withProfile: false),
        ),
        isFalse,
      );
    });
  });

  group('passenger card on the ticket', () {
    Future<void> pump(WidgetTester tester, {required bool verified}) =>
        tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            home: Scaffold(
              body: passengerCardForTest(
                name: 'Ama Owusu',
                ghanaCardVerified: verified,
              ),
            ),
          ),
        );

    testWidgets('shows the Ghana Card line when verified', (tester) async {
      await pump(tester, verified: true);
      expect(find.text('Verified · Ghana Card'), findsOneWidget);
    });

    testWidgets('hides the Ghana Card line when not verified', (tester) async {
      await pump(tester, verified: false);
      expect(find.text('Ama Owusu'), findsOneWidget);
      expect(find.text('Verified · Ghana Card'), findsNothing);
    });
  });
}
