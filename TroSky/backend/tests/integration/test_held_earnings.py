"""A driver is paid at once only for passengers whose ticket was scanned."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.exceptions import ConflictError, ForbiddenError
from app.models.bookings import Booking
from app.models.payments import HeldEarning, HeldEarningStatus
from app.schemas.booking import BookingCreateRequest, PassengerInput
from app.services.booking_service import BookingService
from app.services.driver_account_closure import DriverAccountClosure
from app.services.driver_share import driver_share
from app.services.held_earnings_service import HeldEarningsService
from app.services.trip_service import TripService
from app.services.wallet_service import WalletService
from tests.integration.scenarios import TripScenario, build_trip_scenario, scan_tickets

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


async def _ridden(
    session: AsyncSession, make_user, *, people: int, scanned: int
) -> tuple[TripScenario, Booking]:
    """A trip that ran and ended, with one booking for ``people``."""
    scenario = await build_trip_scenario(
        session, make_user, departure=datetime.now(UTC) + timedelta(minutes=10)
    )
    bookings = BookingService(session)
    booking = await bookings.create_booking(
        (await make_user()).id,
        BookingCreateRequest(
            trip_id=scenario.trip_id,
            passengers=[
                PassengerInput(seat_id=scenario.seat_ids[n], full_name=f"Rider {n}")
                for n in range(people)
            ],
        ),
        idempotency_key=None,
    )
    booking = await bookings.confirm_booking(booking.id)
    await scan_tickets(session, booking.id, by=scenario.driver_user_id, count=scanned)
    trips = TripService(session)
    await trips.respond(
        scenario.trip_id, actor_id=scenario.driver_user_id, accept=True, reason=None, as_admin=False
    )
    await trips.start_trip(scenario.trip_id, scenario.driver_user_id)
    await trips.end_trip(scenario.trip_id, scenario.driver_user_id)
    return scenario, booking


async def _held(session: AsyncSession, driver_user_id) -> list[HeldEarning]:
    items, total = await HeldEarningsService(session).list_all(
        driver_user_id=driver_user_id, limit=10, offset=0
    )
    assert total == len(items)
    return items


async def test_everyone_scanned_is_paid_at_once(db_session: AsyncSession, make_user) -> None:
    scenario, booking = await _ridden(db_session, make_user, people=2, scanned=2)
    balance = await WalletService(db_session).get_balance(scenario.driver_user_id)
    assert balance == driver_share(booking.fare_amount)
    assert await _held(db_session, scenario.driver_user_id) == []


async def test_the_part_not_scanned_waits_and_is_released(
    db_session: AsyncSession, make_user
) -> None:
    scenario, booking = await _ridden(db_session, make_user, people=3, scanned=1)
    driver, share = scenario.driver_user_id, driver_share(booking.fare_amount)
    wallets, earnings = WalletService(db_session), HeldEarningsService(db_session)

    [held] = await _held(db_session, driver)
    paid = await wallets.get_balance(driver)
    assert paid == (share / 3).quantize(Decimal("0.01"))
    assert paid + held.amount == share
    assert (held.passengers_not_scanned, held.status) == (2, HeldEarningStatus.HELD)

    with pytest.raises(ForbiddenError):
        await earnings.decide(held.id, release=True, by=driver, note=None)
    admin = (await make_user()).id
    await earnings.decide(held.id, release=True, by=admin, note="Seen on the map")
    assert await wallets.get_balance(driver) == share
    with pytest.raises(ConflictError):
        await earnings.decide(held.id, release=True, by=admin, note=None)
    assert await wallets.get_balance(driver) == share


async def test_refused_pay_never_reaches_the_wallet(db_session: AsyncSession, make_user) -> None:
    scenario, _ = await _ridden(db_session, make_user, people=1, scanned=0)
    driver = scenario.driver_user_id
    assert await WalletService(db_session).get_balance(driver) == Decimal("0.00")
    with pytest.raises(ConflictError) as waiting:
        await DriverAccountClosure(db_session).close(driver)
    assert waiting.value.code == "DRIVER_HAS_BALANCE"

    [held] = await _held(db_session, driver)
    await HeldEarningsService(db_session).decide(
        held.id, release=False, by=(await make_user()).id, note=None
    )
    assert await WalletService(db_session).get_balance(driver) == Decimal("0.00")
    assert await HeldEarningsService(db_session).held_total(driver) == 0


async def test_it_can_be_switched_off(
    db_session: AsyncSession, make_user, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(get_settings(), "HOLD_UNSCANNED_EARNINGS", False)
    scenario, booking = await _ridden(db_session, make_user, people=1, scanned=0)
    balance = await WalletService(db_session).get_balance(scenario.driver_user_id)
    assert balance == driver_share(booking.fare_amount)
