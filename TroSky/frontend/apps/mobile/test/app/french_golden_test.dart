@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:mobile/app/app_language.dart';
import 'package:mobile/app/feature_flag_providers.dart';
import 'package:mobile/app/routes.dart';
import 'package:mobile/app/trosky_mobile_app.dart';

import '../passenger/booking/payment_helpers.dart';
import '../passenger/trips/trips_helpers.dart';

const Size _frame = Size(390, 844);

Future<void> _go(WidgetTester tester, AppRoute route) async {
  final router =
      tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
          as GoRouter;
  router.go(route.path);
  await tester.pumpAndSettle();
}

/// French (decision 88) on real screens at 390 x 844, in mock mode, picked
/// while the screen shows. A line too long for its place fails here.
void _goldenTest(
  String description,
  String name,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    addTearDown(() => Intl.defaultLocale = null);
    debugDisableShadows = false;
    try {
      await body(tester);
      // Logos and pictures load outside the test's clock.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await ProviderScope.containerOf(
        tester.element(find.byType(TroskyMobileApp)),
      ).read(languageProvider.notifier).choose(const Locale('fr'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await expectLater(
        find.byType(TroskyMobileApp),
        matchesGoldenFile('goldens/fr_$name.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  });
}

void main() {
  _goldenTest('Home', 'home_390', (tester) async {
    await openTrips(tester, size: _frame);
    await _go(tester, AppRoute.home);
  });

  _goldenTest('Trip History', 'trips_390', (tester) async {
    await openTrips(tester, size: _frame);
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
}
