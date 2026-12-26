// The driver's boarding code and Online/Offline switch, and the passenger
// boarding with that code: what the live repositories send
// (backend/app/api/v1/{driver_trips,drivers,bookings}.py) and how the mock
// follows the backend's rules (boarding_service.py,
// driver_availability_service.py).

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'support/fake_adapter.dart';

const _trip = '3f1c2b9a-6d4e-4a7b-9c1e-2a5b7d8e9f01';
const _booking = '7a2d4c6e-8f10-4b3a-9d5c-1e2f3a4b5c6d';

Dio _dio(FakeAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;

Map<String, Object?> _ticket(String status) => {
  'id': _booking,
  'ticket_reference': 'TRO-TS-8KQ2-01',
  'booking_id': _booking,
  'booking_passenger_id': _booking,
  'trip_id': _trip,
  'status': status,
  'issued_at': '2026-12-15T07:00:00Z',
  'expires_at': '2026-12-15T12:00:00Z',
  'validated_at': '2026-12-15T07:55:00Z',
  'qr_token': 'opaque',
};

class _Tokens implements SessionTokens {
  @override
  String? accessToken;

  @override
  Future<Result<String>> refresh() async => const Err(NetworkFailure());
}

/// The mock driver seeds trips 3 h ago, in 20 min and in 5 h, as "today's".
/// On the real clock near midnight those spill into another day (CI went
/// red at 23:27 UTC on 16 Dec 2026), so these tests run at 10:00 today,
/// with time still passing.
DateTime Function() _daytimeClock() {
  final real = DateTime.now();
  final start = DateTime(real.year, real.month, real.day, 10);
  return () => start.add(DateTime.now().difference(real));
}

void main() {
  group('live', () {
    test('boardingCode reads the code and when to refresh it', () async {
      final adapter = FakeAdapter(
        (_) async => const FakeReply(200, {
          'code': 'QjF8c2lnbmVk',
          'expires_at': '2026-12-15T08:01:00Z',
          'refresh_after_seconds': 12,
        }),
      );
      final repo = LiveDriverTripRepository(_dio(adapter));

      final code = (await repo.boardingCode(_trip)).valueOrNull!;

      expect(adapter.requests.single.method, 'GET');
      expect(
        adapter.requests.single.path,
        '/driver-trips/$_trip/boarding-code',
      );
      expect(code.refreshAfterSeconds, 12);
      expect(code.expiresAt, DateTime.utc(2026, 12, 15, 8, 1));
      expect(() => repo.boardingCode('../me'), throwsArgumentError);
    });

    test('setAvailability puts the switch; a refusal is a failure', () async {
      final adapter = FakeAdapter(
        (o) async => (o.data as Map)['online'] == true
            ? const FakeReply(200, {
                'online': true,
                'changed_at': '2026-12-15T07:00:00Z',
              })
            : const FakeReply(409, {
                'error': {
                  'code': 'PASSENGERS_ON_BOARD',
                  'message': 'No.',
                  'details': <String, Object?>{},
                  'request_id': 'r',
                },
              }),
      );
      final repo = LiveDriverRepository(_dio(adapter));

      final on = await repo.setAvailability(online: true);
      final off = await repo.setAvailability(online: false);

      expect(adapter.requests.first.method, 'PUT');
      expect(adapter.requests.first.path, '/drivers/me/availability');
      expect(on.valueOrNull?.online, isTrue);
      expect(off.failureOrNull?.code, 'PASSENGERS_ON_BOARD');
    });

    test('board posts the code and a rounded position', () async {
      final adapter = FakeAdapter(
        (_) async => FakeReply(200, [_ticket('validated')]),
      );
      final repo = LiveTicketRepository(_dio(adapter));

      final tickets = await repo.board(
        _booking,
        const BoardWithCodeRequest(
          boardingCode: 'QjF8c2lnbmVk',
          latitude: 5.60371689,
          longitude: -0.18696441,
        ),
      );

      expect(adapter.requests.single.path, '/bookings/$_booking/board');
      expect(adapter.requests.single.data, {
        'boarding_code': 'QjF8c2lnbmVk',
        'latitude': 5.603717,
        'longitude': -0.186964,
      });
      expect(tickets.valueOrNull?.single.status, TicketStatus.validated);
      expect(
        () => repo.board(
          '../admin',
          const BoardWithCodeRequest(
            boardingCode: 'x',
            latitude: 0,
            longitude: 0,
          ),
        ),
        throwsArgumentError,
      );
    });

    test('DriverResponse reads is_online, off when absent', () {
      final base = {
        'id': _booking,
        'user_id': _booking,
        'license_number': 'GHA-DL-1',
        'license_expiry': '2029-03-31',
        'status': 'approved',
        'created_at': '2026-12-01T00:00:00Z',
      };
      expect(DriverResponse.fromJson(base).isOnline, isFalse);
      expect(
        DriverResponse.fromJson({...base, 'is_online': true}).isOnline,
        isTrue,
      );
    });
  });

  test('mock: a licence already on another driver is refused', () {
    final backend = MockBackend(platformFeePerSeat: '0.50');
    final token = backend
        .login(
          const LoginRequest(
            identifier: MockBackend.passengerPhone,
            password: MockBackend.seedPassword,
          ),
        )
        .valueOrNull!
        .accessToken;
    final result = backend.registerDriver(
      token,
      DriverRegisterRequest(
        licenseNumber: ' GHA-DL-0482913 ',
        licenseExpiry: DateTime.utc(2030),
      ),
    );
    expect(result.failureOrNull?.code, 'LICENSE_ALREADY_REGISTERED');
  });

  test('bearer codes never show in toString', () {
    final code = BoardingCodeResponse(
      code: 'SECRET-CODE',
      expiresAt: DateTime.utc(2026, 12, 16),
      refreshAfterSeconds: 30,
    );
    expect(code.toString(), isNot(contains('SECRET-CODE')));
    expect(
      ValidateTicketRequest.scanned('SECRET-QR').toString(),
      isNot(contains('SECRET-QR')),
    );
    expect(
      const BoardWithCodeRequest(
        boardingCode: 'SECRET-CODE',
        latitude: 5.6,
        longitude: -0.18,
      ).toString(),
      allOf(isNot(contains('SECRET-CODE')), isNot(contains('5.6'))),
    );
  });

  group('mock driver', () {
    late MockBackend backend;
    late _Tokens tokens;
    late MockDriverRepository drivers;
    late MockDriverTripRepository trips;

    setUp(() async {
      backend = MockBackend(platformFeePerSeat: '0.50', clock: _daytimeClock());
      tokens = _Tokens();
      final pair = await MockAuthRepository(backend, tokens: () => tokens)
          .login(
            const LoginRequest(
              identifier: MockBackend.driverPhone,
              password: MockBackend.seedPassword,
            ),
          );
      tokens.accessToken = pair.valueOrNull!.accessToken;
      drivers = MockDriverRepository(backend, tokens: () => tokens);
      trips = MockDriverTripRepository(backend, tokens: () => tokens);
    });

    Future<DriverTripSummary> nextTrip() async =>
        (await trips.myTrips(statuses: const [TripStatus.scheduled]))
            .valueOrNull!
            .items
            .firstWhere((t) => t.driverResponse == TripAnswer.accepted);

    test('no code while offline; online shows one; the trip keeps '
        'the driver online until it ends', () async {
      final trip = await nextTrip();
      expect((await drivers.getMe()).valueOrNull?.isOnline, isFalse);
      expect(
        (await trips.boardingCode(trip.tripId)).failureOrNull?.code,
        'DRIVER_OFFLINE',
      );

      expect(
        (await drivers.setAvailability(online: true)).valueOrNull?.online,
        isTrue,
      );
      expect((await drivers.getMe()).valueOrNull?.isOnline, isTrue);
      final code = (await trips.boardingCode(trip.tripId)).valueOrNull!;
      expect(code.refreshAfterSeconds, inInclusiveRange(1, 30));

      await trips.start(trip.tripId);
      expect(
        (await drivers.setAvailability(online: false)).failureOrNull?.code,
        'PASSENGERS_ON_BOARD',
      );
      await trips.end(trip.tripId);
      expect(
        (await drivers.setAvailability(online: false)).valueOrNull?.online,
        isFalse,
      );
    });

    test('starting a trip turns the switch on', () async {
      final trip = await nextTrip();
      await trips.start(trip.tripId);
      expect((await drivers.getMe()).valueOrNull?.isOnline, isTrue);
    });

    test('boarding opens an hour before departure', () async {
      await drivers.setAvailability(online: true);
      final later =
          (await trips.myTrips(statuses: const [TripStatus.scheduled]))
              .valueOrNull!
              .items
              .firstWhere((t) => t.driverResponse == TripAnswer.pending);
      expect(
        (await trips.boardingCode(later.tripId)).failureOrNull?.code,
        'INVALID_STATE_TRANSITION',
      );
    });
  });

  group('mock passenger boarding', () {
    late DateTime now;
    late MockBackend backend;
    late _Tokens tokens;
    late MockTicketRepository tickets;
    late BookingResponse paid;

    setUp(() async {
      now = DateTime.utc(2026, 10, 15, 10);
      backend = MockBackend(
        platformFeePerSeat: '0.50',
        clock: () => now,
        bookingHistory: true,
      );
      tokens = _Tokens()
        ..accessToken = backend
            .login(
              const LoginRequest(
                identifier: MockBackend.passengerPhone,
                password: MockBackend.seedPassword,
              ),
            )
            .valueOrNull!
            .accessToken;
      tickets = MockTicketRepository(backend, tokens: () => tokens);
      paid = backend
          .listBookings(tokens.accessToken, limit: 50)
          .valueOrNull!
          .items
          .firstWhere((b) => b.bookingReference == 'TS-C2MX');
    });

    BoardWithCodeRequest scan(String code) => BoardWithCodeRequest(
      boardingCode: code,
      latitude: 5.6,
      longitude: -0.2,
    );

    test('a current code for this trip boards every ticket, once', () async {
      final boarded = await tickets.board(
        paid.id,
        scan(mockBoardingCode(paid.tripId, now)),
      );
      expect(boarded.valueOrNull, isNotEmpty);
      expect(
        boarded.valueOrNull!.every((t) => t.status == TicketStatus.validated),
        isTrue,
      );
      final again = await tickets.board(
        paid.id,
        scan(mockBoardingCode(paid.tripId, now)),
      );
      expect(again.failureOrNull?.code, 'INVALID_STATE_TRANSITION');
    });

    test('forged, expired and other vehicles’ codes board nobody', () async {
      final forged = await tickets.board(paid.id, scan('B1|forged'));
      final old = await tickets.board(
        paid.id,
        scan(
          mockBoardingCode(
            paid.tripId,
            now.subtract(const Duration(seconds: 90)),
          ),
        ),
      );
      final other = await tickets.board(
        paid.id,
        scan(mockBoardingCode('another-trip', now)),
      );
      expect(forged.failureOrNull?.code, 'BOARDING_CODE_INVALID');
      expect(old.failureOrNull?.code, 'BOARDING_CODE_INVALID');
      expect(other.failureOrNull?.code, 'WRONG_VEHICLE');
    });

    test('an unpaid booking cannot board', () async {
      final waiting = backend
          .listBookings(tokens.accessToken, limit: 50)
          .valueOrNull!
          .items
          .firstWhere((b) => b.bookingReference == 'TS-Q7RD');
      final result = await tickets.board(
        waiting.id,
        scan(mockBoardingCode(waiting.tripId, now)),
      );
      expect(result.failureOrNull?.code, 'INVALID_STATE_TRANSITION');
    });
  });
}
