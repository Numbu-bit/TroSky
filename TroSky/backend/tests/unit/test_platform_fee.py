"""Unit tests for the platform fee.

It is a part of TroSky's share of the fare, never added to the price. An
extra charge per seat can be switched on; then ``fare + fee == total`` must
hold exactly for every booking.
"""

from __future__ import annotations

from decimal import Decimal

import pytest
from pydantic import ValidationError

from app.core.config import Settings
from app.schemas.route import RouteScheduleCreateRequest
from app.schemas.trip import TripCreateRequest
from app.services.fare_service import FareService


def _service(**overrides: object) -> FareService:
    settings = Settings(
        SECRET_KEY="a" * 40,
        PAYMENTS_WEBHOOK_SIGNING_SECRET="b" * 40,
        TICKET_QR_SIGNING_SECRET="c" * 40,
        DATABASE_URL="postgresql+asyncpg://u:p@localhost:5432/db",
        DATABASE_URL_SYNC="postgresql+psycopg://u:p@localhost:5432/db",
        **overrides,  # type: ignore[arg-type]
    )
    # The fee calculation is pure arithmetic over settings: no database.
    return FareService(settings)


class TestOnTop:
    def test_scales_with_seats(self) -> None:
        service = _service(PLATFORM_FEE_FLAT_PER_SEAT=Decimal("0.50"))
        assert service.platform_fee(3) == Decimal("1.50")

    def test_the_percentage_is_never_on_top(self) -> None:
        service = _service(
            PLATFORM_FEE_FLAT_PER_SEAT=Decimal("0"), PLATFORM_FEE_PERCENT=Decimal("10")
        )
        assert service.platform_fee(4) == Decimal("0.00")


class TestInsideTheFare:
    def test_of_a_hundred(self) -> None:
        """The team's own example: 75 to the driver, 25 to TroSky, 3 of it
        the platform fee."""
        service = _service(PLATFORM_FEE_PERCENT=Decimal("3"))
        assert service.platform_fee_in_fare(Decimal("100.00")) == Decimal("3.00")

    @pytest.mark.parametrize(
        ("fare", "percent", "expected"),
        [
            # .x5 boundaries: half-up, not banker's rounding.
            (Decimal("1.00"), Decimal("2.5"), Decimal("0.03")),
            (Decimal("3.00"), Decimal("2.5"), Decimal("0.08")),
            (Decimal("0.10"), Decimal("5"), Decimal("0.01")),
            (Decimal("13.37"), Decimal("7.3"), Decimal("0.98")),
        ],
    )
    def test_rounds_half_up_to_the_minor_unit(
        self, fare: Decimal, percent: Decimal, expected: Decimal
    ) -> None:
        assert _service(PLATFORM_FEE_PERCENT=percent).platform_fee_in_fare(fare) == expected


@pytest.mark.parametrize(
    ("request_type", "body"),
    [
        (TripCreateRequest, {"scheduled_departure_at": "2026-12-24T08:00:00Z"}),
        (RouteScheduleCreateRequest, {"departure_time": "08:00", "days_of_week": ["monday"]}),
    ],
)
def test_a_fare_of_nothing_is_refused(
    request_type: type[TripCreateRequest | RouteScheduleCreateRequest], body: dict[str, object]
) -> None:
    """With nothing on top, such a trip could be booked but not paid."""
    if request_type is TripCreateRequest:
        body = {**body, "route_id": "00000000-0000-4000-8000-000000000001"}
    assert request_type.model_validate({**body, "fare_amount": "0.01"})
    with pytest.raises(ValidationError, match="fare_amount"):
        request_type.model_validate({**body, "fare_amount": "0"})
