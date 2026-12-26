# TroSky Design Decisions

Product decisions that settle questions the Figma Make file leaves open. These rules override any conflicting note in `design-tokens.md`, and they apply to every screen.

| # | Topic | Decided | Status |
|---|---|---|---|
| 1 | Logo | 30 Sep 2026 | In force (`TroskyLogo`), until a designer-exported SVG replaces the images |
| 2 | Sizing | 30 Sep 2026 | In force |
| 3 | Button states | 30 Sep 2026 | In force (`TroskyButton`) |
| 4 | Splash timing | 1 Oct 2026 | In force (`launchDestinationProvider`) |
| 5 | Insets | 1 Oct 2026 | In force (reference: Onboarding) |
| 6 | Sign-up flow | 1 Oct 2026 | Decided; built in Step 7 |
| 7 | Driver entry | 1 Oct 2026 | Decided; built in Step 7 |
| 8 | Onboarding quirks | 1 Oct 2026 | Kept as designed; to raise with the designer |
| 9 | Offline start | 1 Oct 2026 | In force (`SessionController`) |
| 10 | OTP sign-in | 1 Oct 2026 | In force (Sign in screen) |
| 11 | Welcome button label | 1 Oct 2026 | In force (Welcome screen) |
| 12 | Passenger navigation | 1 Oct 2026 | In force (`PassengerShell`, `TroskyTabBar`) |
| 13 | Map | 1 Oct 2026 | In force (`HomeMap`); needs a tile provider before launch |
| 14 | Vehicle pins | 1 Oct 2026 | In force; G16 landed, so live mode shows real vehicles |
| 15 | Favourite routes | 1 Oct 2026 | In force; G4 landed, so they come from the backend |
| 16 | Subscribe banner | 1 Oct 2026 | In force (`Feature.subscriptions`) |
| 17 | Emoji | 1 Oct 2026 | In force |
| 18 | SOS on Home | 1 Oct 2026 | In force (SOS placeholder); G19 landed in 0.13.0, used when the SOS screen is built |
| 19 | Search entry screen | 2 Oct 2026 | In force (`SearchScreen`, P-02) |
| 20 | Fare display | 2 Oct 2026 | **Ended 10 Oct 2026**: G20 landed (backend 0.13.0), live shows the full design |
| 21 | Approaching / passed | 2 Oct 2026 | **Ended 10 Oct 2026**: G21 landed, live shows the full design |
| 22 | Filter pills | 2 Oct 2026 | In force; since 10 Oct 2026 the backend sorts and filters |
| 23 | Passenger names | 2 Oct 2026 | In force (`SeatSelectionScreen`) |
| 24 | Price on the seat screen | 2 Oct 2026 | **Ended 10 Oct 2026**: the fare quote landed, live shows the full design |
| 25 | Seat layout | 2 Oct 2026 | In force (`SeatMapLayout`) |
| 26 | Admin web | 11 Oct 2026 | In force: `apps/admin_web` removed |
| 27 | Sign-up location | 20 Oct 2026 | In force (`SignUpLocator`, Your details S-06) |

## 1. Logo

**The logo in the Figma screens is the official TroSky logo.** It is a green pin with a front-view bus and an italic "TroSky" wordmark.

The Figma Make code draws it from two raster images:

| Figma import | Source file (`design/figma-make/src/imports/`) | Used for |
|---|---|---|
| `troSkyLogoBright` | `Screenshot_2026-08-02_124000.png` | Full logo on the white splash card, 200 px wide |
| `troSkyLogo` | `WhatsApp_Image_2026-07-29_at_16.20.47.jpeg` | Small logo (for example in headers and inside the QR code) |

`TroskyLogo.bright()` and `TroskyLogo.mark()` in `trosky_ui` use these images, copied unchanged to `packages/trosky_ui/assets/logo/`:

| Widget | Asset | Pixels | Largest use | Sharpness |
|---|---|---|---|---|
| `TroskyLogo.bright()` | `trosky_logo_bright.png` | 611 × 277 | 200 px wide on the splash card | About 3 px per logical px, enough for 3× screens. It is a screenshot, so edges are slightly soft when zoomed in |
| `TroskyLogo.mark()` | `trosky_logo_small.jpg` | 853 × 271 | 36 px tall (admin) | 7.5 px per logical px at 36 tall. JPEG with a dark background baked in and no transparency |

Both images carry the tagline "Your Journey. On Tiine. Every Tiine." with the "Tiine" typo. It is part of the artwork, so it stays until the SVG arrives.

Replace them with the designer-exported SVG when it exists (`TODO(logo)` in `trosky_logo.dart`).

**Not used:** `design/assets/trosky-logo.svg` and `design/assets/trosky-icon.svg`, and their copies in `packages/trosky_ui/assets/logo/`. They are **not the brand logo**. They show a navy pin, a side-view bus and an upright wordmark. They stay in the repo for reference only, and `trosky_ui` doesn't bundle them. Do not use them in any screen.

## 2. Sizing

- **1 CSS px in the Figma code = 1 Flutter logical px.** Use every size, spacing, radius and font size exactly as the design gives it.
- **Don't scale by screen width.** The design is drawn on a 312 px wide screen (see "Frame" in `design-tokens.md`). Real phones are wider, and sizes stay the same on them.
- **Layouts stretch horizontally to fill the screen.** Full-width elements take the real screen width. Fixed-size elements keep their design size.
- **Content must fit a 360 px wide phone without overflow.**
- **Respect the phone's text-size setting.** Don't clamp or ignore `TextScaler`. Every screen must have no overflow at 1.3× text scale.

## 3. Button states

The Figma code defines no pressed, disabled or loading state for buttons. The states built in Step 3 in `TroskyButton` are approved as they are:

| State | Look |
|---|---|
| Pressed | The shadow is removed. The green variants switch to `greenDark`. |
| Disabled (`onPressed` is null) | 70 % opacity (`TroskyOpacity.disabled`) and no shadow, following the "Go Offline" button in D1. |
| Loading | A spinner in the label colour replaces the label, and taps are ignored. Screen readers hear "<label>, loading". |

## 4. Splash timing

The splash's 1.5 s minimum is a **soft target**. The timer starts when Flutter reports that its first frame is drawn (`firstFrameShown` in `launchDestinationProvider`). Android removes its own launch screen a little after that and fades it out, and Flutter can't see either step.

Measured on a TECNO BG6 (Android 13) on 1 Oct 2026, the splash was on screen for about 1.3 s: a 0.18 s fade-in, then about 1.1 s fully visible. **This is accepted.** Don't add a native Android hook to stretch it to a full 1.5 s.

## 5. Insets

This is the standard for every screen. **The phone's real status bar and home bar replace the bars drawn in the Figma frames.**

- **Top:** keep the design's spacing. The drawn `StatusBar` is 48 px, so content starts 48 px from the top, unless the phone's own status bar is taller.
- **Bottom:** keep the design's bottom padding (for example `pb-6` = 24 px under the last button), unless the phone's own bottom inset is larger, such as with three-button navigation.

The reference implementation is `OnboardingScreen`. In code that is `max(design spacing, MediaQuery.viewPadding)` for the top and for the bottom.

## 6. Sign-up flow

**The backend stays as it is.** The frontend adapts to its endpoints.

1. **Welcome** (Sign Up, S-06): phone number, as designed.
2. **Your details:** full name, email and password. This screen is not in Figma, so it is built from existing `trosky_ui` components.
3. **OTP:** the code sent to the phone.
4. **Signed in.**

## 7. Driver entry

**There is no role-chooser screen.** The Welcome screen gets one small link: "Driving for TroSky? Sign up as a driver". The link switches the app mode to driver and runs the same sign-up flow with `role=driver`.

## 8. Onboarding quirks

The quirks in the onboarding illustrations and layout stay as designed. They are listed in the Step 5 report, for example "YOUR SEAT" being wider than its pill and every weekday being ticked. They will be raised with the designer later.

The illustration labels ("YOUR SEAT", "price drops", "July 2026" and so on) stay untranslated for now.

## 9. Offline start

**When the app starts with a saved session but no network, it opens Home in an offline state.** The last `GET /users/me` is cached on the device so Home can show who is signed in, with an offline banner and a Retry.

The app signs the user out **only when the backend rejects the session**:
- 401 on refresh (including `REFRESH_TOKEN_REUSE_DETECTED`)
- `ACCOUNT_SUSPENDED`

It **never signs out because of a network error**. Timeouts, no connection and server errors keep the session.

## 10. OTP sign-in

Signing in with a one-time code is kept as a **secondary** option. It is reached from the Sign in screen through **"Forgot password? Sign in with a code"**. This is the only way to recover an account until backend gap G1 (password reset) is fixed.

The backend sends nothing to a number with no account but answers the same way (see the Step 6 report). So once the 60 s resend cooldown ends, the code screen shows **"No code? Check this number has a TroSky account."**

## 11. Welcome button label

The Welcome screen's main button says **"Continue"** instead of the design's "Send OTP", because no code is sent at that step. The code is only sent after "Your details" (decision 6). Everything else on the Welcome screen follows the design.

## 12. Passenger navigation

The passenger app has a **bottom tab bar: Home, Trips, Wallet, Profile.** The passenger designs have no tab bar, so it is styled exactly like the one in Driver Home (D1): emoji over a 10 px label, green for the selected tab with a 16 × 3 bar under it. Wallet takes D1's 💰, which D1 uses for Earnings.

Trips, Wallet and Profile are placeholders for now. "Sign out" is on the Profile placeholder. Android back on Home leaves the app; on another tab it goes back to Home first.

## 13. Map

The map is **flutter_map with OpenStreetMap tiles**, because the design embeds OpenStreetMap. The tile URL comes from the build settings (`MAP_TILE_URL`, see `env/README.md`), and the map always shows "© OpenStreetMap contributors".

**The public OpenStreetMap tiles are for development only.** Their usage policy doesn't allow an app's production traffic, so a tile provider (hosted or our own) is needed before launch. Changing `MAP_TILE_URL` is enough to switch.

## 14. Vehicle pins

The Home map shows vehicles as the design's `BusPin` (Shared.tsx): green, or amber when 2 seats or fewer are free.

- **Mock mode:** the mock backend places three vehicles around the map centre, where the design draws them.
- **Live mode:** only vehicles from `GET /vehicles/nearby` (backend gap G16). **Never show invented vehicles in live mode.**

G16 landed in backend 0.12.0 (1 Oct 2026), so live mode shows real vehicles out on trips with a GPS ping from the last 5 minutes. With none, the map has no pins.

## 15. Favourite routes

The rule was: keep favourite routes on the device until backend gap G4 exists; when there are none, show a short empty line instead of the chips.

G4 landed in backend 0.12.0 (1 Oct 2026), so favourites come from `GET /users/me/favourite-routes`. The last list is kept on the device for offline starts. The empty line still applies.

## 16. Subscribe banner

The "Subscribe your commute" banner on Home is behind the feature flag `subscriptions` (`FEATURES` in the build settings). By default it is **on in mock mode and off in live mode**, because the backend has no subscriptions (gap G14) and the product decision is still open.

## 17. Emoji

The design's emoji stay exactly as drawn (👋, 🔔, the tab bar's 🏠 🗺️ 💰 👤, and so on). They render with the phone's emoji font.

## 18. SOS on Home

The SOS button on the Home map opens the SOS screen (a placeholder for now). The backend can only raise an SOS for a trip (`POST /trips/{trip_id}/sos`), but the Home design shows SOS at all times, so backend gap G19 asks for an SOS without an active trip.

## 19. Search entry screen

The screen where the passenger enters a journey (P-02) **is not in Figma**. It is built from existing components in the style of the Search Results header (P6): the navy header with the round back button, the from/to block, and the filter-pill style for "Now" / "Schedule".

- **From** is "Current location" by default: the search sends the phone's position (`pickup_latitude`/`pickup_longitude`) and the backend picks the stop to board at. The passenger can choose a stop instead. Without location permission, From must be a chosen stop.
- **To** is required.
- Stops are found by name (`GET /stops?q=`, 2 characters or more, after 300 ms without typing). Below the fields: favourite routes (a tap fills both fields), nearby stops, and the last 5 searches (kept on the phone).

## 20. Fare display

> **Ended 10 Oct 2026.** G20 landed in backend 0.13.0: every search result has `fare {current, solo, minimum, platform_fee, total, …}` for the passenger's pickup and drop-off. Mock and live now follow one rule:
> - The main price is `fare.current` (one seat; since decision 101 nothing is added to it).
> - The solo fare is crossed out and "Save X%" shows, with X = (solo − current) / solo rounded to a whole percent, **only when solo is higher than current**. When they're equal (nobody to share with yet) neither shows; when the saving rounds to 0 %, only the crossed-out price shows.
> - A result without `fare` (an older backend) shows `fare_amount`.

What applied until then:

- **Live mode:** the backend's `fare_amount` is the main price. The crossed-out solo price and "Save X%" show only when the API provides a solo and a shared fare for the passenger's stretch (backend gap G20).
- **Mock mode:** the full design: ₵38 crossed out, ₵14, "Save 63%".

## 21. Approaching and passed vehicles

> **Ended 10 Oct 2026.** G21 landed in backend 0.13.0: trips already on the road are in the results, with `vehicle_eta_to_pickup_minutes` and `has_passed_pickup`. Mock and live now show the full design whenever a vehicle is on the road:
> - The banner shows when any result is approaching or has passed the stop.
> - A vehicle on the road gets "~N min away · approaching your stop". A trip that hasn't set off still gets "Board at <stop> · <distance> away" in that slot.
> - Passed vehicles are greyed "Passed" cards behind "Show N vehicles that already passed your stop". The backend sends them **last**, so that block now closes the list instead of following the approaching vehicles as in P6.

What applied until then:

The "Showing vehicles still approaching your stop" banner, the "~N min away · approaching your stop" badge, the "Passed" cards and the "Show N vehicles that already passed your stop" button appear **only when the API provides them** (backend gap G21).

In live mode the badge slot shows where the passenger boards, from the search result, in the same badge style: **"Board at Accra Madina · 350 m away"**. It is left out when the result has no pickup stop. Mock mode shows the full design.

## 22. Filter pills

| Pill | Does |
|---|---|
| **Now** (default) | Departures from now, today |
| **Schedule** | Pick a date and time; departures from then, that day |
| **Cheapest** | Sorts the loaded results by price |
| **Fastest** | Sorts the loaded results by arrival time (ETA), then departure |
| **Minibus** | Shows only minibuses (`vehicle_type`) |

Now and Schedule pick the time; Cheapest and Fastest pick the order (tap again for departure order); Minibus is an on/off filter. Several pills can be on at once.

**Since 10 Oct 2026 (backend 0.13.0) the backend sorts and filters**, across every page rather than the loaded ones: Cheapest sends `sort=cheapest` (lowest current fare), Fastest `sort=fastest`, Minibus `vehicle_type=minibus`. The backend's **fastest is the shortest scheduled ride**, not the earliest arrival as first written above. Vehicles that passed the stop always come last.

**"BEST MATCH"** is the first card after sorting that can still be booked (free seats, not passed).

## 23. Passenger names

The design has no passenger-details step (P-06 is skipped for now). A booking names one passenger per seat:

- **Seat 1:** the signed-in user's full name and phone number.
- **Every other seat:** "<first name>'s guest 2", "<first name>'s guest 3" and so on, with no phone number.
- **At most 10 seats** per booking, the backend's limit.

## 24. Price on the seat screen

> **Ended 10 Oct 2026.** The seat screen prices the choice with `GET /trips/{id}/fare-quote` for the passenger's stops and the number of seats (one when none is chosen), in mock and live mode alike:
> - "You pay now" (or "₵X × N seats") and the big price are `current` × seats. The booking response's `fare_amount` is the same number, and so is its total since decision 101 (before the 5% MoMo and card discount).
> - The solo fare × seats is crossed out only when it's higher than `current`. "↓ Drops to ₵<minimum> / as more riders join" shows only when `minimum` is lower than `current`. No "Estimated" label.
> - The quote is fetched again with every 10 s seat refresh and whenever the number of seats changes (the backend shares the fare within a group too). The price flashes when it changes. While a new quote loads, the last one stays.
> - If the quote fails, the search result's `fare` is used, so the screen stays usable.

What applied until then:

- **Mock mode:** the full design. The fare drops as other riders book, the solo price is crossed out, and "↓ Drops to ₵6.00 / as more riders join" shows. The price flashes green when it changes (`.anim-price`).
- **Live mode, until backend gap G20:** the trip's fare × the seats chosen, with a small "Estimated" label where the "Drops to" badge would be. No crossed-out price and no "Drops to". The exact total, with the platform fee, comes from the booking response on the next screen.

## 25. Seat layout

The seat map is drawn from `GET /trips/{id}/seats` (`row_number`, `column_number`, `seat_type`), not from the design's fixed 14 seats. Each seat sits in its row and column; a missing seat leaves its place empty, so seats line up in columns.

The backend has no aisle field: a layout is just seats on a grid, and `seat_type` (`standard`, `vip`, `window`, `aisle`) is optional. The aisle is found in this order:

1. **A column with no seats in most rows** (such as column 3 in a 2 + 2 bus coded as 5 columns) is the aisle. A seat in it (the middle of a back bench) is drawn in the aisle's place.
2. Otherwise, **two neighbouring columns of `aisle` seats**: the aisle is between them.
3. Otherwise, by width: **4 columns → between 2 and 3** (as in the design); 3 columns → between 2 and 3 (2 + 1); 5 or more → after the middle column; 1–2 columns → no aisle.

**A shorter last row** (fewer seats than the rows before it, such as the design's 2-seat back bench) is centred under the others without an aisle, as P7 draws seats 13 and 14. A grid wider than the card shrinks to fit.

## 26. Admin web

Admin web = React app in TroSky/admin-dashboard (Maahir). Flutter admin_web removed.

- The dashboard has its own README, tests and CI (`.github/workflows/admin-dashboard.yml`).
- `apps/admin_web` was only a placeholder ("TroSky Admin — setup OK"); its planned screens A-01 to
  A-14 are gone from `frontend-inventory.md`.
- `apps/fleet_web` stays for now; the fleet-owner app is decided later.

## 27. Sign-up location

Since backend 0.21.0 a **passenger** signs up only with the phone's position, and it must be in
Ghana (`PASSENGER_SIGNUP_COUNTRIES`, default `GH`; `422 LOCATION_REQUIRED` without one,
`422 LOCATION_NOT_SERVED` outside). Drivers are approved by an admin and send no position.

On **Create account** (S-06), for a passenger only:

1. **Without location permission**, the Home location sheet explains why first ("Confirm you're in
   Ghana"); only "Allow location" opens the phone's own dialog.
2. **One position:** the phone's last fix if it has one (a country check needs no precision),
   otherwise a fresh fix for up to 10 s.
3. **It goes only into `POST /auth/register`** (`latitude`, `longitude`). It is never stored on
   the phone (not in Home's location state, not in preferences), and the backend only checks it.
4. **No position, no request.** Under the form:
   - refused, or the server says `LOCATION_REQUIRED`: "TroSky needs your location once to confirm
     you're in Ghana." with **Try again**;
   - refused for good: the same, with "allow it in Settings", **Try again** and **Open settings**;
   - location off: the same, with "turn on your phone's location";
   - no fix in 10 s: "couldn't find your location";
   - outside Ghana (`LOCATION_NOT_SERVED`): "TroSky is only available in Ghana for now."

The mock backend checks the same outline as the backend (Ghana plus about 15 km, so Lomé passes and
Lagos doesn't).

## 28. Booking acceptance on Payment (P-07)

Since backend 0.20.0 a new booking is `awaiting_acceptance`: it holds its seats while the trip's
driver (or an admin) answers, by `expires_at` (`BOOKING_ACCEPT_TIMEOUT_SECONDS`, 120 s). Accepted,
it is `pending` with a new `expires_at` to pay by (600 s). Declined, or unanswered at the deadline,
it moves to another vehicle going the same way (a new `trip_id`, still waiting, a new deadline; up
to 3 moves) or ends: `cancelled` (declined) or `expired` (nobody answered).
`backend/app/services/booking_acceptance_service.py`.

Payment (Figma P-07, four screenshots) shows what `GET /bookings/{id}` says:

| State | When | Shows |
|---|---|---|
| Waiting | `awaiting_acceptance` | Pulsing dot, "Waiting for the driver to accept", countdown to `expires_at`, "Cancel request" |
| Moved | `awaiting_acceptance` on a new `trip_id` | Blue banner, "New vehicle assigned", the old time struck through, the new vehicle, time and seats, a new countdown, "Cancel booking" |
| Accepted | `pending` (or later) | Green banner if it was accepted while the screen was open; "Pay within" the new `expires_at` |
| Not accepted | `expired` or `cancelled` while waiting | "No driver accepted your booking", "Search again", "Back to Home" |

1. **Polling:** every 5 s while waiting (or moved). After a failed poll the gap doubles to 10 s,
   then 20 s, at most 30 s; with no connection, "No connection. We'll keep checking." shows until
   a poll succeeds. In the background (app paused) nothing is polled; on return the booking is read
   at once, also when accepted (an admin can still take an accepted booking back). Leaving Payment
   stops it (the controller is disposed with the screen).
2. **The countdown** runs on the phone's clock to `expires_at`. At 0:00 it keeps waiting: the
   backend moves or ends the request within its 15 s sweep, and the next poll shows which.
3. **"2-minute response window":** the API doesn't send `BOOKING_ACCEPT_TIMEOUT_SECONDS`. For a
   booking just made, `expires_at − created_at` is exactly that (the request opens with the
   booking), so the caption uses it and keeps it after a move. A booking reopened from Home may
   have moved already, so it shows no caption (G34).
4. **Why it moved** isn't in the API either. A move seen before the old deadline means the driver
   declined ("The driver couldn't take your booking, …"); after it, nobody answered ("The driver
   didn't respond, …"). The design says "The **first** driver didn't respond"; "first" is dropped
   because a booking can move up to 3 times (G34).
5. **Seats after a move:** `BookingResponse` has seat ids only, so the labels come from the new
   trip's seat map (`GET /trips/{id}/seats`). The price stays as booked.
6. **Accepted without paying:** paying isn't built yet, so the design's "Pay with" card and
   "Pay ₵16.00" button are replaced by the existing "coming soon" note and "Cancel booking" until
   the payment step. With acceptance off (staging, `BOOKING_ACCEPTANCE_REQUIRED=false`) a booking
   is `pending` at once and Payment opens in this state, without the banner. When the time to pay
   runs out, Payment closes as before ("Your seat hold has expired").
7. **Cancel** ("Cancel request" while waiting, "Cancel booking" after a move or once accepted)
   calls `POST /bookings/{id}/cancel`. If the server ended the booking first
   (409 `INVALID_STATE_TRANSITION`), Payment reads it again and shows what happened.
8. **Not accepted:** "Search again" goes to Home and opens Search with the same stops, which
   searches straight away (as for a favourite route); "Back to Home" goes Home. Back leaves without
   the "Change your seats?" sheet, since nothing is held.
9. **Home reopens** a booking still waiting for the driver as well as one waiting to be paid for
   (`GET /bookings?status=awaiting_acceptance,pending,payment_pending&upcoming=true`).
10. **Mock mode:** bookings wait for a driver, and scripted drivers answer 8 s after each request:
    `--dart-define=MOCK_DRIVER=accept` (default), `moveThenAccept` (the first driver lets it
    lapse, the next accepts), `decline` (no other vehicle), `rotate` (those three in turn, booking
    by booking, for the demo APK) or `none`.
11. **Staging stays as it is** (`BOOKING_ACCEPTANCE_REQUIRED=false`) until drivers can accept in
    the app (D-13).
12. **Small phones, found on the TECNO (360 × 806, text at 1.15×):**
    - The backend's stop names ("Accra Madina") are longer than the design's ("Madina"). When the
      names and both times don't fit on their lines after a move, the struck-through time goes
      above the new one instead of beside it, so the names aren't cut short.
    - The moved state is taller than such a screen, which hid the countdown below "Cancel
      booking". When the waiting content doesn't fit, the countdown moves into the bottom bar
      above the button, in the accepted design's "Pay within" bar, so the deadline never scrolls
      out of sight. On the design frame (390 × 844) everything stays where Figma puts it.

Measured from the screenshots (all colours are existing tokens): an 18 px page margin; the header
with a 44 px back disc and a 22/800 title (P-05 keeps its own 36 px and 17/700); the trip card with
`receiptCard`'s shadow; status titles at 20/800 (22/800 when not accepted) with 1.25 line height.
The info "i", the up arrow and the "not accepted" card icon are drawn from the screenshots in the
style of the existing icons.

## 29. Waking the server

Staging runs on Render's free plan, which stops the server after 15 minutes without requests. The
next request waits while it starts again: 88 s measured on 2026-10-26. The app's requests give up
after 30 s, so an app opened after a quiet spell started "offline" ("You're offline. Showing your
last saved details.") although the phone was online.

1. **Before the first request**, and before any request after 10 minutes without an answer from
   the server, the app asks `GET /health/live` (next to `API_BASE_URL`, outside `/api/v1`) and
   waits for it, up to 2 minutes in all. Requests made meanwhile wait for the same answer instead
   of timing out (`ServerWake`, trosky_api). The splash starts it, so a signed-out user's sign-in
   finds the server awake or nearly.
2. **If the answer takes more than 2 s**, a bar across the top of every screen says "Waking up the
   server, this can take up to a minute…" with a spinner, and goes when the server answers. The
   screen moves down below it, so nothing is covered. It has the offline banner's look (amber on
   white, 13 px text); the spinner follows the button's (as tall as the text, 2 px stroke).
3. **When an ask fails** (no connection, or Render's proxy answering 502/503), the app looks up
   the server's host name. If that fails too, the phone has no internet: requests go ahead and
   fail as before, and the offline start says "You're offline". Otherwise the server is still
   starting: the app asks again every 10 s, with the bar up.
4. **After 2 minutes without an answer** requests go ahead anyway. An offline start then says
   "The server isn't answering. Showing your last saved details." with Retry, not "You're offline".
5. Mock mode has no server and never shows the bar.

Design: derived (no Figma). Goldens of the bar over the splash and Sign in:
`apps/mobile/test/app/goldens/server_waking_*.png`.

Mock-mode builds to show the app without a server install next to the live one as "TroSky Demo"
(`com.trosky.app.demo`), with `flutter build apk -P demo=true` (env/README.md). Same icon.

## 30. The Trips tab: Trip History (P-15) and Booking details (P-16)

1. **Tabs: Upcoming and Past**, in place of the design's All / This Month / Last Month (the
   project owner's call). The monthly card stays: `GET /bookings/summary`, this month.
   - Upcoming: open bookings (waiting for the driver, pending payment, paid) whose trip is ahead
     or under way, soonest first.
   - Past: ended bookings (completed, cancelled, expired, refund pending, refunded), newest
     booking first. `upcoming=` alone looks only at the trip, so a booking cancelled for tomorrow
     would stay under Upcoming (backend gap G35).
   - 20 a page, the next page near the end of the list; pull to refresh. The tab reads its list
     again each time it is opened, keeping the rows on screen meanwhile.
2. **Status words**, the same on a row's tag and the details chip: "Waiting for driver",
   "Pending payment", "Paid · Upcoming", **"Paid · On the way"** (not designed: paid, the trip
   boarding or under way), "Completed", "Cancelled" (also for refund pending and refunded),
   "Expired". Row tags follow P13 (Completed green, Cancelled red, the price struck through);
   the chips follow the status variants (Completed and Expired grey). Expired prices are struck
   through too: nothing was paid.
3. **Actions per status.** Pay now (pending payment) and View status (waiting for the driver)
   open Payment (P-07); Back returns to the details, read again. Cancel booking for pending
   payment and paid bookings; while the driver decides, Payment's "Cancel request" does it, as
   designed. **Hidden until built:** View ticket, Track trip, Rate driver, Book again, and Trip
   History's Export.
4. **Cancel sheet**: the four reasons, "Other" with a note (writing in it chooses Other); the
   reason goes to `POST /bookings/{id}/cancel`. The refund box only for a paid booking, and its
   words follow the backend, not the design: "Refund: ₵16.00 / TroSky approves the refund, then it
   goes back the way you paid." (no wallet, no rule about the departure time). Once the trip has
   started, the box says "Your trip has started / TroSky reviews cancellations once a trip is under
   way." A failure stays in the sheet, in red, with both buttons.
5. **After the cancel**: "Booking cancelled" with "Refund of ₵16.00 requested" for a paid
   booking. When the trip had started, the backend leaves the booking as it was and files a
   request for an admin: the app then shows **"Cancellation requested"** (not designed: the
   clock in an amber tile), and the booking stays "Paid · On the way" (G35).
6. **Booking details** reads `GET /bookings/{id}` and `GET /trips/{id}` (vehicle make, driver and
   rating, arrival at the route's end, shown as "~07:55"; "About 40 min" between the two), and
   the seat labels from `GET /trips/{id}/seats`. The fare breakdown adds the backend's service
   fee under the design's "2 × ₵8.00", so the lines add up to the total. "PAID WITH" is left out
   (G35). The reference copies to the clipboard.
7. **Mock mode** (the demo APK) gives Ama Mensah a week of bookings in every status around the
   time the app starts. The waiting and pending ones never lapse (their deadline starts again
   each turn), so Home reopens the waiting one on Payment once after sign-in, as it does for a
   held booking.

Measured from the screenshots in design/P-16/ (no Figma code; every value an existing token):
cards as P-07's (radius 20, 20 px padding), section labels 11/700 caps, stop names 15/700,
the departure 16/800, the total 26/800 green, the cancel sheet's red pill (a new `danger`
button: the primary pill in red, no shadow). P-15 follows `P13_TripHistory` exactly, except the
colours of point 8.

8. **Status colours read at WCAG AA (4.5:1)** wherever they appear (project owner, 28 Oct). The
   design's chips failed on the navy header (green 2.6, amber 3.5, red 2.5), and so did P13's
   red tag (3.8) and an amber tag (3.1) on the white rows. Existing tokens only:
   - the header chip is a white pill with the status colour as a dot and dark words:
     `greenDark` 5.1, `redDark` 5.8, `textSecondary` 6.0, and `ink` for the amber statuses,
     since no amber or gold token reaches 4.5 on white (`goldText` 3.3);
   - the row tags keep P13's tints; red words are `redDark` (5.2), amber ones `ink` with an
     amber dot (15.3); green (4.6) and grey (4.9) were already fine.
   `TroskyTagTone` holds the pairs; a trosky_ui test checks each one. Before and after:
   `design/P-16/derived/chips-before-after.png`.
9. **Icons: lucide.dev.** The Figma Make code uses no icon set (inline SVGs on 14–18 px grids,
   and emoji), so an icon it doesn't draw comes from lucide (`lucide_icons_flutter` 3.1.25,
   pinned in trosky_ui), never hand-drawn: copy, wallet, circle-check and bus-front here. The
   row's ticket is P13's own SVG.

Goldens:
`apps/mobile/test/passenger/trips/goldens/`, `packages/trosky_ui/test/goldens/trips_components.png`.

## 31. Leaving Payment keeps the seats; Home shows them as a card

Project owner, 28 Oct 2026. Before, Back on a new booking's Payment could only release its seats,
so a held booking could only be reached again by restarting the app, and Home then opened Payment
by itself.

1. **Back on a booking just made** (from Seat Selection) shows a sheet: "Leave payment?", "Your
   seats stay held for 9:12. You can pay from Trips.", **Keep seats & leave** (to Home; the seats
   stay held) and **Release seats** (as before: released, back to Seat Selection to choose
   again). Swiping it away stays on Payment. Payment opened from Home or Trips just goes back.
2. **Home no longer opens Payment by itself.** At the top of its sheet, a card shows a booking
   with seats held (`heldBookingProvider`): "Seats held · 9:12 left" with **Pay now**, or "Waiting
   for driver" with **View status**. The card counts down every second; when the deadline passes
   it goes and the booking is read again (a booking moved to another vehicle comes back with its
   new deadline). Either action, or the whole card, opens Payment.

Design: derived. The sheet is Payment's earlier release sheet with the new words; the card is
P13's row (ticket, route, when) with the status tag of decision 30 and a green action. Goldens:
`design/P-07/derived/leave-sheet.png`, `design/P-01/derived/held-card-*.png`.

## 32. Paying in the app (Step 15)

Project owner, 29 Oct 2026.

1. **P-07's pay section as in Figma:** "PAY WITH" (the TroSky Wallet and its balance, or an MTN
   MoMo number) with **Change**, and at the bottom "Pay within 9:58" over **Pay ₵16.00**. The
   accepted state no longer has "Cancel booking": a new booking is cancelled with Back → Release
   seats (decision 31), a reopened one from Booking details.
2. **The method sheet** (derived from P-16's cancel sheet and P9's payment methods): the wallet
   (not choosable, "Not enough for ₵16.00", when it doesn't cover the total), the saved MTN MoMo
   numbers (`GET /users/me/payment-methods`), and **+ Add an MTN MoMo number**: checked on the
   phone (`024…`, `24…`, `+233…`), saved with `POST /users/me/payment-methods`, then used (one
   saved already is reused). Offered first: the method this passenger used last on this phone,
   else the wallet if it covers the total, else the default number. Only MTN MoMo and the wallet
   are live.
3. **Pay** sends `POST /bookings/{id}/pay` with an `Idempotency-Key` per attempt. It is kept when
   the answer is lost, so paying again returns the same payment and charges once; a second tap
   does nothing while paying. The wallet answers at once → P-09. MoMo → P-08: `POST
   /payments/{id}/sync` every 5 s (10, 20, then 30 s after errors), paused in the background and
   asked at once on return, with a countdown to the hold's `expires_at`.
4. **The hold runs out during a MoMo payment**, as the backend does it: the hold keeps running
   while the booking is `payment_pending`; the expiry job (every 30 s) expires the booking and
   frees the seats; an approval arriving later turns the booking `refund_pending` with a refund
   request. The app asks once more when the countdown ends, then shows P-09 "Time ran out" (or,
   when the approval came just after, that TroSky refunds it).
5. **"I didn't get a prompt"** opens a sheet: what to check, *170# → My Wallet → My Approvals, and
   **Check again**. Trying again or another method has to wait for the payment to fail (backend
   gap G36): then P-09 offers both.
6. **P-09** (derived from "No driver accepted"): paid (green check, the amount and how, the
   booking reference, **Go to Trips**; "View ticket" comes with Step 16); failed (red cross, the
   reason, "You haven't been charged. Your seats are held for 7:12.", **Try again**, **Change
   method**); time ran out (grey clock, **Search again**, **Back to Home**).
7. **Back:** on P-08 it leaves (the payment goes on; Home's card, now "View status", or Trips
   reopens it, and Payment finds the payment with `GET /payments`); on a payment failure it
   returns to P-07; on P-09 paid it leaves.
8. **After paying**, Trips, the booking and Home's card are read again: the card goes and Trips
   shows "Paid · Upcoming".
9. **The cancel sheet's refund** says where it goes, from how the booking was paid
   (`GET /payments`): the wallet → "it goes back to your TroSky Wallet"; MTN MoMo → "our team sends
   it back to your MTN MoMo number or your TroSky Wallet" (MTN Collections has no refund, so the
   backend's refund fails and admins pay it out); not known → the earlier wording.
10. **Icons:** lucide for P-07's info, arrow-up and "no driver accepted" (calendar-minus), Search
    Results' map pin and star, and P-09's circle-x. Lucide has no filled star, so a saved route
    shows the outlined star in amber.

Design: derived (P-08, P-09, the method sheet, the MoMo card, the no-prompt sheet). The MTN MoMo
logo is P9's SVG drawn with the body font (Arial isn't bundled). Goldens:
`design/P-07/derived/{pay-with-momo,method-sheet,method-sheet-add-number}.png`,
`design/P-08/derived/{approve,no-prompt-sheet}.png`,
`design/P-09/derived/{success,failed,timed-out}.png`.

## 33. Ticket (P-10) encrypted cache + offline mode (Step 16)

Project owner, 16 Nov 2026.

1. **Cache.** The Ticket screen keeps a per-booking list of `TicketResponse` on disk so it opens
   offline for any trip the passenger has already loaded while online. Storage: a Hive box named
   `tickets_v1`, AES-encrypted with a 32-byte key kept in `flutter_secure_storage` under
   `trosky.tickets.hive_key`. The key is generated on first access and never leaves secure
   storage. Rotating the key invalidates every cached ticket at once.
2. **TTL.** Entries whose `expires_at` is in the past are evicted on every read and on app start.
   A trip's last ticket keeps the whole booking's cache; once every ticket has expired the entry
   drops.
3. **Refresh model.** The repository returns the cache immediately when present and kicks a
   background refresh. On refresh success, the cache is replaced and listeners re-render. On
   refresh failure with cache, the cache stays visible and a dismissable "Showing last synced
   ticket" banner appears above the content. On no-cache + no-network, the TicketScreen renders
   a full-screen "Can't load ticket · Reconnect to sync · Try again" state.
4. **Sign-out wipe.** Sign out (manual, tester-menu "Sign out & clear data", or token-forced)
   wipes `tickets_v1` and deletes the secure-storage key. Even if the device backup later
   restores the box file, the rotated key means its contents are unreadable.
5. **Save / Share.** Each ticket page is a `RepaintBoundary`; Save / Share both go through the
   platform share sheet with a PNG rendered at `pixelRatio: 3` (survives WhatsApp
   recompression). No blanket Photos permission on Android 13+. The rendered image shows the QR
   plus route / seat / time / fare / `ticket_reference`; the raw `qr_token` is NEVER rendered
   as text, NEVER written to logs, NEVER emitted in telemetry.
6. **Feature flag.** `TICKET_QR_ENABLED`, read via `const bool.fromEnvironment`, same model as
   `TESTER_MENU`. Defaults per env after this PR: staging `true`, demo `true`, prod `false`
   (prod flips after a day of staging soak). **Kill-switch:** set the dart-define to `false`
   on the next build and reinstall; the whole Ticket flow (screen, button in Booking details)
   tree-shakes out.
7. **Analytics.** Five events through the `TelemetryService` (console stub for now, swap for
   PostHog / Amplitude when wired): `ticket_opened {booking_status}`, `ticket_swiped
   {from, to}`, `ticket_saved {seat_index}`, `ticket_shared {seat_index}`, `ticket_fetch_failed
   {reason}` where reason is `network | timeout | server_5xx | server_4xx | decode`.
   Payload sanitiser drops any key matching `/token|phone|name|email|lat|lng|coord|address/i`.

## 34. Driver app: passengers scan the driver's QR; Online/Offline (Dec 2026)

1. **Who scans.** The owner chose (15 Dec 2026) that passengers scan the driver, not the other way
   round, so the driver isn't scanning a whole bus. The driver shows a boarding QR (Figma D6) that
   the backend signs for one trip and changes every 30 seconds (`GET
   /driver-trips/{id}/boarding-code`). A passenger's app sends it with their position to `POST
   /bookings/{id}/board`; the server checks the signature, the trip, the paid booking and the
   distance to the vehicle. The QR screen blocks screenshots (`TroskySecureScreen`). "Type a
   ticket" stays as the driver's fallback for a phone that can't scan.
2. **Online/Offline.** The switch on Driver Home (Figma D1) is `PUT /drivers/me/availability`.
   The server refuses Offline while a trip is under way or anyone is aboard (`PASSENGERS_ON_BOARD`);
   the app shows the button greyed with "Drop off passengers first" before it would ask.
3. **Derived screens** (goldens in `design/<ID>/derived/`, for the owner to approve): D-01 sign-up
   (S-06 form fields under the P-07 header), D-03 waiting for approval (P-07 waiting state), the
   Trips tab list (D-04, rows from D4) and a first Profile tab (D-10, licence details only; since
   16 Dec built from Figma D5, see point 6). No new
   tokens or icons: the lucide icons added to `TroskyIcons` (bus, banknote, QR, scan, lock, user,
   hourglass, log-out) match the emoji in the Figma Make code.
4. **Scan to board (P-28, derived).** Booking details shows "Scan to board" on a paid booking
   once boarding is open (trip under way, or within 60 minutes of departure, the backend's
   `BOARDING_OPENS_MINUTES` default) and until its tickets are used. The screen is D6's dark scanner frame with the camera in place of the QR
   (mobile_scanner, QR only). Before any request the app reads which trip the code names and
   stops at "another trip"; everything else is the server's to check. It needs location to prove
   the phone is at the vehicle, and says so when refused. Every camera error ends in a state with
   a way out (camera off: Open settings and Scan again, rechecked on return to the app; camera not
   working: Scan again). A lost answer is checked against the tickets before it shows as a
   failure, since the endpoint has no idempotency key. The two icons in the frame use 36, the
   largest icon size already in the app (`checkCircle`'s default, the clock on P-08); no new
   sizes. Behind `BOARD_BY_SCAN_ENABLED`
   (kill-switch: build without it; the button goes and the route returns to Trips). Goldens in
   `design/P-28/derived/` (scanning, boarded, another trip, camera off).
5. **Not in the designs, left out:** "Withdraw to MoMo" on Earnings (withdrawals aren't wired in
   the app yet) and the Daily/Weekly toggle (week view only for now).

6. **Profile tab from Figma D5 (16 Dec 2026).** D-10 now follows D5: the avatar (the initial, as
   Profile P11 does, for D5's emoji) with a green tick and "Verified driver" once approved; Driver
   ratings with the overall score and one bar per aspect the backend rates (safety, cleanliness,
   professionalism and timeliness; D5 draws three, the fourth uses the same bar); the licence;
   Documents with each one's review status (`GET /drivers/me/documents`); and the active vehicle
   (`GET /drivers/me/assignments`). Under the overall score the app adds how many passengers rated
   ("126 ratings"), so a 5.0 from one trip reads as such. Each card loads and fails on its own. The document glyph is
   lucide "file-text" for D5's emoji. The derived first cut's screenshot is retired.

## 35. The fleet owner web app (F-01 to F-09)

**Date:** 15 Dec 2026. **Status:** built, waiting for the owner's approval of the screenshots.

There are no Figma frames for the fleet app, so every F screen is **Design: derived**. They copy
the admin dashboard design (the A:Login, A:Shell, A:Overview and A:Fleet frames of the Figma
Make file, the only web layouts in it) and use only `trosky_ui` tokens and components: the
`adminLogin` gradient and the white form card for sign in and company setup, the navy sidebar,
white cards with the `adminCard` shadow, upper-case table headers, `TroskyStatusChip` for every
status, `TroskySeat` and the P7 cab for the seat editor, lucide icons already in use (house, bus,
user, map, wallet, star). Screenshots: `design/F-01/derived/` to `design/F-08/derived/` (F-09 is
the table on the F-04 overview).

1. **Contrast.** The design's 35–50 % white sidebar labels fail AA on navy; they use `whiteA70`
   (as decision 30 did for the chips).
2. **New layout numbers (flagged).** Sidebar 240 px, form card 420 px, sidebar becomes the D1 tab
   bar below 900 px, totals 4 across from 880 px and 2 from 440 px, tables scroll sideways below
   640 px. They are widths, not new colours, sizes or radii.
3. **Session in memory only.** The web app keeps the access and refresh tokens in memory, never in
   `localStorage`, `sessionStorage` or cookies, so a script injected into the page later can't
   read a stored token. A reload or a new tab signs out. The cost is signing in again; the fix if
   owners mind is an httpOnly refresh cookie, which needs backend work.
4. **No sign up on the web.** An account is made in the TroSky app (phone and OTP). Signing in
   with an account that lacks the `fleet_owner` role leads to company setup
   (`POST /fleet-owners/me`), which grants it; every other page needs the role, checked in the
   router on every navigation, and the backend checks it again.
5. **Documents.** Only PDF, JPEG and PNG up to 10 MB, checked before the file is read (as the
   backend checks). A document opens only if its URL is http(s), in a new tab.
6. **Drivers.** Found by phone number only; the result shows the number masked as the backend
   sends it (`+23320•••4567`).
7. **Seats.** Places are numbered across each row, front to back, when saved; the driver's
   place starts empty.
8. **Analytics.** Events and keys are in `apps/fleet_web/lib/app/telemetry.dart`; keys matching
   `token|phone|email|lat|lng|coord|address|password|otp|secret|name|file` are dropped before
   emit, and no event carries a registration number, a name or a phone number.
9. **Lost answers.** The fleet routes take no `Idempotency-Key` (gap G37). When the answer to
   New fleet is lost (offline or timed out), the app lists the fleets again and opens the new one
   if it was made, instead of asking the owner to press again. A document upload can still be
   sent twice; the admin sees both and rejects one.
10. **Offline.** The web app keeps no cache, so offline is the page's error card ("Can't reach
    TroSky…", Try again) rather than decision 9's banner over old data. Each card fails on its
    own: a vehicle page whose documents fail still shows its details and seats.
11. **Document links.** Opened in a new tab only if `https`, or `http` outside production (local
    MinIO), and only with a host.


## 36. Passenger Profile (P11): the driver's compact header (Dec 2026)

The owner's phone test (17 Dec 2026) found the Figma P11 header (80 px centred avatar, name,
phone and email with their Verified pills) took too much of the screen. The passenger Profile
now uses the driver Profile's (D5) header: the navy header gradient up behind the status bar,
a 64 px initial avatar and the name in one row. The phone and email, with their pills, are on
Personal information (P-22), one tap away. Both Profiles now look the same, as the owner asked.
The screenshot in `design/P-11/` keeps the old header; this decision overrides it.

## 37. Payment networks show their own logos (Dec 2026)

The owner asked for the real network logos in place of the yellow "M" tile
(phone test, 17 Dec 2026). `TroskyPaymentBrandLogo` (`trosky_ui`, files in
`packages/trosky_ui/assets/brands/`) shows them in a 40 px rounded square:

- **MTN MoMo:** MoMo's app mark (navy and yellow), taken from mtn.com.gh,
  scaled to 160 px. `TroskyMomoLogo` now draws this file too, so the Wallet,
  top-up and Pay screens all match. It replaces the yellow tile drawn from
  the Figma P9 SVG.
- **Telecel Cash:** the red Telecel "t", cut from the Telecel Group logo on
  telecelgroup.com (telecel.com.gh refuses automated visits), on a white tile
  with the 1 px border.
- **Visa:** the 2021 wordmark (Wikimedia Commons, public domain), white tile
  with the border.

AirtelTigo and the TroSky Wallet keep their letter or wallet tiles. Telecel
Cash and Visa stay "Coming soon" in the add-method list (owner: no Telecel,
AirtelTigo or card processor yet). The logos are trademarks of their owners:
they appear only beside that way to pay and are never recoloured or redrawn.
MTN's MoMo API terms also ask for brand approval of artwork; check with MTN
when the MoMo partnership is signed.

## 38. Subscribe your commute (P10 / P-27) is in the app (Dec 2026)

The owner asked for the Subscribe screen from Figma P10 (17 Dec 2026). The Home banner (decision 16,
hidden in Step 21/B2 because it led to a "Coming soon" page) is back in every build and opens it.

- **Route:** the passenger's saved Home and Work places (`GET /users/me/favourite-places`). A missing
  one reads "Not set yet" with **Set**, which opens Favourites.
- **Days and times:** Mon to Sat, a morning and an evening time, as drawn. Each chip has a 48 dp touch
  area, so the rows sit a little further apart than in P10.
- **Plans:** Weekly and Monthly (Monthly chosen, "BEST VALUE"), then the savings card and the button.
  The backend has no subscriptions (gap G14), so a live build shows "Price soon", no savings card, a
  note, and a disabled "Subscriptions coming soon" button. Mock builds show P10's prices and a demo
  message that nothing was paid. `SubscriptionRepository` has a live and a mock twin; when G14 lands,
  only the live twin changes.
- **Deviations:** the header uses the shared page header (with a back button; P10 has none). The
  evening green, the "BEST VALUE" badge and the selected evening chip use `greenDark`, and "Save ₵…"
  uses `amberTextDeep`, for WCAG AA contrast. Prices are whole cedis as drawn ("₵260").
- **Sizes:** the 10 px dots, 20 px radio, 44 px day chips and 1 px gaps are P10's own values; every
  chip has a 48 dp touch height. On a 360 dp phone six day chips are 45 dp wide (no room for 48 with
  the drawn margins); the day name shrinks to fit at large text.
- **Places that fail to load** show "Couldn't load your Home and Work places" with Retry, never "Not
  set yet". The **Set** link appears only in builds with `FAVOURITES_ENABLED`.
- **Design files:** the owner's P10 screenshots are in `design/P-27/`.
- **Banner copy:** "Save up to 40% with a monthly plan" became "A guaranteed seat on your daily
  route": there are no prices to back a saving yet.

Telemetry: `home_subscribe_tapped`, `subscribe_opened`, `subscribe_set_place`,
`subscribe_day_toggled {day, selected}`, `subscribe_slot_selected {slot, time}`,
`subscribe_plan_selected {plan}`, `subscribe_submitted {plan}`. No places or names.

## 39. Readable text: darker green buttons, darker small grey text (Dec 2026)

Small text needs a contrast of at least 4.5:1 (WCAG AA). Two pairs from the designs fell short:

| Where | Before | After |
|---|---|---|
| White text on the green buttons (`primary`, `onboardingGreen`, `seatCta`) | green #0E9E6D, 3.43:1 | greenDark #0B7E57, 5.08:1 |
| Pressed state of those buttons | greenDark | splashGreenDeep #0A6E4C, 6.27:1 |
| Ticket reference and the ticket strip's labels (P-10), Trip details section titles and "contact unavailable" (P-04), the plate on search results (P-03) | textMuted #A0AAB4, 2.36:1 on white | textSecondary #5B6472, 5.98:1 |

The button variants are shared, so the fleet owner web app's Sign in (F-01) and Company setup
(F-02) buttons turn darker too. Only existing tokens; the owner approved the before/after
screenshots on 16 Dec 2026. Not changed: the buttons' coloured shadows, gradients, other greys, and green used for prices, icons
and large text (which needs only 3:1). The red `danger` button (4.23:1) was not part of this
change.

## 40. Something went wrong (the crash screen)

Before 15 Dec 2026 the app had no global error handler: a widget that failed to build left
Flutter's grey box in release builds, and a failed start left a blank screen.

1. **One screen for both.** A widget that fails to build (release and profile builds; debug keeps
   Flutter's red screen) or a failed start shows "Something went wrong", "Sorry about that. Try
   again, and if it keeps happening, close TroSky and open it again." and an outline "Try again"
   button. It is app-wide: the whole app is swapped for it (`CrashBoundary`,
   `apps/mobile/lib/app/crash_screen.dart`).
2. **Try again** rebuilds the app from scratch, like opening it again: the session comes back from
   secure storage and the app lock locks again. After a failed start it runs the start again.
3. **It never locks people out.** If a widget fails again within 30 s of Try again, the app stays
   up with Flutter's grey box where that widget was, and does so for every later failure until
   the app is next opened, so SOS and the ticket stay in reach. A per-screen crash screen (with
   Back) would be kinder; left for later. When the app lock's gate is wired, the protected
   screens must be its child, not under an overlay, so a gate that fails to build shows nothing.
4. **Not covered:** errors outside a build (a failed request, a tap handler that throws). The
   action just fails, as before. All errors still go to crash reporting.
5. **Crash reporting** is Sentry, on only when the build has a `SENTRY_DSN`, with nothing personal
   in it (`crash_reporting.dart`, env/README.md).
6. **Analytics:** `crash_screen_shown {cause: build | start}` and `crash_screen_retry_tapped`.
7. The tester menu's "Test the crash screen" opens a screen that fails to build on purpose.

Design: derived (no Figma), from the ticket screen's offline state (title heading20Bold, subline
body14Regular in textSecondary, outline retry button) on the app's white background, with dark
status bar icons. Golden: `design/S-11/derived/crash-screen.png` (also
`apps/mobile/test/app/goldens/crash_screen_390.png`).

## 41. The last four driver screens from Figma: D2, D7, D8, D9 (19 Dec 2026)

The owner asked to compare the Figma Make file ("TroSky Design Implementation Guide", exported
19 Dec 2026, copied into `design/figma-make/`) with the app and build what was missing. The
passenger screens were all in the app. Four driver screens were not; they are now built from the
Figma code (`DriverDesigns.tsx`), with the tokens it already had (`incomingRequestHeader`,
`incidentHeader`, `amberAvatar`, `receiptCard`...).

1. **Booking requests (D2, inventory D-13).** Since backend 0.20.0 a booking waits up to 120 s
   for its driver. Home shows "New booking request" (amber) while any wait; it opens "Incoming
   Request": the countdown disc (amber, red in the last 10 s), the map, the route, the estimated
   earning, the seats and who asked, Decline and Accept. Decline asks why (vehicle full, running
   late, can't reach the pickup, another reason): the backend wants 3-500 characters of reason.
   The list is fetched every 10 s while online (`bookingRequestsProvider`), and the countdown runs
   from the server's `seconds_left`, not the phone's clock. A trip operations assigned that the
   driver hasn't answered shows on Home as "New trip assigned" with Accept Trip and Decline.
   Staging still runs with `BOOKING_ACCEPTANCE_REQUIRED=false` (render.yaml); with this screen in
   the app it can be turned on.
2. **Payment receipts (D7).** From the trip screen and from each trip on Earnings: total
   collected, passengers, fare per seat, totals by payment method and one row per seat. D7's
   "100% Paid" stat is left out: the endpoint lists paid seats only.
3. **Report incident (D8).** From the trip screen (behind `REPORT_ENABLED`): the four D8 types,
   the phone's position when location is already allowed, a description (10-2000 characters) and
   who is on board. Not built: "Attach photo" (no photo picker in the app yet) and the street name
   (no reverse geocoding); the location card says "Your current location is attached" instead.
4. **Withdraw earnings (D9).** "Withdraw to MoMo" on the Earnings card (D4) opens it, behind
   `WALLET_ENABLED`. Balance from `GET /wallet`, today's and this week's earnings, amount with Max
   and quick amounts, MTN MoMo or Telecel Cash (their logos, decision 37) and the number, a
   confirmation dialog, then recent payouts with their status. Two changes from D9: the number is
   typed (saved numbers come masked, so they can't be sent), prefilled with the driver's own
   number; and the note says payouts are paid once TroSky approves them, not "arrives instantly",
   because an admin approves each one. Amounts are checked in pesewas (no floating point): at
   least GHS 10, no more than the balance, at most two decimals. No automatic retry: the backend
   takes no idempotency key on withdrawals (G40).
5. **Analytics:** `driver_request_opened`, `driver_request_answered {accepted, ok, reason?}`,
   `driver_trip_answered {accepted, ok, reason?}`, `driver_receipts_opened`,
   `driver_incident_opened`, `driver_incident_submitted {type, ok, has_location, reason?}`,
   `driver_withdraw_opened`, `driver_withdraw_max`, `driver_withdraw_requested {channel, ok,
   reason?}`. No names, numbers or positions.
6. **After review.** Polling backs off (doubling to 80 s, or what `Retry-After` asks) when it
   fails, and `BOOKING_REQUESTS_ENABLED=false` turns the requests banner off. A decline reason is
   sent as fixed English text whatever the phone's language, so operations reads the same words.
   A request answered elsewhere, expired or moved (409 `BOOKING_NOT_AWAITING_ACCEPTANCE` or 404)
   says so and leaves the list. The payout network follows the typed number's prefix, and the
   driver can still switch it for a ported number. Selected labels use `amberTextDeep` and
   `greenDark` for AA contrast.
7. **Design reference.** The Figma Make code in `design/figma-make/` is the reference for these
   screens (no PNG frames were exported). The vehicle-owner screens in the same file (V1-V7) are
   web screens and are compared in their own decision.

## 42. Passenger profile from Figma P11, with optional Ghana Card verification (19 Dec 2026)

1. **Profile (P11).** Navy header: avatar (photo if `avatar_url` is set, otherwise the initial; a
   green tick when the Ghana Card is verified), name, phone written as `+233 55 821 4493`, and a
   pill with the Ghana Card status. The owner's mockup shows the phone again, so the header does
   too. Under it a dashed amber "Verify Ghana Card" card while unverified; "under review" while
   pending (no button); "Try again" after a rejection; hidden once verified. Then Account (Personal
   info, Saved addresses, Trusted contacts), Preferences (Notifications, Privacy & security,
   Language), Payments, Support and a red Sign out. Pull to refresh reloads the user and the status.
2. **Deviations.** Material icons instead of the mockup's emoji. Change password, change email
   and delete account move into a Privacy & security sheet. "Rate TroSky" and "Terms" rows aren't
   added (no store listing or terms page yet). Avatar upload isn't wired: the owner said it comes
   soon, and the header already has the slot.
3. **Verify Ghana Card (derived).** Optional, never asked at sign-up or booking. Card number
   (formatted as `GHA-123456789-0` while typing), a photo of the card front (camera or gallery)
   and a selfie (camera only, front camera), then Send. Photos are re-encoded by the picker (max
   1600 px, quality 85, no metadata) and only JPEG/PNG are sent. The screen blocks screenshots
   (`TroskySecureScreen`) and drops the photos from memory after sending. An admin approves or
   rejects in the dashboard. Until the backend ships (G17) the status reads Unverified and Send
   says the feature isn't available yet. `GHANA_CARD_ENABLED=false` hides it all.
4. **Trusted contacts (derived).** The Account row opens a list of emergency contacts with add
   (name, Ghana phone checked and stored as E.164, relation) and remove with a confirmation.
5. **Analytics:** `ghana_card_opened`, `ghana_card_photo_added {slot, source}`,
   `ghana_card_photo_failed {slot, reason}`, `ghana_card_submitted`,
   `ghana_card_submit_succeeded`, `ghana_card_submit_failed {reason}`, `trusted_contacts_opened`,
   `trusted_contact_added`, `trusted_contact_add_failed {reason}`, `trusted_contact_removed`. No
   card numbers, names or phone numbers.

## 43. The vehicle-owner screens from Figma: V4, V6, V7 in the fleet console (19 Dec 2026)

The Figma Make file draws seven vehicle-owner screens (V1-V7) as phone screens. Owners use the
fleet console (`apps/fleet_web`), which already covers V1 dashboard (F-04), V2 tracking as the
live trips list (F-09), V3 vehicle (F-05 to F-07) and V5 drivers (F-08). The owner chose to build
the other three with the data the backend has today, in the console, with its tokens. They are
**derived** from V4, V6 and V7 (the console's layout, V4/V6/V7's content and colours), so the owner
approves them from the screenshots in `design/F-10/derived/`, `design/F-11/derived/` and
`design/F-12/derived/` (desktop and phone):

1. **Earnings (V4, F-10).** V4's navy card with the total in amber, then trips completed, revenue
   per completed trip and vehicles, then "Revenue by fleet" with V4's coloured dots and share bars.
   It is all-time fare revenue from `/fleets/{id}/analytics`, summed in pesewas (no double). Not
   built: the period tabs, the bar chart, per-vehicle revenue and the payout breakdown (V4's 8 %
   fee and 30 % driver share are not TroSky's figures); a note says they come with G41.
2. **Alerts (V6, F-11).** From each vehicle's papers: a required paper (registration, insurance,
   roadworthy) never uploaded, or expired, or rejected, is Urgent; expiring within 60 days is Soon;
   waiting for TroSky's check is In review. The newest upload of each type counts. Each row opens
   the vehicle to upload. A vehicle whose papers fail to load shows "Papers not loaded" and the
   others still show; only when none load does the page show the error with Retry. The service, mileage, fuel and health parts of V6 wait for G41.
3. **Account (V7, F-12).** V7's navy header as a card: company, registration number, partner
   since, TroSky's check as a chip; the person signed in; the fleets in numbers; Sign out. Read
   only: the backend has no endpoint to edit the company.
4. **Navigation.** Earnings and Alerts join the sidebar and the phone tab bar (five tabs). Account
   opens from the company name at the foot of the sidebar, or the person icon in the phone top bar.
5. **Analytics:** `fleet_earnings_opened`, `fleet_alerts_opened {count, urgent}` (once per fleet
   shown), `fleet_alerts_refreshed`, `fleet_alert_opened {level}`, `fleet_account_opened {from:
   sidebar|top_bar}`; `fleet_retry {screen}` gains earnings, alerts, account, account_totals.
6. **Numbers:** decision 41 and gap G40 are the driver screens' (PR 184), decision 42 the passenger profile (PR 186). Revenue is summed in
   pesewas; a total that doesn't parse shows the error state rather than ₵0.

## 44. Push notifications in the Android app (19 Dec 2026)

The backend already sent booking, trip and safety alerts through Firebase (`POST /users/me/devices`),
but the app never registered, so nothing reached a closed app. Bolt, Uber and Yango all rely on this.

1. **Settings, not a file.** Firebase starts from `FIREBASE_*` build settings (env/README.md), not a
   committed `google-services.json`. A build without them has no push and behaves as before.
2. **When.** On sign-in the app asks once to show notifications (Android 13+ prompt) and, if
   allowed, sends the token with a random per-install id. A rotated token is sent again.
3. **Shared phones.** Before sign-out the token is removed from the account (`signOutHooksProvider`
   in trosky_auth), then thrown away. If the backend ended the session, only the local token is
   thrown away; the backend gap is in the backend message.
4. **Taps.** A tapped push opens what the inbox would (`NotificationRouter.resolveLink`); push data
   has no category, so a push link never opens SOS. A driver lands on their own home. A push that
   arrives while the app is open refreshes the inbox and its badge.
5. **Not yet:** iOS (needs an APNs key in Firebase), a monochrome small icon, and a softer
   pre-prompt before Android's dialog.

## 45. Driver documents: upload for verification (D-02, 20 Dec 2026)

The backend has taken driver documents since the start (`POST/GET /drivers/me/documents`) and the admin
Approvals screen reviews them, but the app only listed them. Bolt, Uber and Yango all collect papers in
the app; a driver can't be approved without them.

1. **Design: derived** from the Ghana Card screen (P-21b, photo slots) and the D5 profile cards. No new
   colours, sizes or components. Goldens: `driver_documents_390`, `driver_document_upload_390`.
2. **What's asked.** Driver's licence and Ghana Card (front and back, with the expiry date the admin then
   confirms), a profile photo (front camera only, no gallery, so it is live), and an optional police
   clearance. These match the dashboard's expected list; the Ghana Card is now **required** there too
   (person's decision, 20 Dec 2026).
3. **Status per paper** from its latest upload, one per side: any side sent back or expired counts for
   the paper, with the admin's reason; "In review" otherwise until every side is approved.
4. **Ways in:** Profile ("Upload or update documents") and Waiting for approval, which leads with
   "Upload your documents" while a required paper is missing or sent back.
5. **Security.** Both pages block screenshots (TroskySecureScreen). Photos are sent without their metadata
   (GPS position, camera, date; removed by the shared photo picker since decision 66), JPEG/PNG only, checked by signature. A retry after a dropped connection
   sends only the sides that didn't arrive. The picker deletes image_picker's cached copies once read (all of them since decision 66), so
   no ID photo stays on the phone. Server error text (byte counts, extensions) is never shown; the
   driver gets plain words by error code.
6. **Backend gaps** G42 (approve without papers), G43 (no upload rate limit), G44 (no front/back side),
   G45 (no review notification), G46 (no `Idempotency-Key`, so a lost answer then a retry can store a
   side twice). Until G44, each side is its own upload named `<paper>-front.jpg`, and the status pairs
   sides by that name, so an old back never stands in for a new front.
7. **Analytics:** `driver_documents_opened`, `driver_document_photo_added {kind, side, source}`,
   `driver_document_submitted|succeeded|failed {kind, reason}`.

## 46. New booking requests alert the driver; passengers see when each vehicle reaches them (20 Dec 2026)

The owner asked for drivers to accept or decline bookings and for passengers to pick from the
vehicles near them by when each one arrives. Both flows already existed (D2 and P6, decisions 21
and 41); two gaps against Bolt, Uber and Yango were closed. No new components, colours or icons.

1. **Driver alert.** A request expires in 120 s but showed only as a banner on Home. Now, while the
   driver is online, a new request on any tab gives a haptic buzz, rings, and opens the request
   screen (`DriverShell`), unless it is already open. The ring is a local notification on a
   high-importance "Booking requests" channel (`request_alert.dart`, flutter_local_notifications):
   Android plays the phone's notification sound and shows it on the lock screen; it expires with
   the request. The channel and Android 13's permission prompt are set up when the driver shell
   opens, not over the first request. Each booking alerts once; closed
   without an answer it stays on the Home banner. `BOOKING_REQUESTS_ENABLED=false` turns it off
   with the rest of D2. A request that arrives while the app is closed still comes by push.
2. **When it reaches you.** Each result card for a vehicle that hasn't set off says "Reaches
   {stop} ~07:32 · 350 m from you": its arrival at the end of the route less `ride_minutes`.
   `ride_minutes` runs from the pickup to the passenger's own stop, so the time shows only when
   they ride to the route's last stop, and not for a pickup mid-route when the backend fell back
   to the whole route's minutes (no stop offsets). Otherwise the card keeps "Board at …" until the
   backend sends the time (G47). Vehicles on the road keep
   "~4 min away" from the live ETA. Unknown times keep the old "Board at …" text.
3. **Soonest.** A new first sort pill orders the vehicles still to come by when they reach the
   stop, the soonest first, and makes it the best match. The backend has no such sort, so the
   app orders what has loaded (backend gap G47); Cheapest and Fastest turn it off.

## 47. The driver app sends the trip's GPS, also from the background (audit P0, 21 Dec 2026)

The Dec 20 audit found that nothing called `reportLocation`: passengers' live tracking, auto drop-off,
the trip autopilot and the boarding position check had no data from a real driver.

1. **When.** `TripLocationReporter` (`driver/application/trip_location_reporter.dart`) sends the
   current trip's position from 25 minutes before departure (the server takes positions from 30,
   `TRIP_AUTO_WINDOW_MINUTES`) and while it is boarding, under way or paused. It runs for the whole
   driver interface (`TripLocationHost` in the app's builder), not just the trip screen, so it keeps
   going on other tabs and while the driver is in Google Maps.
2. **Background.** Android: geolocator's `location` foreground service with an ongoing notification
   ("TroSky trip in progress") and a wake lock. It starts only while the app is in front, so
   `ACCESS_BACKGROUND_LOCATION` (and its Play review) isn't needed; the app declares
   `FOREGROUND_SERVICE_LOCATION` itself rather than relying on the plugin's manifest. iOS:
   `UIBackgroundModes: location` with the blue status-bar indicator. A trip that comes due while
   the app is in the background starts when the driver opens it again (Android 12+ refuses the
   service from the background, silently), and a stream with no fix for 30 s is started again then.
   One check runs at a time: a newer one (the permission dialog closing, say) makes an older one stop,
   so two streams are never open.
3. **Rate.** At most one position every 5 s (the server allows 30 a minute). The newest fix wins; a
   fix that can't be sent is replaced, never queued. Fixes worse than 150 m are skipped.
4. **Refusals.** `TRIP_NOT_IN_PROGRESS` or `RATE_LIMIT_EXCEEDED`: wait a minute. `FORBIDDEN`/`NOT_FOUND`
   (another driver's trip now): stop for that trip. When a ping's `trip_status` differs from the list,
   today's trips reload so the screens show boarding / under way / arrived.
5. **Permission.** Asked once when a trip starts needing it, never on a timer. When location is off or
   refused, the trip screen shows a derived notice (TroskyInfoBanner, P6 style) "Turn on location so
   passengers can see your bus" with "Turn on", which opens the right setting or asks again.
6. **Tracking frames.** The WebSocket's frames have no `is_stale`; `LiveLocationResponse.isStale` now
   defaults to false (a pushed frame is fresh), and an unreadable frame is logged by error type only.
   Backend follow-up (gap G48 in `backend-requests.md`): add `is_stale` and `trip_status` to the frames.
7. **Analytics:** `driver_gps_started`, `driver_gps_refused {code}`. No coordinates leave through
   telemetry.

## 48. Release blockers: forced update, app lock activity, iOS settings, build numbers (audit P0, 21 Dec 2026)

1. **Forced update.** `app-config.json` on the website (`website/public/app-config.json`) says, per
   platform, the lowest supported build (`min_build`) and the store page. The app reads it at start and
   on resume (at most hourly), keeps the last answer for offline starts, and below `min_build` shows only
   "Update TroSky" (S-12, derived from the crash screen: same layout, tokens and button; goldens in
   `design/S-12/derived/`) with "Update" to the
   store. A missing or unreadable file never blocks the app. Dev builds don't read it unless
   `APP_CONFIG_URL` is set; staging and prod read `app-config.json` at the help centre's origin. To force
   an update: raise `min_build` in that file and redeploy the website. Backend follow-up (optional):
   `426 Upgrade Required` from an `X-App-Build` header.
2. **Android app lock.** `MainActivity` extends `FlutterFragmentActivity`: `local_auth` needs it for
   the biometric prompt. The secure-window channel is unchanged. The lock's gate and the Profile toggle
   are still not wired (the H3 follow-up); this makes them possible.
3. **iOS.** `NSFaceIDUsageDescription` (iOS ends the app on the first Face ID prompt without it),
   `UIBackgroundModes: remote-notification`, and `Runner.entitlements` with `aps-environment` for push.
   Firebase on iOS still needs the owner's `GoogleService-Info.plist` / APNs key.
4. **Build numbers.** `tool/build_store.sh` passes `--build-number` (flag, `BUILD_NUMBER` env, or the
   commit count; a shallow clone must pass it) and `--build-name` from the pubspec, so each upload is
   higher than the last. The pubspec's `+1` is no longer what ships. Once `min_build` is above 1, any
   APK built another way (still `+1`) shows the update screen, so release and tester builds come only
   from main through `build_store.sh` (commit counts differ between branches).
## 49. Report a problem reaches the server; the safety outbox replays (audit P0, 21 Dec 2026)

1. **Profile's "Report a problem"** (no trip) now goes to `POST /complaints`, which the backend already
   had. The category maps to the backend's complaint categories (accident, safety concern and road
   hazard → safety; breakdown → vehicle condition; the rest → other), and the subject is the category's
   English name for the support team. A report on a trip still goes to `/trips/{id}/incidents`.
2. **Success only from the server.** "Report submitted" shows only after the server answers. Before,
   an off-trip report was saved on the phone and shown as sent, but nothing ever sent it.
3. **Outbox replay.** The SOS/report outbox is replayed when the app starts signed in and online, when
   it comes back online, and on resume. Dropped connection, timeout, rate limit, 5xx or 401: kept for
   next time. Any other refusal: dropped, so nothing retries forever. An SOS older than 10 minutes is
   dropped unsent (a late alert alarms contacts after the moment has passed). Concurrent replays share
   one run, and a replay skips what a screen is still sending (no second SOS or complaint when the app
   resumes mid-send). Reports leave the outbox once the server has answered; a delivered SOS leaves it
   even if the passenger already left the screen. The outbox covers an app killed mid-send. "I'm safe"
   after a failed SOS removes the queued alert. A second tap on Submit while the first is queued does
   nothing.
4. **Sign-out empties the outbox,** so one person's queued SOS or report never goes out under the next
   account (audit 10-mobile-security #10); a replay already running stops before its next send.
5. Old entries queued with an empty trip id (the earlier bug) are sent as complaints.
6. Backend follow-ups already in the audit's backend message (item 11): honour `Idempotency-Key` on SOS
   and incidents. `/complaints` takes no key either.

## 50. Wallet shows its balance; top-ups can be retried and never look failed while MoMo is still pending (audit 04, 21 Dec 2026)

The Dec 20 audit (`audit-dec20/details/04`) found the wallet hid its balance, a failed top-up could
never be retried, and a slow MoMo approval was shown as "failed", inviting a second charge.

1. **Balance card (P-17, Design: derived).** Under the navy header, a card styled exactly as the
   driver's D4 earnings card (`TroskyGradients.walletCard`, `TroskyShadows.walletCard`, r24, amber
   `heading38ExtraBoldH100` amount, green 48 dp "Top up" pill). "Top up" uses the default MoMo number,
   or opens Add payment method first when none is saved. Failed load: "Couldn't load your balance." +
   Retry. Pull down refreshes balance, methods and transactions. Screen readers hear "Wallet
   balance, ₵42.50" once. Golden: `design/P-17/derived/wallet_balance_390.png`.
2. **Idempotency key per attempt (P-18).** The key is kept only to resend a request whose answer
   never arrived (network, timeout, 5xx, 429, unknown), so the server can't charge twice. After a
   refused request (4xx), a failed or cancelled payment, or a change of amount, the next tap is a new
   attempt with a new key. Amounts are parsed as integer pesewas (`toPesewas`), never `double`.
3. **Still waiting (P-18, Design: derived).** When MoMo hasn't answered after ~90 s of polling, the
   screen says "Still waiting for MoMo approval… No need to pay again." with a single "Done" (no
   Retry, which could charge twice); Done refreshes the wallet. Golden:
   `design/P-18/derived/top_up_still_waiting_390.png`.
4. **Right network.** P-18's method card shows the saved method's own logo and name
   (`PaymentMethodLogo`, shared with P-17), not always MTN. Preset chips use brand green
   (`greenLight` / `greenDark`) instead of Material purple, and the screen's text uses TroSky type.
5. **View trip.** A trip payment's `reference_id` is the payment, so "View trip" calls
   `GET /payments/{id}` (owner-scoped on the server) and opens Booking details with its `booking_id`;
   without one it says "We couldn't find the trip for this payment."
6. **Remove asks first.** Removing a saved number opens a confirm sheet ("Remove this number?",
   Remove / Keep it), as Favourites does.
7. **Analytics:** `wallet_topup_tapped {from}`, `wallet_topup_submitted {amount, new_attempt}`,
   `wallet_topup_pending`, `wallet_topup_done`, `wallet_view_trip_tapped`. No phone numbers.

## 51. Saved places are one-tap destinations; Search can swap; Subscribe banner reads as a TroSky feature (audit 02/04, 21 Dec 2026)

1. **Favourites (P-26).** Tapping a saved place on a stop opens Search (P-02) to that stop from the
   current location (`SearchPrefill.to`), and searches at once when location is on; with location
   off, From is focused to choose. A section that fails to load says "Couldn't load these. Check
   your connection." with Retry (it used to say "Couldn't remove."). Screen-reader labels are
   localised.
2. **Saved places in Search (P-02).** Under the fields, "Saved places" lists Home, Work, then other
   places on a stop (same icons as P-26); a tap fills the field being edited. Places without a stop
   are left out until addresses/pins can be searched (backend gap: search by coordinates).
3. **Swap (P-02).** A round header button (the back button's style) swaps From and To. "Current
   location" can't be a destination, so swapping it leaves From empty and focused. The icon is
   lucide `arrow-down-up` (`TroskyIcons.swapVertical`): **new, not in Figma**, flagged for approval.
4. **Subscribe banner.** The audit flagged Home's "Subscribe your commute" banner because it opens
   a screen whose live button still says subscriptions are coming (E3/G14). The owner wants it on
   Home anyway (21 Dec 2026), so it stays in every build, under the favourite routes. Its label
   reads "TROSKY COMMUTE" instead of "NEW FEATURE", and its button "See plans" instead of "Try it",
   so it reads as a TroSky feature rather than something new.
5. **Notification settings (P-23).** The deprecated "Promotional messages" channel toggle is gone:
   the backend treats it as the same switch as "Promotions" (`schemas/user.py`), so two toggles
   controlled one value.
6. **Analytics:** `search_swapped`, `search_saved_place_tapped {kind, field}`,
   `favourite_place_search {kind}`.

## 52. Devices & sessions: see signed-in phones and sign them out (audit 04, 21 Dec 2026)

The backend already had `GET /auth/sessions` and `DELETE /auth/sessions/{id}` but the app never used
them, so a lost or shared phone could not be signed out (audit 04, P1 #18).

1. **Screen (P-21d, Design: derived from P-21c Trusted contacts).** Privacy & security → "Devices &
   sessions". One card lists this phone first ("This phone" green chip, "Active now"), then other
   devices by last activity ("Last active 19 Dec 2026, 18:30"), each with a red 48 dp "Sign out".
   With two or more other devices, an outline button "Sign out of all other devices". Both ask
   first in a bottom sheet (as P-21c's remove). This phone never shows Sign out here: Profile's own
   Sign out does that. Loading, error + Retry, offline banner and pull to refresh as on P-21c.
   Golden: `design/P-21d/derived/devices_390.png`.
2. **Signing out others** calls `DELETE /auth/sessions/{id}` for each other session (never
   `/auth/logout-all`, which would also sign out this phone). A 404 (already gone) counts as signed
   out. The server only revokes this account's own sessions.
3. **Device names.** Sign-in now sends `device: {device_name}` with only the kind of device
   ("Android phone", "iPhone", "Web browser"), from `thisDevice()` in `trosky_auth`. No model,
   device ID or push token, so the backend doesn't register push from it. Sessions from before this
   build have no name; the app falls back to the user agent, then "Unknown device". The IP address
   the API returns is neither shown nor kept.
4. **Analytics:** `devices_opened`, `devices_signed_out {count, all, failed}`. No device names.

## 53. App lock: fingerprint, face or phone PIN to open TroSky (audit H3, 21 Dec 2026)

The lock's controller shipped in Nov (H3) but nothing used it: no setting, no lock screen, and its
timer locked the app 30 s after unlocking even while it was in use.

1. **Setting.** Off by default. Passenger and driver: Profile → Privacy & security → "App lock"
   switch (the driver's moved there from its own card in decision 54). Turning it on or off
   asks for the fingerprint, face or phone PIN first, so someone holding an unlocked phone can't
   switch it off. The phone's PIN/pattern counts (not biometrics only), so phones without a
   fingerprint reader can use it. A phone with no screen lock greys the switch out with "Set a
   screen lock on your phone first". Saved per user on the phone; never an "unlocked" flag.
2. **When it locks.** Opening the app with a saved session, and coming back after 30 s or more in
   the background. Not after a sign-in the person just did, and not when the phone's own prompt
   (the PIN screen is another activity) sends the app to the background.
3. **Lock screen (S-13, Design: derived from S-11 crash screen).** White, centred lucide lock
   (existing `TroskyIcons.lock`, 48 px, green), "TroSky is locked" (heading20Bold), subline
   (body14Regular textSecondary), primary "Unlock", text "Sign out" (the way out if the phone's
   screen lock was removed). It asks once on its own; after a cancel it waits for Unlock. The app
   underneath keeps its state but is not painted, tappable or read out. Goldens:
   `design/S-13/derived/app_lock_390.png`, `app_lock_no_sos_390.png`.
4. **SOS never waits for the lock.** A red "SOS: get help now" (danger button) opens the SOS
   screen (off-trip SOS, with location) in the lock's own Navigator, over the lock screen: the app
   underneath is never painted, not during the transition and not during a back swipe. Closing it
   shows the lock screen again. The lock has its own ScaffoldMessenger, so the app's snackbars don't
   land on it. Android back while locked closes SOS if it's open and otherwise does nothing; it
   never pops the hidden app's screens. Hidden in builds without `SOS_ENABLED`.
5. **New visuals flagged:** the setting row uses Material `Icons.fingerprint` (the other rows in
   that sheet are Material icons too). Nothing else new.
6. **Kill switch:** `APP_LOCK_ENABLED` hides the setting and never locks when false. It defaults to
   true: PR 203 (on main since 21 Dec 2026) added the FlutterFragmentActivity Android needs for the
   prompt and the NSFaceIDUsageDescription iOS needs for Face ID.
   If the setting can't be read, the app opens (the server still guards every action) rather than
   locking people out of their tickets.
7. **What it is not:** a server-side control (the setting is a per-user boolean on the phone, so
   root or a backup restore can turn it off), and it doesn't hide the app-switcher preview (only
   screens with FLAG_SECURE do). A switch prompt left up for 30 s or more and then cancelled locks,
   so leaving the phone on that prompt doesn't skip the 30 s rule. If the phone can't show the
   check at all, the switch says so.
8. **Analytics:** `app_lock_shown {cause: start|resume}`, `app_lock_unlocked {auto}`,
   `app_lock_unlock_failed {auto}`, `app_lock_sos_tapped`, `app_lock_sign_out_tapped`,
   `app_lock_toggled {enabled, from}`, `app_lock_toggle_cancelled {enabled, from}`,
   `app_lock_toggle_unavailable {enabled, from}`.

## 54. The driver Profile gets the passenger Profile's settings (21 Dec 2026)
The owner: notifications "and all those stuffs in the passenger app" were missing from the driver
app. The driver Profile (D5) had ratings, licence, documents, vehicle and a grey Sign out link only;
there was no way to reach notifications, password, email, devices, app lock, language, help,
report a problem, About or delete account (Play requires in-app account deletion for every user).

1. **Layout.** D5's four cards stay first. Under them, the P11 cards from the passenger Profile,
   same components (moved to `passenger/account/presentation/widgets/profile_menu.dart` and shared):
   ACCOUNT (Personal information, Trusted contacts), PREFERENCES (Notifications with the unread
   count, Privacy & security, Language), SUPPORT (Help centre, Report a problem, About TroSky),
   then P11's red Sign out button. Not carried over: Saved addresses, Ghana Card (drivers upload it
   under Documents) and Payments (drivers have the Earnings tab).
2. **Privacy & security sheet** is one function for both Profiles: change password, change email,
   app lock, Devices & sessions, delete account.
3. **Sign out asks first** on the driver Profile too, with a driver line: "You won't get booking
   requests until you sign back in with your phone or email."
4. **Bell on driver Home (D1).** The passenger Home's bell with the unread badge, right of the
   Online pill. Hidden without `NOTIFICATIONS_ENABLED`.
5. **Notification taps in the driver app** open driver screens only: a trip link
   (`/driver/trips/{id}`) opens Home, a booking request opens Requests, `/driver/documents` and
   `/driver/insurance` open Documents, `/profile` opens the driver Profile. Passenger links stay
   in the inbox. A tapped push in driver mode now does the same (it used to do nothing).
   A tapped push never pulls a driver out of a trip, its boarding QR, receipts or incident report,
   Requests, a document upload or a withdrawal, wherever it sits in the stack: links that would
   switch tab (`go`) wait, and screens that open on top (Documents, the inbox) still open over
   them (`pushDestination`, `app/open_routes.dart`). Tapping such a link in an inbox opened over
   one of those screens goes back to it.
6. **Delete account for a driver** says to withdraw the earnings first (wording: decision 73, item 10)
   (amberTextDeep, body14SemiBold) and lists what goes for a driver.
7. **Header photo.** The avatar shows the photo set in Personal information, else the initial.
8. **No new visuals:** P11 components, Material icons as on P11, existing bell. The red count on
   the Notifications row is the Home bell's badge.
9. **Notification preferences for a driver:** "Bookings & trips" says turning it off stops new
   request alerts (the backend still lets it switch them off; asked to make them always on).
10. **Analytics:** `driver_profile_opened`, `driver_profile_section_tapped {section}` (passenger
   section names), `driver_profile_signout_tapped`, `driver_bell_tapped`, `notification_held
   {path_pattern, from}` (a push or inbox tap held so a trip or the requests stay open).
11. **Flags in tests.** `ACCOUNT_ENABLED`, `NOTIFICATIONS_ENABLED` and `REPORT_ENABLED` are read
   through `accountEnabledProvider`, `notificationsEnabledProvider` and `reportEnabledProvider`
   (`app/feature_flag_providers.dart`) by the router and the driver screens, so widget tests turn
   them on. Kill switch unchanged: build without the define.
12. **After an email change** a driver goes back to the driver Profile (Personal information on
   its own had no way back to the driver tabs); a passenger still lands on Personal information.
13. **Screen readers** hear the Notifications row as "Notifications, 3 unread" (the bell's label).
14. **Design: derived.** Goldens for the owner to approve: `design/D-10/derived/
   driver_profile_settings_390.png` and `design/D-04/derived/driver_home_bell_390.png`.

## 55. Audit round 2: driver navigation, screens kept awake, search errors, notification primer (21 Dec 2026)
App-side items from the 20 Dec audit that need nothing from the backend.

1. **Navigate in Google Maps (D3, audit 05).** The active trip shows an outline "Navigate in Google
   Maps" button (lucide map icon, as on Search) while the trip is scheduled, boarding, in progress
   or paused. It opens Google Maps directions to the trip's last stop with the stops still ahead as
   waypoints (at most 9, Google's limit), from `GET /trips/{id}` (its stops). Before the trip starts
   every stop is ahead; once started, the phone's last known position (read on the phone, never
   sent anywhere) picks the next stop, skipping one within 150 m unless it is the last. A tap
   waits up to 4 s for the stops, asking again if they failed; without them it searches the origin's
   name in Ghana before the start, else the destination's. If nothing opens the link: "Couldn't open
   Google Maps. Install it or try again." (Map display stays on flutter_map; turn-by-turn is
   Google's, as chosen on 17 Dec.)
2. **Screens kept awake.** The boarding QR (driver) and the ticket QR (passenger) keep the screen on
   while open (`TroskyKeepAwake`, wakelock_plus 1.8.0, pinned: 1.8.1+ needs dbus 0.8, which
   geolocator_linux refuses). Counted, so the screen sleeps again only when the last one closes.
3. **Search errors (audit 02).** An error the server didn't describe says "Something went wrong.
   Try again." with Retry, not "No vehicles on this route". Tomorrow's trips under "No more trips
   today" say so too when that search fails, with Retry.
4. **Search fields and the password manager.** The From and To fields take no autofill hints, so
   the phone's password manager doesn't offer logins on a stop name.
5. **Notification primer (audit 01 #11).** Signing in no longer shows Android's notification
   prompt. A passenger sees a short sheet the first time they ask for a seat (P-07 opens): "Know
   when your driver answers", "Turn on notifications" (shows the system prompt) or "Not now".
   Once per install; not shown when notifications are already on or the build has no push.
   Drivers are asked when the driver app opens, as before for the request alert, and push
   registers then. The sheet copies the P-16 cancel sheet (handle, heading22ExtraBold title,
   body13Regular, primary and outlinePill buttons): **Design: derived**, golden
   `design/P-07/derived/notification_primer_390.png`.
6. **More state goldens** for the derived screens of decisions 50 and 52, for the owner to approve:
   P-17 balance failed, P-18 start and refused, P-21d error and only this phone.
7. **Analytics:** `driver_navigate_tapped {stops, from_position}`, `push_primer_shown`,
   `push_primer_answered {choice, granted}`. No positions or names in any of them.
8. **Kill switches:** push is off in builds without the FIREBASE_* defines (no primer then);
   Navigate needs no flag (it only opens a link).
9. **From the 21 Dec phone test of main:** the whole App lock row toggles (it was only the
   switch); a test now checks that screen readers hear only the lock screen, not the app behind it.
   Sessions named "Unknown device" are sign-ins from before PR 206 (which sends the device name);
   "Sign out of all other devices" clears them.

## 56. The map follows you live; calmer tiles and new bus pins (from PR 172, Dec 2026)

**Status: derived, waiting for the owner's approval.** First drafted on 17 Dec (PR 172) as
decision 39; renumbered when it was brought up to date with main. Its own "Navigate in Google
Maps" was dropped: decision 55's version is the one in the app.

- **Live follow:** while Home is on screen, the passenger's dot and the camera glide to each GPS fix
  (5 m filter), as in Bolt, Uber and Yango. The GPS stops on another tab and in the background.
  Dragging the map pauses following and greys the my-location button; tapping it resumes. A jump
  over 500 m snaps instead of gliding. A closed GPS stream is reopened. With the phone's
  location off, the stream isn't opened, so Android doesn't ask on every return to Home. If the
  stream fails with location on (Android's location-accuracy dialog refused), only a tap on
  my-location tries again.
- **API load and privacy:** live fixes stay on the phone. While Home is open, the passenger's
  position goes to the server only after a move: more than 1 km for nearby vehicles (plus the
  existing 30 s refresh) and more than 500 m for the nearest stop in the header, whether or not the
  last request worked. The stop in the header can therefore lag by up to 500 m.
- **Deviation: muted tiles.** The home, driver and tracking maps draw OpenStreetMap tiles through a
  colour matrix (`TroskyMapStyle.muted`, one filter for the whole tile layer) that lowers saturation so the green and amber pins
  stand out. This is a new colour treatment, not a token.
- **Deviation: bus pin.** `TroskyBusPin` is redrawn: a white rim, the lucide bus glyph, an arrow
  for the bus's heading (when the backend sends one) and a bordered seat badge. Its sizes (60 x 52
  box, 34 px disc, 3 px rim) are new; it uses the `mapFab` shadow, so `busPinGreen`/`busPinAmber`
  are now unused.
- **Mock data:** the mock backend now serves the driver's trips through `GET /trips/{id}` with
  their stops, so the demo app can show Navigate with real waypoints.
- **Goldens:** `packages/trosky_ui/test/goldens/map_markers.png` and the Home and driver goldens.
- **Tiles in production:** public OSM tiles are for testing only; at launch `MAP_TILE_URL` switches
  to Stadia Maps (owner's choice, 17 Dec 2026), an env change only.

## 60. Live tracking follows the rider's own trip (22 Dec 2026)
Audit 03, passenger side, on today's backend.

1. **To the rider's own stops.** The pin and the ETA were to the bus's last stop. Now they are to
   the rider's pickup until they are on board, then to where they get off. On board means a ticket
   was scanned, or the bus is nearer to a later stop than the pickup, or the trip has left the
   stop where the rider boards first.
2. **The chip** adds "At your pickup in ~N min", "At your pickup stop", "On the way" (no ETA yet),
   "On the way to you", "Trip paused" and "Trip cancelled". The minutes count down from the ETA's
   time of day between answers. It used to say "Boarding at origin" for a paused or cancelled trip.
3. **Kept fresh.** Every 30 s while the screen is in front: `GET /bookings/{id}` (its trip status:
   the live frames carry none, G48), the tickets until one is scanned, and `GET /trips/{id}/eta`
   for the stop above. A failed answer keeps what is known.
4. **Over is over.** When the rider got off, the trip ended or was cancelled, updates stop and
   Share Trip becomes "Rate your trip" (`RATE_ENABLED`) or "Done". SOS stays.
5. **An old position says so:** "Bus last seen N min ago" from 90 s, or as soon as the
   backend calls it stale (30 s by default; under a minute it reads "a little old"). Before the
   first: "Waiting for the bus to share its location", or "Can't get the bus's location right now.
   Trying again." when the question itself failed.
6. **The socket opens with a one-time ticket** (`POST /auth/ws/ticket`, B5), no longer with the
   access token in the URL. It asks for the last position on connecting and after 20 s of silence,
   and stays open while the app is only covered (share sheet, notification shade).
7. **Map:** the dashes run through the route's stops (straight lines, not the road), the rider's own
   dot, the OpenStreetMap credit, and Home's my-location button for "Recentre".
8. **Card:** the driver's photo, the seat's number (it showed the seat's internal id), the vehicle
   type in words.
9. **Copy:** "Share live link" with a line on what it does; "Sharing stopped. Old links no longer
   work."; the SOS sheet no longer mentions a build step.
10. **Analytics:** `track_trip_ended {outcome}`, `track_trip_rate_tapped`.
11. **Design: derived** for the new states. Goldens for the owner to approve, in
   `apps/mobile/test/passenger/tracking/goldens/`: `track_on_board_390`,
   `track_to_pickup_stale_390`, `track_cancelled_390`.

## 61. After the trip: help, reports, receipt, rating, book again (22 Dec 2026)
Audit 04 and 07, passenger side, on today's backend.

1. **Get help with this trip** (Booking details): Lost item, Driver, Vehicle, Safety, Payment or
   refund, Something else, then what happened. It is filed with `POST /complaints` on the booking,
   which also works after the trip (incidents don't). "Lost item" goes as `other` with the
   subject saying so (gap G60). While the backend shares the driver's number, lost item offers to
   call first; safety points to 112 and SOS.
2. **My reports** (Profile > Support): every report with where it stands (Sent, In review,
   Resolved, Closed), 20 at a time, and one report with TroSky support's messages. A
   "complaint_message" notification opens its report. A passenger can't answer yet (gap G61), so
   the screen offers no reply box.
3. **Share receipt** (paid or refunded): the booking as plain text through the phone's share
   sheet. Only amounts from the backend, no names or phone numbers, and "Not a tax invoice". A
   numbered PDF needs the backend (gap G62).
4. **Rate your trip** is the main button of a completed, unrated booking. After the stars, four
   optional rows (safety, cleanliness, driver, on time) fill the G13 fields. The driver's name comes
   from the trip. Rated before on another phone: it says so. The Trips banner goes once rated.
5. **Book this trip again** (completed, cancelled, expired) searches the same two stops.
6. **Trip details:** Track only for a paid trip that isn't over; the seat's number, not its id.
7. **Flags:** help and My reports are behind `REPORT_ENABLED`, rating behind `RATE_ENABLED`.
8. **Analytics:** `trip_help_opened`, `trip_help_submitted {topic}`, `trip_help_failed {reason}`,
   `trip_help_call_driver`, `my_reports_opened`, `receipt_shared`, `book_again_tapped`, and
   `details` (how many) on `rate_submitted`. Never the text.
9. **Design: derived.** Goldens for the owner to approve, in
   `apps/mobile/test/passenger/safety/goldens/`: `after_trip_details_390`,
   `trip_help_lost_item_390`, `rate_details_390`, `my_reports_390`, `my_reports_empty_390`,
   `report_details_390`.

## 62. Booking: how many of you, which seats, who, and what it costs (22 Dec 2026)
Audit 02, passenger side, on today's backend.

1. **How many passengers** (1 to 10): a pill on Search and on Search Results opens a sheet. The search
   sends `seats`, so fares are for the group, and "Best match" needs room for everyone.
2. **Soonest** is the server's `sort=soonest` with its `reaches_pickup_at` (gap G47 done). The app no
   longer works the times out itself.
3. **A time earlier today** is refused with a message instead of silently searching the past.
4. **Seats for this ride.** The seat map is asked for with the passenger's two stops. When the
   backend keeps short and long rides apart (`SEAT_ZONES_ENFORCED`, off today), the other part's
   seats are faded, a line says why, and tapping one explains. `SEAT_NOT_IN_ZONE` is handled.
5. **"Pick a seat for me"** (or "Pick N seats for us"): side by side in one row when there are,
   otherwise in seat order.
6. **Who is travelling:** "Riders" in the group strip opens a name and an optional phone number per
   seat. Left empty, the names stay as before ("Ama's guest 2").
7. **What it costs, earlier** (no fee since decision 101): "+ ₵0.50 service fee" under the price on Seat Selection, and the fare
   breakdown (moved to `passenger/shared/`) on Payment once the driver has accepted. If the fare
   changed while booking, Payment says from what to what.
8. **Analytics:** `search_passengers_set {count}`, `seats_suggested {count}`, `riders_named {count}`.
   Never a name or number.
9. **Design: derived.** Goldens for the owner to approve, in
   `apps/mobile/test/passenger/seats/goldens/`: `passengers_sheet_390`, `seat_selection_zone_390`,
   `riders_sheet_390`. Changed: Search, Search Results, Seat Selection and Payment.

## 63. "I'm safe now" reaches staff (safety fix, Dec 2026)

**Status: derived, waiting for the owner's approval.** The button on the SOS screen (P-12, passenger
and driver) only closed the screen: `POST /sos/{id}/resolved` was never called, so staff went on
seeing an open alert.

- **Told:** the button now closes the alert on the server. Only when the server has answered does
  the screen say "You're marked as safe", with a Done button.
- **Not told:** with no connection or a failing server, the screen says the alert is still open and
  that the app keeps trying. "I'm safe now" is queued in the encrypted safety outbox before it is
  sent, so it also survives closing the screen or an app kill. It has no 10-minute limit (an SOS
  does). Signing out still empties the outbox; the alert then stays open for staff to follow up.
- **Refused** (any other answer): said, with the same button to try again; not queued.
- **Retries every 30 s** while something is waiting and the app is open, for passengers too; the
  driver app already did so (decision 66).
- **An SOS that failed and went out later:** the open screen now changes to the sent state, so it
  can be marked safe. Tapping Retry while the app is sending it by itself no longer sends a second
  alert. The failed state says that the app keeps trying (for 10 minutes).
- **Known limit:** an alert can only be marked safe from the screen that sent it. After leaving
  that screen, or when the alert went out after it was closed, only staff can close it. Doing it
  later needs an endpoint that returns the caller's open alert.
- **Goldens:** `test/passenger/safety/goldens/sos_sent_390.png`, `sos_safe_queued_390.png`,
  `sos_safe_told_390.png`.
- **Every emergency number (audit 03 #16):** "Call 191" became four buttons: 112 (any), 191 (police),
  192 (fire), 193 (ambulance). One tap opens the dialler with the number.
- **"Send a text instead"** after a failed alert opens the phone's messages app with a written text
  and a map link when the location is known: a text can go through where mobile data doesn't. The
  person picks who gets it; the app sends nothing itself. The position is read again on the tap (2 s
  at most); an older one is sent as "I was here at 14:05".
- **No empty promises:** "We'll keep trying" shows only while the alert (or "I'm safe now") is really
  stored on the phone, and goes away when an alert passes its 10 minutes. "I'm safe now" is kept for
  7 days.
- The SOS screen scrolls when a small phone or large text needs it. Golden: `sos_failed_390.png`.

## 64. Follow-ups and smaller passenger items (22 Dec 2026)
Audit 01, 03, 05 and 06, passenger side, on today's backend.

1. **Ticket offline:** the seat number is saved beside the ticket, so it shows without a network. A
   failed ticket or seat map is asked for again every 15 seconds while the ticket is open.
2. **Notifications off:** Notifications > Preferences starts with a card while the phone blocks
   them. It shows the system prompt first, then opens the phone's settings, and registers the
   phone when the person comes back with them on. Not shown in builds without push.
3. **Show more** under Notifications (20 at a time) and the wallet's full list (50 at a time). A
   refresh keeps as many rows as were shown, up to 100. The wallet filters look at the loaded rows
   only, so the button stays when a filter has no match yet.
4. **Delete account** warns about money left in the wallet and trips coming up; it doesn't refuse,
   because the backend doesn't. When either can't be read, nothing is said. A wrong password, no
   network and too many tries each have their own message. The phone's push token is thrown away
   when the account goes.
5. **"Already have an account? Sign in"** under the onboarding button, on all three pages. It opens
   Sign in over Welcome, so back leads there.
6. **Terms and Privacy line** under Create account, off until the website serves both pages:
   `SIGN_UP_LEGAL_ENABLED=true` (env/README.md) switches it on.
7. **Who used the app last** (name, phone, email) is kept in secure storage. The readable copy from
   older installs is moved, then removed.
8. **Analytics:** `notifications_off_answered {granted}`, `notifications_settings_opened`.
9. **Design: derived.** Changed goldens for the owner to approve, in
   `apps/mobile/test/entry/onboarding/goldens/`: `onboarding_1`, `onboarding_2`, `onboarding_3`.

## 65. Driver trip actions survive a bad connection (22 Dec 2026)

**Status: derived, waiting for the owner's approval.** No Figma frame shows a trip action without
a connection.

- **What waits:** Start, Pause, Resume, Complete and Drop off made without a connection are kept in
  order, shown as done, and sent by themselves when the connection is back or the app is opened
  again. An amber notice on Driver Home and the trip screen says so, with "Try now". If the server
  refuses one later, a red notice says why until the driver taps OK.
- **What the server says about the session is not about the action:** a 401 or a suspended account
  keeps the actions for the next sign-in, and nothing is sent before the app has an access token
  (it has none when it was opened offline). Only an answer about the action itself, or 8 server
  errors in a row, removes one.
- **GPS:** sharing follows what the driver did, so it stops at once when a trip is completed
  offline. Complete sends where the bus is now, never an old position.
- **Storage:** an AES-encrypted box, per account. Another account never sends them. They are kept
  over a sign-out, dropped after 12 hours, and deleted with the account. Today's trips and the
  passenger list are only kept in memory.
- **Known limits, for the backend (B6):** the server records the time and place at which an action
  arrives, not at which it happened; and it refuses Complete on a trip it paused by itself after
  20 quiet minutes. The driver then sees the refusal, taps Resume, then Complete.
- **Golden:** `driver_trip_waiting_390.png`.

## 66. Driver SOS and incident photos (audit P1, 22 Dec 2026)

**Status: derived, waiting for the owner's approval.** From the passenger SOS (Figma P10) and Report
incident (Figma D8).

- **SOS button**, behind `SOS_ENABLED`, in the header of Driver Home (on its map until decision 90) and of the active trip. It opens
  the existing hold-to-send screen with the trip's id and wording for a driver. The alert waits at most
  5 seconds for the phone's position, then goes without it.
- **Photo:** Report incident takes one photo, from the camera or the gallery (4 MB at most). The report is filed first.
  The photo is saved on the phone before the driver can leave the screen, so a lost connection or a
  closed app doesn't lose it. A photo the server refuses can be taken again without filing the report twice.
- **Without a connection** alerts, reports and photos wait in the encrypted safety outbox, tried again
  while the app is open. An alert never waits behind a report or a photo. An alert the outbox is already
  sending is not sent again by "Retry". After a server error the pause grows from 30 s to 8 min, and
  `Retry-After` is honoured.
- **Leaving the screen** after the 3-second hold doesn't stop the alert. It is on the phone before the
  position is read, and goes out whether or not the screen is still open.
- **Whose they are:** each entry carries its account. Another account never sends them. An entry left
  over from an app version before this one has no account, so it is dropped unsent.
- **Privacy:** GPS position, camera and date are removed from every photo the shared picker returns, and
  the picker's copies are deleted from the phone's cache.
- **Known limit, for the backend (G66):** the server can't recognise a repeat, so an answer lost on the
  way back can still raise an alert or file a report twice. A photo sent again replaces the first.
- **Goldens:** `driver_home_sos_390`, `driver_trip_sos_390`, `driver_sos_hold_390`,
  `driver_sos_sent_390`, `driver_sos_failed_390`, `driver_incident_photo_left_390`,
  `driver_incident_390`, `driver_trip_390`, `driver_trip_waiting_390`.

## 67. Driver trip history, and earnings by week or month (audit P1, 22 Dec 2026)
**Status: derived, waiting for the owner's approval.** From the passenger Trips tabs (P-14) and the Figma D4 week view.

- The Trips tab has Today, Upcoming and Past, loading more as asked. A finished trip opens its
  receipts (Figma D7).
- `GET /drivers/me/trips` only sorts soonest first and takes one date, so Past reads the pages from
  the end. The order is right, but it costs an extra request (G67).
- Earnings covers any week or month of the last year, with its total, chart and trips. "Share
  statement" shares the period's trips as a CSV file: no passenger data, and names can't run as
  spreadsheet formulas.
- **Goldens:** `driver_trips_upcoming_390`, `driver_trips_past_390`, `driver_earnings_month_390`,
  `driver_trips_390`, `driver_earnings_390`.

## 68. Driver approval shows each document; insurance can be renewed (audit P1, 22 Dec 2026)
**Status: derived, waiting for the owner's approval.** From D-02's document rows and D-03.

- The approval screen lists each document with its status and the reviewer's reason. It checks by
  itself every minute, and when the driver returns to the app.
- `DriverResponse` has no reason for a rejected application (G65), so the app shows only the
  documents' own reasons and says to contact support.
- Uploads send `side`, and the sides are read from the server (G44 done). The old
  `<paper>-front.jpg` file names are still understood.
- Insurance certificate upload. A driver blocked for expired insurance is told so and taken there.
- Home shows one notice, the most urgent: a document sent back, expired, or expiring within 30 days.
- **Goldens:** `driver_rejected_390`, `driver_home_insurance_390`, `driver_awaiting_390`,
  `driver_documents_390`.

## 69. Withdrawal check, weekly goal, no made-up positions (audit P2, 22 Dec 2026)
**Status: derived, waiting for the owner's approval.** No new colours, sizes or icons.

- **Withdraw** asks for the fingerprint, face or phone PIN after the confirmation, whether or not app
  lock is on. A phone without a screen lock isn't asked, so its owner can still be paid. This is a
  check on the phone only; the server's own check is G69. The screen blocks screenshots.
- **Weekly goal** on Earnings, for the current week. Kept on the phone per account, as the server has
  no such field. Telemetry says only that a goal was saved or removed, never the amount.
- **Fake GPS:** production builds (`DEPLOY_ENV=prod`) don't send positions that the phone marks as
  coming from a mock-location app, and the trip screen says why. Test builds send them;
  `--dart-define=REFUSE_FAKE_GPS=true|false` chooses for one build. A changed app can get around
  this, so the server needs its own check (G68).
- **Not built, as the server has no support yet:** passenger no-show, rating passengers, acceptance
  rate, demand by stop, driving-hour limits and masked calls. They are in the message to the backend
  teammate.
- **Goldens:** `driver_earnings_goal_390`, and `driver_earnings_390` again.

## 70. Fleet console: ways back in, account security, idle sign-out, the logo (audit 06, 22 Dec 2026)
All from endpoints the backend already has. Derived from F-01, F-08's dialog and F-12's cards;
no new colours, sizes or icons.

1. **Sign in with a code (F-01).** `POST /auth/resend-otp` (login), then `/auth/otp-login`. Phone or
   email. What the page says after asking is the same whether or not the account exists, and every
   refused code reads the same. The API itself still answers differently (G73).
2. **Forgot password (F-01).** `POST /auth/password/forgot`, then the code and the new password to
   `/auth/password/reset`. The rule shown is the backend's (8 characters, capital, small, number).
3. **Security card on Account (F-12).** Change password (`POST /users/me/change-password`; the
   Idempotency-Key is sent but not used by the backend yet, G72, so a lost answer says the
   password may already have changed), and "Where you're signed in" from `GET /auth/sessions`:
   sign out one device or all the others (`DELETE /auth/sessions/{id}`), never this browser. Five
   show at first, then "Show all".
4. **Idle sign-out.** 30 minutes without a click, scroll or key signs out; a warning shows 2
   minutes before. It reads the clock, so a laptop that slept signs out on waking. The sign-in
   page says why. The browser forgets both tokens, but the access token has usually expired by
   then, so the logout call is refused and the session stays listed until it expires (G74).
5. **The logo.** The console used `TroskyLogo.mark`, whose dark box is baked into the JPEG, on a white
   pill: a black rectangle. It uses `TroskyLogo.bright` now; the sign-in pill drops its second
   "TroSky", which the logo already says.
6. **Not built:** two-step sign-in (no backend; G70), and staying signed in across a reload (needs
   an HttpOnly refresh cookie; G71). Decision 35's memory-only session stands.
7. **Analytics:** `fleet_code_requested {for}`, `fleet_code_sign_in_submitted`,
   `fleet_code_sign_in_failed {reason}`, `fleet_reset_completed`, `fleet_reset_failed {reason}`,
   `fleet_idle_warned`, `fleet_idle_signed_out`, `fleet_credential_changed`,
   `fleet_credential_change_failed {reason}`, `fleet_devices_signed_out {count, all, failed}`.
8. **Goldens:** every console golden changes (the logo). New: `f01_code`, `f01_new_password`,
   `f01_idle_warning`, `f12_security`, `f12_change_password`; copy them to `design/F-01/derived/` and
   `design/F-12/derived/` for the owner to approve.

## 71. Fleet console: editing, search, export, 5 MB uploads, what the money means (audit 06, 22 Dec 2026)
From endpoints the backend already has. Derived from F-05, F-08 and F-10; no new colours, sizes or
icons.

1. **Edit a vehicle (F-05).** `PATCH /vehicles/{id}`: passengers, make, model, year. Only what changed
   is sent. Not below the seat layout's seats. A saved make, model or year can't be emptied (the
   backend skips a null). Registration number and type stay fixed: they are what TroSky checked.
2. **Edit a fleet (F-03),** from the Overview: name and description (`PATCH /fleets/{id}`). There is no
   "close fleet": `is_active` changes nothing on the backend, so a button would mislead (G81).
3. **Search and status filter** on Vehicles and Drivers, over the rows already loaded. Spaces and dashes
   don't matter, and 024… finds +23324…. A table shows 50 rows, then "Show more".
4. **Export CSV** on Vehicles, Drivers (what the filter shows) and Earnings. Made in the browser. A
   value that a spreadsheet would run as a formula gets a leading apostrophe.
5. **Uploads: 5 MB, not 10.** The backend refuses any request over 5 MB (413), so its 10 MB for a file
   can't be reached (G82). A bigger photo is drawn again as a JPEG of at most 3000 px in the browser;
   a bigger PDF is refused with the real limit.
6. **"Revenue" is now "passenger fares".** The backend's figure is the sum of completed fares before the
   driver's share, and nothing is paid to the owner from it (G83). The page says so.
7. **Seat layout.** Replacing one on a vehicle with bookings fails on the backend (500). The editor
   warns first and explains the failure.
8. **Screen readers.** The menu, the account link, alert rows, seats and Show/Hide password were
   announced as buttons but couldn't be pressed. They can now.
9. **Analytics:** `fleet_edited`, `fleet_edit_failed {reason}`, `fleet_vehicle_edited`,
   `fleet_vehicle_edit_failed {reason}`, `fleet_list_filtered {list, by}`,
   `fleet_exported {list, rows, saved}`. The words searched for are never sent.
10. **Goldens:** changed: `f04_*`, `f05_*`, `f06_*`, `f07_*`, `f08_*`, `f10_*`, `f12_*`. New:
    `f03_edit_fleet`, `f05_edit_vehicle`, `f05_search_none`; copy them to `design/F-03/derived/` and
    `design/F-05/derived/` for the owner to approve.

## 72. Fleet console: the vehicles on a map (audit 06, 22 Dec 2026)
Derived from Home's map (decisions 13 and 56) inside F-04's "On the road now" card, above the list.

1. **What it shows.** Each vehicle of `GET /fleets/{id}/live-trips` that sent a position: a disc with the
   bus and its registration number. Green while its phone reports, grey ("No signal") once the
   backend calls it stale. Vehicles without a position stay in the list and the card says how many.
2. **The camera** fits every vehicle, and does so again at each refresh until the owner moves the map.
   "Show all" goes back. The mouse wheel scrolls the page, not the map; + and − zoom.
3. **Same tiles** as the apps: `MAP_TILE_URL`, muted, with the OpenStreetMap credit. The console's
   Content-Security-Policy already allows the tile host. OSM's public tiles are for testing only.
4. **Refresh** is the list's own (its timer and "Refresh"); no fleet WebSocket exists yet.
5. **Mock data:** the second live vehicle moved to Osu, where its route ends, so the pins don't overlap.
6. **Goldens:** changed: `f04_*`. Looking at the map is not tracked beyond `fleet_live_refreshed`.

## 73. What the review of decisions 60 to 72 changed (22 Dec 2026)

**Status:** derived, waiting for the owner's approval.

1. **Group fares.** With more than one passenger, a search result shows what the whole group pays
   (the server's fare is for one seat), as the count sheet says and the seat map adds up.
2. **Reserve without an answer.** The seats may already be held, so the choice stays as it is until
   the same request is answered; the line over the button says to tap Reserve again. Another choice
   would hold a second set of seats.
3. **"Pick 4 seats for us"** says so when fewer are free.
4. **Rating a trip the server hasn't closed** says to try again in a few minutes, not that it was rated.
5. **Leaving a help request or report while it is sent:** if it got no answer, it is sent again by
   itself. `/complaints` takes no key, so a lost answer can file it twice; better than not at all.
6. **A licence or Ghana Card with one side sent** still asks for the other. A driver on hold keeps
   seeing so when a check fails. Earnings go back one year.
7. **A withdrawal is refused when the phone can't say whether it has a screen lock**; without one it
   still goes through (decision 69).
8. **Wallet, transactions and inbox belong to one account**: the next person on the phone starts
   empty. "Delete account" asks for the balance and trips again when it opens.
9. **Fleet, "On the road now":** when a refresh fails the list stays, the pins turn grey and a line
   says it may be out of date. A vehicle's Edit waits for its seats. A big photo shows "Getting your
   photo ready…" and can't be mistaken for the file before it.
10. **A driver whose account can't be deleted** is told why: earnings or a withdrawal still there,
    or a trip in hand (the backend's `DRIVER_HAS_BALANCE` and `DRIVER_ON_TRIP`). The amount decides
    the advice, before and after they confirm: withdraw it, ask the team when it is under the
    smallest withdrawal, or wait for the payout. An accepted trip can't be declined in the app, so
    the driver is sent to the team.

## 80 to 84
Sizes, touch areas, shared states and the Material theme (22 Dec 2026) are in
[design-decisions-80-84.md](design-decisions-80-84.md).

## 89. A place without a stop shows the nearest stops (owner's phone test, 22 Dec 2026)
**Status:** derived (P-02's own rows and note), waiting for the owner's approval.

"Kasoa", "Old Barrier" and "Bortianor" found nothing: `GET /stops?q=` knows only TroSky's stops, and
the test server has about ten.

1. **190 places** in and around Accra are in the app (`known_places_data.dart`), with other spellings.
   They are not stops and can't be booked. Positions come from the World Bank's 2015 trotro survey
   (CC BY 4.0) and OpenStreetMap (ODbL).
2. **Only when no stop matches** does Search look there: neither the text typed nor the place's own
   names ("Madina, Accra", "Nkrumah Circle"). Ambiguous text ("barrier") names no place. It then says "TroSky doesn't stop at Bortianor
   yet. Nearest stops:" with up to three stops from `GET /stops/nearby` (20 km, its limit), each with
   its straight-line distance from the place. Tapping one chooses it.
3. **Add a place** (P-26) does the same in its stop list.
4. An unknown name still says "No stops match". What people type is never sent to analytics.
5. As soon as the backend has a stop of that name, the stop is shown instead (gap G90).
6. **Golden:** new `search_place_nearest_stops`, also in `design/P-02/derived/`.
7. **Credit:** the World Bank's and OpenStreetMap's licences ask for one, so both are named under
   About > Open-source licenses, as "Accra places".

## 90. Bigger maps that turn, and the driver's panel (owner's phone test, 22 Dec 2026)
**Status:** derived from the passenger's Home (P5), waiting for the owner's approval.

The owner found the driver's map too small and could not turn it, and asked for the panel the
passenger's Home has, and for passengers to be able to turn their maps too.

1. **Driver Home, the trip and a booking request** (D1 to D3) show the map with the cards in a panel
   over it (`DriverMapPanel`). It opens on half the screen, drags down to 20 % and up to 92 %, and the
   map fills the rest. It was 220, 180 and 200 px. Pulling the panel down past its lowest point
   refreshes. On a request, Accept and Decline stay at the bottom of the screen, under the panel, so a
   long request never hides them while the seconds count down.
2. **The work moved to the top of the panel**, as a bigger map leaves less room under it. Home: the
   next trip, the boarding QR and an assigned trip come before the numbers. The trip: Start, Pause and
   Complete and "Navigate in Google Maps" come before the manifest. (D1 and D3 have them after.)
3. **The driver's map can be moved, zoomed and turned**, and opens at zoom 15 (streets) instead of 13.
   It keeps the driver in the middle until they move it; my-location goes back.
4. **Two fingers turn every map** in the app: driver, passenger Home and live tracking. A compass shows
   while the map is turned and a tap faces north again. Less than 8° is a slip while zooming and goes
   back by itself. Pins stay upright and a bus's arrow turns with the map. Street names are part of the
   map pictures, so they turn too; a map drawn on the phone (vector tiles) would keep them upright.
5. **The driver's map opens no GPS stream.** The geolocator plugin has one per app: the map's would
   replace the trip's, which runs in the background for passengers. The map shows the trip's fixes
   (`driverMapFixProvider`) or the phone's own answer (app open, my-location), whichever is newer.
   Signing out forgets the trip's last position.
6. **SOS on driver Home moved from the map to the navy header**, left of the Online pill, as on the trip
   screen: the raised panel would cover it on the map. A long name is shortened to make room.
7. **New:** `TroskyCompassButton` (my-location's disc) with lucide "navigation-2" in red; the string
   `mapFaceNorth`; the events `map_north_tapped` {map} and `driver_map_locate_tapped`.

## 91. Calls through the app, without numbers (owner, 22 Dec 2026)
**Status:** derived from live tracking (P-11) and the navy header, waiting for the owner's approval.

The owner: "Call should go through the app without showing numbers." The backend now sends nobody the
other person's number (backend/docs/calls.md).

1. **Call driver** on live tracking and trip details, and a phone on each passenger in the driver's
   manifest (new), ring the other person in TroSky. They work from two hours before departure until the
   trip ends or the passenger gets off (`can_call`); on tracking the button is dimmed otherwise.
2. **"Message driver" is gone.** It opened the phone's own SMS, which shows both numbers. Messages inside
   the app would be a feature of their own.
3. **Trip help, lost item:** no Call driver any more, as calls end with the trip. The passenger tells the
   team, who ask the driver.
4. **The call screen** has their initial, first name, "Your driver" or "Your passenger", the state and
   "Your phone numbers stay private." Mute, End call and Speaker are 64 px versions of tracking's round
   buttons. A driver starts on the loudspeaker.
5. **"Use the app"**, or Android back, leaves the call going under a green bar at the top, so the map and
   SOS stay within reach. Tapping the bar goes back.
6. **It says why** a call didn't happen: busy, no answer, no connection, no microphone, too early.
7. **Ringing** uses the phone's own ringtone. The notification says "Your driver is calling" and no name,
   as it shows on a locked phone. With the app closed it needs push (Firebase). The app lock comes first.
8. **Low data:** speech at 16 kbit/s, and the phone listens for calls only around a trip.
9. **New icons** (Material, as the phone icon already was): `mic`, `mic_off`, `volume_up`, `call_end`. No new
   colours or fonts.
10. **New goldens:** `test/calls/goldens/call_*`. Tracking's and the driver's trip change.
11. **Not yet:** Bluetooth headsets on Android 12 and later (one more permission), and iPhone's own
    incoming-call screen.
## 95. Payout numbers confirmed by code, and pay on hold (22 Dec 2026)
**Status:** derived from S-07 (code input), the trusted contact sheet and D9; waiting for the owner's approval.

1. **Withdraw (D9) asks the server first.** When it answers `PAYOUT_NUMBER_NOT_CONFIRMED`, a sheet texts
   a code to the number and checks it, then the same payout is sent again. The account's own number needs
   no code. The server asks for this once it sends real texts, so nothing changes on staging until then (G69).
2. **One `Idempotency-Key` per payout**, kept while the answer is unknown or the number is being
   confirmed, so asking again can't pay twice (G40).
3. **"₵X on hold"** under the balance: pay for passengers whose ticket wasn't scanned, with why and how to
   avoid it. Hidden when there is none or it can't be read.
4. **New refusals have words:** too many unpaid bookings, too many trusted contacts, and an account that
   can't be deleted yet because of a trip, a refund, wallet money or pay on hold.
## 96. Receipts as a PDF, and answering support (22 Dec 2026)

Finishes what decision 61 left to the backend (G60 to G62).

1. **Share receipt sends TroSky's numbered PDF.** Offline, or when the server can't make it, the text
   summary goes instead, so the row always does something.
2. **A report shows both sides:** each message is headed "TroSky support" or "You", oldest first. The
   reply box is under them, in the page's own field and button. What was typed stays if sending fails.
3. **A resolved report can be answered, and opens again;** the page says so above the box. A closed
   (dismissed) one has no box and says to send a new report.
4. **A lost item has its own category**, so support can filter it.

## 97. Missed vehicles, rating passengers and how a driver is doing (22 Dec 2026)
**Status:** derived, waiting for the owner's approval. The no-refund rule is the owner's own.

1. **"Not here" on the manifest** (D3), in red, in the place of "Drop Off" for someone who hasn't
   boarded, only while the trip is on the road. It asks first, as it can't be taken back: the seat is
   free, there is no refund, and TroSky puts them on the next vehicle. It is sent later like any trip
   action when there is no connection (decision 65). The server refuses it before the vehicle reaches
   their stop.
2. **Booking details says which vehicle they are on now**, in an amber note under the journey card, or
   that they wait for one, or that the ticket ended without a refund. While they wait the chip is
   "Next vehicle soon", and there is no ticket to show and nothing to board or follow.
3. **Cancelling after a miss says "No refund"** where the refund box is.
4. **Drivers rate whoever booked**, once per booking, from the manifest once they are off: the stars and
   field of "Rate your trip", in a sheet. The sheet says that other drivers see the average and that
   the passenger isn't told. A booking request shows it as "★ 4.8 (12)", and nothing before the first
   rating.
5. **"Last 30 days" on the driver Profile**, under the ratings: requests accepted and trips given back,
   per cent and "46 of 50".
6. **Past trips can be filtered** by Done or Cancelled and by days (the phone's own date range picker),
   with the choice chips of the wallet. The server sorts and filters (G67), so Past no longer reads the
   list from its end.

## 98. Waiting for a seat, asking for a route, and a new phone number (22 Dec 2026)
**Status:** derived, waiting for the owner's approval. The waiting list is the owner's own wish.

1. **"No seat? Join the waiting list"** is a card in the results when no vehicle has room for the party:
   none at all, or only ones with fewer seats. It waits for that stretch and day, from the time searched.
   It says plainly that a seat can't be held. Searched from the current position, it asks for the pickup
   stop first. Once waiting, the same card says how many people are ahead.
2. **Places on the list are at the top of Trips, Upcoming**, in the details card with the booking's chip:
   "Waiting", or "Seat free" with until when it is their turn and Book now. Leaving asks first, as the
   place in the queue is lost.
3. **The notification opens the results** for that stretch and day (`/search` with both stops named).
4. **Ask for a route** has two places, a note, and what became of earlier requests. It opens from a place
   Search has no stop for (its name filled in) and from the waiting-list card when no route joins the
   stops.
5. **Change phone number copies Change email** (P-24): new number and current password, then the code,
   under Privacy & security and beside the number in Personal information. The code step says where the
   code went, as it goes to the account's email until TroSky can text.

## 99. Cash to the driver, and a discount for paying in the app (22 Dec 2026)
**Status:** derived from P-07 (Payment), P-08/P-09, D3 (manifest) and D9; waiting for the owner's approval.

The team wants cash allowed, but MoMo and card encouraged, because those payments can be tracked.

1. **Payment (P-07):** the way to pay shows "You save ₵x" for MoMo and the wallet. In "Change", cash is
   last, with its full price. Cash is never picked for the passenger and never remembered. When it
   isn't possible the row says why.
2. **After choosing cash** the seats are booked at once: "Pay the driver ₵x in cash on the trip". The
   booking's chip says "Cash · Upcoming", not "Paid", and cancelling says there is nothing to refund.
   There is no receipt until the driver has the money.
3. **The driver's passenger list** shows "Collect ₵x in cash" once per booking, with Received and Not
   paid. "Not paid" asks first, because the driver then earns nothing for that booking. Either can be changed
   until the trip ends, also after the passenger got off. Answers wait on
   the phone when offline, like the other trip actions (decision 65).
4. **Completing a trip** says how much cash has no answer and that it will count as received.
5. **Withdraw (D9)** says "You owe TroSky ₵x" when the balance is below zero, with "Pay with MTN MoMo".
6. **New events:** `pay_tapped` {method, saves}, `driver_cash_answered` {received, ok, waiting},
   `driver_owed_top_up`. No amounts or names.
7. No new colours, sizes or icons: `TroskyPayMethodKind.cash` uses the kit's own.
8. **Goldens:** new `pay_sheet_cash_390`, `pay_cash_390`, `driver_trip_cash_due_390`,
   `driver_trip_cash_received_390`, `driver_trip_cash_not_paid_390` and `driver_withdraw_owed_390`;
   `payment_components` changes. Generate them on Windows and copy them to the screens' `derived/`.
9. **Missed the vehicle (decision 97):** a missed booking moves to the next vehicle with its cash still to
   pay, to the new driver, and Trips says so. After the last miss nothing is due. If only part of a group
   came, they pay for themselves only, and the totals show "Passengers not there". Cash already handed
   over isn't given back for a missed seat, the same rule as for money paid in the app. A driver who has
   tapped Received can't mark the last of that booking as not there: someone was there to pay.

## 100. Three moves, then five minutes to cancel (23 Dec 2026)
**Status:** the rule is the owner's team's own; the screens are derived. Changes decision 97, where a second
miss ended the ticket.

1. **A booking is moved up to three times.** The message about the last move says so.
2. **Miss that one too** and the amber note on Booking details says until when to cancel (five minutes), and
   that there is no refund, or nothing to pay for cash. The chip is "Missed". There is no ticket to show and
   nothing to follow.
3. **Cancelling then happens at once,** without the team's review, and the sheet says "No refund". Whoever
   doesn't cancel is cancelled by the system.
4. **Golden:** new `details_missed_last_390`.

## 101. Nothing on top of the fare (23 Dec 2026)
**Status:** the split is the owner's team's own; no screen changes shape.

1. **The passenger pays the fare.** The driver keeps 75% of it and TroSky 25%, of which 3% (of the fare) is the
   platform fee. Passengers and drivers are not shown that fee: it is part of TroSky's share.
2. **"+ ₵0.50 service fee" on Seat Selection and "Service fee" in the fare breakdown and receipts are gone**:
   they only show above zero. They stay in the code for bookings made
   before, which did pay it, and in case an extra charge per seat is ever switched on in the dashboard.
3. **Mock:** `MockBackend.platformFeePerSeat` is `0.00`. The tests that add up a fee ask for `0.50`.
4. **Goldens:** the demo's cash passenger pays the fare, ₵14.00 (₵14.50 before), so `driver_trip_cash_due_390`,
   `driver_trip_cash_received_390` and `driver_trip_cash_not_paid_390` change. The others showing prices use the
   tests' `0.50` and stay.

## 102. 90% back after the last missed vehicle (26 Dec 2026)
**Status:** the split is the owner's own; the wording is derived. Changes "no refund" in decision 100 for this
one case.

1. **Who missed the last vehicle they could be moved to gets 90% of what they paid back,** whether they cancel
   in the five minutes or the system does it after. The driver of that last vehicle gets 5% and TroSky keeps
   5%. The refund waits in the dashboard's queue like any other; the driver is paid at once.
2. **Booking details says both amounts** in the amber note ("Either way, ₵15.30 of the ₵17.00 you paid comes
   back"), the cancel sheet has the usual refund box with that amount, and the refund line, the receipt and
   the message afterwards use it too. A booking to be paid in cash still says there is nothing to pay.
   Someone who had asked to cancel before that last miss reads that the team is looking at it, with the amounts.
3. **Cancelling while moves are left still gives nothing back,** and says so (decision 97).
4. **The driver's "Not here" question** says that they get a small part when the booking ends, if it was paid in the app. The amount is
   in the message they get then, and in their earnings.
5. **Golden:** `details_missed_last_390` changes.
