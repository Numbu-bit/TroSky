# The passenger app on the web

The same Flutter app, built for browsers, so passengers can sign in and book a
seat (now or for later) without installing anything, the way Bolt's web app
works. The owner chose this on 17 Dec 2026 over rebuilding booking in the
website: one codebase, one set of tests, one sign-in and payment flow.

The public website (`TroSky/website`) stays the marketing site; its "Sign in"
and "Book a ride" links point here once this is deployed.

## Run it locally

```sh
cd apps/mobile
flutter build web --release --dart-define-from-file=../../env/staging.json
python -m http.server 3000 --directory build/web   # then open http://localhost:3000
```

Use port 3000: staging's CORS allows `http://localhost:3000` only. A local
`env/staging.json` made before the 13 newer settings (DEPLOY_ENV and the
feature flags) stops the app with "DEPLOY_ENV is required": copy them from
`env/staging.example.json`.

`tool/build_web.sh` builds the way Render does: from the committed template,
with the tester menu off.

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
| Staying signed in | The session is kept in the browser's storage (`flutter_secure_storage` encrypts it with a key the browser holds). Weaker than the phone's keystore: anything that can run script on the page could read it. The headers in `render.yaml` and the app's own content keep that surface small. |
| App lock (fingerprint) | Not offered: browsers have no fingerprint prompt for apps. The Profile switch stays greyed out. |
| Boarding (scanning the driver's QR) | Uses the phone's camera through the browser. It needs HTTPS (Render gives it) and the visitor's permission. |
| Push notifications | None. Notifications still show inside the app. |
| Location | The browser asks for it. If the visitor blocks it, the app's "Open settings" does nothing (a page can't open the browser's settings): they allow it from the address bar's site settings. The screens don't say so yet. |
| Saving or sharing a ticket | The browser's share sheet, or a download where there is none. |
| Last known position | Browsers keep none, so the map waits for a fresh fix (`GeolocatorLocationService`). |
| Waking the server | A browser can't check whether it is online by looking up a name, so it waits for a server that is starting instead of saying "You're offline" (`canLookUp` in `trosky_api`). |
| Offline ticket | Kept in the browser's IndexedDB, encrypted as on the phone. |

## Deploy (Render, free static site)

`TroSky/frontend/render.yaml` describes it. Nothing exists until someone
connects it:

1. Render, **New, Blueprint**, this repository, path `TroSky/frontend/render.yaml`.
2. The first build takes about 10 minutes: it fetches Flutter, then builds.
3. Add the site's address (`https://trosky-app.onrender.com` unless Render
   gives another) to `CORS_ALLOWED_ORIGINS` in the root `render.yaml`, then
   merge. Until then the browser blocks every API call.
4. Set the website's link to it, so its "Sign in" and "Book a ride" open here.

Only changes under `TroSky/frontend` rebuild it. Render's free plan includes
a limited number of build minutes a month; if merges use them up, turn
auto-deploy off for this site and deploy by hand.

## Not done yet

- The icons are made from the brand logo's raster image, so the 512 px one is
  slightly soft. Replace them when the designer's vector files exist (website
  `docs/content-needed.md`, section 6).
- The phone app's own launcher icons (Android `mipmap-*`, iOS `AppIcon`) are
  still Flutter's default logo. They need the TroSky icon before the stores.
