# Minimum app version: proposal

**Status: proposal, not built.** For the project owner and the frontend owner to agree on before
anyone starts.

## Why

The API and the website can be rolled back (`deploy-render.md`, "Rolling back"). An installed app
can't. If a release has a bad bug, or the API must change in a way old apps can't handle, the only
fix is a new build. Without a check, people keep using the broken one for as long as they don't
update. A minimum version lets TroSky tell an app "update before you go on".

## How it would work

**Backend** (owner: backend):

- Two admin settings in the existing `system_settings` (changeable from the dashboard without a
  deploy), per platform:
  - `minimum_app_version_android` and `minimum_app_version_ios`: below this, the app must update.
  - `latest_app_version_android` and `latest_app_version_ios`: below this, it may suggest an
    update.
  - Store links come from settings too.
  - All empty at first, which means no check.
- A public, cached endpoint, `GET /api/v1/app-config`:
  ```json
  {
    "android": {"minimum": "1.4.0", "latest": "1.6.0", "store_url": "https://play.google.com/..."},
    "ios": {"minimum": "1.4.0", "latest": "1.6.0", "store_url": "https://apps.apple.com/..."}
  }
  ```
- A safety net for apps that skip the check: the app sends `X-App-Version: 1.5.0` and
  `X-App-Platform: android` on every request. Below the minimum, the API answers
  `426 APP_UPDATE_REQUIRED` with the store link. **Never for SOS and the other safety endpoints**:
  an old app must still be able to call for help.
- Versions compare as numbers, part by part (`1.10.0` is newer than `1.9.0`). A missing or
  unreadable header counts as "unknown" and is let through: the apps released before this check
  don't send it.

**App** (owner: frontend):

- At start and on resume, at most once an hour, the app reads `/app-config` and compares it with
  its own version (`package_info_plus`, already used on the About screen).
- **Below the minimum:** a full-screen "Update TroSky to continue" with a button to the store.
  There is no way past it, except that the SOS button stays reachable. A `426` from any request
  shows the same screen.
- **Below the latest:** a banner that can be dismissed. It shows at most once per version.
- **Offline, or the check fails:** carry on. A failed check must never lock anyone out.
- All of it with the usual l10n strings, telemetry event and feature flag (frontend `CLAUDE.md`).
- On Android, Google Play's in-app update can replace the store button later.

**Dashboard:** the four settings appear with the other system settings. Changing the minimum is
audited like any setting.

## How it would be used

- **A bad release:** publish a fixed build. Once it is live in both stores, raise the minimum to
  it.
- **A breaking API change:** prefer an additive change (`deploy-render.md`). When that isn't
  possible, ship the app that handles the new API first, raise the minimum to it, then change the
  API.
- **Raise it rarely.** Every raise forces everyone below it to update before they can book.

## Before building

Decisions for the owner:

1. Should below-minimum block everything except SOS, or also let people see their tickets, so a
   passenger already on a trip can still show their ticket?
2. Is the `426` safety net wanted, or is the check at start enough?
3. Store links: the Play Store and App Store addresses, once the apps are listed.

The work, roughly:

- Backend: the settings, the endpoint, the header check, and tests.
- App: the check, two screens and tests.
- Dashboard: the settings on the existing settings page.
