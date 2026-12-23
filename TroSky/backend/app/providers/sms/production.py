"""Production SMS adapters.

``TwilioSmsProvider`` calls Twilio's stable, publicly documented REST API
(https://www.twilio.com/docs/sms/api) and is genuinely production-ready once
credentials are supplied — it makes no assumptions beyond that documented
contract.

``HubtelSmsProvider`` follows Hubtel's published SMS documentation. It has
not been tried against a live account yet.
"""

from __future__ import annotations

import httpx

from app.core.config import Settings
from app.core.exceptions import ProviderError
from app.core.logging import get_logger
from app.providers.sms.base import SmsSendResult
from app.utilities.phone import mask_phone_number

logger = get_logger(__name__)


class TwilioSmsProvider:
    """Twilio SMS adapter.

    # PRODUCTION CREDENTIALS REQUIRED
    Configure ``PAYMENTS_*``-style env vars is not applicable here — this
    reads ``SMS_API_KEY`` (Account SID), ``SMS_API_SECRET`` (Auth Token),
    and ``SMS_SENDER_ID`` (a Twilio-verified sending number) from settings.
    See https://www.twilio.com/docs/sms/api for the account setup, sender
    verification, and messaging-service configuration steps required before
    this adapter can send in production.
    """

    _API_BASE = "https://api.twilio.com/2010-04-01"

    def __init__(self, settings: Settings) -> None:
        self._account_sid = settings.SMS_API_KEY.get_secret_value()
        self._auth_token = settings.SMS_API_SECRET.get_secret_value()
        self._from_number = settings.SMS_SENDER_ID
        if not (self._account_sid and self._auth_token and self._from_number):
            raise ProviderError(
                "Twilio SMS provider selected but SMS_API_KEY / SMS_API_SECRET / "
                "SMS_SENDER_ID are not fully configured."
            )

    async def send_sms(self, to: str, message: str) -> SmsSendResult:
        url = f"{self._API_BASE}/Accounts/{self._account_sid}/Messages.json"
        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                response = await client.post(
                    url,
                    auth=(self._account_sid, self._auth_token),
                    data={"To": to, "From": self._from_number, "Body": message},
                )
        except httpx.HTTPError as exc:
            logger.error("twilio_sms_transport_error", error=str(exc))
            raise ProviderError("Failed to reach the SMS provider.") from exc

        if response.status_code >= 400:
            logger.warning(
                "twilio_sms_send_failed",
                status_code=response.status_code,
                to=mask_phone_number(to),
            )
            return SmsSendResult(
                success=False,
                provider_reference=None,
                error=f"Twilio returned HTTP {response.status_code}",
            )

        body = response.json()
        return SmsSendResult(success=True, provider_reference=body.get("sid"))


class HubtelSmsProvider:
    """Hubtel SMS adapter: the "simple messaging" request of Hubtel's docs
    (https://businessdocs-developers.hubtel.com/docs/simple-messaging).

    # PRODUCTION CREDENTIALS REQUIRED
    ``SMS_API_KEY`` is the client id and ``SMS_API_SECRET`` the client secret
    of the account's SMS API keys; ``SMS_SENDER_ID`` a sender name Hubtel has
    approved. ``SMS_BASE_URL`` replaces the host if the account is given
    another one. Send one real text before relying on it: it was written
    from the documentation, without an account to try it on.
    """

    _API_BASE = "https://sms.hubtel.com"

    def __init__(
        self, settings: Settings, *, transport: httpx.AsyncBaseTransport | None = None
    ) -> None:
        self._transport = transport
        self._base_url = (settings.SMS_BASE_URL or self._API_BASE).rstrip("/")
        self._client_id = settings.SMS_API_KEY.get_secret_value()
        self._client_secret = settings.SMS_API_SECRET.get_secret_value()
        self._sender = settings.SMS_SENDER_ID
        if not (self._client_id and self._client_secret and self._sender):
            raise ProviderError(
                "Hubtel SMS provider selected but SMS_API_KEY / SMS_API_SECRET / "
                "SMS_SENDER_ID are not fully configured."
            )

    async def send_sms(self, to: str, message: str) -> SmsSendResult:
        try:
            async with httpx.AsyncClient(timeout=10.0, transport=self._transport) as client:
                response = await client.post(
                    f"{self._base_url}/v1/messages/send",
                    auth=(self._client_id, self._client_secret),
                    # Hubtel's examples write numbers without the plus sign.
                    json={"From": self._sender, "To": to.lstrip("+"), "Content": message},
                )
        except httpx.HTTPError as exc:
            logger.error("hubtel_sms_transport_error", error=str(exc))
            raise ProviderError("Failed to reach the SMS provider.") from exc

        if response.status_code >= 400:
            return self._failed(f"Hubtel returned HTTP {response.status_code}")
        try:
            body = response.json()
        except ValueError:
            return self._failed("Hubtel's answer could not be read")
        # 0 is "request submitted successfully"; anything else was not sent.
        if not isinstance(body, dict) or body.get("status") != 0:
            status = body.get("status") if isinstance(body, dict) else None
            return self._failed(f"Hubtel answered with status {status}")
        return SmsSendResult(success=True, provider_reference=body.get("messageId"))

    @staticmethod
    def _failed(error: str) -> SmsSendResult:
        logger.warning("hubtel_sms_send_failed", error=error)
        return SmsSendResult(success=False, provider_reference=None, error=error)
