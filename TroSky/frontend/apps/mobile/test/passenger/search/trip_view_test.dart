import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations_en.dart';
import 'package:mobile/passenger/search/presentation/trip_view.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import 'search_helpers.dart';

void main() {
  final l10n = AppLocalizationsEn();

  test('prices: whole cedis without decimals, pesewas with two', () {
    expect(formatPrice(l10n, '14.00'), '₵14');
    expect(formatPrice(l10n, '8.5'), '₵8.50');
    expect(formatPrice(l10n, '120'), '₵120');
  });

  test('distances: metres to the nearest 10, then kilometres', () {
    expect(formatDistance(l10n, 4), '0 m');
    expect(formatDistance(l10n, 346), '350 m');
    expect(formatDistance(l10n, 999), '1000 m');
    expect(formatDistance(l10n, 1000), '1.0 km');
    expect(formatDistance(l10n, 1260), '1.3 km');
  });

  test('the saving rounds to a whole percent', () {
    final card = tripCard(
      l10n,
      liveTrip(
        id: 't',
        departs: DateTime(2026, 10, 1, 9),
      ).copyWith(fare: fareOf('12.00', solo: '38.00')),
      bestMatch: false,
    );
    expect(card.fare?.saving, 'Save 68%');
    expect((card.fare?.price, card.fare?.soloPrice), ('₵12', '₵38'));
  });

  test('solo equal to current: no crossed-out price, no saving pill', () {
    final card = tripCard(
      l10n,
      liveTrip(
        id: 't',
        departs: DateTime(2026, 10, 1, 9),
      ).copyWith(fare: fareOf('8.00', solo: '8.00')),
      bestMatch: false,
    );
    expect(
      (card.fare?.price, card.fare?.soloPrice, card.fare?.saving),
      ('₵8', null, null),
    );
  });

  test('a saving under half a percent: crossed out, no "Save 0%"', () {
    final card = tripCard(
      l10n,
      liveTrip(
        id: 't',
        departs: DateTime(2026, 10, 1, 9),
      ).copyWith(fare: fareOf('7.98', solo: '8.00')),
      bestMatch: false,
    );
    expect(
      (card.fare?.price, card.fare?.soloPrice, card.fare?.saving),
      ('₵7.98', '₵8', null),
    );
  });

  test('an older backend without `fare`: the trip fare', () {
    final card = tripCard(
      l10n,
      liveTrip(
        id: 't',
        departs: DateTime(2026, 10, 1, 9),
        fare: '7.50',
      ).copyWith(fare: null),
      bestMatch: false,
    );
    expect((card.fare?.price, card.fare?.soloPrice), ('₵7.50', null));
  });

  test('on the road: "~N min away"; passed: greyed, not bookable', () {
    final coming = tripCard(
      l10n,
      liveTrip(
        id: 'a',
        departs: DateTime(2026, 10, 1, 9),
      ).copyWith(vehicleEtaToPickupMinutes: 4),
      bestMatch: false,
      onPressed: () {},
    );
    expect(coming.badge, '~4 min away · approaching your stop');
    expect(coming.badgeKind, TroskyTripBadgeKind.approaching);
    final gone = tripCard(
      l10n,
      liveTrip(
        id: 'b',
        departs: DateTime(2026, 10, 1, 9),
      ).copyWith(hasPassedPickup: true),
      bestMatch: false,
      onPressed: () {},
    );
    expect(
      (gone.passed, gone.seatsLabel, gone.onPressed),
      (true, 'Passed', null),
    );
  });

  test('BEST MATCH skips full trips; passed ones go in their own block', () {
    final full = liveTrip(
      id: 'full',
      departs: DateTime(2026, 10, 1, 9),
      seats: 0,
    );
    final next = liveTrip(id: 'next', departs: DateTime(2026, 10, 1, 9, 5));
    final view = ResultsView.arrange([
      full.copyWith(vehicleEtaToPickupMinutes: 2),
      next,
      liveTrip(
        id: 'gone',
        departs: DateTime(2026, 10, 1, 8, 50),
      ).copyWith(hasPassedPickup: true),
    ]);
    expect(view.bestMatch?.tripId, 'next');
    expect(view.upcoming.map((t) => t.tripId), ['full', 'next']);
    expect(view.passed.map((t) => t.tripId), ['gone']);
    expect(view.approachKnown, isTrue);
  });

  test('no vehicle on the road: no approaching banner', () {
    final view = ResultsView.arrange([
      liveTrip(id: 'a', departs: DateTime(2026, 10, 1, 9)),
    ]);
    expect(view.approachKnown, isFalse);
  });

  test('vehicle types read as the design names them', () {
    expect(vehicleLabel(l10n, VehicleType.sedan), 'Saloon Car');
    expect(vehicleLabel(l10n, null), 'Vehicle');
  });

  group('when a vehicle reaches the passenger\'s stop', () {
    final now = DateTime(2026, 10, 1, 8, 40);

    test('on the road: now plus its live ETA', () {
      final trip = liveTrip(
        id: 't',
        departs: DateTime(2026, 10, 1, 8),
      ).copyWith(status: TripStatus.inProgress, vehicleEtaToPickupMinutes: 6);
      expect(reachesPickupAt(trip, now), DateTime(2026, 10, 1, 8, 46));
    });

    test("not set off: departure plus the minutes before the pickup", () {
      // A 45-minute route; the passenger rides the last 30 of it.
      final trip = liveTrip(
        id: 't',
        departs: DateTime(2026, 10, 1, 9),
      ).copyWith(rideMinutes: 30);
      expect(reachesPickupAt(trip, now), DateTime(2026, 10, 1, 9, 15).toUtc());
    });

    test('boarding at the first stop: the departure', () {
      final trip = liveTrip(id: 't', departs: DateTime(2026, 10, 1, 9));
      expect(reachesPickupAt(trip, now), DateTime(2026, 10, 1, 9).toUtc());
    });

    test('getting off before the end of the route: unknown (G47)', () {
      // ride_minutes runs to the passenger's stop, not the route's end, so
      // the end's arrival less it would be late.
      final trip = liveTrip(
        id: 't',
        departs: DateTime(2026, 10, 1, 9),
      ).copyWith(rideMinutes: 20);
      expect(reachesPickupAt(trip, now, alightingStopId: 's3'), isNull);
      expect(
        reachesPickupAt(trip, now, alightingStopId: trip.destinationStopId),
        DateTime(2026, 10, 1, 9, 25).toUtc(),
      );
    });

    test('a pickup mid-route with no stop offsets: unknown', () {
      // The backend falls back to the whole route's minutes.
      final trip = liveTrip(
        id: 't',
        departs: DateTime(2026, 10, 1, 9),
      ).copyWith(pickupStopId: 's2');
      expect(
        reachesPickupAt(trip, now, alightingStopId: trip.destinationStopId),
        isNull,
      );
    });

    test('measured against the route estimate, not the set arrival', () {
      // Estimated 45 min, but operations set the arrival 60 min out.
      final trip = liveTrip(id: 't', departs: DateTime(2026, 10, 1, 9))
          .copyWith(
            rideMinutes: 30,
            scheduledArrivalAt: DateTime(2026, 10, 1, 10).toUtc(),
          );
      expect(
        reachesPickupAt(trip, now, alightingStopId: trip.destinationStopId),
        DateTime(2026, 10, 1, 9, 15).toUtc(),
      );
      expect(
        reachesPickupAt(
          trip.copyWith(pickupStopId: 's2', rideMinutes: 45),
          now,
          alightingStopId: trip.destinationStopId,
        ),
        isNull,
      );
    });

    test('unknown: passed, no live position, or no schedule', () {
      final base = liveTrip(id: 't', departs: DateTime(2026, 10, 1, 9));
      expect(
        reachesPickupAt(base.copyWith(hasPassedPickup: true), now),
        isNull,
      );
      expect(
        reachesPickupAt(base.copyWith(status: TripStatus.inProgress), now),
        isNull,
      );
      expect(reachesPickupAt(base.copyWith(rideMinutes: null), now), isNull);
      expect(
        reachesPickupAt(
          base.copyWith(
            estimatedDurationMinutes: null,
            scheduledArrivalAt: null,
          ),
          now,
        ),
        isNull,
      );
    });

    test('the card says when it gets to the stop', () {
      final card = tripCard(
        l10n,
        liveTrip(
          id: 't',
          departs: DateTime(2026, 10, 1, 9),
        ).copyWith(rideMinutes: 30),
        bestMatch: false,
        now: now,
      );
      expect(card.badge, 'Reaches Accra Madina ~09:15 · 350 m from you');
    });

    test('"Soonest": the vehicle reaching the stop first leads, unknown '
        'times last, passed ones stay apart', () {
      final later = liveTrip(id: 'later', departs: DateTime(2026, 10, 1, 9));
      final close = liveTrip(
        id: 'close',
        departs: DateTime(2026, 10, 1, 8, 20),
      ).copyWith(status: TripStatus.inProgress, vehicleEtaToPickupMinutes: 3);
      final unknown = liveTrip(
        id: 'unknown',
        departs: DateTime(2026, 10, 1, 8, 30),
      ).copyWith(rideMinutes: null);
      final early = liveTrip(
        id: 'early',
        departs: DateTime(2026, 10, 1, 8, 50),
      );
      final gone = liveTrip(
        id: 'gone',
        departs: DateTime(2026, 10, 1, 8),
      ).copyWith(hasPassedPickup: true);
      final trips = [unknown, later, gone, early, close];

      final view = ResultsView.arrange(trips, soonestAt: now);
      expect(view.upcoming.map((t) => t.tripId), [
        'close',
        'early',
        'later',
        'unknown',
      ]);
      expect(view.bestMatch?.tripId, 'close');
      expect(view.passed.map((t) => t.tripId), ['gone']);
      // Without it, the backend's order.
      expect(ResultsView.arrange(trips).upcoming.map((t) => t.tripId), [
        'unknown',
        'later',
        'early',
        'close',
      ]);
    });
  });
}
