// The status chip's rule and the rider's part of the route: pure functions,
// no backend dependency.

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/passenger/tracking/domain/track_status.dart';
import 'package:trosky_api/trosky_api.dart';

void main() {
  final now = DateTime.utc(2026, 11, 17, 8);

  TrackStatus status(
    TripStatus trip, {
    BookingStatus? booking = BookingStatus.confirmed,
    double distance = 5000,
    DateTime? etaAt,
  }) => trackStatusFor(
    tripStatus: trip,
    bookingStatus: booking,
    distanceToTargetMeters: distance,
    etaAt: etaAt,
    now: now,
  );

  group('trackStatusFor', () {
    test('scheduled and boarding -> Boarding at origin', () {
      for (final s in [TripStatus.scheduled, TripStatus.boarding]) {
        expect(status(s).kind, TrackStatusKind.boardingAtOrigin, reason: '$s');
      }
    });

    test('in progress with an ETA counts down from it', () {
      final s = status(
        TripStatus.inProgress,
        etaAt: now.add(const Duration(minutes: 23, seconds: 10)),
      );
      expect(s.kind, TrackStatusKind.arrivingIn);
      expect(s.etaMinutes, 24);
    });

    test('an ETA already past reads 1 minute from now, not a minus', () {
      final s = status(
        TripStatus.inProgress,
        etaAt: now.subtract(const Duration(minutes: 3)),
      );
      expect(s.etaMinutes, 1);
      expect(s.etaAt, now);
    });

    test('in progress without an ETA -> On the way, never "0 min"', () {
      final s = status(TripStatus.inProgress);
      expect(s.kind, TrackStatusKind.onTheWay);
      expect(s.etaMinutes, isNull);
    });

    test('at 100 m exactly -> At your stop (inclusive)', () {
      expect(
        status(TripStatus.inProgress, distance: 100).kind,
        TrackStatusKind.atYourStop,
      );
    });

    test('paused, completed and cancelled each say so', () {
      expect(status(TripStatus.paused).kind, TrackStatusKind.paused);
      expect(status(TripStatus.completed).kind, TrackStatusKind.completed);
      expect(status(TripStatus.cancelled).kind, TrackStatusKind.cancelled);
    });

    test('the rider got off while the trip goes on -> completed', () {
      expect(
        status(TripStatus.inProgress, booking: BookingStatus.completed).kind,
        TrackStatusKind.completed,
      );
    });

    test('a booking that is over ends tracking whatever the trip does', () {
      for (final b in [
        BookingStatus.cancelled,
        BookingStatus.expired,
        BookingStatus.refundPending,
        BookingStatus.refunded,
      ]) {
        expect(
          status(TripStatus.inProgress, booking: b).kind,
          TrackStatusKind.cancelled,
          reason: '$b',
        );
      }
    });
  });

  group('RiderJourney', () {
    const stops = [
      StopResponse(id: 'a', name: 'Madina', latitude: 5.68, longitude: -0.17),
      StopResponse(id: 'b', name: 'Legon', latitude: 5.65, longitude: -0.18),
      StopResponse(id: 'c', name: '37', latitude: 5.59, longitude: -0.18),
      StopResponse(id: 'd', name: 'Circle', latitude: 5.56, longitude: -0.21),
    ];
    TripDetailResponse trip(List<StopResponse> stops) => TripDetailResponse(
      id: 't1',
      routeId: 'r1',
      scheduledDepartureAt: now,
      status: TripStatus.inProgress,
      fareAmount: '12.00',
      routeName: 'Madina - Circle',
      originStopId: 'a',
      originStopName: 'Madina',
      destinationStopId: 'd',
      destinationStopName: 'Circle',
      ridersCount: 1,
      seatsTotal: 15,
      availableSeats: 8,
      stops: stops,
    );
    BookingResponse booking({String? from, String? to}) => BookingResponse(
      id: 'b1',
      bookingReference: 'TRK-TEST',
      tripId: 't1',
      status: BookingStatus.confirmed,
      passengerCount: 1,
      originStopId: from,
      destinationStopId: to,
      fareAmount: '6.00',
      platformFee: '0.00',
      totalAmount: '6.00',
      createdAt: now,
      passengers: const [],
    );

    test("ends at the rider's own stop, not the bus's last one", () {
      final j = RiderJourney.of(booking(from: 'b', to: 'c'), trip(stops));
      expect(j.pickup?.id, 'b');
      expect(j.dropOff?.id, 'c');
    });

    test('without stops on the booking it is the whole route', () {
      final j = RiderJourney.of(booking(), trip(stops));
      expect(j.pickup?.id, 'a');
      expect(j.dropOff?.id, 'd');
    });

    test('the pickup is passed once the bus is nearer a later stop', () {
      final j = RiderJourney.of(booking(from: 'b', to: 'd'), trip(stops));
      expect(j.pickupPassed(null, moving: true), isFalse);
      expect(j.pickupPassed(const LatLng(5.67, -0.17), moving: true), isFalse);
      expect(j.pickupPassed(const LatLng(5.60, -0.18), moving: true), isTrue);
    });

    test('boarding at the first stop: no pickup to wait for once moving', () {
      final j = RiderJourney.of(booking(from: 'a', to: 'c'), trip(stops));
      expect(j.pickupPassed(null, moving: false), isFalse);
      expect(j.pickupPassed(null, moving: true), isTrue);
    });

    test('before the stops have loaded nothing is passed', () {
      final j = RiderJourney.of(booking(from: 'b', to: 'c'), trip(const []));
      expect(j.pickupPassed(null, moving: true), isFalse);
      expect(j.pickupPassed(const LatLng(5.6, -0.18), moving: true), isFalse);
    });
  });
}
