"""Ghana Card numbers: what is accepted, and what is hidden. And how photos
are deleted when storage won't cooperate."""

from __future__ import annotations

import uuid

import pytest

from app.core.audit import _columns
from app.core.exceptions import ProviderError
from app.models.identity import GhanaCardVerification, UserProfile
from app.providers.storage.sandbox import SandboxStorageProvider
from app.services.ghana_card_service import delete_photos
from app.utilities.ghana_card import mask_card_number, parse_card_number


class TestNumbers:
    @pytest.mark.parametrize("raw", ["GHA-123456789-0", "gha-123456789-0", "  GHA-123456789-0\n"])
    def test_one_as_printed_is_accepted(self, raw: str) -> None:
        assert parse_card_number(raw) == "GHA-123456789-0"

    @pytest.mark.parametrize(
        "raw",
        [
            "",
            "123456789",
            "GHA-12345678-0",
            "GHA-1234567890-0",
            "GHA-123456789-01",
            "GHA 123456789 0",
            "NGA-123456789-0",
            "GHA-\u0661\u0662\u0663\u0664\u0665\u0666\u0667\u0668\u0669-\u0660",  # Arabic digits
            "GHA-123456789-0; DROP TABLE users",
        ],
    )
    def test_anything_else_is_not(self, raw: str) -> None:
        assert parse_card_number(raw) is None

    def test_only_the_last_digits_show(self) -> None:
        assert mask_card_number("GHA-123456789-0") == "GHA-•••••6789-0"

    def test_no_number_stays_no_number(self) -> None:
        assert mask_card_number(None) is None

    def test_a_number_in_another_form_is_hidden_whole(self) -> None:
        assert mask_card_number("C0012345678") == "•••••"


@pytest.mark.parametrize("model", [GhanaCardVerification, UserProfile])
def test_the_audit_trail_never_copies_a_card_number(model: type) -> None:
    assert not {"card_number", "ghana_card_number"} & set(_columns(model()))


class _RefusesSelfies(SandboxStorageProvider):
    async def delete_object(self, key: str) -> None:
        if "selfie" in key:
            raise ProviderError("Failed to delete the stored file.")
        await super().delete_object(key)


def _request() -> GhanaCardVerification:
    return GhanaCardVerification(
        id=uuid.uuid4(),
        card_front_key="identity/x/card-front.jpg",
        selfie_key="identity/x/selfie.jpg",
    )


class TestDeletingPhotos:
    async def test_both_go(self) -> None:
        request = _request()
        assert await delete_photos(request, SandboxStorageProvider()) is True
        assert (request.card_front_key, request.selfie_key) == (None, None)

    async def test_one_storage_refuses_is_remembered(self) -> None:
        request = _request()
        assert await delete_photos(request, _RefusesSelfies()) is False
        assert request.card_front_key is None
        assert request.selfie_key == "identity/x/selfie.jpg"
        # And found again on the next try.
        assert await delete_photos(request, SandboxStorageProvider()) is True
