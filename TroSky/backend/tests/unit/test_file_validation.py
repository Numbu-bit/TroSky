"""Unit tests for upload validation (size/MIME/extension allowlists, contents)."""

from __future__ import annotations

import pytest

from app.core.config import Settings
from app.core.exceptions import FileValidationError
from app.providers.storage.malware_scan import NoOpMalwareScanner
from app.providers.storage.sandbox import SandboxStorageProvider
from app.services.document_service import store_uploaded_document
from app.utilities.file_validation import check_contents, validate_upload


def _settings(**overrides: object) -> Settings:
    base = {
        "SECRET_KEY": "a" * 40,
        "PAYMENTS_WEBHOOK_SIGNING_SECRET": "b" * 40,
        "TICKET_QR_SIGNING_SECRET": "c" * 40,
        "DATABASE_URL": "postgresql+asyncpg://u:p@localhost:5432/db",
        "DATABASE_URL_SYNC": "postgresql+psycopg://u:p@localhost:5432/db",
    }
    base.update(overrides)
    return Settings(**base)  # type: ignore[arg-type]


class TestValidateUpload:
    def test_accepts_a_valid_jpeg(self) -> None:
        validate_upload(
            filename="license.jpg",
            content_type="image/jpeg",
            size_bytes=1024,
            settings=_settings(),
        )

    def test_accepts_a_valid_pdf(self) -> None:
        validate_upload(
            filename="insurance.pdf",
            content_type="application/pdf",
            size_bytes=2048,
            settings=_settings(),
        )

    def test_rejects_empty_file(self) -> None:
        with pytest.raises(FileValidationError, match="empty"):
            validate_upload(
                filename="license.jpg",
                content_type="image/jpeg",
                size_bytes=0,
                settings=_settings(),
            )

    def test_rejects_oversized_file(self) -> None:
        settings = _settings(MAX_UPLOAD_SIZE_BYTES=1000)
        with pytest.raises(FileValidationError, match="exceeds the maximum"):
            validate_upload(
                filename="license.jpg",
                content_type="image/jpeg",
                size_bytes=1001,
                settings=settings,
            )

    def test_rejects_disallowed_mime_type(self) -> None:
        with pytest.raises(FileValidationError, match="not allowed"):
            validate_upload(
                filename="script.exe",
                content_type="application/x-msdownload",
                size_bytes=1024,
                settings=_settings(),
            )

    def test_rejects_extension_mismatched_with_declared_type(self) -> None:
        # A .png filename but declaring image/jpeg — extension/type must agree.
        with pytest.raises(FileValidationError, match="does not match"):
            validate_upload(
                filename="license.png",
                content_type="image/jpeg",
                size_bytes=1024,
                settings=_settings(),
            )

    def test_rejects_missing_extension(self) -> None:
        with pytest.raises(FileValidationError, match="does not match"):
            validate_upload(
                filename="license",
                content_type="image/jpeg",
                size_bytes=1024,
                settings=_settings(),
            )


class TestCheckContents:
    """The declared type comes from the client, so the first bytes must agree."""

    @pytest.mark.parametrize(
        ("content_type", "data"),
        [
            ("image/jpeg", b"\xff\xd8\xff\xe0" + b"\x00" * 16),
            ("image/png", b"\x89PNG\r\n\x1a\n" + b"\x00" * 16),
            ("application/pdf", b"%PDF-1.7\n"),
        ],
    )
    def test_accepts_a_file_that_starts_like_its_type(self, content_type: str, data: bytes) -> None:
        check_contents(data=data, content_type=content_type)

    @pytest.mark.parametrize(
        ("content_type", "data"),
        [
            ("image/png", b"<html><script>alert(1)</script></html>"),
            ("image/jpeg", b"\x89PNG\r\n\x1a\n" + b"\x00" * 16),
            ("application/pdf", b"MZ\x90\x00"),
            ("image/jpeg", b""),
        ],
    )
    def test_rejects_a_file_that_does_not(self, content_type: str, data: bytes) -> None:
        with pytest.raises(FileValidationError, match="don't match its type"):
            check_contents(data=data, content_type=content_type)

    def test_rejects_a_type_it_cannot_check(self) -> None:
        with pytest.raises(FileValidationError, match="don't match its type"):
            check_contents(data=b"GIF89a", content_type="image/gif")


class TestEveryUploadIsChecked:
    """Drivers, fleets, incident photos and avatars all store through here."""

    @pytest.fixture(autouse=True)
    def _clear_storage(self):  # type: ignore[no-untyped-def]
        SandboxStorageProvider.clear()
        yield
        SandboxStorageProvider.clear()

    async def _store(self, data: bytes) -> object:
        return await store_uploaded_document(
            storage=SandboxStorageProvider(),
            scanner=NoOpMalwareScanner(),
            settings=_settings(),
            key_prefix="documents/test",
            filename="licence.jpg",
            content_type="image/jpeg",
            data=data,
        )

    async def test_a_disguised_file_is_not_stored(self) -> None:
        with pytest.raises(FileValidationError, match="don't match its type"):
            await self._store(b"<html><script>alert(1)</script></html>")
        assert SandboxStorageProvider._objects == {}

    async def test_a_real_jpeg_is_stored(self) -> None:
        await self._store(b"\xff\xd8\xff\xe0" + b"\x00" * 16)
        assert len(SandboxStorageProvider._objects) == 1
