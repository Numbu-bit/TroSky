"""Who gets the money of a booking that missed its last vehicle.

TroSky's rule (26 Dec 2026): someone who missed every vehicle they could be
moved to gets ``NO_SHOW_REFUND_PERCENT`` of what they paid back, whether they
cancel or TroSky does it for them. The driver of the last vehicle, who came
for nobody, gets ``NO_SHOW_DRIVER_PERCENT``, and TroSky keeps the rest. While
moves are left, cancelling still gives nothing back (``NoShowService``).

``PaymentService.create_refund_request_for_cancelled_booking`` applies it, so
it holds whoever ends the booking.
"""

from __future__ import annotations

from dataclasses import dataclass
from decimal import ROUND_DOWN, ROUND_HALF_UP, Decimal

from app.core.config import Settings
from app.models.bookings import Booking

_PESEWA = Decimal("0.01")


@dataclass(frozen=True, slots=True)
class MissedSplit:
    passenger: Decimal
    driver: Decimal
    trosky: Decimal


def split_missed(paid: Decimal, settings: Settings) -> MissedSplit:
    """``paid`` in three parts that add up to it exactly: the passenger's is
    rounded to the pesewa, the driver's down, and TroSky's is what is left."""
    passenger = (paid * settings.NO_SHOW_REFUND_PERCENT / 100).quantize(
        _PESEWA, rounding=ROUND_HALF_UP
    )
    driver = min(
        (paid * settings.NO_SHOW_DRIVER_PERCENT / 100).quantize(_PESEWA, rounding=ROUND_DOWN),
        paid - passenger,
    )
    return MissedSplit(passenger=passenger, driver=driver, trosky=paid - passenger - driver)


def missed_last_vehicle(booking: Booking, settings: Settings) -> bool:
    """Whether the booking missed its vehicle with no moves left. Stays true
    once it is cancelled. Also while the team decides on a request to cancel,
    when there is no ``cancel_by`` yet."""
    return booking.next_vehicle_since is not None and (
        booking.no_show_cancel_by is not None or booking.no_show_count > settings.NO_SHOW_MAX_MOVES
    )
