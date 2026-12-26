import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';

import 'support/fake_adapter.dart';

/// Cash and the discount for paying in the app, as backend/app/services/
/// cash_service.py answers them (decision 99).
void main() {
  group('the mock', () {
    late DateTime now;
    late MockBackend backend;
    late String token;
    late BookingResponse booking;

    BookingResponse book(String seatNumber) {
      final trip = backend
          .searchTrips(
            TripSearchQuery(
              originStopId: MockBackend.stops['Madina']!.id,
              destinationStopId: MockBackend.stops['Circle']!.id,
              travelDate: now,
              departureAfter: Duration(hours: now.hour, minutes: now.minute),
            ),
          )
          .valueOrNull!
          .items
          .firstWhere((t) => t.vehicleRegistrationNumber == 'GR-4821');
      final seat = backend
          .tripSeats(trip.tripId)
          .valueOrNull!
          .seats
          .firstWhere((s) => s.seatNumber == seatNumber);
      final made = backend
          .createBooking(
            token,
            BookingCreateRequest(
              tripId: trip.tripId,
              passengers: [
                PassengerInput(seatId: seat.id, fullName: 'Ama Mensah'),
              ],
            ),
          )
          .valueOrNull!;
      backend.acceptBooking(made.id);
      return backend.getBooking(token, made.id).valueOrNull!;
    }

    setUp(() {
      now = DateTime.utc(2026, 10, 1, 9);
      backend = MockBackend(platformFeePerSeat: '0.50', clock: () => now)
        ..simulateRiders = false
        ..digitalDiscountPercent = 5;
      token = backend
          .login(
            const LoginRequest(
              identifier: '0241234567',
              password: MockBackend.seedPassword,
            ),
          )
          .valueOrNull!
          .accessToken;
      booking = book('3');
    });

    PaymentResponse pay(BookingResponse booking, PaymentChannel channel) =>
        backend
            .payBooking(token, booking.id, PayBookingRequest(channel: channel))
            .valueOrNull!;

    test('cash confirms at the full price, with the money still due', () {
      final options = backend.paymentOptions(token, booking.id).valueOrNull!;
      expect(options.cash.available, isTrue);
      expect(options.cash.total, booking.totalAmount);
      expect(
        double.parse(options.digitalTotal),
        lessThan(double.parse(options.cash.total)),
      );

      final payment = pay(booking, PaymentChannel.cash);
      expect(payment.status, PaymentStatus.pending);
      expect(payment.amount, options.cash.total);
      final after = backend.getBooking(token, booking.id).valueOrNull!;
      expect(after.status, BookingStatus.confirmed);
      expect(after.paysCash, isTrue);
      expect(after.cashDue, isTrue);
      expect(after.isSettled, isFalse);
    });

    test('the wallet takes the discount', () {
      final options = backend.paymentOptions(token, booking.id).valueOrNull!;
      expect(pay(booking, PaymentChannel.wallet).amount, options.digitalTotal);
      final after = backend.getBooking(token, booking.id).valueOrNull!;
      expect(after.discountAmount, options.digitalDiscount);
      expect(after.totalAmount, options.digitalTotal);
      expect(after.isSettled, isTrue);
    });

    test('a second cash booking is refused while one is unpaid', () {
      pay(booking, PaymentChannel.cash);
      final second = book('4');
      final refused = backend.payBooking(
        token,
        second.id,
        const PayBookingRequest(channel: PaymentChannel.cash),
      );
      expect(refused.failureOrNull?.code, 'CASH_ALREADY_OPEN');
      final cash = backend.paymentOptions(token, second.id).valueOrNull!.cash;
      expect((cash.available, cash.code), (false, 'CASH_ALREADY_OPEN'));
    });
  });

  const trip = '3f1c2b9a-6d4e-4a7b-9c1e-2a5b7d8e9f01';
  const booking = '7a2d4c6e-8f10-4b3a-9d5c-1e2f3a4b5c6d';

  test('a payment channel or status this app does not know reads as null', () {
    final json = BookingResponse(
      id: 'b1',
      bookingReference: 'TRK-1',
      passengers: const [],
      tripId: 't1',
      status: BookingStatus.confirmed,
      passengerCount: 1,
      fareAmount: '16.00',
      platformFee: '0.50',
      totalAmount: '16.50',
      createdAt: DateTime.utc(2026, 12, 22),
    ).toJson();
    final read = BookingResponse.fromJson({
      ...json,
      'payment_channel': 'crypto',
      'payment_status': 'disputed',
    });
    expect(read.paymentChannel, isNull);
    expect(read.paymentStatus, isNull);
  });

  test("the driver's answer goes to the booking's cash", () async {
    final adapter = FakeAdapter(
      (_) async => FakeReply(200, {
        'booking_id': booking,
        'amount': '14.50',
        'received': false,
      }),
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;
    final answer = (await LiveDriverTripRepository(
      dio,
    ).recordCash(trip, booking, received: false)).valueOrNull!;
    expect((answer.amount, answer.received), ('14.50', false));
    final sent = adapter.requests.single;
    expect(sent.method, 'POST');
    expect(sent.path, '/driver-trips/$trip/bookings/$booking/cash');
    expect(sent.data, {'received': false});
  });
}
