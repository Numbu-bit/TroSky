# Environments

Each app reads these compile-time defines:

| Define | Meaning | Default |
|---|---|---|
| `API_BASE_URL` | Backend REST base URL | none (needed in live mode) |
| `WS_BASE_URL` | Backend WebSocket base URL | none |
| `API_MODE` | `mock` (built-in data) or `live` (the backend) | `mock` |
| `MAP_TILE_URL` | Map tiles, with `{z}`, `{x}` and `{y}` | OpenStreetMap's public tiles |
| `FEATURES` | Comma-separated features to switch on, e.g. `subscriptions`. Empty switches all off | `subscriptions` in mock mode, none in live mode |
| `SIGN_UP_LEGAL_ENABLED` | `true` shows the Terms and Privacy line under Create account. Switch it on once the website serves `/terms` and `/privacy` | off |
| `TESTER_MENU` | `true` wires the hidden tester menu (7 taps on the Home greeting). Set on staging and demo only; absent on real release builds | unset |
| `GIT_COMMIT` | Short SHA shown in the tester menu's Build info. Pass `--dart-define=GIT_COMMIT=$(git rev-parse --short HEAD)` at build time | unset |
| `BUILD_DATE` | ISO-8601 UTC timestamp shown in the tester menu's Build info. Pass `--dart-define=BUILD_DATE=$(date -u +%Y-%m-%dT%H:%M:%SZ)` at build time | unset |
| `SENTRY_DSN` | The Sentry project's DSN for crash reports (`apps/mobile/lib/app/crash_reporting.dart`). Empty sends nothing. Put the real one only in your own `env/*.json`, never in a template | empty (off) |
| `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_PROJECT_ID` | Push notifications (`apps/mobile/lib/app/push/`). The Android app's values from the Firebase project the backend sends through (Project settings, Your apps: API key, App ID, Sender ID, Project ID). They identify the project, they don't unlock it, but keep them in your own `env/*.json`, not a template. Any one empty: no push | empty (off) |

**Before a real `SENTRY_DSN` goes into any env file**, set up the Sentry
project so it keeps nothing personal even if the app misses something:

- Security & Privacy: turn on **Data Scrubber**, **Use Default Scrubbers** and
  **Prevent Storing of IP Addresses**.
- Security & Privacy, **Advanced Data Scrubbing**: add rules that remove
  `$user.id`, `contexts.device.id` and `contexts.app.device_app_hash`, and
  mask Ghana phone numbers (`(\+?233|0)[2-5]\d{8}`) in every string.
- Add the Play Store **Data safety** entry for crash logs and diagnostics (and
  the App Store privacy label when iOS ships).

Why the rules matter: the app strips users, device IDs, screenshots, taps and
network traffic from Dart errors, and redacts phone numbers, emails,
coordinates and tokens (`crash_reporting.dart`). But a C/C++ crash on Android
(in the Flutter engine or a plugin) is sent by Sentry's Android SDK, which
skips that filter and adds an install ID. It stays on because switching it off
would also cost readable Dart stack traces in store builds. Java crashes,
Android freezes and everything native on iOS are off.

**OpenStreetMap's public tiles are for development only.** Their tile usage
policy doesn't allow an app's production traffic, so staging and prod need a
tile provider's URL before launch (frontend `docs/design-decisions.md`,
decision 13).

To use one:

1. Copy a template: `cp env/dev.example.json env/dev.json` (real `env/*.json`
   files are gitignored).
2. From the app's folder, pass it to Flutter:
   `flutter run --dart-define-from-file=../../env/dev.json`

On the Android emulator the host machine is `10.0.2.2`, not `localhost`.
`staging.example.json` points at the Render test server, `https://trosky-api.onrender.com`
(live since 11 Oct 2026, see `TroSky/backend/docs/deploy-render.md`). It sleeps after 15 minutes
without requests, so the first request after a quiet spell can take up to a minute and a half. The
app waits for it with "Waking up the server…" across the top (decision 29). The prod host is a
placeholder until a real one exists.

A release APK for testers: `cp env/staging.example.json env/staging.json`, then from
`apps/mobile` run `flutter build apk --release --dart-define-from-file=../../env/staging.json`.
It is signed with the debug key (fine for testers, not for the Play Store).

What testers should try beyond a booking:

- **App lock** (passenger and driver): Profile > Privacy & security > App lock. It needs a screen
  lock on the phone and is off by default. Turn it on, leave the app for more than 30 seconds, come
  back: "TroSky is locked". "SOS: get help now" must open without unlocking, and "Sign out" must
  work. Turning it off asks for the fingerprint, face or PIN too.
- **Driver Profile** (an approved driver account): Personal information, Trusted contacts,
  Notifications, Privacy & security, Language, Help centre, Report a problem and About, under the
  ratings, licence, documents and vehicle cards. Sign out asks first. The bell on Home shows the
  unread count.
- **Sign-in kept across an update:** install over the older app; it should open signed in, also
  without a network.

A demo APK on mock data, to show every screen without a server: from `apps/mobile` run
`flutter build apk --release --dart-define=API_MODE=mock --dart-define=MOCK_DRIVER=rotate -P demo=true`.
`-P demo=true` names it "TroSky Demo" (`com.trosky.app.demo`), so it installs next to the live
app. With `MOCK_DRIVER=rotate` the drivers take turns (decision 28): the first booking is accepted,
the second moves to another vehicle and is then accepted, the third is declined, and so on.
