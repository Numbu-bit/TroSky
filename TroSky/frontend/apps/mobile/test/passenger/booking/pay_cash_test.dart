// Paying in cash, and what paying in the app saves (decision 99).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/booking/application/pay_controller.dart';
import 'package:mobile/passenger/booking/domain/pay_method.dart';
import 'package:mobile/passenger/booking/presentation/payment_screen.dart';
import 'package:mobile/passenger/trips/domain/booking_view.dart';
import 'package:mobile/passenger/trips/domain/receipt.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../helpers/fakes.dart';
import '../search/search_helpers.dart';
import '../seats/seat_helpers.dart';
import '../trips/trips_helpers.dart';
import 'payment_helpers.dart';

/// Mock mode at 09:00 with 5% off for paying in the app: two seats cost
/// ₵29.00 in cash and ₵27.60 in the app.
TestWorld _discounted() => morning()..backend.digitalDiscountPercent = 5;

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pump();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Finder _option(String title) => find.byWidgetPredicate(
  (w) => w is TroskyPayMethodOption && w.title == title,
);

TroskyPayMethodOption _shown(WidgetTester tester, String title) =>
    tester.widget<TroskyPayMethodOption>(_option(title));

TroskyPayWithCard _card(WidgetTester tester) =>
    tester.widget<TroskyPayWithCard>(find.byType(TroskyPayWithCard));

Future<void> _chooseCash(WidgetTester tester) async {
  await _tap(tester, 'Change');
  await tester.ensureVisible(_option('Cash'));
  await tester.tap(_option('Cash'));
  await tester.pumpAndSettle();
}

PayFlow _pay(WidgetTester tester) {
  final screen = tester.widget<PaymentScreen>(find.byType(PaymentScreen));
  return container(tester).read(payControllerProvider(screen.args));
}

void main() {
  test('money is added and taken off in pesewas', () {
    expect(amountFrom(1650), '16.50');
    expect(amountFrom(5), '0.05');
    expect(amountFrom(-120), '-1.20');
  });

  testWidgets('the wallet costs less than cash, and that is what it charges', (
    tester,
  ) async {
    final (world, booking) = await acceptedPayment(
      tester,
      world: _discounted(),
    );
    expect(_card(tester).title, 'TroSky Wallet');
    expect(_card(tester).highlight, 'You save ₵1.40');
    await tester.ensureVisible(find.text('Discount for paying in the app'));
    expect(find.text('-₵1.40'), findsOneWidget);

    await _tap(tester, 'Pay ₵27.60');
    expect(_pay(tester).stage, PayStage.paid);
    expect(
      world.backend.walletBalance(MockBackend.passengerPhone),
      closeTo(128.5 - 27.6, 1e-9),
    );
    expect(find.textContaining('₵27.60 paid from your'), findsOneWidget);
    expect(world.backend.bookingStatus(booking.id), BookingStatus.confirmed);
  });

  testWidgets('cash: last in the sheet, never offered first, books at once '
      'and Trips says to pay the driver', (tester) async {
    final (world, booking) = await acceptedPayment(
      tester,
      world: _discounted(),
      size: const Size(390, 1000),
    );
    await _tap(tester, 'Change');
    expect(_shown(tester, 'TroSky Wallet').highlight, contains('₵1.40'));
    expect(_shown(tester, 'Cash').highlight, isNull);
    expect(_shown(tester, 'Cash').note, isNull);
    expect(_shown(tester, 'Cash').detail, '₵29.00 to the driver on the trip');
    expect(
      tester.getTopLeft(_option('Cash')).dy,
      greaterThan(tester.getTopLeft(_option('TroSky Wallet')).dy),
    );
    await tester.tap(_option('Cash'));
    await tester.pumpAndSettle();
    expect(_card(tester).highlight, 'Pay in the app to save ₵1.40');
    expect(find.text('Discount for paying in the app'), findsNothing);

    await _tap(tester, 'Book, pay ₵29.00 in cash');
    expect(_pay(tester).stage, PayStage.paid);
    expect(find.text('Your seats are booked'), findsOneWidget);
    expect(
      find.textContaining('Pay the driver ₵29.00 in cash'),
      findsOneWidget,
    );
    expect(world.backend.bookingStatus(booking.id), BookingStatus.confirmed);
    expect(
      world.backend.walletBalance(MockBackend.passengerPhone),
      closeTo(128.5, 1e-9),
    );
    // Not kept: the next payment offers the cheaper way first.
    expect(world.payMethods.methods.values, isNot(contains('cash')));

    await _tap(tester, 'Go to Trips');
    expect(
      tester.widget<TroskyBookingRow>(row('Madina', 'Circle')).status,
      'Cash · Upcoming',
    );
    await openBooking(tester, 'Madina', 'Circle');
    expect(
      find.text('Pay the driver ₵29.00 in cash on the trip.'),
      findsOneWidget,
    );
    expect(find.text('PAY WITH'), findsOneWidget);
    // Cancelling it refunds nothing.
    await _tap(tester, 'Cancel booking');
    expect(find.text('Nothing to refund'), findsOneWidget);
    expect(find.textContaining('Refund:'), findsNothing);
  });

  testWidgets('cash not taken: the sheet says why and it cannot be chosen', (
    tester,
  ) async {
    final world = _discounted()..backend.cashTaken = false;
    await acceptedPayment(tester, world: world);
    await _tap(tester, 'Change');
    expect(_shown(tester, 'Cash').note, "Cash isn't available right now.");
    await tester.tap(_option('Cash'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_option('Cash'), findsOneWidget);
  });

  testWidgets('switched off after it was chosen: the refusal is explained, '
      'nothing is booked', (tester) async {
    final (world, booking) = await acceptedPayment(
      tester,
      world: _discounted(),
    );
    await _chooseCash(tester);
    world.backend.cashTaken = false;
    await _tap(tester, 'Book, pay ₵29.00 in cash');
    expect(find.text("Cash isn't available right now."), findsOneWidget);
    expect(world.backend.bookingStatus(booking.id), BookingStatus.pending);
    final button = tester.widget<TroskyButton>(
      find.widgetWithText(TroskyButton, 'Book, pay ₵29.00 in cash'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('a backend without cash: no cash row', (tester) async {
    final world = _discounted();
    await acceptedPayment(
      tester,
      world: world,
      overrides: [_NoOptions(world).provider],
    );
    await _tap(tester, 'Change');
    expect(_option('Cash'), findsNothing);
    expect(_option('TroSky Wallet'), findsOneWidget);
  });

  testWidgets('no discount: nothing about saving', (tester) async {
    await acceptedPayment(tester);
    expect(_card(tester).highlight, isNull);
    expect(find.text('Discount for paying in the app'), findsNothing);
    expect(find.textContaining('save'), findsNothing);
  });

  testWidgets('the sheet and the cash card fit at 1.3x text on 360 px', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await acceptedPayment(
      tester,
      world: _discounted(),
      size: const Size(360, 740),
    );
    await _chooseCash(tester);
    expect(tester.takeException(), isNull);
  });

  test('cash the driver does not have is not a receipt', () {
    final due = _cash(PaymentStatus.pending);
    expect(due.cashDue, isTrue);
    expect(hasReceipt(due), isFalse);
    expect(BookingChip.of(due), BookingChip.cashUpcoming);
    expect(
      BookingChip.of(due, tripStatus: TripStatus.inProgress),
      BookingChip.cashUnderWay,
    );
    expect(BookingChip.cashUpcoming.canShowTicket, isTrue);
    expect(BookingChip.cashUpcoming.canCancel, isTrue);

    final received = _cash(PaymentStatus.successful);
    expect(hasReceipt(received), isTrue);
    expect(BookingChip.of(received), BookingChip.paidUpcoming);

    final unpaid = _cash(PaymentStatus.failed);
    expect(unpaid.cashNotPaid, isTrue);
    expect(hasReceipt(unpaid), isFalse);
  });

  test('cash after a missed vehicle: only those who came pay, and a missed '
      'booking pays the next driver', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final some = _cash(PaymentStatus.pending).copyWith(cashAmount: '4.25');
    expect(cashLine(l10n, some), contains('₵4.25'));
    expect(
      receiptText(l10n, some.copyWith(paymentStatus: PaymentStatus.successful)),
      allOf(contains('Passengers not there: -₵4.25'), contains('₵4.25')),
    );
    expect(
      refundLine(l10n, some.copyWith(status: BookingStatus.refundPending)),
      contains('₵4.25'),
    );
    final missed = some.copyWith(noShowCount: 1, awaitingNextVehicle: true);
    expect(missedVehicleLine(l10n, missed), endsWith('You pay its driver.'));
  });
}

BookingResponse _cash(PaymentStatus status) => BookingResponse(
  id: 'b1',
  bookingReference: 'TS-8KQ2',
  tripId: 't1',
  status: BookingStatus.confirmed,
  passengerCount: 1,
  fareAmount: '8.00',
  platformFee: '0.50',
  totalAmount: '8.50',
  createdAt: DateTime.utc(2026, 12, 22),
  passengers: const [],
  paymentChannel: PaymentChannel.cash,
  paymentStatus: status,
);

/// Answers `payment-options` as a backend from before cash.
class _NoOptions extends RecordedPayments {
  _NoOptions(super.world);

  @override
  Future<Result<PaymentOptionsResponse>> options(String bookingId) async =>
      const Err(NotFoundFailure(code: 'NOT_FOUND', message: 'Not Found'));
}
