"""Money actions that need a second admin: wallet adjustments and payouts
from GH₵1,000, and any change to fees or the drivers' share
(``app.services.second_approval_service``)."""

from __future__ import annotations

import uuid
from decimal import Decimal

import pytest
from httpx import AsyncClient

from app.core.database import get_session_factory
from app.core.permissions import SystemRole
from app.models.identity import User, UserProfile
from app.models.payments import WalletReferenceType, WithdrawalStatus
from app.providers.payments.base import PaymentChannel
from app.services.wallet_service import WalletService
from app.services.withdrawal_service import WithdrawalService
from tests.api.test_admin_dashboard_api import _committed_user, _login
from tests.phones import international_phone

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


@pytest.fixture
async def admin(client: AsyncClient, seed_identity_data: None, require_redis: None):
    return await _login(client, await _committed_user(SystemRole.ADMIN))


@pytest.fixture
async def other_admin(client: AsyncClient, seed_identity_data: None, require_redis: None):
    return await _login(client, await _committed_user(SystemRole.ADMIN))


async def _holder(balance: str = "0.00") -> uuid.UUID:
    """A committed account with ``balance`` in its wallet."""
    async with get_session_factory()() as session:
        user = User(phone_number=international_phone(), password_hash="not-a-real-hash")
        user.profile = UserProfile(full_name="Kwesi Owusu", preferred_language="en")
        session.add(user)
        await session.flush()
        if Decimal(balance):
            await WalletService(session).credit(
                user.id,
                amount=Decimal(balance),
                reference_type=WalletReferenceType.WALLET_TOPUP,
                reference_id=None,
                description="Top-up",
            )
        await session.commit()
        return user.id


async def _balance(client: AsyncClient, admin: dict[str, str], user_id: uuid.UUID) -> Decimal:
    return Decimal(
        (await client.get(f"/api/v1/admin/wallets/{user_id}", headers=admin)).json()["balance"]
    )


async def _payout(user_id: uuid.UUID, amount: str) -> uuid.UUID:
    async with get_session_factory()() as session:
        withdrawal = await WithdrawalService(session).request_withdrawal(
            user_id,
            amount=Decimal(amount),
            channel=PaymentChannel.MTN_MOMO,
            destination_phone_number="0244000001",
        )
        await session.commit()
        return withdrawal.id


def _decide(approval_id: str, verb: str) -> str:
    return f"/api/v1/admin/second-approvals/{approval_id}/{verb}"


class TestWalletAdjustments:
    async def test_from_1000_it_waits_for_a_different_admin(
        self, client: AsyncClient, admin: dict[str, str], other_admin: dict[str, str]
    ) -> None:
        user = await _holder()
        url = f"/api/v1/admin/wallets/{user}/adjustments"
        body = {"direction": "credit", "amount": "1000.00", "reason": "Lost fares refund"}
        key = {"Idempotency-Key": str(uuid.uuid4())}

        asked = await client.post(url, headers={**admin, **key}, json=body)
        resent = await client.post(url, headers={**admin, **key}, json=body)
        balance_while_waiting = await _balance(client, admin, user)
        same_admin = await client.post(
            _decide(asked.json()["id"], "approve"), headers=admin, json={}
        )
        approved = await client.post(
            _decide(asked.json()["id"], "approve"), headers=other_admin, json={"note": "Checked"}
        )
        again = await client.post(
            _decide(asked.json()["id"], "approve"), headers=other_admin, json={}
        )

        assert asked.status_code == 202, asked.text
        assert asked.json()["status"] == "pending"
        assert asked.json()["kind"] == "wallet_adjustment"
        assert resent.json()["id"] == asked.json()["id"]
        assert balance_while_waiting == Decimal("0.00")
        assert same_admin.status_code == 403
        assert same_admin.json()["error"]["code"] == "SECOND_ADMIN_REQUIRED"
        assert approved.status_code == 200, approved.text
        assert approved.json()["status"] == "approved"
        assert approved.json()["decision_note"] == "Checked"
        assert approved.json()["result"]["transaction_id"]
        assert await _balance(client, admin, user) == Decimal("1000.00")
        assert again.json()["error"]["code"] == "SECOND_APPROVAL_DECIDED"

    async def test_below_1000_it_is_done_at_once(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        user = await _holder()
        done = await client.post(
            f"/api/v1/admin/wallets/{user}/adjustments",
            headers=admin,
            json={"direction": "credit", "amount": "999.99", "reason": "Lost fares refund"},
        )
        assert done.status_code == 201, done.text
        assert done.json()["balance"] == "999.99"

    async def test_a_debit_larger_than_the_balance_is_refused_at_once(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        user = await _holder("500.00")
        refused = await client.post(
            f"/api/v1/admin/wallets/{user}/adjustments",
            headers=admin,
            json={"direction": "debit", "amount": "1200.00", "reason": "Recover fraud"},
        )
        assert refused.status_code == 402, refused.text

    async def test_the_asker_cancels_another_admin_rejects(
        self, client: AsyncClient, admin: dict[str, str], other_admin: dict[str, str]
    ) -> None:
        user = await _holder()
        url = f"/api/v1/admin/wallets/{user}/adjustments"
        body = {"direction": "credit", "amount": "2000.00", "reason": "Goodwill payment"}
        first = (await client.post(url, headers=admin, json=body)).json()
        second = (await client.post(url, headers=admin, json=body)).json()

        cancelled = await client.post(_decide(first["id"], "reject"), headers=admin, json={})
        rejected = await client.post(
            _decide(second["id"], "reject"), headers=other_admin, json={"note": "No case number"}
        )

        assert cancelled.json()["status"] == "cancelled"
        assert rejected.json()["status"] == "rejected"
        assert rejected.json()["decision_note"] == "No case number"
        assert await _balance(client, admin, user) == Decimal("0.00")

    async def test_nobody_approves_money_into_their_own_wallet(
        self, client: AsyncClient, admin: dict[str, str], other_admin: dict[str, str]
    ) -> None:
        other_id = (await client.get("/api/v1/users/me", headers=other_admin)).json()["id"]
        asked = await client.post(
            f"/api/v1/admin/wallets/{other_id}/adjustments",
            headers=admin,
            json={"direction": "credit", "amount": "5000.00", "reason": "Bonus for the team"},
        )
        approved = await client.post(
            _decide(asked.json()["id"], "approve"), headers=other_admin, json={}
        )

        assert asked.status_code == 202, asked.text
        assert approved.status_code == 403
        assert approved.json()["error"]["code"] == "OWN_WALLET"


class TestPayouts:
    async def test_from_1000_two_admins_approve(
        self, client: AsyncClient, admin: dict[str, str], other_admin: dict[str, str]
    ) -> None:
        user = await _holder("1500.00")
        withdrawal_id = await _payout(user, "1200.00")
        url = f"/api/v1/admin/withdrawals/{withdrawal_id}/approve"

        first = await client.post(url, headers=admin, json={"notes": "Number checked"})
        twice = await client.post(url, headers=admin, json={})
        balance_while_waiting = await _balance(client, admin, user)
        second = await client.post(url, headers=other_admin, json={})
        listed = await client.get(
            "/api/v1/admin/second-approvals",
            headers=other_admin,
            params={"kind": "withdrawal", "status": "approved"},
        )

        assert first.status_code == 202, first.text
        assert first.json()["withdrawal_id"] == str(withdrawal_id)
        assert first.json()["amount"] == "1200.00"
        assert twice.status_code == 403
        assert twice.json()["error"]["code"] == "SECOND_ADMIN_REQUIRED"
        assert balance_while_waiting == Decimal("1500.00")
        assert second.status_code == 200, second.text
        assert second.json()["status"] == WithdrawalStatus.APPROVED.value
        assert await _balance(client, admin, user) == Decimal("300.00")
        assert first.json()["id"] in [item["id"] for item in listed.json()["items"]]

    async def test_rejecting_the_payout_cancels_what_it_waited_for(
        self, client: AsyncClient, admin: dict[str, str], other_admin: dict[str, str]
    ) -> None:
        user = await _holder("1500.00")
        withdrawal_id = await _payout(user, "1000.00")
        first = await client.post(
            f"/api/v1/admin/withdrawals/{withdrawal_id}/approve", headers=admin, json={}
        )

        rejected = await client.post(
            f"/api/v1/admin/withdrawals/{withdrawal_id}/reject", headers=other_admin, json={}
        )
        waited = await client.get(
            f"/api/v1/admin/second-approvals/{first.json()['id']}", headers=admin
        )

        assert rejected.json()["status"] == WithdrawalStatus.REJECTED.value
        assert waited.json()["status"] == "cancelled"
        assert await _balance(client, admin, user) == Decimal("1500.00")

    async def test_a_small_payout_still_takes_one_admin(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        user = await _holder("100.00")
        withdrawal_id = await _payout(user, "50.00")
        approved = await client.post(
            f"/api/v1/admin/withdrawals/{withdrawal_id}/approve", headers=admin, json={}
        )
        assert approved.status_code == 200, approved.text
        assert approved.json()["status"] == WithdrawalStatus.APPROVED.value


class TestMoneySettings:
    async def test_nothing_in_the_change_is_saved_until_approved(
        self, client: AsyncClient, admin: dict[str, str], other_admin: dict[str, str]
    ) -> None:
        def value(settings: list[dict[str, object]], key: str) -> object:
            return next(s for s in settings if s["key"] == key)["value"]

        try:
            asked = await client.patch(
                "/api/v1/admin/settings",
                headers=admin,
                json={"driver_earnings_share_percent": "82.5", "reservation_hold_seconds": 700},
            )
            waiting = (await client.get("/api/v1/admin/settings", headers=admin)).json()
            approved = await client.post(
                _decide(asked.json()["id"], "approve"), headers=other_admin, json={}
            )
            after = (await client.get("/api/v1/admin/settings", headers=admin)).json()
        finally:
            reset = await client.patch(
                "/api/v1/admin/settings",
                headers=admin,
                json={"driver_earnings_share_percent": None, "reservation_hold_seconds": None},
            )
            await client.post(_decide(reset.json()["id"], "approve"), headers=other_admin, json={})

        assert asked.status_code == 202, asked.text
        assert asked.json()["payload"]["changes"]["driver_earnings_share_percent"] == "82.5"
        assert value(waiting, "reservation_hold_seconds") != 700
        assert approved.status_code == 200, approved.text
        assert Decimal(str(value(after, "driver_earnings_share_percent"))) == Decimal("82.5")
        assert value(after, "reservation_hold_seconds") == 700

    async def test_an_invalid_change_is_refused_before_anyone_is_asked(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        refused = await client.patch(
            "/api/v1/admin/settings", headers=admin, json={"platform_fee_percent": "150"}
        )
        assert refused.status_code == 422, refused.text


class TestWhoSeesThem:
    async def test_only_kinds_the_admin_may_decide(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        user = await _holder()
        asked = await client.post(
            f"/api/v1/admin/wallets/{user}/adjustments",
            headers=admin,
            json={"direction": "credit", "amount": "1000.00", "reason": "Lost fares refund"},
        )
        staff = await _login(client, await _committed_user(SystemRole.STAFF))
        passenger = await _login(client, await _committed_user(SystemRole.PASSENGER))

        staff_list = await client.get("/api/v1/admin/second-approvals", headers=staff)
        staff_one = await client.get(
            f"/api/v1/admin/second-approvals/{asked.json()['id']}", headers=staff
        )
        staff_approve = await client.post(
            _decide(asked.json()["id"], "approve"), headers=staff, json={}
        )
        passenger_list = await client.get("/api/v1/admin/second-approvals", headers=passenger)

        assert staff_list.status_code == 200
        assert staff_list.json()["items"] == []
        assert staff_one.status_code == 404
        assert staff_approve.status_code == 404
        assert passenger_list.status_code == 403
