"""Dynamic, distance-based fare sharing.

A single rider bearing the whole fare is the affordability problem TroSky
exists to solve (Table 2, row 1). Two ideas do the work here.

*Distance* — a passenger riding Madina→Circle on an Accra→Kumasi service
pays for the stops actually ridden, pro-rated from the operator's listed
full-route fare rather than from a separate price list. Keeping the
operator's fare as the input means pricing stays theirs; TroSky only
apportions it.

*Sharing* — the trip's cost is then divided between everyone aboard **in
proportion to how far each of them rides**. A passenger covering 200km of
a 200km service and one covering 100km contribute 200 and 100 of a 300km
total, so they carry two thirds and one third of the cost. Distance is the
only weight: it is the thing each passenger actually consumes, it is
already measured for the distance calculation above, and it gives the one
split a passenger can check for themselves.

Because the weights are shares of a single pot, every passenger's payment
falls as the bus fills — which is the affordability claim — while the
operator still collects the trip's fare. Two bounds keep it sane: nobody
pays more than they would riding alone (``solo_segment_fare``), and nobody
pays less than ``FARE_SHARING_MIN_RATIO`` of that, so a full 40-seat bus
cannot price a seat into pesewas and have the operator refuse the trip.

Everything here is pure arithmetic over values the caller supplies, so it
is unit-testable without a database and has no opinion about where
distances come from.
"""

from __future__ import annotations

import uuid
from collections.abc import Iterable
from decimal import ROUND_HALF_UP, Decimal

from app.core.config import Settings, get_settings


class FareBreakdown:
    """The parts of a quote, kept separate so a client can show a passenger
    why they are paying what they are paying."""

    __slots__ = (
        "per_seat_fare",
        "route_km",
        "segment_km",
        "shared",
        "solo_fare",
        "total_passenger_km",
    )

    def __init__(
        self,
        *,
        segment_km: Decimal | None,
        route_km: Decimal | None,
        solo_fare: Decimal,
        total_passenger_km: Decimal,
        per_seat_fare: Decimal,
        shared: bool,
    ) -> None:
        self.segment_km = segment_km
        self.route_km = route_km
        self.solo_fare = solo_fare
        self.total_passenger_km = total_passenger_km
        self.per_seat_fare = per_seat_fare
        self.shared = shared


class FareService:
    def __init__(self, settings: Settings | None = None) -> None:
        self._settings = settings or get_settings()

    def _quantize(self, amount: Decimal) -> Decimal:
        exponent = Decimal(1).scaleb(-self._settings.payments_default_currency_minor_unit)
        return amount.quantize(exponent, rounding=ROUND_HALF_UP)

    def live_fare_per_seat(self, *, full_route_fare: Decimal, riders_count: int) -> Decimal:
        """Split the full-route fare evenly across the confirmed/boarded
        riders, with a lower bound at ``FARE_MINIMUM_AMOUNT``. Served on
        the tracking endpoint so passengers see how much the next seat
        fills bring the price down. ``riders_count`` of 0 returns the
        full fare (nobody has committed yet, so a hypothetical first
        seat pays everything)."""
        split = full_route_fare if riders_count <= 0 else full_route_fare / Decimal(riders_count)
        return self._quantize(max(split, self._settings.FARE_MINIMUM_AMOUNT))

    def digital_discount(self, fare_amount: Decimal) -> Decimal:
        """Off the fare for paying by MoMo, card or wallet, to the pesewa."""
        percent = self._settings.DIGITAL_DISCOUNT_PERCENT
        return (fare_amount * percent / Decimal("100")).quantize(
            Decimal("0.01"), rounding=ROUND_HALF_UP
        )

    def platform_fee(self, seat_count: int) -> Decimal:
        """What is charged on top of the fare, all of it TroSky's: nothing
        unless ``PLATFORM_FEE_FLAT_PER_SEAT`` is set. To the pesewa, so the
        stored amounts always satisfy fare + fee == total exactly."""
        return self._quantize(self._settings.PLATFORM_FEE_FLAT_PER_SEAT * seat_count)

    def platform_fee_in_fare(self, fare_amount: Decimal) -> Decimal:
        """The platform fee within the fare: a part of TroSky's share of it,
        never of the driver's. The passenger pays nothing for it on top."""
        return self._quantize(fare_amount * self._settings.PLATFORM_FEE_PERCENT / Decimal("100"))

    def solo_segment_fare(
        self,
        *,
        full_route_fare: Decimal,
        segment_km: Decimal | None,
        route_km: Decimal | None,
    ) -> Decimal:
        """What one passenger alone would pay for this segment.

        Falls back to the full-route fare when either distance is unknown
        or non-positive — a route without measured stop distances must
        still be bookable, and charging the whole fare is the safe default
        (it never under-charges the operator).
        """
        if segment_km is None or route_km is None or route_km <= 0 or segment_km <= 0:
            return self._quantize(full_route_fare)
        ratio = min(segment_km / route_km, Decimal("1"))
        return self._quantize(max(full_route_fare * ratio, self._settings.FARE_MINIMUM_AMOUNT))

    def quote(
        self,
        *,
        full_route_fare: Decimal,
        segment_km: Decimal | None,
        route_km: Decimal | None,
        total_passenger_km: Decimal,
    ) -> FareBreakdown:
        """Price one seat.

        ``total_passenger_km`` is the sum, over every seat aboard the trip,
        of the distance that seat rides — *including* the seat being priced,
        so a solo traveller's own distance is the whole total and the
        division is never by zero.
        """
        solo = self.solo_segment_fare(
            full_route_fare=full_route_fare, segment_km=segment_km, route_km=route_km
        )
        # Written as an early return rather than a boolean so the narrowing
        # of `segment_km` to Decimal below is provable.
        if (
            not self._settings.FARE_SHARING_ENABLED
            or segment_km is None
            or segment_km <= 0
            or total_passenger_km <= segment_km  # nobody else aboard
        ):
            return FareBreakdown(
                segment_km=segment_km,
                route_km=route_km,
                solo_fare=solo,
                total_passenger_km=max(total_passenger_km, segment_km or Decimal("0")),
                per_seat_fare=solo,
                shared=False,
            )

        # This seat's share of the trip's cost, weighted by the distance it
        # rides against every passenger-kilometre aboard.
        share = full_route_fare * (segment_km / total_passenger_km)
        floor = solo * self._settings.FARE_SHARING_MIN_RATIO
        # Sharing may only reduce the price: a short hop on an otherwise
        # empty bus would otherwise be asked to carry the whole trip.
        per_seat = self._quantize(max(min(share, solo), floor))
        per_seat = min(per_seat, solo)
        return FareBreakdown(
            segment_km=segment_km,
            route_km=route_km,
            solo_fare=solo,
            total_passenger_km=total_passenger_km,
            per_seat_fare=per_seat,
            shared=True,
        )


def segment_distance_km(
    *,
    origin_distance_km: Decimal | None,
    destination_distance_km: Decimal | None,
    route_km: Decimal | None,
) -> Decimal | None:
    """Distance between two stops from their offsets along the route.

    Both offsets are measured from the route's origin, so the segment is
    their difference. ``abs`` covers a route travelled in reverse. Returns
    None when the data cannot support a distance-based price, which the
    caller treats as "charge the full fare".
    """
    if origin_distance_km is None or destination_distance_km is None:
        return route_km
    segment = abs(destination_distance_km - origin_distance_km)
    return segment if segment > 0 else None


def passenger_km(
    seats: Iterable[tuple[uuid.UUID | None, uuid.UUID | None, int]],
    *,
    stop_distances: dict[uuid.UUID, Decimal | None],
    route_km: Decimal | None,
    route_origin_id: uuid.UUID,
    route_destination_id: uuid.UUID,
) -> Decimal:
    """Passenger-kilometres committed by ``seats``: each
    ``(boards_at, alights_at, seat_count)`` contributes the distance it rides.

    A missing stop means the route's own end: a booking with no boarding
    stop rides from the start, one with no destination to the end. When a
    stop's offset was never measured the booking counts as riding the whole
    route, since under-counting here would silently overcharge everyone
    else.
    """
    whole_route = route_km or Decimal("0")
    total = Decimal("0")
    for boards_at, alights_at, seat_count in seats:
        origin = stop_distances.get(boards_at or route_origin_id)
        destination = stop_distances.get(alights_at or route_destination_id)
        if origin is None or destination is None:
            distance = whole_route
        else:
            distance = abs(destination - origin) or whole_route
        total += distance * seat_count
    return total
