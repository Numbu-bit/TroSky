# TroSky passenger app — on-device bug sweep (Dec 2026)

**Build under test**
- Commit SHA: `815738b654663bc5f2ccbf6740d2d8d3bc002a86`
- Branch built from: `main`
- Flags: `DEPLOY_ENV=staging`, `API_MODE=live`, every feature flag ON
  (TESTER_MENU, TICKET_QR_ENABLED, TRIP_DETAILS_ENABLED,
  TRIP_TRACKING_ENABLED, WALLET_ENABLED, SOS_ENABLED, REPORT_ENABLED,
  RATE_ENABLED, ACCOUNT_ENABLED, NOTIFICATIONS_ENABLED,
  FAVOURITES_ENABLED).
- Device: TECNO BG6, Android (owner's test phone).
- Signer: dev `upload-keystore.jks` (not Play upload — same signer
  as the current installed test build, no uninstall needed).

**Scope note.** Discovery + diagnosis only. No code changes, no
tests, no fixes. The two confirmed symptoms (Bug A, Bug B) get a
numbered row AND a dedicated diagnosis block below the table.

---

## Counts

Updated as rows are added. Blank until the on-device sweep is run.

| Severity | Count |
|---|---|
| P0 (demo-blocker) | _tbd_ |
| P1 (noticeable to any user) | _tbd_ |
| P2 (visible but not blocking) | _tbd_ |
| P3 (reviewer-only) | _tbd_ |

| Status tag | Count |
|---|---|
| `crash` | _tbd_ |
| `broken-state` | _tbd_ |
| `broken-ui` | _tbd_ |
| `broken-nav` | _tbd_ |
| `broken-interaction` | _tbd_ |
| `backend-error` | _tbd_ |
| `coming-soon` | _tbd_ |
| `works-but-slow` | _tbd_ |
| `works` | _tbd_ |

## Top 5 bugs the owner will trip on in the next demo

Filled after the sweep. Bug A and Bug B are locked in; three more
slots to fill as findings land.

1. **Bug #2 — Change password navy-black screen** (P1, Profile →
   Change password). Any demo reviewer who taps this row sees a
   solid navy screen and cannot continue. Diagnosis below.
2. **Bug #1 — Name edit is stale app-wide** (P1, Profile →
   Personal information). Owner saves a new name, "Saved" toast
   fires, but every other screen (Profile header, Home greeting,
   ticket name) still shows the old name until the app restarts.
   Diagnosis below.
3. _tbd_
4. _tbd_
5. _tbd_

## Screens not reached

Filled after the sweep.

---

## Findings

| # | Screen / entry | Symptom | Status tag | Repro steps | Suspected file(s) + 1-line why | Severity | Screenshot path |
|---|---|---|---|---|---|---|---|
| 1 | Profile → Personal information → Save name | New name does not propagate: Profile header, Home greeting, and other reads of `session.user.profile.fullName` still show the old name until the app is restarted. | `broken-state` | 1. Sign in as demo. 2. Profile → Personal information. 3. Edit Name → Save. 4. Toast "Saved" fires. 5. Back to Profile → name still old. 6. Home → greeting still old. | `apps/mobile/lib/passenger/account/presentation/personal_info_screen.dart:66-106` — `_save()` discards the fresh `UserResponse` the PATCH returns and never calls `sessionControllerProvider.notifier.applyUpdatedUser(...)`. Comment at `:83-84` admits it (TODO left in). | P1 | _pending_ |
| 2 | Profile → Change password (tap the row) | The whole screen paints solid navy — the Change password form is either not rendered or rendered under a full-screen navy overlay. User cannot proceed. | `broken-ui` (candidate `crash` if form is also unresponsive) | 1. Sign in as demo. 2. Profile → Change password. 3. Observe: screen is solid navy, no fields visible. | `apps/mobile/lib/app/secure_window.dart:197-208` — `TroskyPrivacyCover` is the only code path in the repo that paints `TroskyColors.navy` full-screen, gated on `sensitive && _backgrounding`. Mechanism detail below. | P1 | _pending_ |

<!--
Add one row per finding as the sweep lands. Use the exact status
tags: works | broken-ui | broken-nav | broken-state |
broken-interaction | crash | backend-error | coming-soon |
works-but-slow. Severity P0/P1/P2/P3. Screenshot paths relative to
docs/bug-hunt-dec-2026-screenshots/.
-->

---

## Bug A — deep diagnosis

**Symptom.** Save a new name on Personal information. The toast
fires. Every other place in the app that shows the user's name
keeps showing the old one until the app is cold-restarted or the
auth token refresh cycle happens to fire.

**Where the name is read from.** The session controller holds a
single `UserResponse`. Every screen reads name via
`ref.watch(sessionControllerProvider).value.user.profile.fullName`.
There is no second `userProvider` to invalidate — the single source
of truth is `sessionControllerProvider`.

**What `_save()` does today.**
`apps/mobile/lib/passenger/account/presentation/personal_info_screen.dart:66-106`:

```dart
final result = await ref
    .read(userRepositoryProvider)
    .updateMe(UserProfileUpdateRequest(fullName: _name.text.trim()));
if (!mounted) return;
switch (result) {
  case Ok():
    ref.read(telemetryProvider).emit(...);
    // The session user is refreshed through the auth refresh cycle;
    // for immediate P-21 freshness we'd invalidate a user provider.
    ScaffoldMessenger.of(context).showSnackBar(...);
    setState(() {
      _initialName = _name.text.trim();
      _submitting = false;
    });
  case Err(...): ...
}
```

The comment at `:83-84` is the bug admitting itself. `updateMe()`
returns `Result<UserResponse>` with the fresh user (type confirmed
at `packages/trosky_api/lib/src/repositories/user_repository.dart`
via the test fakes:
`apps/mobile/test/passenger/account/change_password_screen_test.dart:42-44`
and sibling fakes all declare
`Future<Result<UserResponse>> updateMe(UserProfileUpdateRequest)`).
The caller discards the value and only updates local state
(`_initialName`, `_submitting`). The session is never told.

**The matching invocation exists next door.**
`apps/mobile/lib/passenger/account/presentation/change_email_screen.dart:453-455`
pushes a fresh user back into the session on success:

```dart
await ref
    .read(sessionControllerProvider.notifier)
    .applyUpdatedUser(value);
```

That helper exists on `SessionController` (referenced by the test
fake at
`apps/mobile/test/passenger/account/change_email_screen_test.dart:130-132`:
`state = AsyncData(SessionAuthenticated(user));`). The Change email
flow is correct. The Personal information flow isn't using it.

**Root cause, one line.** `_save()` in `personal_info_screen.dart`
discards the fresh `UserResponse` returned by `updateMe` instead of
passing it to `sessionControllerProvider.notifier.applyUpdatedUser(...)`,
so every downstream read of `session.user.profile.fullName` stays
stale until some other path refreshes the session.

**Expected stale sites to catalogue during the sweep.**
Any widget that reads `fullName` from the session. Known candidates
to screenshot:

- Profile screen header (`profile_screen.dart`).
- Home greeting on the top bar.
- Trip ticket (passenger name under the QR).
- Driver card acceptance screen (if it ever renders your name).
- Anywhere else the sweep finds.

**Fix is out of scope for this task.** Logged as the P1 row in the
table above.

---

## Bug B — deep diagnosis

**Symptom.** Tap Profile → Change password. The whole screen paints
solid navy. The Change password form is not visible (or is under
the paint).

**What paints navy full-screen in the codebase.** Exactly one
widget: `TroskyPrivacyCover` at
`apps/mobile/lib/app/secure_window.dart:197-208`:

```dart
Widget build(BuildContext context) {
  final sensitive = ref.watch(secureWindowControllerProvider) > 0;
  return Stack(
    children: [
      widget.child,
      if (sensitive && _backgrounding)
        Positioned.fill(
          child: IgnorePointer(child: ColoredBox(color: widget.coverColor)),
        ),
    ],
  );
}
```

`coverColor` defaults to `TroskyColors.navy` (constructor at
`:155-163`). The Stack is mounted inside the app shell's `builder`
(`apps/mobile/lib/app/trosky_mobile_app.dart:68-71`), so it sits on
top of every route. **Nothing else in `apps/mobile/lib/**` or
`packages/**` renders a full-screen navy `ColoredBox` or `Container`
that could cover the Change password screen.** (Grep confirmed —
the other `TroskyColors.navy` uses are the Favourites AppBar, the
Search header, the Live-Tracking chrome, and the "Good" strength
meter bar on this very Change password screen — none are
full-screen on the Change password route.)

**Why it wouldn't normally paint on this route.** The cover is
gated by two booleans:

1. `sensitive = state > 0` — true while any `TroskySecureScreen` is
   mounted. Change password wraps in one at
   `change_password_screen.dart:210`, so this is latched true the
   moment the route is on top. (Personal information, Change email,
   Verify code, Reset password, Ticket QR, Payment all wrap too —
   they are not reported broken, so `sensitive=true` on its own is
   not the trigger.)
2. `_backgrounding = _lifecycle ∈ {inactive, paused, hidden}` —
   true only while the OS reports the app is not in the foreground.

Design intent in `apps/mobile/android/SCREEN_PROTECTION.md:18-22`:
the overlay is for the **app-switcher thumbnail / background
snapshot**, not foreground display. It should never be visible
while the user is actively on the screen.

**Why it is painting here.** Four candidate mechanisms, ranked.

1. **Android IME / FLAG_SECURE surface reconfiguration briefly
   reports `AppLifecycleState.inactive` on this TECNO OEM.** When
   the Change password route mounts, `TroskySecureScreen.initState`
   schedules a `postFrame → microtask → acquire()` sequence
   (`secure_window.dart:119-126`). `acquire()` invokes the native
   `secure_window: 'on'` method (sets `FLAG_SECURE`). On some
   Android OEMs — TECNO specifically is known-glitchy (memory
   `trosky-phone-testing`: "dropped keystrokes, dump hangs,
   LOW_MEMORY kills") — toggling `FLAG_SECURE` on a visible window
   triggers a surface recreation which fires
   `AppLifecycleState.inactive`. `_TroskyPrivacyCoverState` calls
   `setState` on every lifecycle callback (`:187-189`), so during
   that `inactive` window `_backgrounding` is true AND `sensitive`
   is true → the navy overlay paints. If the OEM doesn't cleanly
   return to `resumed` (or if there's a delayed second `inactive`
   from the keyboard appearing), the overlay stays on.

2. **Route-push animation on a slow / low-memory device catches an
   `inactive` state that doesn't clear.** Same mechanism, different
   trigger — just the route push without the FLAG_SECURE toggle.
   This would hit Personal information too though (also wrapped in
   `TroskySecureScreen`). Owner says name edit works; so this one
   alone is not sufficient.

3. **Native `secure_window: 'on'` method throws on this OEM** and
   the Flutter side doesn't catch — rejected: the channel invoke is
   wrapped in `try/catch` at `:72-85` (MissingPluginException,
   PlatformException both swallowed silently). So native side
   cannot wedge the Flutter state.

4. **Something sets the Scaffold / window background to navy on
   this route** — rejected: `change_password_screen.dart:214` sets
   `backgroundColor: TroskyColors.background` (not navy). App bar
   is `TroskyColors.surface`. No `Stack` or opaque navy child in
   the Change password tree. The only `TroskyColors.navy` on this
   route is the strength meter bar (a 6-pixel-tall
   `LinearProgressIndicator` at `:378-383`), not a full-screen
   paint.

**Root cause, one line.** The only full-screen navy paint path in
the app is `TroskyPrivacyCover`'s overlay. On this device, the
combination of `TroskySecureScreen.acquire` toggling FLAG_SECURE
and the OEM reporting a stray `AppLifecycleState.inactive` during
the surface reconfiguration (or during the IME focus of the first
password field) is painting the navy cover *while foregrounded*.

**Android vs. iOS.** This is Android-specific. The symptom requires
an `AppLifecycleState.inactive` report while FLAG_SECURE flips.
iOS has no FLAG_SECURE, and its navy cover is attached natively in
`applicationWillResignActive`, not through this provider.

**To confirm on device during the co-walk.**
1. Attach `adb logcat` filtered to `flutter`.
2. Navigate to Change password.
3. Watch for:
   - `secure_window: 'on'` MethodChannel invocation (will appear if
     the Flutter side logs channel calls — otherwise invisible).
   - Any `didChangeAppLifecycleState` transitions
     (`AppLifecycleState.inactive` is the smoking gun).
4. Screenshot the navy screen via `adb shell screencap`. If the
   screenshot is **black** (FLAG_SECURE blanks captures), the cover
   is painted by our Flutter overlay (our own screencap is fine
   with FLAG_SECURE because it bypasses the SurfaceFlinger blank
   via a direct pull — if it's black, the whole window is FLAG_SECURE
   AND rendered by Android as black).
5. If the screenshot shows the navy paint rather than black, that
   confirms `TroskyPrivacyCover`'s overlay is on-screen. If the
   screenshot is pure black, the issue is Android compositing the
   FLAG_SECURE surface as black instead of the Flutter frame — a
   separate known-OEM class of bug.

**Fix is out of scope for this task.** Logged as the P1 row in the
table above.

---

## Walkthrough status (co-walk notes)

Filled during the sweep. One line per screen visited.

- Splash + onboarding: _tbd_
- Sign in: _tbd_
- Sign up: _tbd_
- OTP: _tbd_
- Reset password: _tbd_
- Home (top bar, map, search entry, bell): _tbd_
- Search + results (empty-today fallback): _tbd_
- Seat selection: _tbd_
- Payment (waiting / accepted / moved / not accepted / MoMo
  success / `0000` / `9999`): _tbd_
- Trips (upcoming / past / booking details / overflow): _tbd_
- Ticket QR (swipe / Save / Share / Can't-scan / offline): _tbd_
- Trip details (Call / Message / Track / Show ticket / Cancel):
  _tbd_
- Live tracking (recentre / Share / SOS hold-cancel): _tbd_
- Wallet (Payment methods / Transactions / See all + filter / Add
  method / Top up): _tbd_
- Profile — Personal information: _see Bug A_
- Profile — Change password: _see Bug B_
- Profile — Change email + OTP: _tbd_
- Profile — Change phone (hidden expected): _tbd_
- Profile — Notifications row + Preferences: _tbd_
- Profile — Favourites (Places + Routes): _tbd_
- Profile — Payment methods deep-link: _tbd_
- Profile — Transactions deep-link: _tbd_
- Profile — Language: _tbd_
- Profile — Report a problem: _tbd_
- Profile — Help centre: _tbd_
- Profile — About: _tbd_
- Profile — Sign out: _tbd_
- Profile — Delete account: _tbd_
- Notifications (Inbox / Preferences / bell badge): _tbd_
- Favourites (Places / Routes / add-edit-delete): _tbd_
- Safety (SOS hold-and-cancel / Report / Rate): _tbd_
- Tester menu (7-taps on greeting, every row): _tbd_
