"""LiveKit: the call's sound goes phone -> LiveKit -> phone over WebRTC.

Works the same with LiveKit Cloud and with a LiveKit server of our own; only
the address and keys differ. A person is let into a room by a token signed
with the API secret (https://docs.livekit.io/home/get-started/authentication/),
so no request to LiveKit is needed to start a call. Going through LiveKit also
keeps the two phones' network addresses from each other.
"""

from __future__ import annotations

import time
from typing import Any

import httpx
import jwt

from app.core.config import Settings
from app.core.exceptions import ProviderError

_TIMEOUT_SECONDS = 5.0


class LiveKitCallsProvider:
    def __init__(self, settings: Settings) -> None:
        self._url = settings.LIVEKIT_URL.rstrip("/")
        self._key = settings.LIVEKIT_API_KEY
        self._secret = settings.LIVEKIT_API_SECRET.get_secret_value()

    @property
    def url(self) -> str:
        return self._url

    def _token(self, *, ttl_seconds: int, **claims: Any) -> str:
        now = int(time.time())
        # A minute back, for a server whose clock runs a little behind.
        times = {"nbf": now - 60, "exp": now + ttl_seconds}
        return jwt.encode({"iss": self._key, **times, **claims}, self._secret, algorithm="HS256")

    def join_token(self, *, room: str, identity: str, ttl_seconds: int) -> str:
        return self._token(
            ttl_seconds=ttl_seconds,
            sub=identity,
            video={
                "room": room,
                "roomJoin": True,
                "canSubscribe": True,
                "canPublish": True,
                "canPublishSources": ["microphone"],
                "canPublishData": False,
            },
            # Two people, and the room closes soon after they leave it.
            roomConfig={"maxParticipants": 2, "emptyTimeout": 60, "departureTimeout": 20},
        )

    async def close_room(self, room: str) -> None:
        # The same address over HTTP: wss:// -> https://, ws:// -> http://.
        url = f"http{self._url.removeprefix('ws')}/twirp/livekit.RoomService/DeleteRoom"
        token = self._token(ttl_seconds=60, video={"roomCreate": True})
        try:
            async with httpx.AsyncClient(timeout=_TIMEOUT_SECONDS) as client:
                response = await client.post(
                    url, json={"room": room}, headers={"Authorization": f"Bearer {token}"}
                )
        except httpx.HTTPError as exc:
            raise ProviderError("LiveKit could not be reached.") from exc
        # 404: they have both left and the room is already gone.
        if response.status_code not in (200, 404):
            raise ProviderError(f"LiveKit refused to close a room ({response.status_code}).")
