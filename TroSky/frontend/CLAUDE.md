# TroSky Frontend — Rules for Claude Code

Read `docs/frontend-inventory.md` first. It maps every screen to its backend endpoints and lists the known backend gaps.

## Products
| App | Path | Platform | Users |
|---|---|---|---|
| TroSky mobile | `apps/mobile` | Android, iOS; web for passengers (`apps/mobile/WEB.md`) | Passenger **and** Driver. A role chooser at entry leads to two fully separate interfaces |
| Fleet owner web | `apps/fleet_web` | Web | fleet_owner |

Shared packages: `trosky_ui` (theme + widgets), `trosky_core`, `trosky_api`, `trosky_auth`. All of it is Flutter, using a Dart pub workspace with Melos scripts.

The admin web app is not part of this workspace: it is the React app in `TroSky/admin-dashboard` (Maahir). See `docs/design-decisions.md`, 26.

## Design source of truth: the Figma Make file
- **Never invent a color, font, size, spacing, radius, shadow, icon or illustration.** Every visual value comes from `docs/design-tokens.md`, which is extracted from the Figma Make theme/code, or from the screenshot in `design/<SCREEN-ID>/`.
- If a value you need is not in the tokens or the screenshot, **stop and ask**. Do not guess.
- If a screenshot and the tokens disagree, flag it in your summary and follow the screenshot.
- If Figma Make code is provided (React/Tailwind), treat it as a **spec for exact values and layout**, then rebuild it in idiomatic Flutter. Never embed web code.
- Match screenshots closely: layout, hierarchy, copy text, icon choice, and states.

## Derived designs (Figma Make credits are used up)
- A screen with no files in `design/<ID>/` may be **derived**. Figma screenshots always win when they exist.
- Build a derived screen only from existing `trosky_ui` components and tokens, copying layouts from the closest designed screens. **No new colours, fonts, sizes, shadows, radii or icons.** Flag anything truly new in the PR and the summary instead of making it up.
- Reference screens:
  - passenger forms, lists and settings: S-06, Search Results (P-03), Profile (Figma P11), Wallet (Figma P9);
  - status and result screens: the P-07 states (waiting, accepted, moved, not accepted);
  - code input: S-07;
  - driver screens: Figma D1–D9.
- For each derived screen: save golden PNGs of every state to `design/<ID>/derived/`, attach them to the PR, record the screen in `docs/design-decisions.md`, and mark it **Design: derived** in `docs/frontend-inventory.md`. The project owner approves them from the screenshots before the PR merges.
- Screens to derive later: S-09, P-13, P-18, P-19, P-20, P-22–P-25, D-01, D-03, D-06, D-12.

## Backend is the source of truth for data
- `../backend` is complete. Read `app/api/v1/`, `app/schemas/` and `app/core/exceptions.py` before building any data layer. Never invent endpoints or fields.
- Do not modify `../backend`. Record anything the UI needs that the backend lacks in `docs/backend-gaps.md`.
- Key contracts:
  - Errors arrive as `{"error": {code, message, details, request_id}}`.
  - Money is a Decimal serialized as a string. **Never `double`.**
  - Refresh tokens rotate, so refreshes must run single-flight.
  - The WebSocket takes a one-time `?ticket=` from `POST /auth/ws/ticket`, new for every connection. Never put the access token in a URL.
  - The seat hold is 600 s, driven by `expires_at`.
  - Only the `mtn_momo` and `wallet` payment channels are live.

## Staying in sync with the backend (run at the start of every session)
The backend is built by a different developer and changes over time. Before any task:
1. Run `git pull`. Read `docs/backend-sync.md` to get the last synced commit, then run `git log --oneline <last>..HEAD -- backend/` and read `backend/CHANGELOG.md` for new entries.
2. If anything under `backend/app/api` or `backend/app/schemas` changed, read the diff. Then:
   - Update the affected DTOs and repositories.
   - Update the status of each gap in `docs/frontend-inventory.md` and `docs/backend-requests.md` (❌ → ✅) when it lands.
   - Switch the matching mock repository to the live one. Keep the mock for tests.
3. If a backend change **breaks** a contract the frontend already uses (a renamed or removed field or endpoint), stop and report it before coding.
4. Write the new HEAD commit and a one-line summary into `docs/backend-sync.md`.
5. For endpoints that don't exist yet, build against the shapes in `docs/backend-requests.md` using mocks. Never block on the backend.

## Architecture
- Code is organized feature-first: `lib/<area>/<feature>/{data,domain,presentation}`.
- State uses Riverpod (codegen), routing uses go_router, models use freezed and json_serializable.
- Widgets only talk to providers. Only repositories touch the API.
- Every repository has a mock twin with realistic Ghanaian data. `--dart-define=API_MODE=mock|live` chooses between them.
- Every async screen has four states: loading (skeleton), empty, error (message + retry), and data.
- Every screen declares its status bar style with AnnotatedRegion: light icons on dark/green/navy backgrounds, dark icons on light backgrounds. Use `TroskySystemUi.lightIcons` or `TroskySystemUi.darkIcons` from `trosky_ui`, never imperative `SystemChrome` style calls. The app's default is dark icons.
- **Mobile app modes:** the app mode (`passenger` or `driver`, `AppModeController` in `trosky_auth`) is persisted. There is no role-chooser screen: the Welcome screen's "Sign up as a driver" link switches to driver (`docs/design-decisions.md`, decision 7). go_router has separate shells per mode. Guards check `/users/me.roles` against the mode. A driver stays gated behind onboarding and the approval screen until approved.

## Ghana and low-bandwidth rules
- Phone input accepts `024…`, `24…` and `+233…`.
- Tickets are stored locally so the QR **works offline**.
- MoMo payment shows an "approve on your phone" state and polls `/payments/{id}/sync`.
- Tracking uses the WebSocket with backoff and falls back to polling every 5–10 s.
- Bundle fonts; don't fetch them at runtime. Cache images. Keep requests minimal.
- SOS is reachable within 2 taps during a trip.

## Quality bar
- `flutter analyze` must report 0 issues.
- Tests: widget tests for every screen state, unit tests for notifiers and repositories, goldens for `trosky_ui` widgets.
- Semantics labels on interactive widgets, touch targets ≥ 48 dp, no overflow at 1.3× text scale.
- No secrets committed. Env comes from `--dart-define-from-file`.

## Workflow per screen batch
1. Look at the screenshots in `design/<ID>/` and list the components, states, navigation and endpoints (cite backend file paths).
2. Build new reusable widgets in `trosky_ui` first, then the screens.
3. Run analyze and test.
4. Update the inventory status and `backend-gaps.md`.
5. Report the files changed, any deviations from the design, gaps found, and questions.

## Working rules (project owner, 15 Nov 2026)
- **Mark ready and stop.** Every change goes: PR (Maher-007 as reviewer, for information only) → CI
  green → tested on the owner's phone → mark the PR ready for review and stop. The owner reviews and
  merges. Never push directly to main, and never disable branch protection.
- **Tester APKs** in `Desktop\TroSky staging APK\` are always built from main. A PR's test build gets a
  `-prNN` suffix and is deleted after the test, and the owner's phone always gets the main build back.
- **Record every phone test** with `adb shell screenrecord` into
  `Desktop\TroSky test videos\<date>-<what>.mp4`.

## Review workflow (required)

Three reviewer agents live in `TroSky/.claude/agents/`:
`security-reviewer`, `code-reviewer` and `release-reviewer`. They are
read-only and write no code; they return a JSON verdict and a list of
findings.

- **For any code change**, after `melos analyze` and `melos test` pass,
  call `security-reviewer` and `code-reviewer` on the diff
  (`git diff origin/main...HEAD`). If either returns `fail`, fix the code
  and call the same reviewer again. Both must return `pass` before the
  PR is opened.
- **Before marking a PR ready and merging it**, call `release-reviewer`.
  Only merge when it returns `pass`. The release reviewer confirms CI is
  green on the latest commit; never merge before it does.
- **Every report back to the owner** includes a short **Review** block at
  the top, in this shape:

  > Review — security: pass (0), code: pass (2 warn), release: pass (0)

  Attach the full reviewer output (the JSON and the paragraphs it wrote)
  when any reviewer returns `fail`, or when a `warn` was overridden.
- **Never disable or skip a reviewer.** If a `fail` finding looks like a
  false positive, quote the finding, explain why, and ask the owner
  before overriding. Keep the override in the PR body.
- Docs-only PRs still run `release-reviewer` before merging, but only
  `code-reviewer` on the diff (no `security-reviewer`) since there is no
  code to secure.

## Production bar (Nov 2026)

TroSky is built for millions of users. Every change meets this bar before PR goes ready:

- Analytics: every user-visible action emits a named event through the existing telemetry provider. Event name + payload keys listed in the PR.
- Accessibility: semantics labels on every interactive widget; 48dp minimum tap target; text contrast meets WCAG AA; respects MediaQuery.disableAnimations.
- Localization: zero hardcoded user-visible strings in Dart. All copy via app_en.arb (future locales: tw, ha, fr).
- States: every network-touching widget renders loading / empty / offline / error states explicitly. No bare spinners that can hang forever.
- Performance: 60 fps on a Pixel 4a (low-end reference). First usable frame of any new screen under 800 ms on that device. Memory ceiling per screen documented in design-decisions.md.
- Resilience: every network call uses retry-with-backoff and honours server rate-limit headers (429, Retry-After).
- Observability: breadcrumbs around risky paths for crash reporting (Sentry/Crashlytics hook).
- Rollout: anything risky ships behind a feature flag with a documented kill-switch (via Remote Config or env flag; name it in the PR).
- Privacy: no PII (phone numbers, names, location coordinates) in logs, telemetry, or crash breadcrumbs. Hash or drop before emit.

## Env parsing (Nov 2026)

Env parsers fail loud on missing or unrecognised required flags for
EVERY DeployEnv. Never silently default. Any required flag that is
missing, empty, or unrecognised throws `StateError` (or
`ArgumentError`) at parse time with the flag name + expected values.

Required for every deploy: `DEPLOY_ENV`, `API_MODE` (`live` | `mock`),
`API_BASE_URL` (http(s) with an authority), `WS_BASE_URL` (ws(s) with
an authority), `HELP_CENTRE_URL`. `DEPLOY_ENV=prod` additionally
requires https/wss schemes, a non-placeholder host, `API_MODE=live`,
and `TESTER_MENU` off.

Every release build (`--release`/APK/IPA, every deploy) requires each
flag — the strict parser throws on the first missing one, so a PR #93
style silent fallback to mock can never ship. In debug and test (the
`flutter run` dev loop, `flutter test`) a missing `DEPLOY_ENV` falls
back to a safe dev config so tests don't need per-file overrides. A
typo or partial define in debug still goes through the strict parser
and still throws. Added in step 21/A2 after PR #93 (silent fallback
to mock on staging). See PR #101 (C4) for the prod-specific rules
this builds on.
