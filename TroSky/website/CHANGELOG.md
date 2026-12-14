# Changelog

Notable changes to the TroSky public website, newest last. The site as first built (every page,
the copy check, the Playwright suite) is described in the README.

## 2026-12-14 - In the repository, ready for Render

- **The website moved into the repository** (`TroSky/website`). Until now it lived only on one
  PC, outside git. Its earlier, separate test backend stays out: the site talks only to the TroSky
  backend (`../backend/docs/website-api.md`).
- **Continuous integration:** `.github/workflows/website.yml` runs lint, the format check, the
  build (with the copy check), typecheck and the Playwright suite on every pull request that
  touches the site.
- **Render, ready but not deployed:** the website's own Blueprint, `TroSky/website/render.yaml`
  (one `trosky-web` service, free plan, built against the staging API), kept apart from the API's
  so it can go in another workspace or on a paid plan without eating the API's free hours. Nothing
  is created until someone connects it on Render; then its address goes into the API's
  `CORS_ALLOWED_ORIGINS` (root `render.yaml`). README, "Deploy (Render)".
- **Kept out of search results before launch:** unless `SITE_INDEXING=on`, every response carries
  `X-Robots-Tag: noindex, nofollow`.
- **README** describes running against the real backend (or staging), the four forms, the driver
  sign-up and fleet-owner pages, and the app's brand.

Earlier work, before the site was in git (2026-12-07 to 2026-12-13): the real backend's network
and enquiry API (backend PRs #134, #136, #138), the app's brand, the 112 emergency box on Safety,
the driver sign-up page `/drive/sign-up` with the vehicle question, and `/partners` renamed to
`/fleet-owners`.
