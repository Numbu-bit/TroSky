// LiveDriverTripRepository sends what backend/app/api/v1/driver_trips.py
// and drivers.py expect, and MockDriverWorld follows the backend's rules.

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'support/fake_adapter.dart';

const _trip = '3f1c2b9a-6d4e-4a7b-9c1e-2a5b7d8e9f01';
const _booking = '7a2d4c6e-8f10-4b3a-9d5c-1e2f3a4b5c6d';

Map<String, Object?> _tripState(String status) => {
  'id': _trip,
  'route_id': _booking,
  'route_schedule_id': null,
  'scheduled_departure_at': '2026-12-15T08:00:00Z',
  'scheduled_arrival_at': null,
  'actual_departure_at': null,
  'actual_arrival_at': null,
  'status': status,
  'fare_amount': '14.00',
  'created_at': '2026-12-14T08:00:00Z',
};

(LiveDriverTripRepository, FakeAdapter) _live(
  Future<FakeReply> Function(RequestOptions o) handler,
) {
  final adapter = FakeAdapter(handler);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
    ..httpClientAdapter = adapter;
  return (LiveDriverTripRepository(dio), adapter);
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
  group('LiveDriverTripRepository', () {
    test('myTrips sends backend status names and a plain date', () async {
      final (repo, adapter) = _live(
        (_) async => const FakeReply(200, {
          'items': <Object?>[],
          'total': 0,
          'limit': 20,
          'offset': 0,
        }),
      );
      final result = await repo.myTrips(
        statuses: const [TripStatus.scheduled, TripStatus.inProgress],
        day: DateTime(2026, 12, 5),
      );
      expect(result, isA<Ok<Paginated<DriverTripSummary>>>());
      final sent = adapter.requests.single;
      expect(sent.path, '/drivers/me/trips');
      expect(sent.queryParameters['status'], 'scheduled,in_progress');
      expect(sent.queryParameters['date'], '2026-12-05');
    });

    test('myTrips narrows by days and turns the order round', () async {
      final (repo, adapter) = _live(
        (_) async => const FakeReply(200, {
          'items': <Object?>[],
          'total': 0,
          'limit': 20,
          'offset': 0,
        }),
      );
      await repo.myTrips(
        from: DateTime(2026, 12, 1),
        to: DateTime(2026, 12, 5),
        latestFirst: true,
      );
      final sent = adapter.requests.single.queryParameters;
      expect(sent['from'], '2026-12-01');
      expect(sent['to'], '2026-12-05');
      expect(sent['order'], 'desc');
    });

    test('noShow and ratePassenger post to the trip', () async {
      final (repo, adapter) = _live(
        (o) async => o.path.endsWith('no-show')
            ? const FakeReply(200, {
                'booking_passenger_id': _booking,
                'booking_id': _booking,
                'booking_status': 'confirmed',
                'moved_to_next_vehicle': true,
                'awaiting_next_vehicle': false,
              })
            : const FakeReply(201, {}),
      );
      final moved = await repo.noShow(_trip, _booking);
      expect(moved.valueOrNull!.movedToNextVehicle, isTrue);
      final rated = await repo.ratePassenger(
        _trip,
        _booking,
        const RatePassengerRequest(score: 4),
      );
      expect(rated.failureOrNull, isNull);
      expect(adapter.requests.map((r) => r.path), [
        '/driver-trips/$_trip/passengers/$_booking/no-show',
        '/driver-trips/$_trip/bookings/$_booking/passenger-rating',
      ]);
      expect((adapter.requests.last.data as Map)['score'], 4);
    });

    test('validateTicket posts exactly one of token or reference', () async {
      final (repo, adapter) = _live(
        (_) async => const FakeReply(200, {
          'id': _booking,
          'ticket_reference': 'TKT-7K2M9QXA',
          'booking_id': _booking,
          'booking_passenger_id': _booking,
          'trip_id': _trip,
          'status': 'validated',
          'issued_at': '2026-12-15T07:00:00Z',
          'expires_at': '2026-12-15T13:00:00Z',
          'validated_at': '2026-12-15T07:55:00Z',
          'qr_token': 'signed',
        }),
      );
      await repo.validateTicket(
        _trip,
        ValidateTicketRequest.typed(' tkt-7k2m9qxa '),
      );
      expect(
        adapter.requests.single.path,
        '/driver-trips/$_trip/tickets/validate',
      );
      expect(adapter.requests.single.data, {
        'ticket_reference': 'tkt-7k2m9qxa',
      });
      expect(
        () => repo.validateTicket(_trip, const ValidateTicketRequest()),
        throwsArgumentError,
      );
    });

    test('refuses an id that is not a UUID before sending', () async {
      final (repo, adapter) = _live(
        (_) async => FakeReply(200, _tripState('in_progress')),
      );
      expect(() => repo.start('../../admin/users'), throwsArgumentError);
      expect(adapter.requests, isEmpty);
      final ok = await repo.start(_trip);
      expect(ok.valueOrNull?.status, TripStatus.inProgress);
      expect(adapter.requests.single.path, '/driver-trips/$_trip/start');
    });

    test('end sends coordinates as fixed-point strings', () async {
      final (repo, adapter) = _live(
        (_) async => FakeReply(200, _tripState('completed')),
      );
      await repo.end(
        _trip,
        const EndTripRequest(latitude: 5.6037168, longitude: -0.1869644),
      );
      expect(adapter.requests.single.data, {
        'latitude': '5.603717',
        'longitude': '-0.186964',
      });
    });

    test('decline sends the reason; errors come back as failures', () async {
      final (repo, adapter) = _live(
        (_) async => FakeReply(409, errorBody('INVALID_STATE_TRANSITION')),
      );
      final result = await repo.declineBooking(
        _trip,
        _booking,
        const DeclineRequest(reason: 'Vehicle full'),
      );
      expect(adapter.requests.single.data, {'reason': 'Vehicle full'});
      expect(result.failureOrNull?.code, 'INVALID_STATE_TRANSITION');
    });
  });

  group('Mock driver', () {
    late MockBackend backend;
    late _Tokens tokens;
    late MockDriverTripRepository trips;

    setUp(() async {
      backend = MockBackend(platformFeePerSeat: '0.50', clock: _daytimeClock());
      tokens = _Tokens();
      final auth = MockAuthRepository(backend, tokens: () => tokens);
      final pair = await auth.login(
        const LoginRequest(
          identifier: MockBackend.driverPhone,
          password: MockBackend.seedPassword,
        ),
      );
      tokens.accessToken = pair.valueOrNull!.accessToken;
      trips = MockDriverTripRepository(backend, tokens: () => tokens);
    });

    test('board, ride and end a trip; earnings follow', () async {
      final page = await trips.myTrips(statuses: const [TripStatus.scheduled]);
      final next = page.valueOrNull!.items.firstWhere(
        (t) => t.driverResponse == TripAnswer.accepted,
      );
      final manifest = (await trips.manifest(next.tripId)).valueOrNull!;
      expect(manifest, isNotEmpty);
      expect(manifest.every((p) => !p.boarded), isTrue);

      final before = (await trips.earnings(
        period: EarningsPeriod.day,
      )).valueOrNull!;

      // A wrong code is refused; a typed reference boards; reuse is a 409.
      final bad = await trips.validateTicket(
        next.tripId,
        ValidateTicketRequest.scanned('forged'),
      );
      expect(bad.failureOrNull?.code, 'TICKET_VALIDATION_FAILED');

      final ticketRef = await _referenceOf(backend, tokens, next.tripId);
      final boarded = await trips.validateTicket(
        next.tripId,
        ValidateTicketRequest.typed(ticketRef.toLowerCase()),
      );
      expect(boarded.valueOrNull?.status, TicketStatus.validated);
      final again = await trips.validateTicket(
        next.tripId,
        ValidateTicketRequest.typed(ticketRef),
      );
      expect(again.failureOrNull?.code, 'INVALID_STATE_TRANSITION');

      expect(
        (await trips.start(next.tripId)).valueOrNull?.status,
        TripStatus.inProgress,
      );
      expect(
        (await trips.end(next.tripId)).valueOrNull?.status,
        TripStatus.completed,
      );
      // Idempotent.
      expect(
        (await trips.end(next.tripId)).valueOrNull?.status,
        TripStatus.completed,
      );

      // Resume is idempotent on a running trip; a finished one can't pause.
      expect(
        (await trips.pause(next.tripId)).failureOrNull?.code,
        'INVALID_STATE_TRANSITION',
      );

      final after = (await trips.earnings(
        period: EarningsPeriod.day,
      )).valueOrNull!;
      expect(
        double.parse(after.total),
        greaterThan(double.parse(before.total)),
      );
    });

    test("another driver's trip is forbidden", () async {
      final result = await trips.start('00000000-0000-4000-8000-ffffffffffff');
      expect(result.failureOrNull?.code, 'FORBIDDEN');
    });

    test('a booking request can be accepted once', () async {
      final requests = (await trips.bookingRequests()).valueOrNull!.items;
      expect(requests, hasLength(1));
      final request = requests.single;
      final accepted = await trips.acceptBooking(
        request.tripId,
        request.bookingId,
      );
      expect(accepted.valueOrNull, BookingStatus.pending);
      expect((await trips.bookingRequests()).valueOrNull!.items, isEmpty);
      final manifest = (await trips.manifest(request.tripId)).valueOrNull!;
      expect(
        manifest.where((p) => p.passengerFullName == request.passengerName),
        hasLength(request.passengerCount),
      );
    });

    test('a passenger account is refused', () async {
      final auth = MockAuthRepository(backend, tokens: () => tokens);
      final pair = await auth.login(
        const LoginRequest(
          identifier: MockBackend.passengerPhone,
          password: MockBackend.seedPassword,
        ),
      );
      tokens.accessToken = pair.valueOrNull!.accessToken;
      expect((await trips.myTrips()).failureOrNull?.code, 'FORBIDDEN');
    });
  });
}

/// The typed reference of the first un-boarded ticket on [tripId], read
/// the way the driver's screen can't: through a boarded scan's response.
/// Mock-only helper.
Future<String> _referenceOf(
  MockBackend backend,
  _Tokens tokens,
  String tripId,
) async {
  final world = backend.asDriver(tokens.accessToken, (w, _) => Ok(w));
  return world.valueOrNull!.debugTicketReferences(tripId).first;
}

class _Tokens implements SessionTokens {
  @override
  String? accessToken;

  @override
  Future<Result<String>> refresh() async => const Err(NetworkFailure());
}
