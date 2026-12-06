"""Upload validation: file size, MIME type, extension, and contents.

Applied before any bytes are written to object storage. The declared
content type and the filename's extension come from the client, so
``check_contents`` also looks at the file's first bytes: a file sent as a
JPEG must start like a JPEG. None of this replaces the malware scan that
also runs before persistence (see ``app.services.document_service``).
"""

from __future__ import annotations

from app.core.config import Settings
from app.core.exceptions import FileValidationError

_MIME_TO_EXTENSIONS: dict[str, set[str]] = {
    "image/jpeg": {"jpg", "jpeg"},
    "image/png": {"png"},
    "application/pdf": {"pdf"},
}

# How each allowed type's file starts (its "magic number").
_MIME_TO_SIGNATURE: dict[str, bytes] = {
    "image/jpeg": b"\xff\xd8\xff",
    "image/png": b"\x89PNG\r\n\x1a\n",
    "application/pdf": b"%PDF-",
}


def validate_upload(
    *, filename: str, content_type: str, size_bytes: int, settings: Settings
) -> None:
    if size_bytes <= 0:
        raise FileValidationError("The uploaded file is empty.")

    if size_bytes > settings.MAX_UPLOAD_SIZE_BYTES:
        raise FileValidationError(
            f"The uploaded file exceeds the maximum allowed size of "
            f"{settings.MAX_UPLOAD_SIZE_BYTES} bytes.",
            details={"max_bytes": settings.MAX_UPLOAD_SIZE_BYTES, "actual_bytes": size_bytes},
        )

    allowed_mime_types = set(settings.allowed_upload_mime_types)
    if content_type not in allowed_mime_types:
        raise FileValidationError(
            f"File type '{content_type}' is not allowed.",
            details={"allowed_types": sorted(allowed_mime_types)},
        )

    extension = filename.rsplit(".", 1)[-1].lower() if "." in filename else ""
    allowed_extensions = _MIME_TO_EXTENSIONS.get(content_type, set())
    if not extension or extension not in allowed_extensions:
        raise FileValidationError(
            f"File extension for '{filename}' does not match its declared type.",
            details={"expected_extensions": sorted(allowed_extensions)},
        )


def check_contents(*, data: bytes, content_type: str) -> None:
    """Refuse a file whose first bytes don't match its declared type.

    The type comes from the client, so without this a page or a script
    could be stored as an "image". A type with no known signature is
    refused too, rather than taken on trust.
    """
    signature = _MIME_TO_SIGNATURE.get(content_type)
    if signature is None or not data.startswith(signature):
        raise FileValidationError(
            "The file's contents don't match its type. Upload a real JPEG, PNG or PDF.",
            details={"declared_type": content_type},
        )
