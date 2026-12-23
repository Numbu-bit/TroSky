"""Two-step sign-in over HTTP: setting up an authenticator app, the second
step of signing in, recovery codes, step-up before money and role actions,
enforcement for the team, and an admin's reset.

Accounts are committed, like the app's own. The tests make codes from the
secret the API hands out (app.core.totp). An authenticator code is good for
one step either side of now and never twice, so ``_code`` moves the last
used step back before making one; the replay test doesn't.
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta

import pytest
from httpx import AsyncClient
from sqlalchemy import func, select, update

from app.core import totp
from app.core.config import get_settings
from app.core.database import get_session_factory
from app.core.permissions import SystemRole
from app.models.identity import User, UserSession
from app.models.mfa import MfaChallenge, MfaRecoveryCode, UserTotp
from app.providers.sms.sandbox import SandboxSmsProvider
from tests.api.test_admin_dashboard_api import PASSWORD, _committed_user, _login
from tests.api.test_second_approval_api import _holder

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


async def _user_id(phone: str) -> uuid.UUID:
    async with get_session_factory()() as session:
        found = await session.scalar(select(User.id).where(User.phone_number == phone))
    assert found is not None
    return found


async def _sign_in(client: AsyncClient, phone: str):
    return await client.post("/api/v1/auth/login", json={"identifier": phone, "password": PASSWORD})


async def _code(user_id: uuid.UUID, secret: str) -> str:
    """A code the server will take now: the last used step is moved back
    first, so tests needn't wait 30 seconds between codes."""
    now_step = totp.step_at(datetime.now(UTC))
    async with get_session_factory()() as session, session.begin():
        await session.execute(
            update(UserTotp)
            .where(UserTotp.user_id == user_id, UserTotp.last_used_step.is_not(None))
            .values(last_used_step=now_step - 2)
        )
    return totp.code_at_step(secret, now_step)


async def _turn_on(client: AsyncClient, headers: dict[str, str]) -> tuple[str, list[str]]:
    """Set up and confirm an authenticator app: its secret and the
    recovery codes."""
    setup = await client.post("/api/v1/auth/mfa/totp/setup", headers=headers)
    assert setup.status_code == 200, setup.text
    secret = setup.json()["secret"]
    confirmed = await client.post(
        "/api/v1/auth/mfa/totp/confirm",
        headers=headers,
        json={"code": totp.code_at_step(secret, totp.step_at(datetime.now(UTC)))},
    )
    assert confirmed.status_code == 200, confirmed.text
    return secret, confirmed.json()["recovery_codes"]


async def _challenge(client: AsyncClient, phone: str) -> str:
    response = await _sign_in(client, phone)
    assert response.status_code == 403, response.text
    error = response.json()["error"]
    assert error["code"] == "MFA_REQUIRED"
    return str(error["details"]["mfa_token"])


@pytest.fixture
async def ready(seed_identity_data: None, require_redis: None) -> None:
    return None


class TestSettingUpAndSigningIn:
    async def test_set_up_then_sign_in_with_the_second_step(
        self, client: AsyncClient, ready: None
    ) -> None:
        phone = await _committed_user(SystemRole.ADMIN)
        headers = await _login(client, phone)
        before = (await client.get("/api/v1/auth/mfa", headers=headers)).json()
        assert (before["enabled"], before["required"], before["enforced"]) == (False, True, False)

        setup = await client.post("/api/v1/auth/mfa/totp/setup", headers=headers)
        secret = setup.json()["secret"]
        assert setup.json()["otpauth_uri"].startswith("otpauth://totp/TroSky%3A")
        wrong = await client.post(
            "/api/v1/auth/mfa/totp/confirm", headers=headers, json={"code": "000000"}
        )
        confirmed = await client.post(
            "/api/v1/auth/mfa/totp/confirm",
            headers=headers,
            json={"code": totp.code_at_step(secret, totp.step_at(datetime.now(UTC)))},
        )

        assert wrong.status_code == 400
        assert wrong.json()["error"]["code"] == "MFA_CODE_INVALID"
        assert confirmed.status_code == 200, confirmed.text
        assert len(set(confirmed.json()["recovery_codes"])) == 10
        after = (await client.get("/api/v1/auth/mfa", headers=headers)).json()
        assert (after["enabled"], after["recovery_codes_left"]) == (True, 10)
        assert after["verified_until"] is not None

        mfa_token = await _challenge(client, phone)
        signed_in = await client.post(
            "/api/v1/auth/login/mfa",
            json={"mfa_token": mfa_token, "code": await _code(await _user_id(phone), secret)},
        )
        assert signed_in.status_code == 200, signed_in.text
        new_headers = {"Authorization": f"Bearer {signed_in.json()['access_token']}"}
        fresh = (await client.get("/api/v1/auth/mfa", headers=new_headers)).json()
        assert fresh["verified_until"] is not None
        again = await client.post("/api/v1/auth/mfa/totp/setup", headers=new_headers)
        assert again.json()["error"]["code"] == "MFA_ALREADY_ON"

    async def test_the_same_code_works_only_once(self, client: AsyncClient, ready: None) -> None:
        phone = await _committed_user(SystemRole.ADMIN)
        secret, _ = await _turn_on(client, await _login(client, phone))
        code = await _code(await _user_id(phone), secret)

        first = await client.post(
            "/api/v1/auth/login/mfa",
            json={"mfa_token": await _challenge(client, phone), "code": code},
        )
        replayed = await client.post(
            "/api/v1/auth/login/mfa",
            json={"mfa_token": await _challenge(client, phone), "code": code},
        )

        assert first.status_code == 200, first.text
        assert replayed.status_code == 400
        assert replayed.json()["error"]["code"] == "MFA_CODE_INVALID"

    async def test_a_recovery_code_works_once(self, client: AsyncClient, ready: None) -> None:
        phone = await _committed_user(SystemRole.PASSENGER)
        headers = await _login(client, phone)
        _, codes = await _turn_on(client, headers)

        first = await client.post(
            "/api/v1/auth/login/mfa",
            json={"mfa_token": await _challenge(client, phone), "code": codes[0].lower()},
        )
        again = await client.post(
            "/api/v1/auth/login/mfa",
            json={"mfa_token": await _challenge(client, phone), "code": codes[0]},
        )

        assert first.status_code == 200, first.text
        assert again.status_code == 400
        left = (await client.get("/api/v1/auth/mfa", headers=headers)).json()
        assert left["recovery_codes_left"] == 9

    async def test_wrong_codes_use_up_the_sign_in_and_lock_the_account_here(
        self, client: AsyncClient, ready: None
    ) -> None:
        phone = await _committed_user(SystemRole.ADMIN)
        secret, _ = await _turn_on(client, await _login(client, phone))
        mfa_token = await _challenge(client, phone)

        answers = [
            await client.post(
                "/api/v1/auth/login/mfa", json={"mfa_token": mfa_token, "code": "000000"}
            )
            for _ in range(get_settings().MFA_CHALLENGE_MAX_ATTEMPTS)
        ]
        right_too_late = await client.post(
            "/api/v1/auth/login/mfa",
            json={"mfa_token": mfa_token, "code": await _code(await _user_id(phone), secret)},
        )

        assert [a.status_code for a in answers] == [400] * len(answers)
        assert answers[-1].json()["error"]["details"]["attempts_left"] == 0
        # Five wrong codes from here count as five wrong passwords.
        assert right_too_late.status_code == 423
        assert right_too_late.json()["error"]["code"] == "ACCOUNT_LOCKED"

    async def test_an_old_sign_in_must_start_again(self, client: AsyncClient, ready: None) -> None:
        phone = await _committed_user(SystemRole.ADMIN)
        secret, _ = await _turn_on(client, await _login(client, phone))
        mfa_token = await _challenge(client, phone)
        async with get_session_factory()() as session, session.begin():
            await session.execute(
                update(MfaChallenge)
                .where(MfaChallenge.user_id == await _user_id(phone))
                .values(expires_at=datetime.now(UTC) - timedelta(seconds=1))
            )

        response = await client.post(
            "/api/v1/auth/login/mfa",
            json={"mfa_token": mfa_token, "code": await _code(await _user_id(phone), secret)},
        )

        assert response.status_code == 401
        assert response.json()["error"]["code"] == "MFA_CHALLENGE_EXPIRED"

    async def test_signing_in_with_a_code_by_sms_also_needs_the_app(
        self, client: AsyncClient, ready: None
    ) -> None:
        phone = await _committed_user(SystemRole.ADMIN)
        await _turn_on(client, await _login(client, phone))
        SandboxSmsProvider.clear()

        requested = await client.post(
            "/api/v1/auth/resend-otp", json={"target": phone, "purpose": "login"}
        )
        message = SandboxSmsProvider.get_last_message(phone)
        assert requested.status_code == 200, requested.text
        assert message is not None
        code = message.split("is ")[1].split(".")[0].strip()
        response = await client.post("/api/v1/auth/otp-login", json={"target": phone, "code": code})

        assert response.status_code == 403, response.text
        assert response.json()["error"]["code"] == "MFA_REQUIRED"
        assert "access_token" not in response.text

    async def test_the_owner_of_a_number_is_not_locked_out_by_who_signed_up_with_it(
        self, client: AsyncClient, ready: None
    ) -> None:
        phone = await _committed_user(SystemRole.PASSENGER)  # never confirmed by a code
        await _turn_on(client, await _login(client, phone))
        SandboxSmsProvider.clear()

        await client.post("/api/v1/auth/resend-otp", json={"target": phone, "purpose": "login"})
        message = SandboxSmsProvider.get_last_message(phone)
        assert message is not None
        code = message.split("is ")[1].split(".")[0].strip()
        response = await client.post("/api/v1/auth/otp-login", json={"target": phone, "code": code})

        assert response.status_code == 200, response.text
        assert (await _sign_in(client, phone)).status_code == 401  # the old password is gone

    async def test_switching_it_off_needs_a_current_code(
        self, client: AsyncClient, ready: None
    ) -> None:
        phone = await _committed_user(SystemRole.PASSENGER)
        headers = await _login(client, phone)
        secret, _ = await _turn_on(client, headers)

        wrong = await client.post(
            "/api/v1/auth/mfa/disable", headers=headers, json={"code": "000000"}
        )
        off = await client.post(
            "/api/v1/auth/mfa/disable",
            headers=headers,
            json={"code": await _code(await _user_id(phone), secret)},
        )

        assert wrong.status_code == 400
        assert off.status_code == 204, off.text
        assert (await _sign_in(client, phone)).status_code == 200


class TestAccountDeletion:
    async def test_deleting_the_account_removes_the_secret_and_codes(
        self, client: AsyncClient, ready: None
    ) -> None:
        phone = await _committed_user(SystemRole.PASSENGER)
        headers = await _login(client, phone)
        await _turn_on(client, headers)
        user_id = await _user_id(phone)
        await _challenge(client, phone)

        deleted = await client.request(
            "DELETE", "/api/v1/users/me", headers=headers, json={"password": PASSWORD}
        )

        assert deleted.status_code == 200, deleted.text
        async with get_session_factory()() as session:
            for model in (UserTotp, MfaRecoveryCode, MfaChallenge):
                left = await session.scalar(
                    select(func.count()).select_from(model).where(model.user_id == user_id)
                )
                assert left == 0, model.__name__


class TestStepUp:
    async def test_money_actions_ask_for_a_fresh_code(
        self, client: AsyncClient, ready: None
    ) -> None:
        phone = await _committed_user(SystemRole.ADMIN)
        headers = await _login(client, phone)
        secret, _ = await _turn_on(client, headers)
        admin_id = await _user_id(phone)
        async with get_session_factory()() as session, session.begin():
            await session.execute(
                update(UserSession)
                .where(UserSession.user_id == admin_id)
                .values(mfa_verified_at=datetime.now(UTC) - timedelta(minutes=20))
            )
        url = f"/api/v1/admin/wallets/{await _holder()}/adjustments"
        body = {"direction": "credit", "amount": "10.00", "reason": "Lost fare refund"}

        refused = await client.post(
            url, headers={**headers, "Idempotency-Key": str(uuid.uuid4())}, json=body
        )
        held_pay = await client.post(
            f"/api/v1/admin/held-earnings/{uuid.uuid4()}/release", headers=headers, json={}
        )
        stepped_up = await client.post(
            "/api/v1/auth/mfa/step-up",
            headers=headers,
            json={"code": await _code(admin_id, secret)},
        )
        done = await client.post(
            url, headers={**headers, "Idempotency-Key": str(uuid.uuid4())}, json=body
        )

        assert refused.status_code == 403
        assert refused.json()["error"]["code"] == "STEP_UP_REQUIRED"
        assert held_pay.json()["error"]["code"] == "STEP_UP_REQUIRED"
        assert stepped_up.status_code == 200, stepped_up.text
        assert done.status_code == 201, done.text

    async def test_step_up_needs_two_step_sign_in_on(
        self, client: AsyncClient, ready: None
    ) -> None:
        headers = await _login(client, await _committed_user(SystemRole.ADMIN))

        response = await client.post(
            "/api/v1/auth/mfa/step-up", headers=headers, json={"code": "123456"}
        )

        assert response.status_code == 409
        assert response.json()["error"]["code"] == "MFA_NOT_ON"


class TestEnforced:
    async def test_the_team_sets_it_up_before_anything_else(
        self, client: AsyncClient, ready: None, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.setattr(get_settings(), "MFA_ENFORCED", True)
        admin = await _login(client, await _committed_user(SystemRole.ADMIN))
        passenger = await _login(client, await _committed_user(SystemRole.PASSENGER))

        blocked = await client.get("/api/v1/admin/admins", headers=admin)
        who = await client.get("/api/v1/admin/me", headers=admin)
        status_ = await client.get("/api/v1/auth/mfa", headers=admin)
        passenger_fine = await client.get("/api/v1/notifications", headers=passenger)

        assert blocked.status_code == 403
        assert blocked.json()["error"]["code"] == "MFA_SETUP_REQUIRED"
        assert who.status_code == 200
        assert (status_.json()["required"], status_.json()["enforced"]) == (True, True)
        assert passenger_fine.status_code == 200

        await _turn_on(client, admin)
        assert (await client.get("/api/v1/admin/admins", headers=admin)).status_code == 200

    async def test_cannot_switch_it_off_while_enforced(
        self, client: AsyncClient, ready: None, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        phone = await _committed_user(SystemRole.ADMIN)
        headers = await _login(client, phone)
        secret, _ = await _turn_on(client, headers)
        monkeypatch.setattr(get_settings(), "MFA_ENFORCED", True)

        response = await client.post(
            "/api/v1/auth/mfa/disable",
            headers=headers,
            json={"code": await _code(await _user_id(phone), secret)},
        )

        assert response.status_code == 409
        assert response.json()["error"]["code"] == "MFA_REQUIRED_FOR_ROLE"


class TestAdminReset:
    async def test_an_admin_resets_a_lost_phone(self, client: AsyncClient, ready: None) -> None:
        admin = await _login(client, await _committed_user(SystemRole.ADMIN))
        phone = await _committed_user(SystemRole.PASSENGER)
        their_headers = await _login(client, phone)
        await _turn_on(client, their_headers)
        detail = f"/api/v1/admin/users/{await _user_id(phone)}"
        before = (await client.get(detail, headers=admin)).json()["two_step_sign_in"]

        reset = await client.post(f"{detail}/mfa/reset", headers=admin)

        assert reset.status_code == 204, reset.text
        assert before is True
        assert (await client.get(detail, headers=admin)).json()["two_step_sign_in"] is False
        assert (await client.get("/api/v1/auth/mfa", headers=their_headers)).status_code == 401
        assert (await _sign_in(client, phone)).status_code == 200
        again = await client.post(f"{detail}/mfa/reset", headers=admin)
        assert again.json()["error"]["code"] == "MFA_NOT_ON"

    async def test_not_your_own_nor_someone_above_you(
        self, client: AsyncClient, ready: None
    ) -> None:
        phone = await _committed_user(SystemRole.ADMIN)
        admin = await _login(client, phone)
        boss_phone = await _committed_user(SystemRole.SUPER_ADMIN)
        await _turn_on(client, await _login(client, boss_phone))

        own = await client.post(
            f"/api/v1/admin/users/{await _user_id(phone)}/mfa/reset", headers=admin
        )
        boss = await client.post(
            f"/api/v1/admin/users/{await _user_id(boss_phone)}/mfa/reset", headers=admin
        )

        assert own.status_code == 403
        assert own.json()["error"]["code"] == "OWN_MFA_RESET"
        assert boss.status_code == 403
        assert boss.json()["error"]["code"] == "MFA_RESET_REFUSED"
