# Content TroSky still has to supply

The website never invents content. Every number comes from `src/lib/facts.ts`,
and every fact in the page copy (`src/content/copy.ts` and `src/content/faqs.ts`)
from "TroSky website: content and requirements". The owner approved rewording
the copy in professional English on 20 December 2026 (README.md, "Writing
style"). Where real
content is missing, the page leaves it out or shows a clearly marked
placeholder, and the gap is listed here.

Each placeholder in the HTML carries a `data-placeholder` attribute, so
`grep -rn data-placeholder src` finds every one.

Status: **Needed** = nothing on the site yet. **Placeholder** = a marked stand-in is shown.
**Decision** = TroSky has to decide before the site can say it.

## Answers from TroSky (2026-12-09)

| Question                     | Answer                                                                                                        | Still to do                                                                                                                                            |
| ---------------------------- | ------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Booking fee and driver share | No fee on top of the fare, 75% to the driver (backend settings, editable in the dashboard)                    | If the dashboard values change, change `facts.ts` too                                                                                                  |
| Support email and phone      | `troskiconnectgh@gmail.com`, `059 900 5939` (both temporary)                                                  | Replace when final ones exist                                                                                                                          |
| Brand (section 6)            | The app's brand wins: its colours, fonts and logo                                                             | Done 2026-12-09 (section 6); the designer's vector logo is still needed                                                                                |
| Prices on route pages (7)    | No prices at launch                                                                                           | None: keep `PUBLIC_FARES_ENABLED` off                                                                                                                  |
| Emergency number (9)         | Yes: 112 on the Safety page                                                                                   | Done                                                                                                                                                   |
| Partners "follow live" (9)   | Remove the claim                                                                                              | Done                                                                                                                                                   |
| Domain                       | None yet (team decision, 2026-12-17): not `trosky.africa`; the contact address is `troskiconnectgh@gmail.com` | The site runs at its Render address; buy a domain and point it here before a public launch                                                             |
| Hosting                      | Render, free plan for now (sleeps after about 15 idle minutes; first visit then takes about a minute)         | Connect `render.yaml` (this folder) on Render, in another workspace than the API (shared free hours) or on a paid plan; upgrade before a public launch |
| Refund time (2)              | No time for now                                                                                               | Add one once the team has measured real refunds                                                                                                        |
| Reply time (4)               | No promise yet                                                                                                | Name one person to check the dashboard's Enquiries inbox every day, then add a time                                                                    |
| Launch city (1)              | Accra only                                                                                                    | Choose Accra's routes; publish them from the dashboard after PRs #134 and #135 are merged                                                              |
| App store links (3)          | App not published yet                                                                                         | Send the links when it is                                                                                                                              |
| Privacy policy and terms (5) | Claude drafts them; a qualified person checks them before launch                                              | Needs the registered company name, address and Data Protection Commission registration number                                                          |
| Social accounts (8)          | None yet                                                                                                      | Send the links when they exist                                                                                                                         |

The real TroSky backend does not email anyone about website enquiries (there is
no `ENQUIRY_NOTIFICATION_EMAIL`). New enquiries appear live in the dashboard's
Enquiries inbox for staff with `complaints:manage`.

## 1. Launch cities and routes — Needed

| What                                              | Where it goes                                                      | What the site does until then                                                                                                     |
| ------------------------------------------------- | ------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------- |
| The cities TroSky launches in                     | `POST /api/v1/admin/cities`, then `PATCH` with `"published": true` | `/where-we-run` says "TroSky operates in Ghana only" and shows the "Would you like TroSky in your city?" form. No city is listed. |
| The routes in each city and their stops, in order | `POST /api/v1/admin/routes` with `city`, then `"published": true`  | No route pages. `/routes/[slug]` and `/where-we-run/[city]` exist only for published rows.                                        |
| Departure times                                   | not stored on the website side                                     | Route pages say departure times are shown in the app when you search for a trip.                                                  |

Pages update within five minutes of publishing. The steps are in
`backend/docs/website-api.md` ("Publishing").

The demo network (`backend/scripts/demo_network.py`) is example data for
development. It loads unpublished, the seed command refuses to run in staging
or production, and the API refuses to publish a `DEMO-` route in production.
`--publish-demo` publishes it on a developer's machine only.

The FAQ answer "Where can I use TroSky?" ends "Please see the list of
cities and routes on this website." Until a city is published, that list is empty; the page
says Ghana only and invites requests.

## 2. Refund time — Decision

| What                                                                   | Where it goes                                                                    | What the site does until then                                                                                                       |
| ---------------------------------------------------------------------- | -------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| How long a refund takes to reach MTN Mobile Money or the TroSky Wallet | `src/content/copy.ts` (`fares.refunds`) and the "How do I receive a refund?" FAQ | States that the TroSky team approves each refund and that the money is returned to the account you paid from. **No time is given.** |

The build fails if any page states a refund time (`scripts/copy-rules.json`,
rule `refund-time`). Remove that rule's pattern only once TroSky has agreed a time.

## 3. App store links — Placeholder

| What             | Where it goes                            | What the site does until then                                                                                                                                     |
| ---------------- | ---------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Google Play link | `site.playStoreUrl` in `src/lib/site.ts` | `data-placeholder="app-store-links"`: a dashed box reading "Download links for the TroSky app will be added here." in the "Get the app" section on every hub page |
| App Store link   | `site.appStoreUrl`                       | As above                                                                                                                                                          |

Every "Get the app" and "Sign up to drive" button scrolls to that section.
Once a link is set, the store buttons replace the placeholder automatically.

## 4. Support contact details — Needed

| What                                                                     | Where it goes                        | What the site does until then                                                                                                             |
| ------------------------------------------------------------------------ | ------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------- |
| Support email address                                                    | `site.supportEmail`                  | Done (2026-12-09): `troskiconnectgh@gmail.com`, shown on `/contact`                                                                       |
| Support phone number                                                     | `site.supportPhone`                  | Done (2026-12-09): `059 900 5939`, shown on `/contact` (temporary number)                                                                 |
| The inbox told about each website enquiry, and how fast the team replies | backend `ENQUIRY_NOTIFICATION_EMAIL` | Enquiries are stored for support staff (`/api/v1/admin/enquiries`); the form says "We will reply by phone or email." and promises no time |

In-app Help remains the route for complaints, as the content doc says.

## 5. Privacy policy and terms — Needed before launch

| What                | Where it goes               | What the site does until then |
| ------------------- | --------------------------- | ----------------------------- |
| Privacy policy page | new page, then `site.legal` | Footer shows no legal links   |
| Terms of use page   | new page, then `site.legal` | As above                      |

The partner, contact and city-request forms collect names, phone numbers and
emails with a consent checkbox. A published privacy policy should be in place
before those forms go live (Ghana's Data Protection Act, 2012, Act 843).

## 6. Logo files and photos — Placeholder

| What                                                              | Where it goes                                                                           | What the site does until then                                      |
| ----------------------------------------------------------------- | --------------------------------------------------------------------------------------- | ------------------------------------------------------------------ |
| Final logo files (SVG, light and dark)                            | `src/components/layout/Logo.tsx`, `public/brand/`                                       | The app's official logo, cut from its raster image (see below)     |
| TroSky's own photos (vehicles, drivers, passengers, with consent) | `src/assets/photos/`, listed in `photos` in `src/content/pictures.ts`                   | Licensed photos of Ghana's roads and trotros (below)               |
| App screens from the live app                                     | `src/assets/app/`, listed in `appScreens` and `appDetails` in `src/content/pictures.ts` | Real screens of the TroSky app, captured on staging with demo data |
| Social sharing image (Open Graph)                                 | `public/brand/link-preview-2.png` (`npm run og:image`)                                  | Brand image: logo, tagline and route line, no photo                |

Since 2026-12-09 the site uses the app's brand (TroSky's decision): the app's
colours (`trosky_ui` `TroskyColors`), Plus Jakarta Sans for headings and Inter
for text, and the app's official logo. That logo exists only as a raster image
(`TroSky/frontend/packages/trosky_ui/assets/logo/trosky_logo_bright.png`; the
SVGs next to it are not the brand logo, per the frontend's
`docs/design-decisions.md`). `public/brand/` holds it cut out of its white
background, without the tagline (which reads "Tiine" in the image):
`trosky-logo-light.webp`, `trosky-logo-dark.webp` (navy "Sky" turned white for
the dark theme), `icon.png` and `apple-icon.png` (the pin). Replace them when
the designer's vector files exist.

Photos must show real TroSky vehicles, drivers or passengers (with consent).
No stock photos of private cars: they would suggest ride-hailing.

**Until then (TroSky's decisions, 2026-12-16 and 2026-12-18):** real photos,
free to use under the Pexels licence (no credit needed; their sources are kept
in `src/content/pictures.ts`). Since 18 Dec they show newer vehicles (modern
minibuses and coaches) and drivers, but never a driver's face as the subject
(seen from behind, or only their hands): the licence forbids suggesting that
someone in a photo endorses TroSky, and nobody should be taken for a real
TroSky driver or rider. No private cars. Number plates (and, in the video's
still, billboards) are blurred in the site's copies. Each photo carries
`data-placeholder="photo"`, and the video `data-placeholder="video"`. Replace
each with TroSky's own when there is one (real drivers only with their
written consent):

| Page                                                       | Photo                                                                                                                                   | Source                                                            |
| ---------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------- |
| Home (video band)                                          | Ten silent seconds of Accra from the air, looping: a flyover and the stations beside it (`public/media/accra-from-the-air.mp4`, 1.9 MB) | LG Sekyere, Pexels: https://www.pexels.com/video/29742817/        |
| Home (top and Earn), Fleet owners                          | Three new coaches parked side by side (plates blurred)                                                                                  | Safi Erneste, Pexels: https://www.pexels.com/photo/18029643/      |
| Home (top), Drive with TroSky                              | A bus driver's hand on the wheel of a modern bus                                                                                        | Nimit N, Pexels: https://www.pexels.com/photo/40350223/           |
| Home (top), About TroSky                                   | A white minibus at a drop-off point (cropped)                                                                                           | Yazid N, Pexels: https://www.pexels.com/photo/39075475/           |
| Home (Earn), Driver sign-up                                | A bus driver at the wheel, seen from behind                                                                                             | Gonzalo 8a, Pexels: https://www.pexels.com/photo/34107472/        |
| Home (top), Fleet-owner sign-up                            | A new blue coach (plate blurred)                                                                                                        | Safi Erneste, Pexels: https://www.pexels.com/photo/18029611/      |
| Help centre                                                | A new white coach (plate blurred)                                                                                                       | Safi Erneste, Pexels: https://www.pexels.com/photo/18029614/      |
| Home (top and "Is TroSky in your city?"), Where we operate | A road interchange at Kwabenya, Accra, from the air                                                                                     | Knobstudios Ghana, Pexels: https://www.pexels.com/photo/11601941/ |
| Home (step 1, Sign up)                                     | Two hands holding an iPhone, with the app's welcome screen on it                                                                        | Pexels: https://www.pexels.com/photo/8217486/                     |
| Home (step 2, Search)                                      | A hand holding an iPhone outdoors, with the app's search screen on it                                                                   | Pexels: https://www.pexels.com/photo/27487608/                    |
| Home (step 3, Choose your seat)                            | Rows of empty seats in a modern bus (brightened)                                                                                        | Pexels: https://www.pexels.com/photo/40244778/                    |
| Home (step 4, Pay)                                         | A hand holding an iPhone, with the app's payment screen on it                                                                           | Pexels: https://www.pexels.com/photo/6373210/                     |
| Home (step 5, Board)                                       | A passenger boarding a white minibus in Jos, Nigeria, seen from behind                                                                  | Pexels: https://www.pexels.com/photo/37562259/                    |
| Home (step 6, Travel)                                      | A hand holding an iPhone, with the app's map on it                                                                                      | Pexels: https://www.pexels.com/photo/14629408/                    |

In the four step photos with an iPhone, the phone's own (blank or map) screen
is replaced by a real screen of the TroSky app; the hands and everything else
are as photographed. Replace them with photos taken in Ghana when there are
some, above all steps 3 and 5: neither shows a TroSky vehicle.

The video plays only when the reader's settings allow motion and data, only
while it is on screen, and has a Pause button; otherwise its first frame
shows as a still picture and the file is never downloaded.

Home, How it works and Safety show screens of the real app instead
(`design/*/built-*-live.png` in `TroSky/frontend`): the seat map, search
results, and the home screen with the SOS button. On the home page the three
also stand side by side in phones in the "Get the app" box, a close-up of the
seat map stands at the top, and the iPhones in the step photos show the
sign-up, search, payment and home screens ("The app screens show example trips
and fares. Map data © OpenStreetMap contributors."). They were captured on
staging with demo data ("Kwame Asante" is a test account); the fares in the
search results say so under the picture. Capture them again from the live
app before launch.

At the owner's request (21 Dec 2026) the site shows the app on iPhones. The
captures come from an Android test phone, so its status bar is replaced by an
iOS one with the same time, a strip of empty space is cut to fit an iPhone's
proportions, and the home indicator is added; the app itself is untouched
(`src/components/page/IPhone.tsx` draws the phone). **Before launch:** an iPhone
version of the app must be in the App Store, or these pictures must go back to Android:
visitors with an iPhone will look for it there.

## 7. Single-rider price on route pages — Decision

| What                                                                        | Where it goes                                                                     | What the site does until then                                                                                                                                                                                          |
| --------------------------------------------------------------------------- | --------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Whether route pages may show a price, and how it relates to the shared fare | backend setting `PUBLIC_FARES_ENABLED` (off) and `src/app/routes/[slug]/page.tsx` | Route and city pages say: "You pay for the distance you travel, and the fare decreases as more seats are booked. The app shows your exact price before you pay." No figure. The fare-bearing API endpoints answer 404. |

The backend holds a cumulative fare per stop on each route. Until TroSky
confirms how that relates to the shared fare, it is not sent to the site. If
TroSky confirms it, the figure will be labelled "the most you will pay for this
part of the route", never as the fare.

## 8. Social accounts — Needed

| What                           | Where it goes  | What the site does until then |
| ------------------------------ | -------------- | ----------------------------- |
| Official social media accounts | `site.socials` | Footer shows none             |

## 9. Copy to confirm

- **Partners page body vs the coming-soon list.** Settled 2026-12-09: "and
  you can follow your vehicles live" is removed from the body; live tracking
  stays in the coming-soon list.
- **Emergency number.** Settled 2026-12-09: the Safety page shows "In an
  emergency: If you are in danger, call 112 first. Then report what happened
  in the TroSky app." (`safety.emergency` in `copy.ts`).
- **Wording.** Settled 2026-12-20: the owner approved professional English on
  every page. The sentences quoted below are the new ones; points where the old
  sentence was unclear are listed at the end of this section.
- **Sentences written for the site** (built only from the doc's facts; please approve):
  - `/drive` lead: "Passengers book in advance and pay in the app, and you keep 75% of every fare."
  - `/drive`, How you are paid: "Fares depend on how far each passenger travels and how many seats are booked, so your earnings differ from trip to trip."
  - `/how-it-works` lead: "TroSky takes you from sign-up to your seat in eight steps."
  - `/fares` lead: "This page explains what you will pay, how to pay and how to receive a refund."
  - `/fares` illustration caption: "The more seats that are already booked, the lower the fare you are quoted."
  - `/fleet-owners`: "Until then, the TroSky team completes the set-up for each fleet owner directly." (from the doc's note to the site team)
  - Home, "How TroSky is different": the side-by-side comparison of ride-hailing and TroSky.
  - Form success messages, for example "The TroSky team will contact you to set up your vehicles."
  - Route pages: "Departure times for this route are shown in the app when you search for a trip." (from the doc's "Pick a trip" step)
  - City pages: "This page lists the TroSky routes in {city}, {region}."
- **Driver sign-up page `/drive/sign-up`** (added 2026-12-12, own page
  2026-12-13; please approve). The user chose: its own page; ask whether
  they have a vehicle but promise nothing (TroSky has no vehicles of its own;
  every vehicle is a fleet owner's); and a clear fleet-owner page. While there
  are no store links (`appIsLive` in `site.ts`) it shows the form, and the
  "Sign up to drive" buttons (on `/drive`, in the menu, on Contact) go there.
  It sends a `driver` enquiry to the team's inbox in the admin dashboard.
  Drivers still sign up and are verified in the app. Its words:
  - Lead: "The TroSky app is not available in the app stores yet. Leave your details, and the TroSky team will call you when you can sign up." (`drive.interest.lead`)
  - Fields: Full name, Phone number, Email address (optional), Where you drive ("Enter a town or area, for example Madina."), "Do you have a vehicle to drive?" (required: "Yes, I own a vehicle" / "Yes, I drive for a fleet owner" / "No, I do not have a vehicle yet"), Vehicle types you drive or can drive (optional), Additional information (optional).
  - What happens next: Leave your details ("Tell us where you drive and whether you have a vehicle.") / The TroSky team calls you ("When you can sign up in the app, the TroSky team will call you on the number you provided.") / Sign up in the app ("Create a work account and upload your driver’s licence, Ghana Card, photo and vehicle documents.") / Receive approval ("The TroSky team checks your documents. You will see a “Verified” badge once they are approved.") (`drive.signUp.next`)
  - Owner box: "Do you own vehicles that you do not drive yourself? Register them with TroSky as a fleet owner. The TroSky team completes the set-up for each fleet owner directly." with a "Sign up as a fleet owner" link; `/drive` has the same line under "What you need".
  - Consent: "I agree that the TroSky team may contact me about driving with TroSky."
  - After sending: "Thank you. The TroSky team will call you when you can sign up to drive."
  - Someone on the team has to call these people back: the backend does not email anyone about enquiries.
- **Fleet owners: `/partners` is now `/fleet-owners`** (2026-12-13; please
  approve the labels). Old links redirect (308). "Partner with us" became
  "Sign up as a fleet owner" (menu, home, Contact, Help) and "Vehicle owners"
  became "Fleet owners"; the page title is "Sign up as a fleet owner". The
  form, its words and the `partner` enquiry kind are unchanged. Real
  self-sign-up for owners needs the fleet-owner web app (`fleet_web`, the
  frontend teammate's, still a placeholder); until then the team sets owners
  up.
- **Home page in short sentences** (2026-12-20; please approve). The owner asked
  for wording and a layout in the style of large ride apps' sites. Every
  sentence restates a fact the site already had (`home` in `copy.ts`). Two that
  say it in fewer words: "Enter where you are going. See departure times and
  fares." and "When the driver accepts, pay with MTN Mobile Money or your TroSky
  Wallet."
- **Footer.** It has no place yet for things TroSky does not have: social
  accounts, store buttons, a privacy policy, terms, an accessibility statement,
  news or jobs pages. The first four appear by themselves once they are set in
  `site.ts`.
- **Points to confirm after the rewording (2026-12-20).** The old sentences
  could be read in more than one way; the new ones keep their meaning as it
  stood. Please confirm or correct:
  - Refunds: "You can cancel in the app, and you qualify for a refund
    immediately" stands beside "The TroSky team approves each refund". Can the
    team refuse a refund when the passenger cancels before the trip starts?
  - Fares: "Your fare is never higher than the price for one person travelling
    alone on that part of the route" (it said "the price for one person on that
    stretch").
  - Fleet owners: "The TroSky team completes the set-up for each fleet owner
    directly" (it said "sets owners up directly"): does the team create the
    account, add the vehicles, or both?
  - Insurance: "you cannot take trips until you renew your insurance" (it said
    "until you renew"): must the team approve the renewal first?
  - The site says "TroSky operates in Ghana only", in the present tense, before
    the launch.
- **About page `/about`** (added 2026-12-20, new wording the same day). Wording
  approved by the owner, taken from the business proposal and brand document
  (`about` in `copy.ts`); change it only with the owner's approval.
  - One word differs from the approved text: "You often do not know when the next
    vehicle leaves", not "don't" (the writing style allows no contractions).
  - "You pay only for the distance you travel" (it said "ride"): changed at the
    owner's request, 2026-12-20, to match the other pages.
  - Written for the site, please approve: the search description ("Learn why we
    started TroSky, what our name means, and our mission, vision, values and plan
    for shared transport in Ghana.") and the menu line ("Learn about our mission,
    our values and our plan.").
  - The first version quoted a statistic. The page has none now; if one comes
    back, it needs its source beside it.
  - "Our plan" names cities and services that are not decided elsewhere. Update
    it when the plan changes.

## 10. Account deletion, guidelines and security reports (22 December 2026) — Decision

These pages are live and say only what is true today. TroSky still has to decide or approve:

- **`/delete-account`** is the address for Google Play's Data safety form ("Delete account URL"). Google
  asks that people know what to expect, so agree **how soon the team handles a request** and **how long
  trip, payment and safety records are kept**, then add both to `deleteAccount` in
  `src/content/policies.ts`. Requests arrive in the Enquiries inbox as general enquiries that begin
  "ACCOUNT DELETION REQUEST" (G75). Someone has to confirm each one with the account's holder, only on the
  phone number or email address stored with the account, and act on it. The dashboard can't close or erase
  an account yet: it takes a change in the database, so name who does it before giving Google the address.
- **`/community-guidelines`**: written for the site from ordinary road-safety and respect rules. Please
  approve the rules and "When someone breaks these guidelines".
- **`/security`**: says TroSky has no reward programme and promises no reply time. Whether to promise
  not to take legal action against people who report in good faith is a decision for TroSky and its lawyer.
- **New answers** in the FAQ: payment problems, lost items, someone else using your account, deleting your account.
- **`/app`** is a short link for posters and QR codes. It opens the "Get the app" section until
  `site.playStoreUrl` or `site.appStoreUrl` is set, then leads each phone to its own store. Print it only
  once TroSky has its own domain.
- **Links that open the app** (`assetlinks.json`, `apple-app-site-association`) need the store signing
  key's fingerprint and the Apple team ID, so they wait for the store listings.

## 11. What drivers need (22 December 2026) — Decision

`/drive` lists what the backend requires before a driver can be approved (`REQUIRED_PAPERS` in
`backend/app/services/driver_papers.py`) and what the app asks for. TroSky still has to decide, and the
site says nothing about them until then:

- whether a **police report** is compulsory. The site said so until 22 December 2026, but a driver can be approved without one;
- the **minimum age** and years of driving experience;
- the **licence classes** accepted for each type of vehicle (the site says only that the class must cover the vehicle);
- the **oldest vehicle** accepted, and any rules about its condition.

If the driver's share changes, change `facts.driverSharePercent`: the calculator uses it.
