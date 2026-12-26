# TroSky Frontend Inventory

This is built from a direct read of `backend/app/api/v1/*`, `schemas/*`, `core/exceptions.py` and `core/permissions.py`. It was **re-verified on 30 Sep 2026 against the current backend** (the first draft was read from an older copy of the backend on the Desktop).

**Status keys:** ✅ backend ready · ⚠️ works with a client-side workaround · ❌ backend gap (listed in §6)

---

## 1. What we are building

| # | Product | Tech | Who | Notes |
|---|---|---|---|---|
| 1 | **TroSky mobile app** | Flutter (Android + iOS) | Passenger **and** Driver | One app. The user picks *Passenger* or *Driver* at entry and gets a completely separate interface for each. |
| 2 | **Admin web app** | React, in `TroSky/admin-dashboard` (Maahir) | `admin`, `super_admin` | Not part of this Flutter workspace (`design-decisions.md`, 26) |
| 3 | **Fleet owner web app** | Flutter Web | `fleet_owner` | Its own deployable app and URL |

**Visual design:** every color, font, spacing value, radius, icon and illustration comes from the **Figma Make file**. Nothing is invented. Until the Figma values are extracted into `docs/design-tokens.md`, no screen gets built.

---

## 2. Proposed structure

```
TroSky/
├── backend/                      (exists, untouched)
├── .github/workflows/
│   ├── ci.yml                    (exists, backend)
│   └── frontend.yml              (new)
└── frontend/
    ├── CLAUDE.md                 rules for Claude Code
    ├── design/                   Figma screenshots + Make code, by screen ID (e.g. design/S-04/)
    ├── docs/
    │   ├── frontend-inventory.md (this file)
    │   ├── design-tokens.md      extracted from Figma Make, the single source for visuals
    │   └── backend-gaps.md
    ├── apps/
    │   ├── mobile/               passenger + driver
    │   │   └── lib/
    │   │       ├── entry/        splash, onboarding, role chooser, auth
    │   │       ├── passenger/    passenger shell + features
    │   │       └── driver/       driver shell + features
    │   └── fleet_web/
    └── packages/
        ├── trosky_ui/            theme + widgets built from Figma tokens
        ├── trosky_core/          errors, money (Decimal), phone, dates, env, l10n
        ├── trosky_api/           Dio client, DTOs, repositories, mocks, WebSocket tracking
        └── trosky_auth/          session, token storage, role/mode guards
```

The shared packages mean login, error handling, the API client and design widgets are written once and reused by all three apps.

### How the Passenger/Driver switch works (mapped to the backend)

The backend already supports this. `POST /auth/register` takes `role: passenger | driver | fleet_owner`, and `GET /users/me` returns `roles: []`.

1. The **role chooser** sets `mode = passenger | driver` and remembers it on the device.
2. **Sign up** sends that `role` to `/auth/register`.
3. **Sign in** is the same `/auth/login` for both. Afterwards the app checks `/users/me.roles`:
   - If the role matches the mode, the app opens that shell.
   - If it doesn't (for example, a passenger account tries Driver mode), the app offers **"Become a driver"**. That goes straight to D-01, where `POST /drivers/me` adds the driver role to the same account with no re-login (`role_service.py`). It must **not** send the user back to sign-up: the same phone would fail with `PHONE_ALREADY_REGISTERED`.
4. After signing up, a **driver** goes through onboarding (`POST /drivers/me`, then document uploads), then an **"awaiting approval"** screen, until an admin approves them. Only then does the driver dashboard unlock.
5. The next launch skips the chooser and opens the remembered mode. The chooser is still reachable from settings or sign-out.

✅ One account can hold several roles. `POST /drivers/me` and `POST /fleet-owners/me` are open to any signed-in account and add the role.

---

## 3. Backend facts the frontend must respect

| Topic | What the backend does | Frontend rule |
|---|---|---|
| Base path | `/api/v1`, health checks at `/health/*` | Base URL comes from env |
| Errors | `{"error": {code, message, details, request_id}}` | Map `code` to a typed failure (`SEAT_NOT_AVAILABLE`, `INVALID_CREDENTIALS`, `ACCOUNT_SUSPENDED`, `RATE_LIMIT_EXCEEDED`…) and show `message` |
| Validation | 422 `VALIDATION_ERROR`, field info in `details` | Show errors inline on the right field |
| Tokens | `access_token`, `refresh_token`, `expires_in`, `session_id`. Refresh **rotates** | Refresh one request at a time: concurrent 401s wait for a single refresh |
| Money | Pydantic `Decimal`, which arrives as a string such as `"12.50"`. Currency `GHS` | Parse with Dart `decimal`. Never `double` |
| Phone | The server normalizes `024…`, `24…` and `+233…` | Accept all three; the server has the final say |
| Seat hold | `SEAT_RESERVATION_HOLD_SECONDS = 600`; bookings carry `expires_at` | Show a countdown from `expires_at`; on expiry, go back to seat selection |
| Payment channels | `mtn_momo`, `telecel_cash`, `airteltigo_money`, `card`, `wallet` | Only **MTN MoMo and Wallet actually work** today (the others raise `ProviderError`). Show them as "Coming soon" or hide them |
| Payment status | `pending → processing → successful / failed / cancelled / refunded / partially_refunded` | Poll `POST /payments/{id}/sync` while the "Approve on your phone" screen is showing |
| Live tracking | WebSocket `/api/v1/ws/trips/{trip_id}/track?ticket=<one-time>` (ticket from `POST /auth/ws/ticket`, a new one per connection) | Reconnect with backoff; fall back to polling `GET /trips/{id}/location` + `/eta` every 5–10 s |
| Pagination | `{items, total, limit, offset}` | One shared paginated-list widget |
| Tickets | The API returns an opaque signed token; **the client draws the QR** | Render with `qr_flutter`. Store confirmed tickets locally so they work **offline** |
| Sign-up then OTP | `/auth/verify-otp` returns only a message, no tokens | After a successful OTP, silently call `/auth/login` with the credentials just entered |
| **Email at sign-up** | Required. `REGISTRATION_EMAIL_DOMAINS` defaults to `gmail.com,googlemail.com` (`config.py:228`). Errors: `EMAIL_REQUIRED`, `EMAIL_DOMAIN_NOT_ALLOWED` | S-06 needs an email field with an inline message explaining the rule |
| **Where the code goes** | `OTP_DELIVERY_CHANNEL` can send codes by email instead of SMS. The register response includes `otp_sent_to` | S-07 verifies against `otp_sent_to` and shows it ("Code sent to k•••@gmail.com"). Code requests for a phone (sign in with a code, forgot password) answer `channel` (`sms` or `email`, the same for every number): with `email`, S-07 says "Code sent to the email address on your account" |
| **GPS pickup** | `/trips/search` and `POST /bookings` accept `pickup_latitude` and `pickup_longitude`. Results include `pickup_stop_name`, `pickup_distance_m` and `pickup_source` (`gps` or `manual`). Error `NO_PICKUP_NEARBY` | P-02 and P-03 are built around "pick up near me". Show the pickup stop and walking distance on each result |
| Stops | `GET /stops?q=` searches by name (≥ 2 characters). `GET /stops/nearby?latitude=&longitude=` returns stops nearest first | Use the server search; no client-side filtering |
| Rating | `RateBookingRequest` = one `score` (1–5) + optional `comment` | P-14 uses a single score (see G13) |
| Admin login | `/auth/login` doesn't check role | The admin dashboard and the fleet app must check `/users/me.roles` after login and reject other roles |

---

## 4. Screen inventory, mobile app

Use the **Screen ID** as the screenshot filename (e.g. `S-04.png`). "Figma" is the screenshot I need from you. A screen marked **Design: derived** has no Figma screenshot and is built from existing components (CLAUDE.md, "Derived designs").

### 4a. Entry (shared)
| ID | Screen | Endpoints | API |
|---|---|---|---|
| S-01 | Splash | `GET /users/me` (if a token is stored) | ✅ |
| S-02 | Onboarding slides | none | ✅ |
| ~~S-03~~ | ~~Role chooser~~: none, replaced by the Welcome screen's driver link (decision 7) | — | — |
| S-04 | **Welcome** (phone; P4 Sign Up). Built 1 Oct 2026 | none (checked on the device) | ✅ |
| S-05 | **Sign in**: phone or email + password, plus "Sign in with a code" (decision 10). Built 1 Oct 2026 | `POST /auth/login`, `POST /auth/resend-otp` (purpose `login`) → `POST /auth/otp-login`, then `GET /users/me` | ✅ |
| S-06 | **Your details**: name, Gmail, password (not in Figma; decision 6). Built 1 Oct 2026. Since 20 Oct 2026 a passenger's sign-up sends the phone's position once, for the backend's Ghana check (decision 27) | `POST /auth/register` (role from the app mode; `latitude`, `longitude` for a passenger) | ✅ |
| S-07 | **Code verification** (target = `otp_sent_to`). Built 1 Oct 2026 | `POST /auth/verify-otp`, `POST /auth/resend-otp`, then a silent `POST /auth/login` | ✅ |
| S-08 | Forgot password | `POST /auth/password/forgot` | ✅ |
| S-09 | Reset password | `POST /auth/password/forgot`, `POST /auth/password/reset` with the 6-digit code | ✅ (G1 done) |
| S-10 | Wrong-role sheet with "Become a driver", which leads to D-01 | `POST /drivers/me` | ✅ |
| S-11 | **Something went wrong** (crash screen): a widget that fails to build, or a failed start; Try again rebuilds the app. **Design: derived** (decision 40). Built 15 Dec 2026 | none | ✅ |
| S-12 | **Update TroSky** (forced update): shown alone when this build is below `min_build` in the website's `app-config.json`; Update opens the store page, or without a link the text says to update from the app store. **Design: derived** (decision 48). Built 21 Dec 2026 | `GET {help centre origin}/app-config.json` (static file) | ✅ |
| S-13 | **App lock**: covers the app on open and after 30 s away when the person turned it on (Profile → Privacy & security, or the driver Profile); Unlock, SOS over the lock, Sign out. **Design: derived** (decision 53). Built 21 Dec 2026 | none (phone's fingerprint/face/PIN via local_auth) | ✅ |

### 4b. Passenger
| ID | Screen | Endpoints | API |
|---|---|---|---|
| P-01 | **Home** (P5: map, favourite routes, subscribe banner, SOS) in the passenger tab bar (decision 12). Built 1 Oct 2026. P5 has no upcoming-trip card, so `GET /bookings` isn't used yet | `GET /stops/nearby`, `GET /users/me/favourite-routes` (G4), `GET /vehicles/nearby` (G16) | ✅ banner behind `subscriptions` (G14, out of the MVP); SOS can use `POST /sos` (G19 done) once P-12 is built |
| P-02 | **Search** (from, to, when; not in Figma, decision 19). Built 2 Oct 2026: Current location or a chosen stop, stop search, nearby stops, saved places and swap (decision 51), favourites, last 5 searches. A place without a stop leads to **Ask for a route** (**Design: derived**, decision 98) | `POST /route-requests`, `GET /route-requests/mine`, `GET /stops?q=`, `GET /stops/nearby`, `GET /users/me/favourite-routes` | ✅ |
| P-03 | **Search results** (P6). Built 2 Oct 2026: filter pills (decision 22, sorted and filtered by the backend since 10 Oct), pages, save route. Since 10 Oct 2026 live shows the full design: the passenger's fare with the saving (G20), vehicles approaching or passed (G21). No seat: join the waiting list (**Design: derived**, decision 98) | `POST /waiting-list`, `GET /trips/search` (+ `pickup_latitude` / `pickup_longitude`, `sort`, `vehicle_type`), `POST /users/me/favourite-routes` | ✅ |
| P-04 | Trip details | `GET /trips/{id}`, `GET /routes/{id}` | ✅ |
| P-05 | **Seat selection** (P7). Built 2 Oct 2026: the map drawn from the seat rows and columns (decision 25), refreshed every 10 s, up to 10 seats; the fare from the backend's quote for the stops and seats (since 10 Oct 2026); Reserve holds the seats (passengers per decision 23) | `GET /trips/{id}/seats`, `GET /trips/{id}/fare-quote`, `POST /bookings` (`Idempotency-Key`) | ✅ |
| P-06 | Passenger details + booking review. Not built: decision 23 names the passengers without asking, and Payment shows the review | `POST /bookings` | ✅ |
| P-07 | Cash to the driver and the discount for paying in the app (decision 99). **Payment** (Figma P-07: waiting for the driver, accepted, moved to another vehicle, not accepted). Built 21 Oct 2026 (decision 28): the booking's states from the server, polled every 5 s while the driver hasn't answered; Cancel request; leaving keeps the seats, and Home shows a held booking as a card (decision 31). **Paying built 29 Oct 2026** (decision 32): "Pay with" (the TroSky Wallet or a saved MTN MoMo number) and Pay, as in Figma; the method sheet (wallet, saved numbers, add a number) is **Design: derived**; the notification primer at a new request is **Design: derived** (decision 55) | `GET /bookings/{id}`, `POST /bookings/{id}/cancel`, `GET /trips/{id}/seats` (seat labels after a move), `GET /bookings?status=awaiting_acceptance,pending,payment_pending&upcoming=true`, `POST /bookings/{id}/pay` (`Idempotency-Key`), `GET /wallet`, `GET/POST /users/me/payment-methods` | ✅ (G34 open) |
| P-08 | **Approve on your phone** (MoMo pending). **Design: derived** (decision 32). Built 29 Oct 2026: checks every 5 s, backing off after errors; counts down the seat hold; "I didn't get a prompt" (tips, Check again); reopened from Home or Trips it finds the payment and carries on | `POST /payments/{id}/sync` (poll), `GET /payments` (reopened) | ✅ (G36 open) |
| P-09 | **Payment success / failed**. **Design: derived** (decision 32). Built 29 Oct 2026: paid (booking reference, Go to Trips; "View ticket" waits for Step 16), failed (the reason, Try again, Change method), time ran out (Search again) | `GET /bookings/{id}` | ✅ |
| P-10 | Ticket (QR) | `GET /bookings/{id}/tickets`, `GET /tickets/{id}` | ✅ |
| P-11 | Live bus tracking (map + ETA). The rider's own stops, the old-position, cancelled and completed states (decision 60) are **Design: derived** | WS track, `GET /trips/{id}/location`, `/eta` | ✅ |
| P-12 | SOS (confirm + sent) | `POST /trips/{id}/sos`, `POST /sos`, `POST /sos/{id}/resolved` ("I'm safe now", decision 63) | ✅ |
| P-13 | Report incident | `POST /trips/{id}/incidents` | ✅ |
| P-14 | Rate driver (single 1–5 score + comment) | `POST /bookings/{id}/rating` | ✅ (categories: G13 done) |
| P-15 | **Trip History** (Figma P13). Built 28 Oct 2026 (decision 30): this month's card, Upcoming / Past tabs (in place of the design's All / This Month / Last Month), 20 a page, pull to refresh. "Export" isn't built. Places on the waiting list come first (**Design: derived**, decision 98) | `GET /waiting-list`, `DELETE /waiting-list/{id}`, `GET /bookings?status=&upcoming=` (departure time included), `GET /bookings/summary` (G25) | ✅ (G12 done; G35 open) |
| P-16 | **Booking details + cancel** (design/P-16: details, status variants, cancel sheet, cancelled). Built 28 Oct 2026 (decision 30): Pay now and View status open P-07; the cancel sheet sends the reason and, since 29 Oct 2026, says where the refund goes by how it was paid (`GET /payments`; decision 32). "View ticket", "Track trip", "Rate driver" and "Book again" are hidden until built; "Paid with" waits for G35 | `GET /bookings/{id}`, `GET /trips/{id}`, `GET /trips/{id}/seats` (seat labels), `POST /bookings/{id}/cancel` | ✅ (G35 open). A missed vehicle: which one they are on now, then, after three moves, until when to cancel and what comes back (**Design: derived**, decisions 97, 100 and 102) |
| P-17 | Wallet. Balance card with Top up (**Design: derived**, decision 50); remove asks first; View trip opens the booking | `GET /wallet`, `GET /wallet/transactions`, `GET /payments/{id}` | ✅ |
| P-18 | Top up wallet. New key per attempt; "still waiting" state when MoMo is slow (**Design: derived**, decision 50) | `POST /wallet/topups`, `POST /payments/{id}/sync` | ✅ |
| P-19 | Payment history | `GET /payments` | ✅ |
| P-20 | Notifications | `GET /notifications`, `POST /notifications/{id}/read` | ✅ |
| P-21 | **Profile** (Figma P11, decision 42): navy header with avatar slot, phone and Ghana Card pill, optional "Verify Ghana Card" card, Account / Preferences / Payments / Support cards, Sign out. Change password, change email, change phone number (**Design: derived**, decision 98; `POST /users/me/change-phone`) and delete account sit in a Privacy & security sheet. Avatar upload not wired yet (coming soon) | `GET/PATCH /users/me`, `POST /users/me/avatar` | ✅ (G5 done; uploads need object storage, which the Render staging server doesn't have) |
| P-21b | **Verify Ghana Card** (decision 42). **Design: derived**. Optional: card number, photo of the card front (camera or gallery), selfie (camera), then pending / verified / rejected with the reason. Behind `GHANA_CARD_ENABLED` | `GET/POST /users/me/ghana-card` (G17, waiting on backend) | ✅ screen; ❌ G17 (until it ships, status shows Unverified and Send says "not available yet") |
| P-21c | **Trusted contacts** (decision 42). **Design: derived**. List, add (name, phone, relation), remove with confirm | `/users/me/emergency-contacts` | ✅ |
| P-21d | **Devices & sessions** (decision 52). **Design: derived**. Signed-in devices, this phone first; sign out one or all others, with confirm | `GET /auth/sessions`, `DELETE /auth/sessions/{id}` | ✅ |
| P-22 | Emergency contacts | `/users/me/emergency-contacts` (CRUD) | ✅ |
| P-23 | Notification settings (one Promotions switch, decision 51) | `GET/PATCH /users/me/notification-preferences` | ✅ |
| P-24 | Complaints (file + list) | `POST/GET /complaints` | ✅ |
| P-25 | Settings (sessions, sign out, delete account, switch mode) | `/auth/sessions`, `/auth/logout`, `DELETE /users/me` | ✅ |
| P-26 | Favourite places and routes. A saved place opens Search to it (decision 51) | `GET/POST/DELETE /users/me/favourite-routes`, `/users/me/favourite-places` | ✅ (G4 done in backend 0.12.0) |
| P-27 | Subscribe (recurring commute), Figma P10. Built 17 Dec 2026 (decision 38): Home banner → route (Home/Work places), days, times, plans | `GET /users/me/favourite-places`; no subscription endpoints (G14) | ✅ screen; ❌ G14 subscribing (live builds say "coming soon") |
| P-28 | **Scan to board** (decision 34). **Design: derived** from the driver's D6 boarding screen. From Booking details ("Scan to board" on a paid trip ahead or under way): the camera reads the driver's QR, the app checks it is for this trip, then sends it with the phone's position; boarded, refused (another trip, expired, too far, already boarded), location or camera refused. Behind `BOARD_BY_SCAN_ENABLED` | `POST /bookings/{id}/board` | ✅ |

### 4c. Driver
| ID | Screen | Endpoints | API |
|---|---|---|---|
| D-01 | Driver onboarding (licence details). **Design: derived** (S-06 form, P-07 header), built Dec 2026 | `POST /drivers/me` | ✅ |
| D-02 | Upload documents: licence and Ghana Card (front and back, expiry date), profile photo (front camera), police report (optional). **Design: derived** (decision 45); built 20 Dec 2026. Opens from Profile and from Waiting for approval. Insurance certificate added 22 Dec 2026 (decision 68) | `POST/GET /drivers/me/documents`, `GET /drivers/me/insurance` | ✅ (G46 open) |
| D-03 | Awaiting approval / rejected. **Design: derived** (P-07 waiting state), built Dec 2026. Lists each document with its status and reason since 22 Dec 2026 (decision 68) | `GET /drivers/me` (approval status), `/drivers/me/documents`, `/drivers/me/insurance` | ✅ (G65 open) |
| D-04 | Driver dashboard (today's trips). Home built from Figma D1 with the Online/Offline switch; its map and panel are **Design: derived** (decision 90); the Trips tab (Today, Upcoming, Past; decision 67; Past's filters, decision 97) is **Design: derived**. SOS button in the header (decisions 66 and 90) | `GET /drivers/me/trips` | ✅ (G2 done) |
| D-05 | Active trip (start / pause / resume / end + map). Built from Figma D3; its map and panel are **Design: derived** (decision 90). "Navigate in Google Maps" opens directions through the stops ahead (decision 55). Trip actions made offline wait and are sent later (decision 65). SOS button in the header (decision 66) | `/driver-trips/{id}/start, pause, resume, end`, `/location` (GPS every 5–10 s) | ✅ |
| D-06 | Passenger list (manifest), with cash to collect: Received or Not paid (decision 99, `POST /driver-trips/{id}/bookings/{id}/cash`) | `GET /driver-trips/{trip_id}/passengers` (with drop-off, G33) | ✅ (G3 done) |
| D-07 | QR scanner + result. **Replaced Dec 2026:** passengers scan the driver's rotating boarding QR (Figma D6, `GET /driver-trips/{id}/boarding-code`, `POST /bookings/{id}/board`); the driver keeps "Type a ticket" as a fallback | `POST /driver-trips/{id}/tickets/validate` | ✅ |
| D-08 | Earnings (daily / weekly / monthly). Built from Figma D4 (week view), with "Withdraw to MoMo" (D-09) and each trip opening its receipts (Figma D7, built 19 Dec 2026, `GET /driver-trips/{id}/payments`). Any week or month, Share statement (decision 67) and the weekly goal (decision 69) are **Design: derived** | `GET /drivers/me/earnings?period=day\|week\|month&from=&to=`, `/drivers/me/earnings/trips` | ✅ (G7 done) |
| D-09 | Wallet + withdraw, and what is owed to TroSky from cash trips (decision 99). Built from Figma D9 (19 Dec 2026, decision 41), behind `WALLET_ENABLED`. Asks for the fingerprint, face or PIN first (decision 69) | `GET /wallet`, `POST/GET /wallet/withdrawals` | ✅ |
| D-10 | Driver profile + vehicle. Built from Figma D5 (16 Dec 2026): ratings, licence, documents, vehicle. "Last 30 days" (acceptance and cancellation rates) is **Design: derived** (decision 97). Under them the passenger Profile's Account, Preferences and Support cards and Sign out, **Design: derived** (decision 54, 21 Dec 2026) | `GET /drivers/me`, `/drivers/me/rating-summary`, `/drivers/me/documents`, `/drivers/me/assignments`, plus the passenger account and notification endpoints | ✅ |
| D-11 | Driver SOS / incident. Report incident built from Figma D8 (19 Dec 2026, decision 41), behind `REPORT_ENABLED`, with one photo; SOS from Home and the trip, behind `SOS_ENABLED` (**Design: derived**, decision 66). Both wait without a connection. Repeats can't be recognised yet (G66) | `POST /trips/{id}/sos`, `POST /sos`, `POST /trips/{id}/incidents`, `POST /incidents/{id}/photo` | ✅ |
| D-12 | Driver settings / notifications | same as P-20, P-23, P-25 | ✅ |
| D-13 | **Booking requests: accept or decline** (Figma D2 "Ride request"). Built 19 Dec 2026 (decision 41); its map, panel and fixed buttons are **Design: derived** (decision 90), with Accept/Decline for an assigned trip on Home. Added 20 Oct 2026: since backend 0.20.0 a new booking waits up to 120 s for its trip's driver (decision E2's "no ride requests" predates it) | `GET /driver-trips/booking-requests`; `POST /driver-trips/{trip_id}/bookings/{booking_id}/accept` or `/decline` | ✅ |

---

## 5. Screen inventory, web apps

### 5a. Admin web
Not built in Flutter. The admin web app is the React dashboard in `TroSky/admin-dashboard`
(Maahir), with its own screens, tests and CI: see its README. The Flutter `admin_web` placeholder
and its planned screens A-01 to A-14 were removed (`design-decisions.md`, 26).

### 5b. Fleet owner web (`fleet_web`)
| ID | Screen | Endpoints | API |
|---|---|---|---|
| F-01 | Fleet owner login (sign up is in the mobile app). **Design: derived** (decision 35); built 15 Dec 2026; code sign-in, forgot password and idle sign-out 22 Dec 2026 (decision 70) | `POST /auth/login`, `/auth/resend-otp`, `/auth/otp-login`, `/auth/password/forgot`, `/auth/password/reset` (accounts are made in the mobile app) | ✅ |
| F-02 | Company profile setup. **Design: derived** (decision 35); built 15 Dec 2026 | `POST/GET /fleet-owners/me` | ✅ |
| F-03 | Fleets (create, list, edit; decision 71). **Design: derived** (decision 35); built 15 Dec 2026 | `POST/GET/PATCH /fleets` | ✅ |
| F-04 | Fleet dashboard (revenue, trips, ratings). **Design: derived** (decision 35); built 15 Dec 2026 | `GET /fleets/{id}/analytics` | ✅ |
| F-05 | Vehicles (list, search, add, edit, CSV; decision 71). **Design: derived** (decision 35); built 15 Dec 2026 | `/fleets/{id}/vehicles`, `/vehicles/{id}` | ✅ |
| F-06 | Vehicle documents. **Design: derived** (decision 35); built 15 Dec 2026 | `/vehicles/{id}/documents` | ✅ |
| F-07 | Seat layout editor. **Design: derived** (decision 35); built 15 Dec 2026 | `PUT/GET /vehicles/{id}/seat-layout` | ✅ |
| F-08 | Assign / unassign driver. **Design: derived** (decision 35); built 15 Dec 2026 | `GET /fleets/driver-lookup?phone=` for the `driver_id`, `GET /fleets/{fleet_id}/drivers`, then `/vehicles/{id}/assign-driver` | ✅ (G10 done) |
| F-09 | Live fleet status, as a list and on a map (decision 72). **Design: derived** (decision 35); built 15 Dec 2026 | `GET /fleets/{fleet_id}/live-trips` | ✅ (G8 done) |
| F-10 | Fleet earnings. **Design: derived** from Figma V4 (decision 43; `design/F-10/derived/`); built 19 Dec 2026 with all-time totals by fleet | `GET /fleets`, `GET /fleets/{id}/analytics` per fleet | ⚠️ G41 (no daily or per-vehicle earnings) |
| F-11 | Maintenance and alerts (vehicle papers). **Design: derived** from Figma V6 (decision 43; `design/F-11/derived/`); built 19 Dec 2026 | `GET /fleets/{id}/vehicles`, `GET /vehicles/{id}/documents` per vehicle | ⚠️ G41 (no mileage or service data) |
| F-12 | Owner account. **Design: derived** from Figma V7 (decision 43; `design/F-12/derived/`); built 19 Dec 2026; password and devices 22 Dec 2026 (decision 70) | `POST /users/me/change-password`, `GET/DELETE /auth/sessions`, `GET /fleet-owners/me`, `GET /users/me`, analytics per fleet | ✅ (editing the company: no endpoint) |

---

## 6. Backend gaps

Ranked by how badly each blocks the frontend. Most are small additions to routers that already exist.

**Backend 0.12.0 (1 Oct 2026) built G1, G2, G3, G4, G5, G7, G8, G9, G10, G12, G13 and G16**, to the shapes in `backend-requests.md`. G11 and the design gaps below remain; G19 is new.

| ID | Gap | Blocks | Suggested fix |
|---|---|---|---|
| ✅ G2 | **Done (backend 0.12.0).** **A driver can't list their assigned trips.** `/drivers/me/assignments` returns vehicles only, so the driver app has no `trip_id` to start | D-04, D-05, the whole driver flow | `GET /drivers/me/trips?status=&date=` |
| ✅ G3 | **Done (backend 0.12.0).** **No passenger manifest** for a trip | D-06 | `GET /driver-trips/{trip_id}/passengers` (seat, name, boarded yes/no) |
| ✅ G1 | **Done (backend 0.12.0).** Password reset needs a ≥20-character `token`, which can't be typed from an SMS | S-09 | Accept a 6-digit OTP (`purpose=password_reset`), or have `verify-otp` return a reset token |
| ✅ G8 | **Done (backend 0.12.0).** No list of active trips / live positions for admin and fleet owners, and no admin trip list | Admin trips and live map, F-09 | `GET /admin/trips?status=`, `GET /admin/live-trips`, fleet-scoped equivalent |
| ✅ G10 | **Done (backend 0.12.0).** A fleet owner can't search for or invite drivers to get a `driver_id` | F-08 | `GET /fleets/{id}/drivers` + search by phone |
| ✅ G7 | **Done (backend 0.12.0).** No earnings summary endpoint (SRS FR-010) | D-08 (works with app-side totals) | `GET /drivers/me/earnings?period=day\|week\|month` |
| ✅ G5 | **Done (backend 0.12.0).** No profile photo upload (only `avatar_url`) | P-21 | `POST /users/me/avatar` (reuse the S3 upload used for documents) |
| ✅ G4 | **Done (backend 0.12.0).** No favourite routes (SRS FR-003) | P-26 | `/users/me/favourite-routes` CRUD |
| ✅ G9 | **Done (backend 0.12.0).** Routes and stops can be created but not edited or deleted | Admin stops and routes | PATCH/DELETE for both |
| G11 | Telecel, AirtelTigo and card payments are placeholders | P-07 | Already known; the UI shows "Coming soon" |
| ✅ G12 | **Done (backend 0.12.0).** `GET /bookings` has no status or date filter, and bookings don't include departure time | P-01, P-15 (the app makes one extra request per booking) | `?status=&upcoming=true` and embed a trip summary |
| ✅ G13 | **Done (backend 0.12.0).** The rating is a single score. The SRS asked for safety, cleanliness, professionalism and timeliness | P-14 (only if the Figma "Rate Driver" screen shows categories) | Optional category scores |
| G19 (done, 0.13.0) | An SOS needs a trip (`POST /trips/{trip_id}/sos`), but Home shows SOS at all times | P-01's SOS button, P-12 outside a trip | `POST /sos` with an optional `trip_id` (decision 18) |
| G34 | A booking doesn't say how long a driver has to answer, or why it moved | P-07 (the app works them out; decision 28) | `accept_timeout_seconds` and `last_move_reason` on `BookingResponse` (backend-requests.md) |
| G37 | The fleet creates (`POST /fleet-owners/me`, `/fleets`, `/fleets/{id}/vehicles`, `/vehicles/{id}/documents`) take no `Idempotency-Key`, so a lost answer and a second press can make a second fleet or upload a document twice. Vehicles (409 on the registration number) and the owner profile (409) are safe; the web app looks for the new fleet before showing an error (decision 35.9) | F-03, F-06 | Accept `Idempotency-Key` on these routes, as bookings and payments do |
| G35 | A passenger can't see a cancel waiting for review or a refund's way back; "Past" takes two filters | P-15, P-16 (decision 30) | `cancellation` on `BookingResponse`, `?history=true` (backend-requests.md). `payment_channel` is done (22 Dec 2026) |
| G41 | The owner screens in Figma (V4, V6) need data the backend doesn't keep: earnings by day and by vehicle with the fee and driver shares, and each vehicle's mileage, fuel and service dates. Alerts also cost one documents call per vehicle | F-10, F-11 (decision 43) | `GET /fleets/{id}/earnings?period=&group_by=vehicle`; a vehicle service log; `GET /fleets/{id}/documents` for the whole fleet |
| G39 | Browsers can't read `Retry-After` after a 429, so the web app waits its default time | The passenger app on the web (WEB.md) | `Retry-After` in the API's CORS `expose_headers` (backend-requests.md) |

### Gaps the Figma design creates (it shows features the backend doesn't have)
| ID | Design shows | Backend today | Decision needed |
|---|---|---|---|
| **G14** | **Subscribe your commute**: onboarding 3, the Home banner and a Subscribe screen ("save up to 40% with a monthly plan") | No subscription model or endpoints | Build the backend feature, or hide it for the MVP |
| **G15** | **Fare splitting**: onboarding 2 says "as more passengers board, the cost splits", with per-seat prices changing | Each trip has one fixed `fare_amount` | Is the fare dynamic? If yes, this is a pricing change in the backend |
| ✅ G16 | **Done (backend 0.12.0).** Home map with **nearby vehicle clusters** (badges 5, 2) | Only per-trip location (`/trips/{id}/location`) | Add a "vehicles near me" endpoint, or show nearby **stops** (which exist) instead |
| G40 | ✅ Done (backend PR 228, app decision 95). **No idempotency on `POST /wallet/withdrawals`.** A retried request (a dropped answer, a double tap that gets past the app) can file two payouts; the admin review is the only guard | D-09 | Accept `Idempotency-Key` as `/wallet/topups` does, or refuse a second pending payout of the same amount within a minute |
| G17 | Optional Ghana Card verification (P11 profile, P-21b) | `ghana_card_number` and `ghana_card_verified` fields exist, but no verification endpoint | Requested 19 Dec 2026: `GET/POST /users/me/ghana-card` + admin review queue (backend-requests.md, G17). The app is built and waits for it |
| ✅ G42 | **Done.** An admin can approve a driver with no approved licence, Ghana Card or photo; only the dashboard's checklist stops it | D-02, admin Approvals (decision 45) | `POST /admin/drivers/{id}/approve` refuses until those three are approved and in date |
| ✅ G43 | **Done.** `POST /drivers/me/documents` has no rate limit (the Ghana Card identity upload has one) | D-02 | `rate_limit("drivers:documents")`, about 10 an hour |
| ✅ G44 | **Done.** A document has one file, so a licence or Ghana Card is sent as two uploads of the same type (`licence-front.jpg`, `licence-back.jpg`) | D-02, admin Approvals | An optional `side` (front/back) on the upload and in `DriverDocumentResponse` |
| G46 | `POST /drivers/me/documents` takes no `Idempotency-Key`: if a side is stored but the answer is lost, the retry stores it twice | D-02 | Accept `Idempotency-Key` on driver and vehicle document uploads (as G37) |
| ✅ G45 | **Done.** Approving or rejecting a document doesn't notify the driver | D-02 (the driver sees it only by opening Documents) | A push and inbox notification on review, linking to `/driver/documents` |
| G60 ✅ | `ComplaintCategory` has no `lost_item`, so a lost item goes as `other` with "Lost item" in the subject | Get help with this trip (decision 61) | Add `lost_item`, so support can filter and answer it first |
| G61 ✅ | A passenger can read support's messages on a report but not answer | My reports (decision 61) | `POST /complaints/{id}/messages` for the reporter |
| G62 ✅ | No receipt: the app shares a plain-text summary | P-16 (decision 61) | `GET /bookings/{id}/receipt` (numbered PDF, TroSky's tax details) |
| G65 | `DriverResponse` has no reason for a rejected application, and a rejected driver who uploads better documents isn't in the review queue again | D-03 (decision 68) | `rejection_reason` on `GET /drivers/me`; a new upload by a rejected driver puts them back to pending |
| G66 | No idempotency on incidents and SOS: a retry after a lost answer files a second one | D-11 (decision 66) | Accept `Idempotency-Key` on `POST /trips/{id}/incidents` and `POST /trips/{id}/sos` |
| G67 | `GET /drivers/me/trips` takes one `date` and only sorts soonest first | D-04 Past (decision 67) | `from`, `to` and `order=asc\|desc` |
| G68 | A trip position can't say it came from a mock-location app, and the server doesn't check for impossible jumps | D-05 (decision 69) | An optional `is_mocked` on `POST /driver-trips/{id}/location`, plus a speed check |
| G69 | ✅ Done (migration 0039, app decision 95). A withdrawal can go to any number, and the server doesn't ask for proof of who is asking | D-09 (decision 69 checks on the phone only) | Pay only to a number confirmed by a code; a fresh code or password for each withdrawal |
| G70 | No two-step sign-in (authenticator app) for fleet owners, and no fresh code before a payout or a change of payout number | F-01, F-12 (decision 70) | TOTP setup and verify, `mfa_required` from `/auth/login`, a step-up code on `/wallet/withdrawals` and payout numbers |
| G71 | Reloading the console signs the owner out: the refresh token is kept in memory because the only other place is script-readable storage | F-01 (decision 70) | For web clients, the refresh token in an `HttpOnly; Secure; SameSite=Strict` cookie scoped to `/auth/refresh` |
| G72 | `POST /users/me/change-password` ignores its `Idempotency-Key`: a repeat after a lost answer reads as a wrong current password | F-12 (decision 70) | Use the key as `/wallet/topups` does |
| G73 | `POST /auth/otp-login` shows which numbers have an account: 404 for an unknown one, `OTP_ATTEMPTS_EXCEEDED`, and locked or suspended before the code is checked | F-01, S-07 (decision 70) | `OTP_NOT_FOUND` for an unknown number, as `/auth/password/reset` answers; check the account's state after the code |
| G74 | `POST /auth/logout` needs a live access token, so a sign-out after 15 quiet minutes leaves the session active on the server | F-01 idle sign-out (decision 70), all apps | Accept the refresh token in the body and end its session |
| G81 | A fleet or a vehicle can't be closed: `is_active` on a fleet changes nothing, and a vehicle has no such field | F-03, F-05 (decision 71) | `is_active` that stops new trips and bookings, on both |
| G82 | A document can't be over 5 MB: the 5 MB cap on every request comes before the 10 MB allowed for a file | F-06 (decision 71) | A higher body cap for the document upload routes only |
| G83 | The owner's own money isn't kept: no owner share, balance, payouts or statements | F-10 (decision 71) | The split between owner and driver per vehicle, an owner wallet, withdrawals and a monthly statement |
| G84 | A vehicle's capacity can be set below the seats of its layout: `PATCH /vehicles/{id}` doesn't compare them, only the console does | F-05 (decision 71) | Refuse it, as the seat layout's own save does |
| ~~G85~~ | Done in backend 22 Dec 2026 (PR 210): deleting an account clears its push tokens; the app also throws its own away | P-25 (decision 64) | None |
| G86 | An admin's cancel is taken for a trip already on the road, and a setting can be saved over a newer change; the dashboard looks again just before each | Admin trips, settings | An "only if not departed" option, and an expected `updated_at` |
| G87 | The brand has no red that reads on navy; the dark look uses a lighter one we chose | Dark look (decision 85) | A brand red for dark backgrounds, from the designer |
| G88 | Map tiles stay light in the dark look: our map source has no dark version | Maps (decision 85) | A tile source with a dark style |
| G89 | Messages the server writes (notifications, some errors) are in English only | Languages (decision 86) | The account's language, and those texts in it |
| G90 | Few stops: most of Accra (Kasoa, Old Barrier, Bortianor) has none, so nothing can be booked there | P-02, P-26 (decision 89) | Stops together with the routes and trips that serve them, first Kaneshie to Kasoa. Better: search by other spellings, and leave stops no route uses out of `/stops` and `/stops/nearby` |
| **G18** | **Sign up is phone → Send OTP only** (passwordless) with a "Continue with Email" option | Register requires phone + **Gmail** email + name + password, *then* the OTP | Decided 1 Oct 2026: keep the backend; see design-decisions.md, decision 6 |

---

## 7. Screenshot request order

I'll ask for these one batch at a time. Each batch is built, tested and committed before the next.

| Batch | Screens | What I need |
|---|---|---|
| 0 — Design tokens | none | ✅ Received (`globals.css`), captured in `docs/design-tokens.md` |
| 1 | S-01, S-02 | ✅ Screenshots received. Built by `prompts/01-foundation-splash-onboarding.md`. The role chooser (S-03) is waiting on Q5 |
| 2 | S-04 → S-10 | Sign in, OTP sign in, sign up, OTP, forgot/reset password, wrong-role message |
| 3 | P-01 → P-04 | Passenger home, search, results, trip details |
| 4 | P-05 → P-10 | Seats, review, payment, MoMo pending, success, ticket |
| 5 | P-11 → P-14 | Tracking, SOS, incident, rating |
| 6 | P-15 → P-26 | Trips, wallet, profile, settings… |
| 7 | D-01 → D-12 | Driver app (after G2 and G3 are fixed) |
| 8 | — | Admin web: the React app in `TroSky/admin-dashboard` (`design-decisions.md`, 26) |
| 9 | F-01 → F-09 | Fleet owner web |

---

## 8. Open questions

- ~~Q1. Can one person be both passenger and driver?~~ **Answered: yes.** See §2.
- **Q2.** Should drivers see the onboarding slides, or go straight from the role chooser to sign in?
- **Q3.** Do the admin and fleet owner web apps have their own Figma screens in the Make file, or only the mobile app?
- **Q4. Sign-up flow (G18).** *Answered 1 Oct 2026: (a). The "Your details" step is built from existing components (design-decisions.md, decision 6).* The design is phone → OTP. The backend needs phone, email, name and password. Options:
  - (a) Keep the backend. The design's first screen stays as it is, and a second "Your details" step collects name, email and password before the code is sent. This needs a design for that step.
  - (b) Change the backend to phone-OTP sign-up (no password, email optional), which matches the design.
- **Q5.** Is there a **role chooser** (Passenger / Driver) screen in Figma? It isn't in the Passenger App list. Without one we would have to invent it, which the rules forbid. *Answered 1 Oct 2026: there is no chooser. The Welcome screen has a "Driving for TroSky? Sign up as a driver" link (design-decisions.md, decision 7).*
- **Q6.** G14 subscriptions and G15 fare-split: MVP features or not?
