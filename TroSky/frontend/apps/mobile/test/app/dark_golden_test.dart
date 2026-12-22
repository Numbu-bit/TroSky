@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/app_lock_gate.dart';
import 'package:mobile/app/feature_flag_providers.dart';
import 'package:mobile/app/routes.dart';
import 'package:mobile/app/trosky_mobile_app.dart';
import 'package:mobile/driver/application/driver_providers.dart';
import 'package:mobile/app/keep_awake.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/safety/domain/safety_args.dart';
import 'package:mobile/passenger/safety/presentation/sos_screen.dart';
import 'package:mobile/passenger/trips/application/ticket_providers.dart';
import 'package:mobile/passenger/trips/domain/ticket_args.dart';
import 'package:mobile/passenger/trips/presentation/booking_details_screen.dart';
import 'package:mobile/passenger/trips/presentation/ticket_screen.dart';
import 'package:mobile/passenger/trips/presentation/trips_screen.dart';
import 'package:mobile/passenger/wallet/presentation/wallet_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../driver/driver_screens_test.dart'
    show goOnline, openDriverHome, settle;
import '../passenger/boarding/boarding_helpers.dart' show MemoryTicketCache;
import '../passenger/booking/payment_helpers.dart';
import '../passenger/trips/trips_helpers.dart';
import 'dark_helpers.dart';

/// The dark look (decision 85) on real screens at 390 x 844, in mock mode.
/// Each opens in light and is switched while it shows, as from Profile, so a
/// colour that doesn't follow the switch shows here.
void _goldenTest(
  String description,
  String name,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    debugDisableShadows = false;
    try {
      await body(tester);
      // Logos and pictures load outside the test's clock.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await goDark(tester);
      await expectLater(
        find.byType(TroskyMobileApp),
        matchesGoldenFile('goldens/dark_$name.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  });
}

const Size _frame = Size(390, 844);

Future<void> _go(WidgetTester tester, AppRoute route) async {
  final router =
      tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
          as GoRouter;
  router.go(route.path);
  await settle(tester);
}

/// Shows [screen] over the app. Its own route is behind a build flag, which
/// a test can't switch on.
Future<void> _show(WidgetTester tester, Widget screen) async {
  unawaited(
    Navigator.of(
      tester.element(find.byType(TripsScreen)),
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => screen)),
  );
  await settle(tester);
}

/// A boarding code that fails, or never comes.
class _NoCode extends BoardingCodeController {
  _NoCode(super.tripId, {required this.fails});

  final bool fails;

  @override
  Future<BoardingCodeResponse> build() =>
      fails ? Future.error(const NetworkFailure()) : Completer<Never>().future;
}

Future<void> _boardingQr(
  WidgetTester tester, {
  List<Object> overrides = const [],
}) async {
  await openDriverHome(
    tester,
    size: _frame,
    now: DateTime(2026, 12, 16, 7, 45),
    overrides: overrides,
  );
  await goOnline(tester);
  await tester.tap(find.text('QR Boarding Active'));
  await settle(tester);
}

void main() {
  _goldenTest('Home', 'home_390', (tester) async {
    await openTrips(tester, size: _frame);
    await _go(tester, AppRoute.home);
  });

  _goldenTest('Trip History', 'trips_390', (tester) async {
    await openTrips(tester, size: _frame);
  });

  _goldenTest('the ticket', 'ticket_390', (tester) async {
    await openTrips(
      tester,
      size: _frame,
      overrides: [
        ticketCacheProvider.overrideWithValue(MemoryTicketCache()),
        keepScreenOnProvider.overrideWithValue((_) async {}),
      ],
    );
    await openBooking(tester, 'Madina', 'Circle');
    final booking = tester
        .widget<BookingDetailsScreen>(find.byType(BookingDetailsScreen))
        .initial!;
    await back(tester);
    await _show(tester, TicketScreen(args: TicketArgs(booking: booking)));
  });

  _goldenTest('Wallet', 'wallet_390', (tester) async {
    await openTrips(tester, size: _frame);
    await _show(tester, const WalletScreen());
  });

  _goldenTest('Profile', 'profile_390', (tester) async {
    await openTrips(
      tester,
      size: _frame,
      overrides: [accountEnabledProvider.overrideWithValue(true)],
    );
    await _go(tester, AppRoute.profile);
  });

  _goldenTest('Payment, accepted', 'payment_accepted_390', (tester) async {
    final (world, booking) = await reserve(tester, size: _frame);
    world.backend.acceptBooking(booking.id);
    await nextPoll(tester, world);
    await waitFor(tester, world, const Duration(seconds: 2));
  });

  _goldenTest('the boarding QR', 'boarding_qr_390', _boardingQr);

  for (final (name, fails) in const [('failed', true), ('loading', false)]) {
    _goldenTest('the boarding QR, $name', 'boarding_qr_${name}_390', (tester) {
      return _boardingQr(
        tester,
        overrides: [
          boardingCodeProvider.overrideWith2((id) => _NoCode(id, fails: fails)),
        ],
      );
    });
  }

  _goldenTest('Driver Home, online', 'driver_home_390', (tester) async {
    await openDriverHome(
      tester,
      size: _frame,
      now: DateTime(2026, 12, 16, 7, 45),
    );
    await goOnline(tester);
  });

  _goldenTest('Driver earnings', 'driver_earnings_390', (tester) async {
    await openDriverHome(
      tester,
      size: _frame,
      now: DateTime(2026, 12, 16, 7, 45),
    );
    await _go(tester, AppRoute.driverEarnings);
  });

  _goldenTest('SOS', 'sos_390', (tester) async {
    await openTrips(tester, size: _frame);
    await _show(tester, const SosScreen(args: SosArgs()));
  });

  testWidgets('the app lock', (tester) async {
    tester.view.physicalSize = _frame;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TroskyAppearanceScope(
        dark: true,
        builder: (_) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: TroskyTheme.current(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AppLockScreen(onUnlock: () {}, onSos: () {}, onSignOut: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(AppLockScreen),
      matchesGoldenFile('goldens/dark_app_lock_390.png'),
    );
  });
}
