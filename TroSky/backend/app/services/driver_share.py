"""What a driver earns from a fare: their share, credited when a booking's
ride ends (``AlightingService``) and shown ahead as an estimate on the
booking requests they answer."""

from __future__ import annotations

from decimal import ROUND_HALF_UP, Decimal

from app.core.config import Settings, get_settings


def driver_share(fare_amount: Decimal, settings: Settings | None = None) -> Decimal:
    """``DRIVER_EARNINGS_SHARE_PERCENT`` of the fare, to the pesewa (half up, as fares are). Of the
    fare only: anything charged on top in a booking's total is not the driver's to
    share in."""
    percent = (settings or get_settings()).DRIVER_EARNINGS_SHARE_PERCENT
    return (fare_amount * percent / Decimal("100")).quantize(
        Decimal("0.01"), rounding=ROUND_HALF_UP
    )
