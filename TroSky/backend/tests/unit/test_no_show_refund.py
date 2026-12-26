"""How the money of a booking that missed its last vehicle is split."""

from __future__ import annotations

from decimal import Decimal

import pytest
from pydantic import ValidationError

from app.core.config import Settings, get_settings
from app.services.no_show_refund import split_missed


@pytest.mark.parametrize(
    ("paid", "passenger", "driver", "trosky"),
    [
        ("100.00", "90.00", "5.00", "5.00"),
        ("15.20", "13.68", "0.76", "0.76"),
        ("0.95", "0.86", "0.04", "0.05"),
        ("0.01", "0.01", "0.00", "0.00"),
    ],
)
def test_90_5_5(paid: str, passenger: str, driver: str, trosky: str) -> None:
    split = split_missed(Decimal(paid), get_settings())
    assert (split.passenger, split.driver, split.trosky) == (
        Decimal(passenger),
        Decimal(driver),
        Decimal(trosky),
    )


def test_the_parts_always_add_up_to_what_was_paid() -> None:
    for pesewas in range(1, 3000):
        paid = Decimal(pesewas) / 100
        split = split_missed(paid, get_settings())
        assert split.passenger + split.driver + split.trosky == paid
        assert min(split.passenger, split.driver, split.trosky) >= 0


def test_no_more_than_was_paid_can_be_promised() -> None:
    with pytest.raises(ValidationError, match="NO_SHOW_DRIVER_PERCENT"):
        Settings(NO_SHOW_REFUND_PERCENT=Decimal("96"), NO_SHOW_DRIVER_PERCENT=Decimal("5"))
