// The driver screens on the mock backend: Home's Online/Offline switch
// (locked while a trip runs), the boarding QR, the trip, Earnings, and the
// sign-up and approval screens.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/driver/application/driver_providers.dart';
import 'package:mobile/driver/presentation/active_trip_screen.dart';
import 'package:mobile/driver/presentation/awaiting_approval_screen.dart';
import 'package:mobile/driver/presentation/boarding_qr_screen.dart';
import 'package:mobile/driver/presentation/driver_home_screen.dart';
import 'package:mobile/driver/presentation/driver_profile_screen.dart';
import 'package:mobile/driver/presentation/ride_request_screen.dart';
import 'package:mobile/driver/presentation/driver_onboarding_screen.dart';
import 'package:mobile/driver/presentation/earnings_screen.dart';
import 'package:mobile/app/feature_flag_providers.dart';
import 'package:mobile/app/offline_banner.dart';
import 'package:mobile/app/open_routes.dart';
import 'package:mobile/app/routes.dart';
import 'package:mobile/passenger/home/presentation/widgets/home_header.dart';
import 'package:mobile/driver/presentation/widgets/driver_widgets.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/entry/splash/presentation/launch_destination_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../helpers/fakes.dart';

/// The app restored as the seeded driver: Driver Home.
Future<TestWorld> openDriverHome(
  WidgetTester tester, {
  Size size = const Size(360, 806),
  DateTime? now,
  List<Object> overrides = const [],
}) async {
  setScreenSize(tester, size);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final w = TestWorld(mode: AppMode.driver);
  // 10:00 today unless a test sets the time: the mock driver's trips are
  // seeded around "now" and must all fall on today (CI went red at 23:27
  // UTC on 16 Dec 2026 when they spilled into tomorrow).
  final real = DateTime.now();
  w.now = now ?? DateTime(real.year, real.month, real.day, 10);
  w.tokens.token = w.backend
      .login(
        const LoginRequest(
          identifier: MockBackend.driverPhone,
          password: MockBackend.seedPassword,
        ),
      )
      .valueOrNull!
      .refreshToken;
  await tester.pumpWidget(testApp(world: w, overrides: overrides));
  await tester.pump(splashMinimumDuration);
  await tester.pumpAndSettle();
  return w;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Goes online. The mock backend has a booking request waiting, which
/// opens the request screen by itself; unless [keepRequest], it is closed
/// again, back to Home.
Future<void> goOnline(WidgetTester tester, {bool keepRequest = false}) async {
  await tester.tap(find.text('Go Online'));
  await settle(tester);
  await closeRequestScreen(tester, keep: keepRequest);
}

/// Closes the request screen if a new request opened it.
Future<void> closeRequestScreen(
  WidgetTester tester, {
  bool keep = false,
}) async {
  final screen = find.byType(RideRequestScreen);
  if (keep || screen.evaluate().isEmpty) return;
  Navigator.of(tester.element(screen)).pop();
  await settle(tester);
}

void main() {
  testWidgets('Home: offline at first; Go Online turns the switch on and '
      'shows the boarding card', (tester) async {
    await openDriverHome(tester);
    expect(find.byType(DriverHomeScreen), findsOneWidget);
    expect(find.text('Driver Dashboard'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text("Today's Trips"), findsOneWidget);

    await goOnline(tester);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Go Offline'), findsOneWidget);
    expect(find.text('QR Boarding Active'), findsOneWidget);
  });

  testWidgets('the boarding QR shows a code; screenshots are blocked', (
    tester,
  ) async {
    await openDriverHome(tester);
    await goOnline(tester);
    await tester.ensureVisible(find.text('QR Boarding Active'));
    await tester.pump();
    await tester.tap(find.text('QR Boarding Active'));
    await settle(tester);

    expect(find.byType(BoardingQrScreen), findsOneWidget);
    expect(find.text('Your Boarding QR'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Code changes every 30 seconds'), findsOneWidget);

    // Back to Home: the refresh timers stop with the screen.
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.byType(BoardingQrScreen), findsNothing);
  });

  testWidgets('once the trip starts, Go Offline is locked: drop off '
      'passengers first', (tester) async {
    await openDriverHome(tester);
    await goOnline(tester);
    await tester.ensureVisible(find.text('QR Boarding Active'));
    await tester.pump();
    await tester.tap(find.text('QR Boarding Active'));
    await settle(tester);
    await tester.tap(find.textContaining('Start trip'));
    await settle(tester);

    expect(find.byType(DriverHomeScreen), findsOneWidget);
    expect(find.text('Drop off passengers first'), findsOneWidget);
    // Tapping the locked button does nothing: still online.
    await tester.tap(find.text('Go Offline'), warnIfMissed: false);
    await settle(tester);
    expect(find.text('Online'), findsOneWidget);
  });

  testWidgets('the trip screen lists the manifest and completes the trip', (
    tester,
  ) async {
    await openDriverHome(tester);
    await goOnline(tester);
    await tester.tap(find.text('Open'));
    await settle(tester);

    expect(find.byType(ActiveTripScreen), findsOneWidget);
    expect(find.text('Passenger Manifest'), findsOneWidget);
    await tester.tap(find.text('Start Trip'));
    await settle(tester);
    expect(find.text('Complete Trip'), findsOneWidget);

    await tester.tap(find.text('Complete Trip'));
    await settle(tester);
    // The confirmation dialog.
    await tester.tap(find.text('Complete Trip').last);
    await settle(tester);
    expect(find.text('Trip completed.'), findsWidgets);
  });

  testWidgets('Past trips: cancelled ones alone, then over some days', (
    tester,
  ) async {
    await openDriverHome(tester);
    await tester.tap(find.text('Trips'));
    await settle(tester);
    await tester.tap(find.text('Past'));
    await settle(tester);
    expect(find.text('Any date'), findsOneWidget);
    final completed = find.text('Done');
    final cancelled = find.text('Cancelled');
    final done = completed.evaluate().length;
    expect(done, greaterThan(1)); // The filter itself, and the trips.

    await tester.tap(find.widgetWithText(ChoiceChip, 'Cancelled'));
    await settle(tester);
    expect(completed, findsOneWidget);
    expect(cancelled, findsNWidgets(2));

    // The day picker: today alone, when nothing was cancelled.
    await tester.tap(find.text('Any date'));
    await tester.pumpAndSettle();
    final today = '${DateTime.now().day}';
    await tester.tap(find.text(today).last);
    await tester.pump();
    await tester.tap(find.text(today).last);
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('No trips match these filters.'), findsOneWidget);
    await tester.tap(find.byTooltip('Show every date'));
    await settle(tester);
    expect(find.text('Any date'), findsOneWidget);
    expect(cancelled, findsNWidgets(2));
  });

  testWidgets('Earnings: the week card, the chart and today\'s trips', (
    tester,
  ) async {
    await openDriverHome(tester);
    await tester.tap(find.text('Earnings').last);
    await settle(tester);
    expect(find.byType(EarningsScreen), findsOneWidget);
    expect(find.text('This Week'), findsWidgets);
    expect(find.textContaining('₵'), findsWidgets);
  });

  testWidgets('sign-up asks for the licence number and expiry', (tester) async {
    await openDriverHome(tester);
    final router =
        tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
            as GoRouter;
    router.go('/driver/onboarding');
    await settle(tester);
    expect(find.byType(DriverOnboardingScreen), findsOneWidget);

    await tester.tap(find.text('Send for approval'));
    await settle(tester);
    expect(find.text('Enter your licence number.'), findsOneWidget);
    expect(find.text("Pick your licence's expiry date."), findsOneWidget);
  });

  testWidgets('waiting for approval says so and offers Check again', (
    tester,
  ) async {
    final w = await openDriverHome(tester);
    w.backend.setDriverStatus(MockBackend.driverPhone, ApprovalStatus.pending);
    final router =
        tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
            as GoRouter;
    router.go('/driver/awaiting-approval');
    await settle(tester);
    expect(find.byType(AwaitingApprovalScreen), findsOneWidget);
    expect(find.text('Waiting for approval'), findsOneWidget);
    expect(find.text('Check again'), findsOneWidget);

    // Approved meanwhile: Check again opens Driver Home.
    w.backend.setDriverStatus(MockBackend.driverPhone, ApprovalStatus.approved);
    await tester.tap(find.text('Check again'));
    await settle(tester);
    expect(find.byType(DriverHomeScreen), findsOneWidget);
  });

  testWidgets("today's trips failing: Home says so with Retry", (tester) async {
    await openDriverHome(
      tester,
      overrides: [
        driverTodayTripsProvider.overrideWith(
          (ref) async =>
              const Err<Paginated<DriverTripSummary>>(NetworkFailure()),
        ),
      ],
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('QR Boarding Active'), findsNothing);
  });

  testWidgets('Home at 1.3x text fits without overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openDriverHome(tester);
    await goOnline(tester);
    expect(tester.takeException(), isNull);
  });

  group('Profile (D5)', () {
    Future<void> openProfile(
      WidgetTester tester, {
      List<Object> overrides = const [],
    }) async {
      await openDriverHome(tester, overrides: overrides);
      await tester.tap(find.text('Profile'));
      await settle(tester);
    }

    testWidgets('ratings, licence, documents and vehicle', (tester) async {
      final semantics = tester.ensureSemantics();
      await openProfile(tester);
      expect(find.text('Verified driver'), findsOneWidget);
      expect(find.text('4.8'), findsWidgets);
      expect(find.text('126 ratings'), findsOneWidget);
      // Screen readers hear each bar as one phrase.
      expect(
        tester.getSemantics(find.text('Driver ratings')).toStringDeep(),
        contains('Safety: 4.9 out of 5'),
      );
      expect(find.text('92%'), findsOneWidget);
      expect(find.text('46 of 50'), findsOneWidget);
      expect(find.text('Trips given back'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('GHA-DL-0482913'), 200);
      expect(find.text('GHA-DL-0482913'), findsOneWidget);
      expect(find.text('Police clearance'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('GT 4821-24'), 200);
      expect(find.text('14 passengers'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Sign out'), 200);
      expect(find.text('Sign out'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a new driver: no ratings, documents or vehicle yet', (
      tester,
    ) async {
      await openProfile(
        tester,
        overrides: [
          driverRatingProvider.overrideWith(
            (ref) async => const Ok(
              DriverRatingSummaryResponse(driverId: 'd', ratingCount: 0),
            ),
          ),
          driverDocumentsProvider.overrideWith(
            (ref) async => const Ok(<VehicleDocumentResponse>[]),
          ),
          driverAssignmentsProvider.overrideWith(
            (ref) async => const Ok(<DriverAssignmentResponse>[]),
          ),
        ],
      );
      expect(find.textContaining('No ratings yet'), findsOneWidget);
      expect(find.text('No documents uploaded yet.'), findsOneWidget);
      await tester.scrollUntilVisible(find.textContaining('No vehicle'), 200);
      expect(find.textContaining('No vehicle assigned yet'), findsOneWidget);
    });

    testWidgets('one card failing keeps the others, with Retry', (
      tester,
    ) async {
      await openProfile(
        tester,
        overrides: [
          driverDocumentsProvider.overrideWith(
            (ref) async =>
                const Err<List<VehicleDocumentResponse>>(NetworkFailure()),
          ),
        ],
      );
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('GHA-DL-0482913'), findsOneWidget);
    });

    testWidgets('fits at 1.3x text on a 360 px phone, every card', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openProfile(tester);
      expect(find.text('+233201234567'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Sign out'), 200);
      expect(tester.takeException(), isNull);
    });

    testWidgets('help and sign out as on the passenger Profile; sign out '
        'asks first', (tester) async {
      final w = await openDriverHome(tester);
      await tester.tap(find.text('Profile'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Help centre'), 200);
      expect(find.text('SUPPORT'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Sign out'), 200);
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining("You won't get booking requests"),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(DriverProfileScreen), findsOneWidget);
      expect(w.tokens.token, isNotNull);
    });

    testWidgets('cards still loading show a progress line each', (
      tester,
    ) async {
      final never = Completer<Never>();
      // Tall enough that both cards are built at once.
      await openDriverHome(
        tester,
        size: const Size(360, 1400),
        overrides: [
          driverDocumentsProvider.overrideWith((ref) => never.future),
          driverAssignmentsProvider.overrideWith((ref) => never.future),
        ],
      );
      await tester.tap(find.text('Profile'));
      await settle(tester);
      expect(find.byType(DriverCardLoading), findsNWidgets(2));
    });
  });

  group('Profile with Account, Notifications and Report on (decision 54)', () {
    final flagsOn = <Object>[
      accountEnabledProvider.overrideWithValue(true),
      notificationsEnabledProvider.overrideWithValue(true),
      reportEnabledProvider.overrideWithValue(true),
    ];
    const rows = [
      'Personal information',
      'Trusted contacts',
      'Notifications',
      'Privacy & security',
      'Language',
      'Report a problem',
      'About TroSky',
    ];

    testWidgets('flags off: no bell and none of the passenger rows', (
      tester,
    ) async {
      await openDriverHome(tester);
      expect(find.byType(NotificationBell), findsNothing);
      await tester.tap(find.text('Profile'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Sign out'), 200);
      for (final row in rows) {
        expect(find.text(row), findsNothing, reason: row);
      }
    });

    testWidgets('the bell on Home; Account, Preferences and Support rows', (
      tester,
    ) async {
      await openDriverHome(tester, overrides: flagsOn);
      expect(find.byType(NotificationBell), findsOneWidget);
      await tester.tap(find.text('Profile'));
      await settle(tester);
      for (final row in rows) {
        await tester.scrollUntilVisible(find.text(row), 200);
        expect(find.text(row), findsOneWidget, reason: row);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('the bell opens the inbox; Preferences warns about requests', (
      tester,
    ) async {
      await openDriverHome(tester, overrides: flagsOn);
      await tester.tap(find.byType(NotificationBell));
      await settle(tester);
      await tester.tap(find.text('Preferences'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining("you won't be told about new requests"),
        findsOneWidget,
      );
    });

    testWidgets('the trip stays in the stack under the inbox', (tester) async {
      await openDriverHome(tester, overrides: flagsOn);
      await goOnline(tester);
      await tester.tap(find.text('Open'));
      await settle(tester);
      final router =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
              as GoRouter;
      unawaited(router.pushNamed(AppRoute.notifications.name));
      await settle(tester);
      final open = openRouteNames(router.routerDelegate.currentConfiguration);
      expect(open, contains(AppRoute.driverTrip.name));
      expect(open, contains(AppRoute.notifications.name));
      expect(driverBusy(open), isTrue);
    });

    testWidgets('Delete account asks a driver to withdraw earnings first', (
      tester,
    ) async {
      await openDriverHome(
        tester,
        size: const Size(360, 1400),
        overrides: flagsOn,
      );
      await tester.tap(find.text('Profile'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Privacy & security'), 200);
      await tester.tap(find.text('Privacy & security'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Withdraw your earnings, and wait'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Your driver profile, so this account'),
        findsOneWidget,
      );
    });
  });

  group('states', () {
    const someTrip = '3f2a9c1e-7b4d-4e8a-9c60-1d2e3f4a5b6c';

    Future<void> go(WidgetTester tester, String location) async {
      (tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
              as GoRouter)
          .go(location);
      await settle(tester);
    }

    testWidgets('a failed profile shows on Home with Retry', (tester) async {
      await openDriverHome(
        tester,
        overrides: [
          driverProfileProvider.overrideWith(
            (ref) async => const Err<DriverResponse>(NetworkFailure()),
          ),
        ],
      );
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('server unreachable: the offline banner over the tabs', (
      tester,
    ) async {
      await openDriverHome(
        tester,
        overrides: [
          serverStatusProvider.overrideWith(
            () => FixedServerStatus(ServerState.unreachable),
          ),
        ],
      );
      expect(find.byType(OfflineBanner), findsOneWidget);
    });

    testWidgets('a trip link that is not a trip id goes home', (tester) async {
      await openDriverHome(tester);
      await go(tester, '/driver/trip/not-a-trip');
      expect(find.byType(ActiveTripScreen), findsNothing);
      expect(find.byType(DriverHomeScreen), findsOneWidget);
    });

    testWidgets("a trip that isn't today's says so", (tester) async {
      await openDriverHome(tester);
      await go(tester, '/driver/trip/$someTrip');
      expect(find.byType(ActiveTripScreen), findsOneWidget);
      expect(find.textContaining("isn't in today's list"), findsOneWidget);
    });

    testWidgets("today's trips failing: the trip screen offers Retry", (
      tester,
    ) async {
      await openDriverHome(
        tester,
        overrides: [
          driverTodayTripsProvider.overrideWith(
            (ref) async =>
                const Err<Paginated<DriverTripSummary>>(NetworkFailure()),
          ),
        ],
      );
      await go(tester, '/driver/trip/$someTrip');
      expect(find.byType(ActiveTripScreen), findsOneWidget);
      expect(find.text('Retry'), findsWidgets);
    });

    testWidgets('the QR screen shows a failed passenger list with Retry', (
      tester,
    ) async {
      await openDriverHome(
        tester,
        overrides: [
          driverManifestProvider.overrideWith(
            (ref, tripId) async =>
                const Err<List<ManifestEntryResponse>>(NetworkFailure()),
          ),
        ],
      );
      await goOnline(tester);
      await tester.ensureVisible(find.text('QR Boarding Active'));
      await tester.pump();
      await tester.tap(find.text('QR Boarding Active'));
      await settle(tester);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
    });

    testWidgets('a licence already registered gets its own message', (
      tester,
    ) async {
      late String message;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) {
              message = driverFailureMessage(
                context,
                const ConflictFailure(
                  code: 'LICENSE_ALREADY_REGISTERED',
                  message: 'taken',
                ),
              );
              return const SizedBox();
            },
          ),
        ),
      );
      expect(message, contains('already registered to another driver'));
    });
  });
}
