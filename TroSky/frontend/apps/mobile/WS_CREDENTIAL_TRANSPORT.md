# TroSky — WebSocket credential transport

H4 of the 21 Nov 2026 pre-launch audit.

## Status: done (decision 60, 22 Dec 2026)

The tracking socket opens with a one-time ticket:

1. `POST /auth/ws/ticket` (normal `Authorization` header) answers
   `{ticket, expires_in, expires_at}`. A ticket opens one socket and
   dies unused after 60 seconds.
2. `apps/mobile/lib/passenger/tracking/data/trip_tracking_service.dart`
   opens `wss://…/ws/trips/{id}/track?ticket=<ticket>`, with a new
   ticket for every connection, reconnects included.
3. Without a ticket (offline, rate limited) the screen polls
   `GET /trips/{id}/location` and tries again with backoff. There is no
   fallback to the access token.

`LogRedactor` masks `ticket` in URLs and in error text that quotes one.

## Guardrail

`ws-transport-check` in CI fails any PR that spells a raw bearer query
inside a WebSocket URL.

## Left for the backend

Turn `WS_QUERY_TOKEN_ALLOWED` off once no installed build still sends
the access token in the URL.
