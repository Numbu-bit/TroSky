# Changelog

Notable changes to the TroSky admin dashboard, newest last. The dashboard as first built (phases 1 to
6: every screen, demo mode, tests, Docker image) is described in the README.

## 2026-10-11 - Live on Vercel, checked on every pull request

- **Continuous integration on `main`:** `.github/workflows/admin-dashboard.yml` runs lint, the
  format check, typecheck, unit tests with coverage, the production build checks, the end-to-end and
  accessibility tests on a demo build, and the Docker image. It had only been on the
  `admin-dashboard` branch, so pull requests touching the dashboard got no checks.
- **Deploys on Vercel against the Render backend:** `vercel.json` (build, SPA fallback, asset
  caching, and the nginx image's security headers). Two projects from the same folder: the live
  dashboard, and one in demo mode (README, "On Vercel"). `render.yaml` lets the dashboard's address
  call the API (`CORS_ALLOWED_ORIGINS`).
- **Sign-in on a sleeping server:** when a sign-in waits more than 6 seconds, the page says the
  server is waking up (Render's free plan sleeps after 15 quiet minutes, and the first request then
  takes up to a minute).
- **LF line endings in every checkout** (`.gitattributes`): on Windows, Git could check files out
  with CRLF, and the format check then failed on almost every file.

## 2026-10-14 - Sessions survive a failed renewal; the live feed comes back

- **No more sign-out over a passing error:** when the access token expired and renewing it met a
  network error, a server or gateway error (5xx) or a rate limit, the dashboard signed the admin out
  and deleted a refresh token that was still good. Only the backend refusing the token ends the
  session now; otherwise the request fails with "try again in a moment" (queries retry by
  themselves) and the session is renewed once the server answers.
- **The live feed reconnects after the token expires:** the backend ends the stream once the access
  token it was opened with expires (they last 15 minutes), and the dashboard stopped there, polling
  for the rest of the session while saying it was reconnecting. It now renews the token if needed
  and reconnects.

## 2026-10-17 - The TroSky logo

- **TroSky's pin logo replaces the placeholder bus icon** in the sidebar, on the sign-in page and
  as the browser tab icon (`public/favicon.svg`, which all three use). It's redrawn as SVG from the
  logo artwork, in the artwork's own colours, so it stays sharp at every size. It sits on a light
  rounded tile because the pin's navy would disappear against the navy sidebar and sign-in page.
  The wordmark version (name and tagline) isn't used: the name is already written beside the icon,
  and the sidebar folds down to the icon alone.

## 2026-11-08 - Security updates, maps on MapLibre 6, and a lost click in search

- **Every open security alert is fixed** (`npm audit` finds none): MapLibre GL 5 to 6 (a critical
  cross-site scripting hole through a map's attribution text, which comes from CARTO's style), Zod,
  Vite and undici. `minimatch` is forced past its advisory for `typescript-estree`, which still asks
  for the old version; remove that `overrides` entry once it asks for 11.
- **Maps on MapLibre 6:** it can't find its worker in a bundled app, and without one a map shows its
  markers on a blank background, with no error until the page runs. `MapView` now tells it where the
  worker is, and `check:build` fails if the worker isn't in the build. The security policy no longer
  allows workers from `blob:`, which only MapLibre 5 needed.
- **A click in the global search could be lost:** each new search swapped the results for a spinner,
  so a click arriving at that moment did nothing. The results now stay until the next ones arrive.
  This is what made the "finds a vehicle by its plate" test fail about one run in three.

## 2026-11-09 - Confirming document dates

- **Admins can accept a document with the date printed on it, or send it back with a reason,** on
  the approvals screen and on a driver's or vehicle's page. Nothing recorded these dates before, so
  the insurance dates on the fleet pages were always empty. Insurance can't be accepted without a
  date. Drivers are warned and blocked by the dates accepted here, and accepting a later one
  unblocks a driver at once (backend PR #69).

## 2026-11-10 - Availability instead of Now

- **The fleet lists say "Availability" where they said "Now",** in the vehicles and drivers columns,
  their filters and the record pages, and a vehicle or driver not on a trip is **Available** rather
  than **Free**. The filter's empty choice is now "Any availability".

## 2026-11-10 - The top bar stays put on wide pages

- **Scrolling a wide page sideways no longer slides the top bar over the sidebar and its logo.**
  The page column grew to fit its widest row (on Driver performance, by 174 px at 1280 px wide), so
  the whole window scrolled sideways and took the top bar with it. The column now keeps to the space
  beside the sidebar, tables scroll in their own box, and anything else still too wide scrolls in
  the content area.
- **Dispatch, What drivers did: a trip's link says "View"** rather than "Open".

## 2026-11-29 - Passengers' actions show up without a reload

- **New bookings, payments, cancellations, expired holds, refund and cancellation requests,
  sign-ups, incident reports and ratings refresh their screens as they happen,** from the
  backend's new live events. Before, only SOS alerts, complaints, approvals, fraud flags and
  drivers' answers did; the Bookings list refreshed on nothing at all.
- **The open page re-checks what it shows every minute** (every 5 minutes with data saver on), in
  case the live stream missed something while reconnecting, or nothing announces the change.

## 2026-12-02 - minimatch security fix

- **`minimatch` 11.0.5 to 11.0.10** in the lint tooling (`@typescript-eslint/typescript-estree`,
  through the `overrides` entry, now `^11.0.7`). 11.0.0 to 11.0.6 compile long wildcard patterns in
  quadratic time (Dependabot alert 20, high). Lint and build tooling only: nothing in the shipped
  dashboard uses it.

## 2026-12-04 - The live feed opens with a ticket, and comes back sooner

- **The live feed no longer puts the sign-in token in its address.** It asks the backend for a
  one-time ticket (`POST /auth/ws/ticket`) before each connection and opens the stream with that,
  so the token stops appearing in the dev server's log (where a pasted log showed it) and in any
  proxy's. The stream is also no longer dropped and reopened every 15 minutes when the token
  expires.
- **After a network drop it reconnects as soon as the browser is back online or the tab is shown
  again,** instead of at the end of a wait that grows to a minute.
- **`openapi/openapi.json` and `src/api/schema.d.ts` refreshed from the backend:** 9 routes added
  since November, none removed.

## 2026-12-04 - react-router and cross-spawn security fixes

- **`react-router` 7.18.4 to 7.18.5** (and `package.json` now asks for `^7.18.5`). 7.18.4 has two
  advisories, both in React Router's server features, which the dashboard doesn't use (it is a
  browser-only app with no React Router server): prototype pollution in the vendored turbo-stream
  deserializer (Dependabot alert 21, high) and a denial of service from route-manifest path
  expansion during server rendering (alert 22, high).
- **`cross-spawn` 7.0.6 to 7.1.2** in the lint tooling (ESLint). Before 7.1.0, arguments passed to
  a batch file on Windows could run other commands (alert 23, critical). Development tooling only:
  nothing in the shipped dashboard uses it.

## 2026-12-07 - The public website: what it shows, and its enquiries

- **Network, Website (`/network/website`):** the cities the public website lists routes under. Add
  a city (it starts hidden), rename it, and publish or hide it, with how many of its routes the
  website shows. Needs `routes:manage`.
- **A route's page has a Website section:** the city it is listed under, whether it is published,
  why it isn't on the website when it isn't (not published, no city, city hidden, retired), and its
  page address. The routes list has a Website column.
- **Enquiries (`/enquiries`, under Support):** what people send from the website's contact, partner
  and city-request forms, newest first, filtered by status (new first) and kind. An enquiry shows
  how to reply (call or email), the details and the team's status and notes. Needs
  `complaints:manage`. New ones arrive live (`enquiry.received`).
- **Demo mode** has two cities (Accra published, Kumasi hidden with its routes ready) and sixteen
  enquiries.
- **`openapi/openapi.json` and `src/api/schema.d.ts` refreshed from the backend** (backend PR #134):
  10 routes added, none removed.

## 2026-12-12 - Enquiries from people who want to drive

- **Enquiries of kind "Driver"** come from the sign-up form on the website's Drive page, while the
  app is not in the stores. The list shows where they drive and what they drive ("Drives in Madina
  (minibus)"), the Kind filter has "Driver", and an enquiry shows "Where they drive" and "What they
  drive". Call them back to sign them up in the app.
- **Demo mode:** some of the sixteen enquiries are from drivers.
- **`openapi/openapi.json` and `src/api/schema.d.ts` refreshed from the backend** (backend PR
  #136): the `driver` enquiry kind; no routes added or removed.

## 2026-12-13 - Does a driver have a vehicle? "Fleet owner" enquiries

- **Driver enquiries say whether they have a vehicle** (backend PR #138): the website's driver
  sign-up now asks. The list adds it to the driver's line ("Drives in Madina (minibus) · Needs a
  vehicle"), and an enquiry shows "Has a vehicle": owns one, drives for an owner, needs one, or
  "Not asked" for driver enquiries sent before the question existed.
- **"Vehicle owner" enquiries are now "Fleet owner"**, as the website now calls them (its page moved
  from `/partners` to `/fleet-owners`).
- **Demo mode:** driver enquiries have an answer, and enquiries come from the website's new pages.
- **`openapi/openapi.json` and `src/api/schema.d.ts` refreshed from the backend** (PR #138):
  `vehicle_access`, no routes added or removed.

## 2026-12-18 - Vite 8.3.7: the development server's security fix

- **Vite 8.3.6 -> 8.3.7** (GHSA-p4f5-76q4-ffq7, critical; GitHub's Dependabot alert 26): a
  development server reachable over the network (`vite --host`) could be made to run code. Only
  development is affected: what Vercel and Docker serve is the built dashboard, static files. Its
  bundler Rolldown moves from 1.2.16 to 1.2.19, as 8.3.7 requires, and the lockfile now also lists
  optional WebAssembly builds (installed only on that platform). No other package changes.

## 2026-12-18 - "View trip"

- **Links to a trip say "View trip"** rather than "Open the trip" (a booking's drawer and a
  complaint) or "Open trip" (the live map's trip drawer).
- **Revenue: "1 payment"** rather than "1 payments" in the notes of By hour of the day, By route and
  By fleet.

## 2026-12-19 - semver security fix

- **`semver` 6.3.1 -> 6.3.2 and 7.8.5 -> 7.8.6** (GHSA-rfgr-cjwv-66j6, moderate: a range string built
  to be slow could hang the parser). Only in the build and lint tools (`@typescript-eslint`, Babel),
  never in what the browser loads. `npm audit` now finds 0 vulnerabilities. Lockfile written by npm 10,
  as CI uses.

## 2026-12-19 - Approvals: Ghana Cards to check

- **A "Ghana Cards" queue on the Approvals screen** (backend PR #187), for people who sent their card
  for the optional verified badge in the app. The card and the selfie are side by side, with the
  number in full, the name on the account and how many times they have sent a card. "Verify" needs
  four checks ticked; "Reject" needs a reason, which the person sees, and deletes both photos.
- **New permission `identity:verify`** ("Check Ghana Cards"), on the team page with the others. Admins
  have it by default; staff need it given to them. Without it the queue isn't shown.
- **A card that already verifies another account** shows a warning and can only be rejected. An
  admin's own card is left to someone else.
- **Opening a card is recorded in the audit log**, so the page asks for one only when it is chosen:
  the oldest doesn't open by itself, and the minute-by-minute refresh leaves it alone. The photos have no "open in a new tab", as the link
  would stay in the browser's history.
- **Overview and the notification bell** count the cards waiting; the audit log has a "Ghana Cards"
  filter.
- **Demo mode** has five cards waiting, one of them already used by another account, and "A passenger
  sends their Ghana Card" in the demo menu.

## 2026-12-20 - Approvals: front and back, and papers first

- **The front and the back of a licence or Ghana Card are named** ("Ghana Card (front)") in a driver's
  documents, the review panel and its messages, once the app says which side a photo shows. Uploads
  without a side look as they did.
- **A driver can only be approved once the licence, Ghana Card and profile photo are each accepted.**
  The server now refuses otherwise (409 `DRIVER_DOCUMENTS_INCOMPLETE`) and says what is missing, which
  the approval window shows. A line under the checks says so beforehand. Demo mode still accepts
  everything in one go.
- Types regenerated from the backend (`side`, `reaches_pickup_at`, `max_wait_minutes`). In demo mode,
  "A driver applies" sends a Ghana Card in two photos.

## 2026-12-22 - Idle sign-out, own password, and safer approvals and money

- **A dashboard left alone signs out after 30 minutes**, asking "Are you still there?" 2 minutes
  before. All tabs share the time, and a laptop opened hours later is signed out too. While an SOS
  waits for someone it stays signed in. `VITE_IDLE_SIGN_OUT_MINUTES` changes the time; `0` turns it
  off for a wall display.
- **"Change password"** in the account menu. Other devices are signed out. A wrong current password
  is sent once only, so it doesn't count twice towards locking the account.
- **Approving waits for the documents.** "Approve" stays off until each required document is accepted
  and in date, for vehicles too, and the screen lists what is missing and why. The checks ticked are
  kept in the decision's note. A police report is shown as optional for drivers.
- **Fixed:** opening one document after another could leave the first one's "Accept" panel on the page
  above the second's.
- **Money:** admins can't adjust their own wallet or handle a payout to themselves; amounts of
  GH₵1,000 and over are typed again before they move; marking sent a payout you also approved says
  so.
- **Phone numbers in applications are masked** until asked for, as on the other pages.
- **Source maps are no longer built for production**, and a `Cross-Origin-Resource-Policy` header is
  sent.
- **Demo mode** refuses a driver without accepted documents, as the backend does; every driver
  waiting has sent a Ghana Card.

## 2026-12-22 - Several rows at once, and undoing a setting

- **Tick boxes in three lists.** Fraud flags: take them, or close them as false alarms with one
  reason. Complaints: take them. Trips that haven't left: cancel them with one reason, after a list
  of the trips and how many booked seats they have. Only rows on screen are ever acted on. What fails
  stays ticked, with the reason shown.
- The API takes one record at a time, so each row is its own request and its own audit log entry.
  Approvals have no tick boxes on purpose: every application needs its documents looked at.
- **"History" on each platform setting**: who changed it, when, why, from what to what. "Put back"
  sets the value from before a change, with a note in the audit log. It needs `audit_logs:view`.
- **Safer on a busy day:** a colleague's complaint or flag can't be ticked, only taken over from its
  own page. Each trip is looked at again just before it is cancelled, so one that has just left is
  left alone. "Put back" stops when someone changed the setting meanwhile. The history of the SOS
  contacts shows their numbers.
- **Closing a complaint says that the passenger reads the note.**
- **Idle sign-out:** `VITE_IDLE_SIGN_OUT_MINUTES` is 30 unless it is a number (5 at least; 0 is off),
  and it also works in browsers that block storage.

## 2026-12-22 - The backend knows when the admin was last active

- **Every API request sends `X-Last-Activity`**: when the admin last touched the dashboard, in any
  tab (the time the idle sign-out already keeps). The backend ends a team member's session after 30
  idle minutes, counted from that time, so background refreshes and polling no longer keep an
  unattended session open. Nothing is sent before a first touch or when signed out; the backend
  then counts from the request itself.

## 2026-12-22 - Driver pay on hold, and second approvals

- **"Driver pay on hold"** (Money, `withdrawals:review`): a driver's pay for passengers whose ticket
  was never scanned waits here. Open the trip, then pay it or refuse it with a reason. Refusing does
  not refund the passenger.
- **"Second approvals"** (Money): payouts and wallet changes of GH₵1,000 or more, and changes to the
  fees or the drivers' share, need a second admin since backend PR 218. The dashboard had no screen
  for it and said "Approved" or failed when the backend answered "waiting". It now says that another
  admin has to approve, and that admin does it here. The one who asked can only withdraw it.
- Both show on the overview and in the notifications while something waits.
- `openapi.json` is up to date with the backend: website messages asking to delete an account show as
  "Delete an account".

## 2026-12-22 - Lost items, and what passengers write back

- **"Lost item" is a complaint category** of its own, with a filter.
- **A passenger's reply shows in the complaint** as "From the passenger". Writing back on a resolved
  complaint opens it again (In review), so it returns to the open list.

## 2026-12-22 - Passengers who weren't there

- **"Not there" beside each passenger** of a paid booking while its trip is on the road. There is no
  refund: the booking moves to the next vehicle on the same route, waits for one with a free seat, or
  ends after the last miss. The booking says how often they missed a vehicle, and cancelling it says
  there is no refund.
- The live feed shows no-shows as they happen, and "Passenger wasn't there" is in the drivers' log.

## 2026-12-22 - Rides people want and can't have yet

- **Network has a "Waiting list" tab**: rides whose vehicles are all full, with how many people and
  seats, per day, the most wanted first. Adding a trip there tells the people waiting, in turn.
- **And a "Route requests" tab**: rides passengers asked for that TroSky doesn't run, counted, with
  their notes and without names. Marking one as added tells everyone who asked.

## 2026-12-22 - Cash, and the discount for paying in the app

- **Two new settings:** the discount for MoMo, card and wallet, and how much a driver may owe TroSky from
  cash trips before they get no more of them. Changing either needs a second admin. The feature flag
  `cash_payments` switches cash off.
- **Fraud** has a new rule: a driver often saying passengers didn't pay their cash.
- **Revenue** shows the discounts given and what drivers owe TroSky now. Payments can be filtered by
  "Cash".
- **A booking** shows the discount, and what the driver said about the cash. Cancelling one whose cash
  was never handed over says that there is nothing to refund.

## 2026-12-23 - Two-step sign-in

Needs the backend's two-step sign-in (PR #235) on the server it talks to.

- **Signing in:** for an account with two-step sign-in on, the password is followed by a code from
  the authenticator app, or a recovery code ("Use a recovery code"). A wrong code says how many
  tries are left; after the last, or after 5 minutes, the password is asked for again.
- **"Two-step sign-in" in the profile menu** (`/me/two-step`): set it up with a QR code (or a key
  to type in), a first code, then 10 recovery codes to copy or download, shown once. Once on: new
  recovery codes, and switching it off, each with a code; the warning when 3 or fewer codes are left.
- **Step-up:** when a money or team change is refused for want of a fresh code (`STEP_UP_REQUIRED`,
  every 15 minutes), a dialog asks for one and the change is sent again, the same request with
  the same `Idempotency-Key`. Cancelling answers the change with the refusal.
- **When the server makes it compulsory** (`MFA_ENFORCED`), an admin without it sees only the set-up
  until it's on.
- **Accounts:** "Two-step sign-in: On/Off", and "Reset two-step sign-in" for a lost phone
  (`users:manage`, not your own account): signs them out everywhere.
- **Second approvals (GH₵1,000 and over, backend #218):** a wallet adjustment, payout approval or
  money setting that the API sends for a second admin's approval (202) now says so, instead of
  being read as done.
- **Caught up with the API:** `openapi/openapi.json` and the types refreshed; the website's
  "Delete my account" enquiries have a label; the demo answers the SOS `reason` and vehicles'
  `is_active`. The demo API does two-step sign-in with real authenticator codes (RFC 6238).
- New dependency: `qrcode-generator` (MIT, no dependencies) draws the QR code as SVG.

## 2026-12-23 - Drivers keep 75%

- **Demo mode uses the new driver share,** 75% of the fare (80% before).

## 2026-12-23 - Three moves after a missed vehicle

- **A booking is moved to a next vehicle up to three times.** After that the passenger has five minutes to
  cancel, then the system does. The booking says so and until when, and staff can cancel it at once.

## 2026-12-23 - The platform fee is part of TroSky's share

- **Settings:** "Platform fee" is a percentage of the fare inside TroSky's 25% (3%), and no longer adds to
  the price. "Extra charge per seat" (0, was "Platform fee per seat" at GH₵0.50) is what would be added on
  top. The drivers' share and the platform fee can't add up to more than 100%.
- **Revenue and payments** still show platform fees: the 3%, plus the fee on top that older bookings paid.
  A booking's money lists a platform fee only when the passenger paid one on top.

## 2026-12-26 - 90% back after the last missed vehicle

- **A booking that missed its last vehicle** shows how much goes back to the passenger (90% of what they paid),
  when staff cancel it, in the refund queue and in Cancellations, where that refund can't be unticked. The
  driver and TroSky share the rest.
