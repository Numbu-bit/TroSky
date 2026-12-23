# Calls between passenger and driver

A passenger and the driver of their trip call each other through the app, over the internet. Neither is
ever sent the other's phone number, and neither phone learns the other's internet address: the sound
goes through a call service, [LiveKit](https://livekit.com).

## Turning it on

Without a call service (`CALLS_PROVIDER=none`, the default) nobody can call: `can_call` is false
everywhere, so the apps show no active call button, and `POST /calls` answers 503 `CALLS_UNAVAILABLE`.
Phone numbers stay hidden either way.

1. Create a project on LiveKit Cloud. The free plan is enough to test and for a small launch.
2. Create an API key in it, and set these on the server (Render: the Environment tab). The secret goes
   nowhere else: not in the repository, a chat or the app.

| Variable | Value |
| --- | --- |
| `CALLS_PROVIDER` | `livekit` (`sandbox`: the whole flow without sound, for tests) |
| `LIVEKIT_URL` | `wss://<project>.livekit.cloud` |
| `LIVEKIT_API_KEY`, `LIVEKIT_API_SECRET` | From the project's API keys |

3. Restart. The server refuses to start with `livekit` and a value missing.

To switch calls off again, set `CALLS_PROVIDER=none`. LiveKit is open source: the same settings work
with a server of our own.

**Cost** (checked 22 Dec 2026, [prices](https://livekit.com/pricing)). LiveKit counts minutes per person,
so a two-minute call is four. Free: 5,000 a month, about 1,250 such calls, 100 people at once. Ship, from
$50 a month: 150,000, then $0.0005 each. A phone joins only once the call is answered, so ringing is free.

**Ringing a phone whose app is closed** needs push (`FIREBASE_ENABLED`). Without it the app rings while it
is open, and a driver's app also in the background, as the trip keeps it running.

## Who may call

The passenger of a **confirmed** booking and the trip's **current** driver, from
`CALLS_OPEN_MINUTES_BEFORE` (120) minutes before departure until the trip ends or the passenger gets off.
Anyone else gets 404. One call at a time each, enforced by two partial unique indexes on `trip_calls`.
Starting is limited to 8 calls in 10 minutes per person.

## How a call goes

`ringing` → `answered` → `ended`, or from `ringing` to `declined`, `missed` or `cancelled`.

| Request | Does |
| --- | --- |
| `POST /calls` `{booking_id}` | Rings the other person. Returns the call, `join_url` and `join_token` |
| `POST /calls/{id}/answer` | Picks up. Returns the same |
| `POST /calls/{id}/end` | Hangs up, declines or stops ringing, whichever it is by now |
| `GET /calls/{id}`, `GET /calls/current` | The call; the one you are in, and `can_be_called` |
| `WS /ws/calls?ticket=` | `{"call_id", "status"}` on every change of your calls |

- It rings for `CALL_RING_SECONDS` (45). After `CALL_MAX_SECONDS` (600) the server ends it, so a forgotten
  phone can't run up the bill. The `settle_calls` job closes lapsed calls every minute.
- Phones are told after the database has committed, never before (`app/core/after_commit.py`).
- An app holds the socket open only while `can_be_called` is true.
- A call not picked up leaves a "Missed call" in the other person's inbox and sends a push message, never a
  text or an email.

## Privacy and security

- `join_token` is a JWT for one person in one call's room, microphone only: no video, no data, no
  recording. It outlives the longest call by no more than the ring time. Never log it.
- The room's name is random, takes two people, and is deleted when the call ends.
- In the room people are called `driver` and `passenger`: no names, ids or numbers reach LiveKit.
- Calls aren't recorded. `trip_calls` keeps who called whom and when, for complaints and safety; how
  long is an open question in [data-retention-notes.md](data-retention-notes.md).
