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

## 2026-12-14 - Launch polish

- **Link previews:** every page, each city and route page included, has its own title and
  description for WhatsApp, Facebook, LinkedIn and X, and one 1200 x 630 preview image in the
  app's brand (`public/brand/link-preview.png`, drawn by `npm run og:image`). All page metadata
  now comes from `pageMeta()` in `src/lib/meta.ts`. Titles that said TroSky twice lost one
  ("Contact us | TroSky", "Routes in Accra | TroSky").
- **The build needs the site's address:** `next build` stops with a clear message when
  `NEXT_PUBLIC_SITE_URL` is missing or not a web address, instead of putting localhost in every
  canonical link, preview and the sitemap.
- **Focus ring on form fields:** text fields, the message box and the help search removed the
  outline and only turned the border green. They now show the site's ring like every other
  control. Radio cards and vehicle-type pills show one ring, 2 px out, on the whole card, and
  their circles and boxes no longer shrink when a label wraps.
- **Errors in plain words:** a new error page (`src/app/error.tsx`, and `global-error.tsx` for the
  frame itself) with "Try again" and a link home; no error codes or details. Pages wait at most
  10 seconds for the API. "Where we run" says when the list of cities could not be loaded rather
  than showing nothing, and a route page says when its connecting routes could not be loaded.
  While the site runs, a failed refresh keeps the last good copy of a page.
- **Forms when the API is slow:** after 6 seconds a note says the form is still sending; after
  75 seconds it stops and asks the visitor to try again. "Sending…" keeps its full colour, so
  it stays above 4.5:1 (it was 2.8:1).
- **Checked at 320, 360, 375 and 768 px**, light and dark, by keyboard only. New end-to-end tests
  keep it that way: link previews on every page, the four widths, focus rings, the error page
  and a slow send.

## 2026-12-17 - Real photos and app screens, calmer pages

- **Real pictures instead of drawn placeholders.** Home, How it works and Safety show screens of
  the real TroSky app in a phone: the seat map, search results, and the home screen with the SOS
  button. Drive, Help centre and Where we run show photos of Ghana's roads and trotros, and Fleet
  owners one more. The photos are free to use (Unsplash and Pexels licences) and stand in until
  TroSky has its own; sources and the plan are in `docs/content-needed.md`, section 6. Number
  plates, faces and billboards in them are blurred.
- **Accra from the air, and photos on the cards.** The home page has ten silent seconds of Accra
  from the air across its full width: it plays only when the reader's settings allow motion, only
  while on screen, and has a Pause button; otherwise its first frame shows and the file is never
  downloaded. The Passengers, Drivers and Fleet owners cards each have a photo, and the "Get the
  app" box shows three app screens in phones. Drive shows a driver's hand on the wheel, Fleet
  owners a station full of trotros from the air, and Where we run the Kwabenya interchange.
- **Content shows at once.** Sections no longer fade in as you scroll (pages were blank until
  you did), the hero no longer rises in on load, and buttons and cards no longer pull towards the
  pointer. Cards keep their grey panels, hover shadow, icon tiles and glow.
- **A sign-up page for each role, on a real photo.** The home page's Drivers and Fleet owners
  cards open "Sign up to drive" (`/drive/sign-up`) and the new "Sign up as a fleet owner"
  (`/fleet-owners/sign-up`). Each shows its form and heading on solid panels over a full-width
  photo, so the text keeps its contrast. The Fleet owners page now has a photo and a button to
  that form, and the menu lists both owners' pages.

## 2026-12-18 - TroSky's contact address

- **`troskiconnectgh@gmail.com` instead of trosky.africa** (team decision, 2026-12-17: TroSky has no domain
  yet). The FAQ "How do I contact TroSky?" no longer sends people to trosky.africa/help: it
  points to this site's help centre and the address `troskiconnectgh@gmail.com`. The README, `render.yaml`
  and `docs/content-needed.md` say the site runs at its Render address until TroSky buys a domain.
- **The Render service is `troskiconnectgh`** (was `trosky-web`), so the site's address until then
  is https://troskiconnectgh.onrender.com (`render.yaml`, `NEXT_PUBLIC_SITE_URL`). Not deployed yet.

## 2026-12-18 - Newer vehicles, and drivers in the photos

- **The photos show newer vehicles** (the owner found the old ones looked worn): new coaches on
  Fleet owners, its sign-up page and the Help centre; a clean white minibus on the home page's
  Passengers card. The trotro, windscreen, green bus, worn steering wheel and station-from-above
  photos are gone.
- **Drivers appear, faces not the focus:** a driver's hand on the wheel of a modern bus (Drive with
  TroSky, and the Drivers card) and a driver seen from behind (driver sign-up). No stranger's face
  is shown as a TroSky driver. Number plates are blurred; sources in `docs/content-needed.md`,
  section 6.

## 2026-12-19 - Four animations, and skeletons while a page loads

- **Pages open with a short rise.** The label, heading, sentence, buttons and picture rise 16 px one
  after another, 80 ms apart. The heading only moves: it can be read from the first frame.
- **The home page video grows into place** from 90% as it scrolls into view and shrinks to 95% as it
  scrolls away (from 768 px wide, in browsers with CSS scroll animations). The Pause button works
  throughout.
- **How it works shows three real app screens** beside the eight steps: Search, Pick a trip and
  Choose your seat, with Previous and Next buttons, dots and arrow keys. They never move by
  themselves, and screen readers hear which screen is showing.
- **Skeletons** for Where we run, the city pages and the route pages. When one of them takes more than
  200 ms to open from a link, grey blocks in the page's own layout show until it arrives, and screen
  readers hear "Loading". Not built with `loading.tsx`, which would have left only the skeleton for
  visitors without JavaScript; pages opened directly still arrive whole, with real 404s.
- With reduced motion nothing moves and the skeletons stay still. Fade-ins on scroll and buttons that
  follow the pointer stay gone; the README no longer describes them.
- **New end-to-end tests:** `e2e/motion.spec.ts` and `e2e/skeletons.spec.ts`.

## 2026-12-20 - Professional English on every page

- **All the website's text is now professional English** (the owner's decision): pages, questions and
  answers, menu, footer, forms and their messages, the 404 and error pages, image descriptions, page
  titles and search descriptions. Complete sentences, no contractions, British spelling, and one term
  for one thing: "fleet owner", "MTN Mobile Money" or "mobile money", "driver's licence", "trip". No
  fact, figure, condition or promise changed. The rules are in the README ("Writing style"), which no
  longer asks for the content document's exact words.
- **New names for some places:** "Where we run" is "Where we operate" (same address), "Getting paid" is
  "How you are paid", and the menu's "Owners" is "Fleet owners".
- **One correction:** "I own vehicles. How do I join TroSky?" sent owners to a form on the Fleet owners
  page; the form has had its own page since 17 December, so the answer now names that one.
- **The link preview picture** has the new sentence and a new file name (`link-preview-2.png`), so apps
  do not show an old copy.
- **A new end-to-end check** ("writing style") fails on a contraction or an old term on any page.

## 2026-12-20 - About TroSky

- **A new page, `/about`**, with the owner's wording: why TroSky exists, what it offers passengers,
  drivers and fleet owners, our name, our mission and vision, our values, our plan and how to work with
  us. It is in the menu and the footer (Help), in the sitemap, and the home page links to it from "How
  TroSky is different". The text is in `src/content/copy.ts` (`about`).
- **One statistic, with its source:** "more than half of motorised trips to work" in Accra, from the
  World Bank's Connecting the Dots (2021).
- The card, column and step sections take two cards or columns, a small note and links, for this page.

## 2026-12-20 - About TroSky: new wording

- **`/about` has new wording from the owner** (from the business proposal and brand document): why we
  started TroSky, our name, our mission and vision, what we stand for, our plan in four steps and how
  to work with us. It replaces the first version, with its "What TroSky offers" cards, its list of
  drivers' problems and its World Bank statistic.
- **The home page link** in "How TroSky is different" now says "Why we started TroSky".
- The page links to How it works and Safety. The card and column sections lose the two options that
  only the first version used.

## 2026-12-20 - New home page, header and footer

- **The home page has a new layout and shorter sentences**, after the owner's wish for a site in the
  style of the large ride apps. Only the layout follows them: the words, pictures, colours and facts
  are TroSky's own. In order: the headline beside a collage of photos and app screens; "What you can
  do with TroSky" (six tiles); "How to book a seat" (six steps as picture cards, with Previous and
  Next); the video of Accra; "How TroSky is different"; "Is TroSky in your city?"; "Earn with TroSky"
  for drivers and fleet owners; "Safety on every trip"; the questions; "Get the app".
- **What it replaces:** the three reasons (now in the tiles), the line of eight steps (all eight are
  still on How it works) and the three cards for passengers, drivers and fleet owners.
- **Close-ups of the real app** illustrate the tiles and steps, cut from screens captured on staging.
- **The header links to five pages** from 1280 px wide: How it works, Drive, Fleet owners, Safety and
  About. The menu is unchanged.
- **The footer is dark in both themes**, with a help centre link and four columns: Company, Travel,
  Earn, Safety and help. Store links, social accounts, the privacy policy and the terms still appear
  only once TroSky has them.
- **New end-to-end tests** for the step cards (buttons, keyboard, phones, no JavaScript), the header
  links and the footer's columns.

## 2026-12-20 - About TroSky: one word, matching buttons

- "You pay only for the distance you **travel**" (it said "ride"), the same word as the rest of the site.
- **The three "Work with us" buttons look the same**: "Sign up to drive" is no longer green.

## 2026-12-21 - "What you can do with TroSky" without pictures

- **The six cards on the home page have no pictures any more**, at the owner's request: each has a small
  icon in the style of the Safety section, its title, its sentence and "Details", on one plain card that
  links to the page explaining it. Phones still show two cards in a row, with the icon and the title.
  The three app close-ups only these cards used stay in `src/assets/app/` for now.

## 2026-12-21 - Photos for "How to book a seat", and the app on iPhones

- **The six step cards show photographs** instead of close-ups of the app: hands holding a phone with
  TroSky on it, rows of bus seats, and a passenger boarding a minibus. The icon sits on a square tile over
  the photo's corner: white with a dark icon in dark mode, navy with a white icon in light mode.
- **The app is shown on iPhones everywhere** (home, How it works, Safety, Get the app): a new `IPhone`
  frame with the metal edge, side buttons and Dynamic Island, and an iOS status bar in the screens.
  The app's own content in them is unchanged.
- The photos are placeholders under the Pexels licence, listed in `docs/content-needed.md`. That file also
  notes that the site now implies an iPhone version of the app, to settle before launch.

## 2026-12-21 - Split-screen sign-up pages and a footer with a site map

From four designs the owner chose; two of them suit this site.

- **"Sign up to drive" and "Sign up as a fleet owner" are split screens**: a photo with the heading on the
  left and the form on the right, in one card. On phones and tablets the photo is on top. What fleet
  owners will be able to do now has its own section under the form.
- **Every form has an icon in each one-line box** and a full-width Send button with an arrow.
- **The footer is a rounded dark card**: TroSky, one sentence about it and buttons for email and phone on
  the left, a line, and the four columns of pages on the right. The separate help centre link is gone (it
  is in the columns). Social accounts, the privacy policy and the terms still appear only once they exist.
- **Fixed: the forms' messages could be out of sight.** After Send, the "Thank you" message was above the
  top of the screen on every size, and so was a mistake in one of the first fields. The page now moves to
  the message, or to the first field to correct, and puts the focus there.
- **Not used:** "Continue with Google or Apple" (the website has no accounts; people sign in in the app) and
  the lighter footer with three columns (the same idea with less room for the site's pages).
- **New end-to-end tests** for the messages, the sign-up pages on a short laptop screen, and the footer's
  links beside the back-to-top button.

## 2026-12-22 - Account deletion, community guidelines and security reports (decision 75)

From the December audit (website, items 2, 3, 10, 11 and 12).

- **New page `/delete-account`**, which Google Play requires: the steps in the app, what is deleted, what is
  kept, and a form for people who no longer have the app. The team confirms each request before it deletes
  anything.
- **New page `/community-guidelines`**, linked from Safety.
- **New page `/security`** and `/.well-known/security.txt`, for people who find a security weakness.
- **`/app`** leads each phone to its own app store once the links exist, and to "Get the app" until then.
- **Every form says what happens to the details** and how to have them corrected or deleted.
- **Four new answers** in the FAQ: payment problems, lost items, someone else using your account, and
  deleting your account. Safety now says to compare the number plate before you board.
- **Search engines get TroSky's logo and contact details** (Organization data). `/routes` leads to Where we operate.
- **Security headers:** `Cross-Origin-Opener-Policy`, and `upgrade-insecure-requests` on https.
- **New end-to-end tests** (`e2e/trust.spec.ts`), including the shape of `app-config.json`, which the app's
  forced update reads.

## 2026-12-22 - What drivers need, and an earnings calculator (decision 76)

From the December audit (website, item 9).

- **The list of documents now matches what TroSky checks**: driver's licence and Ghana Card, front and back,
  and a profile photo. The police report is "if you have one", as in the app. The site said it was checked
  for every driver, on Safety as well, but a driver can be approved without it.
- **"Work out your earnings" on Drive with TroSky**: the driver enters their own average fare, seats, trips
  and days and sees their 80% share. The boxes start empty and there is no example amount, so the site
  promises nothing.

## 2026-12-22 - A light footer in the light theme, sign-up pages closer to the reference

- **The footer follows the theme.** In the light theme it is a light grey card with dark text and white
  buttons for email and phone, like the reference's light footer. The dark theme keeps the navy card.
- **On desktop the photo fills its half of the sign-up card** and stays in view while the visitor fills in
  the form. A label sits at its top ("TroSky for drivers", "TroSky for fleet owners") and the heading at its
  bottom, still in view on a short laptop screen.
- **The form side has a larger heading with one line under it**, and under the Send button "Or talk to the
  TroSky team" with Call us and Email us buttons (where a log-in screen has Google and Apple), then a link
  to the other sign-up page ("Do you drive? Sign up to drive").
- **Still not used:** "Remember me", "Forgot password" and the slide dots: the website has no accounts and
  no slideshow.

## 2026-12-23 - Drivers keep 75%

- **The driver share is 75%** of every fare (80% before), as the team decided: `/drive`, the home page, the
  questions and the earnings calculator all read it from `src/lib/facts.ts`.

## 2026-12-23 - No booking fee

- **Passengers pay the fare and nothing on top**, so the booking fee is gone from the fares page, the
  drivers' page, the calculator's note and the questions. Drivers still keep 75% of the fare.
