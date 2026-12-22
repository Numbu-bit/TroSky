"""Who sees which admin stream event: the routing rule alone, no Redis."""

from __future__ import annotations

import uuid

import pytest

from app.api.v1.admin_stream import _may_see, permitted_topics
from app.core.permissions import Permission, Principal


def _admin(*permissions: Permission) -> Principal:
    return Principal(
        user_id=uuid.uuid4(),
        session_id=uuid.uuid4(),
        roles=frozenset({"admin"}),
        permissions=frozenset(permission.value for permission in permissions),
    )


def _sees(principal: Principal, event_type: str, **data: str) -> bool:
    return _may_see(principal, permitted_topics(principal), {"type": event_type, "data": data})


@pytest.mark.parametrize(
    ("event_type", "permission"),
    [
        ("booking.created", Permission.BOOKINGS_VIEW_ANY),
        ("booking.confirmed", Permission.BOOKINGS_VIEW_ANY),
        ("booking.cancelled", Permission.BOOKINGS_VIEW_ANY),
        ("booking.expired", Permission.BOOKINGS_VIEW_ANY),
        ("cancellation.requested", Permission.REFUNDS_APPROVE),
        ("refund.requested", Permission.REFUNDS_APPROVE),
        ("account.created", Permission.USERS_MANAGE),
        ("account.created", Permission.USERS_SUSPEND),
        ("incident.reported", Permission.INCIDENTS_MANAGE),
        ("rating.created", Permission.DRIVERS_APPROVE),
    ],
)
def test_passengers_actions_reach_whoever_handles_them(
    event_type: str, permission: Permission
) -> None:
    assert _sees(_admin(permission), event_type)
    assert not _sees(_admin(Permission.SOS_REVIEW), event_type)


def test_every_booking_event_reaches_dispatch_and_bookings() -> None:
    for event_type in ("booking.created", "booking.accepted", "booking.moved"):
        assert _sees(_admin(Permission.TRIPS_MONITOR_LIVE), event_type)
        assert _sees(_admin(Permission.BOOKINGS_VIEW_ANY), event_type)
    # Trips stay with dispatch.
    assert not _sees(_admin(Permission.BOOKINGS_VIEW_ANY), "trip.status_changed")


def test_approvals_still_go_by_kind() -> None:
    vehicles = _admin(Permission.VEHICLES_APPROVE)
    assert _sees(vehicles, "approval.requested", kind="vehicle")
    assert not _sees(vehicles, "approval.requested", kind="driver")
    # drivers:approve also follows ratings now; that must not open vehicles.
    drivers = _admin(Permission.DRIVERS_APPROVE)
    assert _sees(drivers, "approval.requested", kind="driver")
    assert not _sees(drivers, "approval.requested", kind="vehicle")


def test_unknown_events_reach_nobody() -> None:
    everyone = _admin(*Permission)
    assert not _sees(everyone, "something.new")
    assert not _sees(everyone, "")


def test_second_approvals_reach_whoever_may_decide_them() -> None:
    wallets = _admin(Permission.WALLET_ADJUST)
    payouts = _admin(Permission.WITHDRAWALS_REVIEW)
    settings = _admin(Permission.SYSTEM_SETTINGS_MANAGE)
    for event_type in ("second_approval.requested", "second_approval.decided"):
        assert _sees(wallets, event_type, kind="wallet_adjustment")
        assert not _sees(wallets, event_type, kind="withdrawal")
        assert _sees(payouts, event_type, kind="withdrawal")
        assert not _sees(payouts, event_type, kind="money_settings")
        assert _sees(settings, event_type, kind="money_settings")
        assert not _sees(settings, event_type, kind="wallet_adjustment")
    assert not _sees(_admin(*Permission), "second_approval.requested", kind="something")
    assert not _sees(_admin(Permission.SOS_REVIEW), "second_approval.requested", kind="withdrawal")
