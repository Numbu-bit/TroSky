"""Which money actions wait for a second admin (no database needed)."""

from __future__ import annotations

from decimal import Decimal

import pytest

from app.core.config import get_settings
from app.models.admin import SecondApprovalKind
from app.services.second_approval_service import (
    KIND_PERMISSIONS,
    MONEY_SETTINGS,
    SecondApprovalService,
    adjustment_description,
)
from app.services.system_settings_service import SettingsValues


@pytest.mark.parametrize(
    ("amount", "waits"),
    [("999.99", False), ("1000.00", True), ("1000", True), ("25000.00", True), ("0.01", False)],
)
def test_from_1000_cedis_a_second_admin_is_needed(amount: str, waits: bool) -> None:
    service = SecondApprovalService(session=None, settings=get_settings())  # type: ignore[arg-type]
    assert service.needs_second(Decimal(amount)) is waits


def test_money_settings_are_real_settings() -> None:
    assert set(SettingsValues.model_fields) >= MONEY_SETTINGS


def test_every_kind_has_a_permission() -> None:
    assert set(KIND_PERMISSIONS) == set(SecondApprovalKind)


def test_the_description_fits_the_ledger() -> None:
    assert (
        adjustment_description("Goodwill", "CASE-9")
        == "Adjustment by TroSky: Goodwill (ref CASE-9)"
    )
    assert len(adjustment_description("x" * 500, "y" * 100)) == 255
