# TroSky website

The public website for TroSky (no domain yet; contact
troskiconnectgh@gmail.com). TroSky lets a passenger book
**one seat** on a trotro, minibus or bus running a set route at a set time, and
pay a shared fare based on distance: "Book a seat, not a whole car." The site
explains that to passengers, drivers and fleet owners, lists the cities and
routes TroSky has published, and sends enquiries to the TroSky backend.

**Stack:** Next.js 16 (App Router) with React 19 and TypeScript, Tailwind CSS 4,
Radix UI's accordion (FAQ answers), Lucide icons, and Inter (text) and Plus
Jakarta Sans (headings), self-hosted through `next/font` (`src/app/fonts.ts`). No animation library: the
effects are CSS plus a few small components. API types are generated from the
backend's OpenAPI schema.

## Where the words and numbers come from

- **Copy:** `src/content/copy.ts`, `src/content/faqs.ts` and `src/content/policies.ts`. The facts come from
  "TroSky website: content and requirements"; the wording is the site's own,
  professional English approved by the owner on 20 December 2026 ("Writing
  style" below). Rewording is fine; a new or changed fact goes in the doc first.
- **Figures:** `src/lib/facts.ts` (booking fee, driver share, seat hold, limits).
  Pages render these values; they never type a number. Money is integer pesewas,
  shown as GH₵.
- **Gaps:** `docs/content-needed.md` lists everything TroSky still has to
  supply, with the marked placeholder the site shows meanwhile.

### Writing style

Everything a visitor can read (pages, menu, forms, messages, image descriptions,
page titles) follows these rules:

- British English as used in Ghana: licence, centre, travelling. Correct
  grammar, spelling and punctuation.
- Complete, short sentences in plain words: many visitors read on a phone.
  Headings, labels and buttons may be shorter.
- No contractions ("do not", never "don't"), slang, jargon or hype. "For
  example", never "e.g.".
- One term for one thing: "fleet owner" (not "vehicle owner"), "MTN Mobile
  Money" or "mobile money" (not "MoMo"), "driver’s licence", "trip", "the TroSky
  team". Passengers "travel" and "board"; TroSky "operates" in a city.
- Sentence case for headings, labels and buttons. A heading has no full stop,
  except the three headlines that are whole sentences (Home, Drive with TroSky,
  Fleet owners). Curly apostrophes and quotation marks. No comma before "and" in
  a simple list.
- On the home page, in the header and in the footer: shorter still. A heading of
  a few words, then one or two short sentences that speak to the reader ("Tap
  the seat you want on the seat map.").
- Errors start with "Please" and say what to do: "Please enter a valid email
  address."
- The facts, figures, conditions and promises stay exactly as TroSky gave them.

`e2e/content.spec.ts` ("writing style") fails on a contraction or an old term.

## Run it

```bash
cp .env.example .env.local        # point NEXT_PUBLIC_API_URL at the backend
npm ci
npm run dev                       # http://localhost:3000
```

The site talks to the TroSky backend in `../backend` (`make run` there, see its
README), which must have `http://localhost:3000` in its `CORS_ALLOWED_ORIGINS`
(the default). To use the shared staging server instead, set
`NEXT_PUBLIC_API_URL=https://trosky-api.onrender.com`: it already allows
`http://localhost:3000`, and its first answer after a quiet spell can take a
minute. Forms you send there land in the real staging inbox.

Nothing is published by default, so `/where-we-run` lists no city. Staff
publish cities and routes from the admin dashboard (Network, Website); the
contract is `../backend/docs/website-api.md`. After publishing, delete
`.next/cache/fetch-cache` before `npm run build`, or the build reuses the old
answers for up to five minutes.

| Command                      | What it does                                                                     |
| ---------------------------- | -------------------------------------------------------------------------------- |
| `npm run dev`                | Development server with hot reload                                               |
| `npm run build && npm start` | Production build (runs the copy check afterwards) and server                     |
| `npm run check`              | Type-check, lint and build (run before every merge)                              |
| `npm run e2e`                | Playwright: link crawl, copy and figure checks, axe, 360 px, no-JS, menus, forms |
| `npm run copy:check`         | Re-run the copy check on the last build                                          |
| `npm run api:types`          | Regenerate `src/lib/api/schema.d.ts` from the running backend                    |
| `npm run format`             | Prettier (`format:check` only checks)                                            |

If the build crashes with `SIGBUS`, delete `node_modules` and `.next` and run
`npm ci`: it means a corrupted install, not a code problem.

## What is built

| Page                        | Content                                                                                                                                 |
| --------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `/`                         | Photos, what you can do, how to book a seat, how TroSky differs from ride-hailing, your city, earning, safety, FAQ, get the app         |
| `/about`                    | Why we started TroSky, our name, mission and vision, what we stand for, our plan, work with us                                          |
| `/how-it-works`             | The eight passenger steps on the route line, beside three screens of the app                                                            |
| `/fares`                    | How fares work, how to pay, cancelling and refunds (no fixed fares, no refund time)                                                     |
| `/safety`                   | Before, during and after a trip; other things the app does                                                                              |
| `/where-we-run`             | Ghana only; published cities; "Would you like TroSky in your city?" form                                                                      |
| `/where-we-run/[city]`      | A published city's routes (ISR, 5 minutes)                                                                                              |
| `/routes/[slug]`            | A published route's stops on the route line, the fare rule, onward and connecting routes (ISR, 5 minutes)                               |
| `/drive`                    | Why drive, what you need, how it works, getting paid, documents, driver FAQ                                                             |
| `/drive/sign-up`            | Driver sign-up form while the app is not in the stores (asks whether they have a vehicle); what happens next                            |
| `/fleet-owners`             | What TroSky does for fleet owners; what they will be able to do (coming soon). `/partners` redirects here                               |
| `/fleet-owners/sign-up`     | Fleet-owner sign-up form                                                                                                                |
| `/faq`, `/help`, `/contact` | All FAQs; searchable help centre; general enquiry form                                                                                  |
| `/delete-account`           | How to delete an account in the app or by form, and what is kept (the address for Google Play's Data safety form)                       |
| `/community-guidelines`     | What TroSky expects of everyone, passengers and drivers                                                                                 |
| `/security`                 | How to report a security problem; `/.well-known/security.txt` points here                                                               |
| `/app`                      | Short link: each phone to its own store, once `site.ts` has the links; the "Get the app" section until then                             |
| `/app-config.json`          | Not a page: the app's forced update reads it. Keep its address and shape (`e2e/trust.spec.ts`)                                          |
| `sitemap.xml`, `robots.txt` | Static pages plus published cities and routes                                                                                           |

**Link previews.** Every page's metadata comes from `pageMeta()` in
`src/lib/meta.ts`: its title, description and canonical URL, and the same title
and description for WhatsApp, Facebook, LinkedIn and X, with one 1200 x 630
preview image, `public/brand/link-preview-2.png`. `npm run og:image` draws that
image from `scripts/opengraph-image/template.html` (the app's fonts, logo and
route line); apps keep a copy of a preview image for a long time, so give a
changed image a new file name.

**When the API is slow or down.** Pages wait 10 seconds for the API, then give
up (`READ_TIMEOUT_MS` in `src/lib/api/client.ts`). The cities list says it could
not be loaded; while the site runs, Next.js keeps serving the last good copy of
a city, route or "Where we operate" page instead, and a page with no good copy yet
shows the error page (`src/app/error.tsx`) with "Try again". A visitor who
follows a link to one of these pages sees its skeleton while it loads. No page
shows an error code or other technical details. A form that takes over 6 seconds
says it is still sending (a sleeping API takes about a minute to wake) and gives
up after 75 seconds with a message to try again.

Forms post to `/api/v1/enquiries` (`general`, `partner`, `city_request`,
`driver`) with a honeypot and a consent box; they need JavaScript and say so
when it is off. They land in the admin dashboard's Enquiries inbox; nobody is
emailed. Drivers still sign up and are verified in the app: the driver form only
collects people who want to drive until the app is in the stores (`appIsLive`
in `src/lib/site.ts`). It asks whether they have a vehicle and promises none:
TroSky has no vehicles of its own.

**Copy check:** `scripts/copy-rules.json` lists claims the site must never make
(naming a competitor, a car at your door, SMS sign-up codes, SOS texting your
contacts, a refund time, a fixed fare, an owner web portal). `npm run build`
fails if a built page contains one; the Playwright crawl checks every page,
including those rendered on request.

## Motion and interaction

With `prefers-reduced-motion` nothing below moves; the cursor spotlight is also
off on touch screens. Do not bring back fade-ins on scroll (pages looked blank
until scrolled) or buttons that follow the pointer: both were removed on
17 December 2026.

- **Page opening** (`PageHero.tsx`, `.rise` in `globals.css`): the label,
  heading, sentence, buttons and picture rise 16 px, 80 ms apart, 500 ms each.
  The heading only moves, so it can be read from the first frame; the others
  also fade in. CSS only, so it needs no JavaScript.
- **Home page video** (`StreetVideo.tsx`, `.street-video`): grows from 90% with
  rounded corners to full size as it scrolls into view, and shrinks to 95% as it
  scrolls away. One CSS scroll animation (`animation-timeline: view()`), from
  768 px wide; browsers without it show the video at full size.
- **App screens** (`AppTour.tsx`, on `/how-it-works`): one phone, three screens,
  changed with Previous, Next, the dots or the arrow keys, never by itself. The
  new screen fades in over the old one and settles from 102%. Each change is
  read out ("Screen 2 of 3: Choose a trip"). Without JavaScript the first screen
  shows and the controls are hidden.
- **Step cards** (`StepCards.tsx`, "How to book a seat" on the home page): six
  cards in a row that scrolls sideways, three in view on wide screens, two on
  tablets and one on phones. Previous and Next move a whole view; swiping,
  scrolling and tabbing to a card work too, and it never moves by itself. Each
  change is read out ("Steps 4 to 6 of 6"). Without JavaScript the cards wrap
  onto rows and the buttons are hidden.
- **Skeletons** (`PageLoading.tsx`, `PageSkeletons.tsx`, `ui/Skeleton.tsx`): when
  a link leads to `/where-we-run`, a city or a route and that page has not
  arrived after 200 ms, grey blocks in its layout take the place of the current
  page until it does. They pulse softly (1 s each way), are hidden from screen
  readers, which hear "Loading" once, and give way without a jump. The blocks
  get their size from sample text in the page's own type styles, and the name in
  the address ("accra"). Change one of these pages and change its skeleton too:
  `e2e/skeletons.spec.ts` compares their positions.
  **Do not add a `loading.tsx`:** Next.js then builds each page with the skeleton
  showing and the content hidden until JavaScript runs, so without JavaScript
  only the skeleton is left. A page opened directly comes whole, as before.
- **Cursor spotlight** on cards (`SpotlightGroup.tsx` + `.spotlight` in
  `globals.css`): a glow and an edge-light following the pointer in dark mode,
  a faint tint in light mode; one listener per grid.
- **Sticky nav** shrinks 80 to 64 px after 24 px of scroll and turns to frosted
  glass (blur 14 px, saturate 180%), with a solid fallback.
- **Hover feedback** on every interactive element, with matching focus rings.
  The ring is one style everywhere (`:focus-visible` in `globals.css`: 2 px
  brand green, 2 px out), form fields included; radio cards and vehicle-type
  pills show it on the whole card.
- **Header links** (`headerLinks` in `site.ts`): from 1280 px wide the header
  links to five pages directly. Narrower screens have them in the menu.
- **Menu** (`Navbar.tsx`, no menu library): one "Menu" button opens the site
  map. On desktop it is a panel with a tab per audience (Passengers, Drivers,
  Fleet owners, Help); arrow keys move between tabs, and Escape, a click outside or
  tabbing out closes it. On phones it is a side sheet with one section open at
  a time, built on a native modal `<dialog>`: focus stays inside, Escape or the
  backdrop closes it, focus returns to the button and the page behind does not
  scroll. Without JavaScript the button jumps to the footer's site map.
- **Smooth scrolling** for in-page links, landing below the sticky nav.
- **Back to top** after 600 px, with a gold scroll-progress ring; moves focus
  to the skip link.

## Design

The app's brand: its colours (emerald #0E9E6D, route green #0B7E57, navy
#12263B, gold #F4B333), Plus Jakarta Sans headings and the logo in
`public/brand/`. The site's
signature is the **route line**: stops as dots on one continuous line, like a
transit map. It carries the passenger and driver steps, every route card and
the route pages; the hero's seat map shows "book a seat". Filled buttons use
the darker route green so white text passes 4.5:1; #0E9E6D is kept for the
logo, icons and large text, and dark mode uses #12B87E for green text. Tokens
live in `src/app/globals.css`.

The home page, header and footer follow the layout of large ride apps' sites
(the owner's wish, 20 December 2026): a collage of pictures beside the headline,
tiles for what you can do, steps as picture cards, pictures beside short text,
and a footer that is dark in both themes, with four columns. Only the layout:
the words, pictures, colours and facts are TroSky's own. The footer's columns
are `footerMenu` in `site.ts`; a page added to the menu must go there too.
On desktop the footer is a rounded card, with TroSky and its contacts on the left
of a line and the columns on the right. The two sign-up pages are split screens
(`FormHero.tsx`): a photo with the heading on the left, the form on the right;
on smaller screens the photo is on top.
Pictures of the app are parts of real screens (`appDetails` in `pictures.ts`);
where one shows the map, the page says "Map data © OpenStreetMap contributors".

## Quality checks

Run `npm run check` and `npm run e2e` (with the backend running). The end-to-end
suite crawls every page from the home page and checks: every link returns 200
and no link is "#"; every anchor exists; one h1, a unique title, description
and canonical URL per page; Organization data everywhere, BreadcrumbList on
deep pages, FAQPage data identical to the visible answers; the sitemap matches
the crawl; every page's link preview (title, description, the 1200 x 630
image); no banned claim; the writing style; every figure matches `facts.ts`; axe WCAG 2.2 AA in
light and dark, including the open menus; at 320, 360, 375 and 768 px no
sideways scrolling, button text that fits on one line, and one left edge for
the logo, breadcrumbs and heading; a focus ring on every link, button and form
control reached with Tab; readable with JavaScript off; nothing covers a link
or button; the menus' keyboard and dismissal behaviour; the error page; the
four forms (API stubbed, so no rows are written), including a slow send; and
that `/partners` redirects to `/fleet-owners`. `motion.spec.ts` and
`skeletons.spec.ts` check the effects above, reduced motion and no JavaScript
included. For the city and route skeletons the second one starts a small slow
API on port 8000, so it skips those tests when a real API is running there. CI
runs all of it on every pull request that touches the site
(`.github/workflows/website.yml`), with no backend: the network pages then show
their empty states.

**Performance.** Run Lighthouse (mobile) against `npm run start`, on a machine
whose Lighthouse "benchmark index" is at least 1000. On a slower machine
Lighthouse warns that the CPU is too slow, and its scores understate the site.
What keeps the main thread light:

- The latin Inter file is preloaded, so text is laid out once, not again when
  the font arrives.
- No animation library, and no layout reads during hydration (Back to top
  measures only on scroll).
- next-themes runs without `disableTransitionOnChange`, which restyled the
  whole page twice on every load. The theme toggle turns transitions off
  itself, only when it is clicked.

## Deploy (Render)

`render.yaml` in this folder is the website's own Render Blueprint: one
`troskiconnectgh` web service (free plan for now), Node 22, `npm ci && npm run
build`, then `npm run start` on Render's `PORT`. It rebuilds on each merge to
`main` that touches this folder. On Render: New, Blueprint, this repository,
Blueprint path `TroSky/website/render.yaml`.

It is not in the API's Blueprint (the repository's root `render.yaml`) on
purpose: Render's 750 free instance hours a month are shared by every free
service in a workspace, and the staging API, kept awake from 06:00 to 23:00,
uses about 530 of them. A free website in the same workspace would have about
six hours a day, and when the hours run out Render stops every free service
there, the API included, until the next month. So connect it in another
workspace, or give it a paid plan (`plan:` here).

Its environment:

- `NEXT_PUBLIC_API_URL`: the staging API, `https://trosky-api.onrender.com`.
  Read at build time (it is also in the Content-Security-Policy), so change it
  and redeploy.
- `NEXT_PUBLIC_SITE_URL`: the site's own address, for canonical links, link
  previews, structured data and the sitemap. `https://troskiconnectgh.onrender.com`
  until TroSky has a domain of its own. Read at build time: a production build
  stops with an error if it is missing.
- `SITE_INDEXING`: off, so search engines are asked not to index the
  pre-launch site (`X-Robots-Tag: noindex`). Set `on` at the public launch.

Not deployed yet. The API's `CORS_ALLOWED_ORIGINS` (the root `render.yaml`)
already allows `https://troskiconnectgh.onrender.com` (the owner's decision,
18 Dec 2026), so the forms work as soon as the site is live. The API sets no
cookies, so trusting the address before TroSky holds it exposes nothing. If
Render gives the service another address (the name was taken by then), change
it there, in `NEXT_PUBLIC_SITE_URL` and in the app's links
(`Env.defaultHelpCentreUrl`, `about_screen.dart`) in the same change.
A free service sleeps after about 15 idle minutes; the next visit then waits
about a minute. Upgrade before the public launch.

## Security

See `docs/security.md`.
