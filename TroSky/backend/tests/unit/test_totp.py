"""Authenticator codes (RFC 6238), the secret's encryption, and recovery
codes: app.core.totp. Who must use two-step sign-in: app.services.mfa_service."""

from __future__ import annotations

import base64
from datetime import UTC, datetime, timedelta
from urllib.parse import parse_qs, urlparse

import pytest
from pydantic import SecretStr

from app.core import totp
from app.core.config import get_settings
from app.services.mfa_service import requires_mfa

# RFC 6238 appendix B: the SHA-1 secret is the ASCII "12345678901234567890".
RFC_SECRET = base64.b32encode(b"12345678901234567890").decode("ascii")


class TestCodes:
    @pytest.mark.parametrize(
        ("unix_time", "expected"),
        [
            (59, "94287082"),
            (1111111109, "07081804"),
            (1111111111, "14050471"),
            (1234567890, "89005924"),
            (2000000000, "69279037"),
            (20000000000, "65353130"),
        ],
    )
    def test_the_rfc_6238_test_vectors(self, unix_time: int, expected: str) -> None:
        step = totp.step_at(datetime.fromtimestamp(unix_time, tz=UTC))

        assert totp.code_at_step(RFC_SECRET, step, digits=8) == expected

    def test_six_digits_are_the_last_six_of_the_eight(self) -> None:
        step = totp.step_at(datetime.fromtimestamp(59, tz=UTC))

        assert totp.code_at_step(RFC_SECRET, step) == "287082"

    def test_a_step_either_side_is_accepted_two_are_not(self) -> None:
        secret = totp.new_secret()
        now = datetime(2026, 12, 22, 21, 0, 15, tzinfo=UTC)
        step = totp.step_at(now)

        for offset in (-1, 0, 1):
            code = totp.code_at_step(secret, step + offset)
            assert totp.matching_step(secret, code, now) == step + offset
        for offset in (-2, 2):
            assert totp.matching_step(secret, totp.code_at_step(secret, step + offset), now) is None

    def test_spaces_are_ignored_other_shapes_refused(self) -> None:
        secret = totp.new_secret()
        now = datetime.now(UTC)
        code = totp.code_at_step(secret, totp.step_at(now))

        assert totp.matching_step(secret, f"{code[:3]} {code[3:]}", now) is not None
        assert totp.matching_step(secret, code[:5], now) is None
        assert totp.matching_step(secret, "abcdef", now) is None

    def test_new_secrets_are_160_bits_and_differ(self) -> None:
        first, second = totp.new_secret(), totp.new_secret()

        assert len(first) == 32  # 20 bytes in base32, no padding
        assert first != second


class TestProvisioning:
    def test_the_address_an_authenticator_app_reads(self) -> None:
        uri = totp.provisioning_uri("JBSWY3DPEHPK3PXP", account="+233241234567", issuer="TroSky")

        parsed = urlparse(uri)
        query = parse_qs(parsed.query)
        assert (parsed.scheme, parsed.netloc) == ("otpauth", "totp")
        assert parsed.path == "/TroSky%3A%2B233241234567"
        assert query["secret"] == ["JBSWY3DPEHPK3PXP"]
        assert query["issuer"] == ["TroSky"]
        assert (query["digits"], query["period"]) == (["6"], ["30"])


class TestSecretAtRest:
    def test_stored_encrypted_and_read_back(self) -> None:
        secret = totp.new_secret()

        stored = totp.encrypt_secret(secret)

        assert secret not in stored
        assert totp.decrypt_secret(stored) == secret

    def test_unreadable_once_secret_key_changes(self) -> None:
        stored = totp.encrypt_secret(totp.new_secret())
        other = get_settings().model_copy(
            update={"SECRET_KEY": SecretStr("another-test-secret-key-0123456789abcdef")}
        )

        with pytest.raises(totp.SecretUnreadableError):
            totp.decrypt_secret(stored, other)


class TestRecoveryCodes:
    def test_ten_different_codes_easy_to_copy(self) -> None:
        codes = totp.new_recovery_codes()

        assert len(set(codes)) == 10
        for code in codes:
            assert len(code) == 9
            assert code[4] == "-"
            assert not set(code.replace("-", "")) & set("01ILO")

    def test_compared_without_case_spaces_or_dash(self) -> None:
        assert totp.hash_recovery_code("ABCD-EFGH") == totp.hash_recovery_code(" abcd efgh ")
        assert totp.hash_recovery_code("ABCD-EFGH") != totp.hash_recovery_code("ABCD-EFGJ")

    def test_told_apart_from_authenticator_codes(self) -> None:
        assert totp.looks_like_recovery_code("abcd-2345")
        assert totp.looks_like_recovery_code("2345-6789")  # all digits, still eight
        assert not totp.looks_like_recovery_code("123456")


class TestWhoMustUseIt:
    @pytest.mark.parametrize(
        ("roles", "required"),
        [
            ({"admin"}, True),
            ({"staff"}, True),
            ({"super_admin"}, True),
            ({"fleet_owner"}, True),
            ({"passenger"}, False),
            ({"driver"}, False),
            (set(), False),
        ],
    )
    def test_the_team_and_fleet_owners(self, roles: set[str], required: bool) -> None:
        assert requires_mfa(roles) is required


def test_a_step_is_thirty_seconds() -> None:
    moment = datetime(2026, 12, 22, 21, 0, 0, tzinfo=UTC)

    assert totp.step_at(moment + timedelta(seconds=29)) == totp.step_at(moment)
    assert totp.step_at(moment + timedelta(seconds=30)) == totp.step_at(moment) + 1
