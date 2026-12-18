# The passenger app on the web

The same Flutter app, built for browsers, so passengers can sign in and book a
seat (now or for later) without installing anything, the way Bolt's web app
works. The owner chose this on 17 Dec 2026 over rebuilding booking in the
website: one codebase, one set of tests, one sign-in and payment flow.

The public website (`TroSky/website`) stays the marketing site. Its "Sign in"
and "Book a ride" links can point here once this is deployed (see Deploy,
step 4).

## Run it locally

```sh
bash apps/mobile/tool/build_web.sh        # the same build Render makes
cd apps/mobile
python -m http.server 3000 --directory build/web   # then open http://localhost:3000
```

Use port 3000: staging's CORS allows `http://localhost:3000` only. On Windows,
run the script from Git Bash.

For a build with the tester menu (on your machine only, never deployed):
`flutter build web --release --dart-define-from-file=../../env/staging.json`.
A local `env/staging.json` made before the 13 newer settings (DEPLOY_ENV and
the feature flags) stops the app with "DEPLOY_ENV is required": copy them from
`env/staging.example.json`.

## How the build is made safe for the public

`tool/build_web.sh`, the only build that is deployed:

- starts from the committed template `env/staging.example.json` and turns the
  tester menu off; nothing can turn it back on (`tool/web_env.dart`);
- takes `API_BASE_URL` with `WS_BASE_URL`, `MAP_TILE_URL`, `SENTRY_DSN` and
  `HELP_CENTRE_URL` from Render's settings when set, and stops the build on a
  value a browser can't use (not https/wss, a placeholder or local host, mock
  data), so a mistake fails the build, not every visitor's page;
- serves CanvasKit from the site, not Google's CDN, and builds with `--csp`,
  then writes a Content-Security-Policy into `index.html` that allows scripts
  from the site only and connections to the API, the map tiles, Google's
  fallback fonts and Sentry, nothing else.

`TroSky/frontend/render.yaml` adds the headers a page can't set: no framing,
HSTS, a Permissions-Policy (camera and location for this site only),
Cross-Origin-Opener-Policy, `noindex`, and a revalidation of every file so a
new deploy never mixes with an old one.

## What was tested in a browser (Chrome, phone size, staging, 17 Dec 2026)

As the demo passenger (backend `scripts/seed_demo_data.py`), in order:

1. onboarding, then Welcome;
2. sign in with phone number and password;
3. Home: the live map, the SOS button, notifications;
4. search, Accra Legon to Accra Circle, with Now and Schedule;
5. results, then a trip's seat map, then seat B2;
6. Reserve: the booking was created (201) and Payment opened with the wallet
   and a 10-minute hold.

Payment itself was not run: it is the same API call as on the phone.

## What differs from the phone app

| | On the web |
|---|---|
| Staying signed in | Only while the tab is open. The sign-in is in the browser's session storage (`troskySecureStorage`), so a reload keeps it. The app's boxes (tickets, SOS outbox, share links, rate banner: encrypted on a phone, with no key on the web because nothing is written), the last user, recent searches, the nearest stop, favourite routes and the last payment method are in memory only (`openEncryptedBox`, `userCacheProvider`, `searchHistoryStoreProvider`, `homeStoreProvider`, `payMethodStoreProvider`). Closing the tab signs out, but a browser that restores its last session, or recovers from a crash, brings the session back: on a shared computer the passenger should sign out (Profile) before leaving. The fleet web app is stricter (decision 35.3: tokens in memory, a reload signs out); here a reload in the middle of booking shouldn't. A browser has no keystore (`flutter_secure_storage` keeps its key beside the values), so this storage protects nothing from script running on the page; the Content-Security-Policy above keeps such script out. Kept longer, the next person at a shared computer could use the session, and the wallet pays without the password. |
| Reloading the page | Starts again at the splash, which restores the sign-in, then Home: the screen you were on isn't kept. The router ignores the address bar on the web (`overridePlatformDefaultLocation`, `routes.dart`), because a screen built straight from a `#/` address sent its first calls before the session was back. |
| App lock (fingerprint) | Not offered: browsers have no fingerprint prompt for apps. The Profile switch is greyed out (`AppLock.supported`). |
| Boarding (scanning the driver's QR) | Off in this build: `BOARD_BY_SCAN_ENABLED` is not in `env/staging.example.json`. Before turning it on here, serve the barcode library from the site (`MobileScannerPlatform.instance.setBarcodeLibraryScriptUrl`): where the browser has no barcode reader of its own, `mobile_scanner` loads one from cdn.jsdelivr.net, which the page's policy blocks. |
| Push notifications | None. Notifications still show inside the app. |
| Location | The browser asks for it. If the visitor blocks it, the app's "Open settings" does nothing (a page can't open the browser's settings): they allow it from the address bar's site settings. The screens don't say so yet. |
| Saving or sharing a ticket | The browser's share sheet, or a download where there is none. |
| Last known position | Browsers keep none, so the map waits for a fresh fix (`GeolocatorLocationService`). |
| No network | The browser's own answer (`navigator.onLine`, `canLookUp` in `trosky_api`): without a network the app says "You're offline", as on the phone. With one, a server that is starting and an API that blocks this site (CORS, Deploy step 3) look the same: "Waking up the server" for up to 3 minutes. |
| Offline ticket | Not available: the page itself can't load without a network (no caching service worker, every file is revalidated), and the ticket box is in memory. The boxes can't be in the browser's IndexedDB: it is shared by every tab while each tab has its own sign-in, and deleting a box another tab holds open blocks forever. The rule that the QR works offline holds on the phone only. |
| Waiting after "too many requests" | The API's `Retry-After` header isn't readable by a browser yet (it is not in `expose_headers`, `backend/app/main.py`; gap G39), so the app waits its default time. |
| Driver mode | Reachable through "Sign up as a driver", but not tried in a browser. Drivers use the phone app. |
| Map tiles | OpenStreetMap's public tiles, which decision 13 allows for development only. Set `MAP_TILE_URL` in Render to the production tile service before a public launch. |

## Deploy (Render, free static site)

`TroSky/frontend/render.yaml` describes it. Nothing exists until someone
connects it:

1. Render, **New, Blueprint**, this repository, path `TroSky/frontend/render.yaml`.
   `SENTRY_DSN` can stay empty.
2. The first build takes about 10 minutes: it fetches Flutter, then builds.
3. Add the site's address (`https://trosky-app.onrender.com` unless Render
   gives another) to `CORS_ALLOWED_ORIGINS` in the root `render.yaml`, then
   merge. Until then the browser blocks every API call. Check the headers
   with `curl -I` on the address.
4. Before the website links here, decide whether a public link to a staging
   build is wanted: it uses sandbox payments, bookings need no driver to
   accept them, and the demo accounts' password is public. Until then the
   site asks search engines not to list it. Website links go to the address
   itself; the app's own pages are `#/` addresses.

It deploys from `main` once a commit's checks pass, and only when something
the app is built from changes (`buildFilter`). Render's free plan includes a
limited number of build minutes a month; if merges use them up, turn
auto-deploy off for this site and deploy by hand.

**To take it offline at once:** suspend the site in Render, or remove its
address from the API's `CORS_ALLOWED_ORIGINS`.

## Not done yet

- The icons are made from the brand logo's raster image, so the 512 px one is
  slightly soft. Replace them when the designer's vector files exist (website
  `docs/content-needed.md`, section 6).
- The phone app's own launcher icons (Android `mipmap-*`, iOS `AppIcon`) are
  still Flutter's default logo. They need the TroSky icon before the stores.
- "Open settings" for location does nothing on the web, and the screens don't
  explain it.
- `Retry-After` in the API's CORS `expose_headers` (gap G39, a backend change).
