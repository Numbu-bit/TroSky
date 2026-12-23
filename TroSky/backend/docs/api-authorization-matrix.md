# API authorization matrix

Every protected route enforces its rule server-side via
`app.core.permissions.require_roles` / `require_permissions`, or an
in-service ownership check (`app.api.v1.bookings`'s "another passenger's
booking is 404, never 403" pattern, repeated for payments, tickets,
complaints, withdrawals, ...) — never a client-trusted role claim. This
document is a map of what's already in the code, grouped by router, not a
second source of truth; if it and the code ever disagree, the code wins —
open an issue/PR to reconcile.

**Roles** (`SystemRole`): `passenger`, `driver`, `fleet_owner`, `admin`,
`super_admin`. `super_admin` implicitly holds every permission
(`Principal.has_permission` short-circuits on it) — it is not listed
per-row below for that reason, not because it's excluded.

## Public (no authentication)

| Route | Notes |
|---|---|
| `GET /health/live`, `GET /health/ready`, `GET /health/details` | Liveness/readiness; `details` gated by `EXPOSE_HEALTH_DETAILS` (false in production). |
| `GET /metrics` | Prometheus scrape endpoint. Not public: it needs `METRICS_TOKEN` as a bearer token, and answers 404 while none is set. |
| `POST /auth/register`, `/auth/login`, `/auth/login/otp/request`, `/auth/login/otp/verify`, `/auth/verify-otp`, `/auth/refresh`, `/auth/password-reset/request`, `/auth/password-reset/confirm` | Rate-limited (see `docs/production-readiness-checklist.md`). |
| `POST /auth/login/mfa` | The second step of signing in, for an account with two-step sign-in on: the `mfa_token` from the `403 MFA_REQUIRED` answer to `/auth/login` or `/auth/otp-login` (one use, 5 minutes, 5 tries) and a code from the authenticator app or a recovery code. Wrong codes count towards the sign-in lockouts. Rate-limited (`auth:mfa_login`). |
| `GET /routes`, `/stops`, `/routes/{id}`, `/trips/search`, `/trips/{id}`, `/trips/{id}/seats` | Deliberately public — browsing doesn't require an account (`app.api.v1.routes`'s module docstring). |
| `GET /network/cities`, `/network/cities/{slug}`, `/network/routes/{slug}`, `/network/stops/{slug}` | The public website's view of what staff published: no fares, coordinates or ids, and 404 for anything unpublished (`docs/website-api.md`). Rate-limited (`website:network`). |
| `POST /enquiries` | The public website's forms. Honeypot, consent required, rate-limited (`website:enquiry`, 5 an hour per address). |
| `POST /payments/webhooks/{channel}` | Provider-to-server, not user-to-server — signature-verified instead of bearer-authenticated (see `app.api.v1.payments`'s module docstring). |

## Authenticated, no specific role (any logged-in user)

| Route | Ownership scoping |
|---|---|
| `GET/PATCH/DELETE /users/me`, `/users/me/notification-preferences`, `/users/me/emergency-contacts*`, `/users/me/favourite-routes*`, `/users/me/favourite-places*`, `POST /users/me/devices` | Always the caller's own record — there is no "get other user's profile" route. |
| `POST /users/me/change-password`, `/users/me/change-email`, `/users/me/change-email/confirm` | The caller's own account, and only with its current password (the confirm step with the code emailed to the new address). Rate-limited per IP (`account:*`). |
| `POST /users/me/change-phone`, `/users/me/change-phone/confirm` | The same for the phone number. The code is texted to the new number, or emailed to the account's address where codes go by email. The old number is told. Rate-limited per person (`account:change_phone*`). |
| `POST/GET /waiting-list`, `DELETE /waiting-list/{id}` | The caller's own places only; 404 on someone else's. Joining is rate-limited (`waiting_list:join`). |
| `POST /route-requests`, `GET /route-requests/mine` | The caller's own requests only. Asking is rate-limited (`route_requests:ask`, 10 a day). |
| `GET/POST /users/me/ghana-card` | The caller's own card only; the number comes back masked. Sending is rate-limited per person (`identity:ghana_card`, 5 a day), and 409 after 3 tries in 24 hours. |
| `GET /auth/mfa`, `POST /auth/mfa/totp/setup`, `/auth/mfa/totp/confirm`, `/auth/mfa/step-up`, `/auth/mfa/recovery-codes`, `/auth/mfa/disable` | The caller's own two-step sign-in. New recovery codes, step-up and switching it off need a current code. Rate-limited per person (`auth:mfa`). |
| `POST /auth/logout`, `/auth/logout-all`, `GET /auth/sessions`, `DELETE /auth/sessions/{id}` | Caller's own sessions only. |
| `POST /bookings`, `GET /bookings`, `GET /bookings/{id}`, `POST /bookings/{id}/cancel`, `POST /bookings/{id}/pay`, `GET /bookings/{id}/payment-options`, `GET /bookings/{id}/tickets`, `POST/GET /bookings/{id}/rating` | 404 (not 403) on another passenger's booking, unless the caller also holds `bookings:view_any`. `pay` rate-limited (`payments:initiate`). |
| `GET/POST /payments*`, `GET/POST /wallet*`, `GET/POST /wallet/withdrawals*` | Caller's own payments/wallet only, unless `payments:review` / `withdrawals:review`. Wallet topup rate-limited (`payments:initiate`), withdrawal requests too (`wallet:withdraw`), and payout number codes (`wallet:payout_code`, `wallet:payout_confirm`). |
| `GET /tickets/{id}` | 404 on another passenger's ticket unless `bookings:view_any`. |
| `GET /trips/{id}/location`, `/eta`, `WS /ws/trips/{id}/track` | Gated by `TrackingService.can_watch_trip` — the trip's assigned driver, a passenger with an active booking on it, or `trips:monitor_live`. Not a role/permission decorator; an in-service check (Phase 8). The socket is opened with `?ticket=` (one use, 60 s) from `POST /auth/ws/ticket`; the deprecated `?token=` works while `WS_QUERY_TOKEN_ALLOWED` is on. Either way the session checks rerun every `WS_AUTH_RECHECK_SECONDS`. |
| `POST /auth/ws/ticket` | Any signed-in caller; the ticket carries their session, and the socket (or admin stream) still applies its own checks: `can_watch_trip`, or the stream's topic permissions. Rate-limited (`auth:ws_ticket`). |
| `GET /admin/stream` | Events filtered by the caller's permissions (see `app/api/v1/admin_stream.py`). A browser opens it with `?ticket=` from `POST /auth/ws/ticket`; the deprecated `?token=` works while `WS_QUERY_TOKEN_ALLOWED` is on. Access is rechecked every `WS_AUTH_RECHECK_SECONDS`. |
| `GET/POST /notifications*` | Caller's own inbox only. |
| `POST/GET /complaints*` | 404 on another user's complaint unless `complaints:manage`. |
| `POST /complaints/{id}/messages` | Only the person who filed it; 404 for everyone else, staff included (they write from `/admin/complaints/{id}/notes`). |
| `GET /bookings/{id}/receipt` | Only the passenger who booked; 404 for everyone else. |
| `POST /trips/{id}/incidents`, `/sos`, `GET /incidents/{id}`, `/sos/{id}` | `SafetyService._assert_trip_participant` — the trip's assigned driver or a passenger with an active booking on it; reads 404 for non-owners unless `incidents:manage`/`sos:review`. SOS trigger rate-limited (`sos:trigger`). |
| `POST /calls`, `POST /calls/{id}/answer`, `/end`, `GET /calls/{id}` | `CallService`: the booking's passenger and the trip's current driver; 404 for anyone else, admins included. `calls:start` and `calls:act` limits per person. |
| `GET /calls/current`, `WS /ws/calls` | The caller's own calls. The socket opens with a one-time ticket and rechecks the session. |
| `GET /sos/active` | The caller's own open alert, or null. |
| `POST /sos/{id}/resolved` | Only the person who raised the alert ("I'm safe now"); 404 for anyone else, `sos:review` included (admins use `/admin/sos-alerts/{id}/resolve`). |

## `driver` role required (router-level, `app/api/v1/drivers.py` + `app/api/v1/driver_trips.py`)

All of `POST/GET/PATCH /drivers/me`, `/drivers/me/documents*`,
`/drivers/me/assignments`, and every `driver-trips/*` route
(`start`/`pause`/`resume`/`end`/`location`/`tickets/validate`) additionally
require the caller to be *this specific trip's* actively assigned driver
(`TripService.assert_is_assigned_driver` / `_resolve_assigned_driver_id`)
— the role alone is necessary but not sufficient. `location` rate-limited
(`tracking:location_publish`), `bookings/{id}/cash` (that trip's bookings only)
by `driver_trips:cash`, `tickets/validate` rate-limited
(`tickets:validate`). `passengers/{id}/no-show` and
`bookings/{id}/passenger-rating` (rate-limited, `passengers:rate`) also
check that the passenger or booking belongs to that trip.

## `fleet_owner` role required (router-level, `app/api/v1/fleets.py`)

All of `POST/GET /fleet-owners/me`, `/fleets*`, `/vehicles*` additionally
require the fleet/vehicle to belong to *this specific* fleet owner
(`FleetService.get_own_fleet` / `get_own_vehicle`) — tenant isolation, not
just role membership. Includes `GET /fleets/{id}/analytics`.

## Permission-gated (mostly admin surface, `app/api/v1/admin.py`)

| Permission | Routes |
|---|---|
| `drivers:approve` | `GET /admin/drivers/pending`, `POST /admin/drivers/{id}/approve`, `/reject`, `GET /admin/drivers/{id}/rating-summary` |
| `vehicles:approve` | `GET /admin/vehicles/pending`, `POST /admin/vehicles/{id}/approve`, `/reject` |
| `identity:verify` | `GET /admin/ghana-card-verifications`, `GET /admin/ghana-card-verifications/{id}` (full number, 5-minute photo links; each opening is in the audit log), `POST /admin/ghana-card-verifications/{id}/review` (403 on the caller's own card) |
| `routes:manage` | `POST /admin/stops`, `/admin/routes`, `/admin/routes/{id}/schedules`; the public website's cities and publishing: `GET/POST /admin/website/cities`, `PATCH /admin/website/cities/{id}`, `GET/PUT /admin/routes/{id}/website` |
| `trips:manage` | `POST /admin/trips`, `/admin/trips/from-schedule`, `/admin/trips/{id}/assign-driver`, `/assign-vehicle`, `/cancel` |
| `bookings:view_any` | `GET /admin/bookings`, plus the read-bypass on every passenger-owned booking/ticket/payment route above |
| `refunds:approve` | `GET /admin/refund-requests`, `POST /admin/refund-requests/{id}/approve`, `/reject`; `GET /admin/cancellation-requests`, `POST /admin/cancellation-requests/{id}/review` |
| `complaints:manage` | `GET /admin/complaints`, `POST /admin/complaints/{id}/resolve`, `/dismiss`; messages from the public website's forms: `GET /admin/website/enquiries`, `GET/PATCH /admin/website/enquiries/{id}` |
| `incidents:manage` | `GET /admin/incidents`, `POST /admin/incidents/{id}/resolve` |
| `sos:review` | `GET /admin/sos-alerts`, `POST /admin/sos-alerts/{id}/acknowledge`, `/resolve` |
| `users:manage` | `GET /admin/users`; `POST /admin/users/{id}/mfa/reset` (a lost phone: removes the authenticator app and recovery codes and signs the person out everywhere; never the caller's own, and a team member's needs `admins:manage` and a rank at least theirs) |
| `users:suspend` | `POST /admin/users/{id}/suspend`, `/reactivate` |
| `withdrawals:review` | `GET /admin/withdrawals`, `POST /admin/withdrawals/{id}/approve`, `/reject`, `/complete`, `/fail`; `GET /admin/held-earnings`, `POST /admin/held-earnings/{id}/release`, `/refuse` |
| `reports:view` | `GET /admin/reports/overview` |
| `payments:review` | Read-bypass only (no dedicated admin payment-list route yet — `GET /payments` as an authenticated user plus this permission would need a small addition to list *any* user's payments; today it only unlocks reading a specific payment by id if you already have it). |
| `trips:monitor_live` | Read-bypass only, on the live-tracking routes above. |

## Two-step sign-in and step-up

Admins, staff, super admins and fleet owners must use two-step sign-in once
`MFA_ENFORCED` is on (off until the dashboard and the fleet app support it).
Until they set it up they get `403 MFA_SETUP_REQUIRED` everywhere except
`/auth/*`, `GET /users/me` and `GET /admin/me`. Anyone else may switch it on.

With it on, these also need a code entered in the last
`MFA_STEP_UP_SECONDS` (15 minutes), else `403 STEP_UP_REQUIRED`; signing in
with a code counts, and `POST /auth/mfa/step-up` renews it:
`POST /admin/wallets/{id}/adjustments`, `POST /admin/withdrawals/{id}/approve`,
`POST /admin/held-earnings/{id}/release`, `POST /admin/second-approvals/{id}/approve`, `PATCH /admin/settings`,
`POST /admin/admins`, `PATCH /admin/admins/{id}`, `POST /admin/users/{id}/mfa/reset`.
An admin without two-step sign-in isn't asked while it isn't enforced.

## Defined but not yet wired to any route

`Permission.WALLET_ADJUST`, `SYSTEM_SETTINGS_MANAGE`,
`FEATURE_FLAGS_MANAGE`, and `AUDIT_LOGS_VIEW` have existed in
`app.core.permissions.Permission` since Phase 1 (scaffolded ahead of the
features that would use them) but no endpoint checks any of them yet —
there is no manual wallet-adjustment endpoint, no system-settings store,
no feature-flag store, and no structured audit-log table in this
codebase. Documented here rather than silently omitted; each would need
its own domain model before a route enforcing the permission would mean
anything.
