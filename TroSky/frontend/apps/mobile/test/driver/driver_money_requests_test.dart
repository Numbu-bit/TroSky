// The driver screens added from the Figma file on 19 Dec 2026, on the mock
// backend: booking requests and trip offers (D2), payment receipts (D7),
// incident report (D8) and withdrawals (D9).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:mobile/app/app_language.dart';
import 'package:mobile/app/app_lock.dart';
import 'package:mobile/driver/application/booking_requests.dart';
import 'package:mobile/driver/application/driver_money_providers.dart';
import 'package:mobile/driver/presentation/active_trip_screen.dart';
import 'package:mobile/driver/presentation/driver_home_screen.dart';
import 'package:mobile/driver/presentation/earnings_screen.dart';
import 'package:mobile/driver/presentation/incident_report_screen.dart';
import 'package:mobile/driver/presentation/ride_request_screen.dart';
import 'package:mobile/driver/presentation/trip_receipts_screen.dart';
import 'package:mobile/driver/presentation/withdraw_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import 'driver_screens_test.dart' show goOnline, openDriverHome, settle;

/// Scrolls [screen]'s list until [finder] is built and visible.
Future<void> reveal(WidgetTester tester, Finder finder, Type screen) =>
    tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(
            of: find.byType(screen),
            matching: find.byType(Scrollable),
          )
          .first,
    );

Future<void> push(
  WidgetTester tester,
  Widget screen, {
  Type over = DriverHomeScreen,
}) async {
  final context = tester.element(find.byType(over));
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  await settle(tester);
}

/// A phone without a screen lock: withdrawals aren't checked there.
class _NoScreenLock implements AppLockAuthenticator {
  const _NoScreenLock();

  @override
  Future<bool> isSupported() async => false;

  @override
  Future<AppLockAuthResult> authenticate(String reason) async =>
      AppLockAuthResult.unavailable;
}

void main() {
  group('withdraw amount rules', () {
    test('pesewas round-trip without floating point', () {
      expect(toPesewas('12'), 1200);
      expect(toPesewas('12.5'), 1250);
      expect(toPesewas('0.07'), 7);
      expect(toPesewas('12.345'), isNull);
      expect(toPesewas('-5'), isNull);
      expect(toPesewas('1e3'), isNull);
      expect(toPesewas(''), isNull);
      expect(fromPesewas(1250), '12.50');
      expect(fromPesewas(7), '0.07');
    });

    test('minimum, balance and shape', () {
      expect(
        checkWithdrawAmount('abc', '100.00'),
        WithdrawAmountProblem.invalid,
      );
      expect(checkWithdrawAmount('0', '100.00'), WithdrawAmountProblem.invalid);
      expect(
        checkWithdrawAmount('9.99', '100.00'),
        WithdrawAmountProblem.belowMinimum,
      );
      expect(
        checkWithdrawAmount('100.01', '100.00'),
        WithdrawAmountProblem.aboveBalance,
      );
      expect(checkWithdrawAmount('100', '100.00'), isNull);
      expect(checkWithdrawAmount(' 10 ', '100.00'), isNull);
    });
  });

  testWidgets('a new booking request alerts the driver and opens by '
      'itself; Accept answers it and the banner goes', (tester) async {
    final alerts = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          alerts.add(call.method);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final w = await openDriverHome(tester);
    expect(find.text('New booking request'), findsNothing);
    expect(alerts, isEmpty);
    expect(w.requestAlert.prepared, 1);
    await goOnline(tester, keepRequest: true);
    expect(alerts, ['HapticFeedback.vibrate']);
    expect(w.requestAlert.rings, ['New booking request']);
    expect(find.byType(RideRequestScreen), findsOneWidget);
    expect(find.text('Incoming Request'), findsOneWidget);
    expect(
      find.text('Atomic Junction → Accra Central (Circle)'),
      findsOneWidget,
    );
    expect(find.text('2 seats for Adwoa Nyarko'), findsOneWidget);
    expect(find.text('Seat 10'), findsOneWidget);
    expect(find.bySemanticsLabel('120 seconds left to answer'), findsOneWidget);

    await tester.tap(find.text('Accept'));
    await settle(tester);
    expect(
      find.text('Booking accepted. The passenger has been asked to pay.'),
      findsOneWidget,
    );
    expect(find.text('No requests waiting'), findsOneWidget);
    // Answered: the ringing notification goes too.
    expect(w.requestAlert.cancelled, 1);

    await tester.tap(find.text('Back to Home'));
    await settle(tester);
    expect(find.text('New booking request'), findsNothing);
  });

  testWidgets('a request that arrives on another tab opens over it and '
      'rings', (tester) async {
    final w = await openDriverHome(tester);
    // Online, with the waiting request answered, then over to Earnings.
    await goOnline(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DriverHomeScreen)),
    );
    final first = container.read(bookingRequestsProvider).value!.single;
    await container
        .read(driverTripRepositoryProvider)
        .acceptBooking(first.request.tripId, first.request.bookingId);
    await tester.pump(BookingRequestsController.pollEvery);
    await settle(tester);
    await tester.tap(find.text('Earnings').last);
    await settle(tester);
    expect(find.byType(EarningsScreen), findsOneWidget);
    await settle(tester);
    expect(w.requestAlert.rings, hasLength(1));

    // A passenger books: the next poll brings it.
    w.backend.addDriverBookingRequest();
    await tester.pump(BookingRequestsController.pollEvery);
    await settle(tester);
    expect(find.byType(RideRequestScreen), findsOneWidget);
    expect(w.requestAlert.rings, hasLength(2));
  });

  testWidgets('closed without an answer, the request stays on Home and '
      "doesn't open again for the same booking", (tester) async {
    await openDriverHome(tester);
    await goOnline(tester);
    expect(find.byType(RideRequestScreen), findsNothing);
    expect(find.text('New booking request'), findsOneWidget);

    // The next poll brings the same request: no second alert.
    await tester.pump(BookingRequestsController.pollEvery);
    await settle(tester);
    expect(find.byType(RideRequestScreen), findsNothing);
    expect(find.text('New booking request'), findsOneWidget);
  });

  testWidgets('Decline asks why, then passes the booking on', (tester) async {
    await openDriverHome(tester);
    await goOnline(tester);
    await tester.tap(find.text('New booking request'));
    await settle(tester);

    await tester.tap(find.text('Decline'));
    await settle(tester);
    expect(find.text('Decline this booking?'), findsOneWidget);
    await tester.tap(find.text('Vehicle is full'));
    await settle(tester);
    await tester.tap(find.text('Decline').last);
    await settle(tester);
    expect(
      find.text('Booking declined. It goes to another vehicle.'),
      findsOneWidget,
    );
    expect(find.text('No requests waiting'), findsOneWidget);
  });

  testWidgets('a request answered elsewhere says so and leaves the list', (
    tester,
  ) async {
    await openDriverHome(tester);
    await goOnline(tester);
    await tester.tap(find.text('New booking request'));
    await settle(tester);

    // Another phone (or the deadline) answers it first.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(RideRequestScreen)),
    );
    final request = container
        .read(bookingRequestsProvider)
        .value!
        .single
        .request;
    await container
        .read(driverTripRepositoryProvider)
        .acceptBooking(request.tripId, request.bookingId);

    await tester.tap(find.text('Accept'));
    await settle(tester);
    expect(
      find.text('This request has already been answered or has expired.'),
      findsOneWidget,
    );
    expect(find.text('No requests waiting'), findsOneWidget);
  });

  testWidgets('receipts that fail to load offer a retry', (tester) async {
    await openDriverHome(
      tester,
      overrides: [
        driverTripPaymentsProvider.overrideWith(
          (ref, tripId) async => const Err(NetworkFailure()),
        ),
      ],
    );
    await push(
      tester,
      const TripReceiptsScreen(tripId: '00000000-0000-4000-8000-000000000001'),
    );
    expect(find.text('This Trip Collected'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('an assigned trip waiting for an answer can be accepted from '
      'Home', (tester) async {
    await openDriverHome(tester);
    expect(find.text('New trip assigned'), findsOneWidget);
    await tester.tap(find.text('Accept Trip'));
    await settle(tester);
    expect(find.text('Trip accepted.'), findsOneWidget);
    expect(find.text('New trip assigned'), findsNothing);
  });

  testWidgets('the trip screen opens its payment receipts', (tester) async {
    await openDriverHome(tester);
    await goOnline(tester);
    await tester.tap(find.text('Open'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Payment Receipts'), 200);
    await tester.tap(find.text('Payment Receipts'));
    await settle(tester);

    expect(find.byType(TripReceiptsScreen), findsOneWidget);
    expect(find.text('This Trip Collected'), findsOneWidget);
    // Four riders at ₵14.00.
    expect(find.text('₵56.00'), findsOneWidget);
    expect(find.text('MTN MoMo'), findsOneWidget);
    expect(find.text('TroSky Wallet'), findsOneWidget);
    expect(find.text('Ama Owusu'), findsOneWidget);
  });

  testWidgets('incident report: a type and a description are needed; then '
      'it is sent', (tester) async {
    await openDriverHome(tester);
    await goOnline(tester);
    await tester.tap(find.text('Open'));
    await settle(tester);
    final tripId = tester
        .widget<ActiveTripScreen>(find.byType(ActiveTripScreen))
        .tripId;
    await push(
      tester,
      IncidentReportScreen(tripId: tripId),
      over: ActiveTripScreen,
    );
    expect(find.byType(IncidentReportScreen), findsOneWidget);
    expect(find.text('Location not available'), findsOneWidget);

    await reveal(tester, find.text('Submit Report'), IncidentReportScreen);
    await tester.tap(find.text('Submit Report'));
    await settle(tester);
    await reveal(tester, find.text('Breakdown'), IncidentReportScreen);
    expect(find.text('Choose what happened.'), findsOneWidget);

    await tester.tap(find.text('Breakdown'));
    await reveal(tester, find.byType(TextField), IncidentReportScreen);
    // Set through the controller: in this test enterText didn't reach the
    // field (its text stayed empty), cause not found.
    tester.widget<TextField>(find.byType(TextField)).controller!.text =
        'Front tyre burst near Circle, passengers safe.';
    await tester.pump();
    await reveal(tester, find.text('Submit Report'), IncidentReportScreen);
    await tester.tap(find.text('Submit Report'));
    await settle(tester);
    expect(
      find.text('Report sent. TroSky operations have been notified.'),
      findsOneWidget,
    );
    expect(find.byType(IncidentReportScreen), findsNothing);
  });

  testWidgets('French: "10,50" typed in Withdraw is ₵10.50 (decision 88)', (
    tester,
  ) async {
    addTearDown(() => Intl.defaultLocale = null);
    final w = await openDriverHome(tester);
    w.backend.setWalletBalance(MockBackend.driverPhone, 250);
    await push(tester, const WithdrawScreen());
    await ProviderScope.containerOf(
      tester.element(find.byType(WithdrawScreen)),
    ).read(languageProvider.notifier).choose(const Locale('fr'));
    await settle(tester);
    final amount = find.byType(TextField).first;
    await tester.enterText(amount, '10,50');
    await tester.pump();
    expect(tester.widget<TextField>(amount).controller!.text, '10.50');
  });

  testWidgets('withdraw: checks the amount against the balance, confirms, '
      'and lists the pending payout', (tester) async {
    final w = await openDriverHome(
      tester,
      overrides: [
        appLockAuthenticatorProvider.overrideWithValue(const _NoScreenLock()),
      ],
    );
    w.backend.setWalletBalance(MockBackend.driverPhone, 250);
    await push(tester, const WithdrawScreen());

    expect(find.text('Withdraw Earnings'), findsOneWidget);
    expect(find.text('₵250.00'), findsOneWidget);
    expect(find.text('No withdrawals yet.'), findsOneWidget);
    // The sign-up number, on its network (020 is Telecel).
    expect(find.text('0201234567'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '500');
    await tester.pump();
    await reveal(tester, find.text('Withdraw ₵500.00'), WithdrawScreen);
    await tester.tap(find.text('Withdraw ₵500.00'));
    await settle(tester);
    expect(
      find.text('That is more than your available balance.'),
      findsOneWidget,
    );

    await reveal(tester, find.text('₵100'), WithdrawScreen);
    // Only the pesewas go: not the first ",00" (decision 88).
    expect(find.text('₵1,000'), findsOneWidget);
    await tester.tap(find.text('₵100'));
    await settle(tester);
    await reveal(tester, find.text('Withdraw ₵100.00'), WithdrawScreen);
    await tester.tap(find.text('Withdraw ₵100.00'));
    await settle(tester);
    expect(find.text('Withdraw ₵100.00?'), findsOneWidget);
    await tester.tap(find.text('Withdraw').last);
    await settle(tester);

    expect(
      find.text('Withdrawal requested. You will be paid once it is approved.'),
      findsOneWidget,
    );
    await reveal(tester, find.text('Pending review'), WithdrawScreen);
    expect(find.text('Pending review'), findsOneWidget);
    expect(find.text('Telecel Cash'), findsWidgets);
  });
}
