# Design decisions 80 to 88: contrast, sizes and shared states (22 Dec 2026)

The continuation of `design-decisions.md` for the design and accessibility part of the 20 Dec audit,
kept in its own file because several changes landed that night.

## 80. Darker text and button colours
Not taken as the default. The owner decided on 22 Dec 2026 that today's colours stay in light mode
everywhere, and that the darker green and red belong to dark mode (decision 85).

## 81. Text people can read, buttons they can hit (audit 12, 22 Dec 2026)
The design is drawn on a 312 px wide screen and used 1:1 (decision 2), so its 9 to 11 px text is
small on a real phone. Sizes only; no new styles.

1. **Text one step up:** captions in 11 px become 12 px; labels, tags and the tab bar in 9 and
   10 px become 11 px. Headings, prices and body text of 12 px and more don't change. Seat
   numbers are 14 px (they were 11).
2. **48 px touch areas:** filter pills, favourite route chips, "Clear" on the seat panel, "Show
   all" on search results and the back buttons on the ticket and trip details keep their drawing
   and gain touch room (`TroskyTapArea`). Upcoming/Past and "Show vehicles that passed" are a few
   pixels taller.
3. **Text at twice the size** (Android's largest): the seat screen scrolls as a whole and puts the
   saving under the price; a trip row puts its price and status under the route; the Trips title
   and the earnings chart grow with their text. Up to 1.5 times the layouts are as before.
4. **Left as they are:** the numbers on map pins and seats (part of the drawing) and the
   OpenStreetMap credit on the maps, a 16 px link.
5. **Kill switch:** none; layout only.

## 82. One look for loading, empty and failed (audit 12, 22 Dec 2026)
Each screen drew its own: a spinner here, a grey line there, "Retry" as a link or a button. They
now share four pieces from `trosky_ui` (`state_view.dart`); use these for new screens.

| Piece | Where |
|---|---|
| `TroskyStateView` | a whole screen or tab: title, optional message, icon tile and one button |
| `TroskyStateBlock` | the same, inside a screen that already scrolls (Trips) |
| `TroskyInlineError` | one card or section that failed: the message and Retry on a row |
| `TroskyLoadingBlocks` | grey blocks in place of a page spinner, read out once as "Loading" |

1. **Moved over:** Trips, trip details, ticket, seats, wallet, favourites, notifications, devices,
   trusted contacts, Ghana Card, Profile and the driver cards. Spinners stay inside buttons and
   small controls, where something the person tapped is working.
2. **Retry is an outline button** on a full screen. Notifications now says what went wrong; it
   showed only the word Retry.
3. **Screen readers** hear the message when it appears.
4. **Icons** are ones we already had; trusted contacts uses the Profile person in the status tile.
5. **Not moved:** the fleet console's own rows and messages, which are being changed separately.
6. **Kill switch:** none; layout only.

## 83. No more stock Material look (audit 12, 22 Dec 2026)
About sixteen screens used Material's own bars, fields and dialogs. `TroskyTheme` now styles those
widgets once, so screens don't have to; every value is an existing token.

| Widget | Look |
|---|---|
| App bar | white, heading18Bold in ink, the design's back arrow, a hairline below, no tint on scroll |
| Text button | body14Bold in green, 48 px |
| Outlined button | `TroskyButton`'s outline: 1.5 px border, 14 px corners. No fill, as it is also used on the dark SOS screen |
| Text field | outlined, 12 px corners (some were underlined) |
| Dialog | white, 20 px corners, heading18Bold title, body14 text |
| Bottom sheet | white, 24 px top corners |
| Tabs | body14Bold in green with a green line |
| Message (snack bar) | ink with white text and an amber action |
| Floating button | green, 16 px corners (Favourites' stays navy) |

1. **Don't restyle these in a screen.** The repeated app bar and border settings are removed.
2. **Messages stay docked** at the bottom: a floating one covers "Reserve Seat".
3. **Icons are not changed.** About 60 Material icons remain beside our lucide ones, mostly in the
   profile menus. Swapping them means choosing new icons, which needs the owner (G80).
4. **Kill switch:** none; `TroskyTheme` only.

## 84. The app answers a touch (audit 12, 22 Dec 2026)
The design draws no pressed or loading motion, so cards and rows felt dead under the finger.

1. **Pressed:** cards, rows, pills and icon buttons dim to 70 % at once and fade back in 0.2 s
   (`TroskyPressable`, in place of a bare GestureDetector). Rows built on `InkWell` are shaded
   lightly when pressed, and on hover in the fleet console (hard to see on navy and green: a
   follow-up). Buttons keep their own pressed look.
2. **Skeletons** fade between full and half strength on the design's 2 s pulse. This replaces
   "no shimmer"; it is one opacity per block.
3. **Haptics:** a light tick for choosing a seat; a bump when the driver accepts, a payment goes
   through or a passenger is boarded; a stronger one when a scan or ticket is refused. New requests
   already vibrate the driver's phone.
4. **Reduce motion:** skeletons stay still and nothing fades.
5. **In tests,** `pumpAndSettle` never returns while a skeleton is showing. Pump a fixed time, or
   turn on reduce motion as `fleet_web/test/states_test.dart` does.
6. **Kill switch:** none; revert this change alone.

## 85. Dark mode, off until the owner turns it on (22 Dec 2026)
The design has no dark screens, so this is derived, approved by the owner, and ships switched off. Light mode is unchanged:
it keeps today's green, red and gold, and every golden screen matches pixel for pixel.

1. **Flag:** `--dart-define=DARK_MODE_ENABLED=true`. Off (the default), the app is always light and
   there is no setting. On, Profile has an Appearance row: Same as my phone (the default), Light or
   Dark. The choice is kept on the phone. Drivers get it too; the fleet console stays light.
   *Changed by decision 87: on in every build, and light until someone picks another look.*
2. **How it works:** the neutral tokens (`surface`, `background`, `border`, `textPrimary`,
   `textSecondary` and a few more) are getters with a light and a dark value.
   `TroskyAppearanceScope` switches them and redraws the app without losing the screen or what was
   typed. They can no longer be used inside `const`.
3. **Which token to use for text and icons**

| On | Use |
|---|---|
| a card or the screen | `textPrimary`, `textSecondary`, `textGreen`, `textGreenOnTint`, `textRed`, `textRedOnTint`, `textGold`, `textAmber`, `textSuccess`, `textBlue`, `textLink`, `iconNavy`, `iconSlate` |
| amber | `onAmber`, `onAmberNavy` |
| a navy or green header, a filled button | `white` and the `whiteA…` tokens |
| the white QR card | `textMuted`, `greenOnWhite` |
| the white box of the map credit | `textOnWhite` |
| a green header | `white`, `onGreenCaption`, `onGreenLabel` |

4. **Dark palette:** sosBackground behind, navy cards, white text.
   - **The darker green and red are the dark colours of buttons and headers** (the owner's choice):
     `buttonGreen` is greenDark, `buttonRed` and "Go Offline" are redDark, and `greenHeader` and
     `spendingSummary` go one step darker. White on them is 5.08:1 and 5.76:1.
   - **They can't be the text colours on navy:** greenDark is 3.03:1, redDark 2.67:1 and
     amberTextDeep 2.54:1 on a card, where small text needs 4.5:1. Text uses splashGreenBright
     (5.99:1), `redLight` (6.73:1) and amber (8.30:1).
   - All are existing tokens but `redLight` (#FF8A80). The owner approved it and the look as a
     whole on 22 Dec 2026 (G87). Decision 87 switched it on.
5. **Stays light on purpose:** the QR code's white card, so scanners read it. The map tiles also
   stay light, because our map source has no dark version (G88).
6. `packages/trosky_ui/test/appearance_test.dart` holds the dark text pairs at 4.5:1.

## 86. Ready for Twi, Ga and Ewe, with only English on (22 Dec 2026)
1. **Only English is in the build.** Nothing changes for people using the app.
2. **Drafts** are in `apps/mobile/l10n_drafts/`, outside the build. About 30 common Twi words are
   there, written by a machine and marked `needs-native-speaker-check`; Ga and Ewe are empty, as a
   made-up word in a safety app is worse than an English one.
3. **Translators** work in one sheet of every line with what it is for (`tool/l10n_sheet.dart`). A
   line that loses a `{placeholder}` is refused on the way back.
4. **Switching one on** is moving its file to `lib/l10n` and running `flutter gen-l10n`; the
   Language screen turns into a picker by itself. Lines not translated show in English, as do
   Flutter's own dates and dialog buttons, which exist in none of the three.
5. **Still English only:** the two small labels inside the onboarding drawings, Android's name for
   the booking alert channel, and messages the server writes (G89).

## 87. The Appearance setting is on (22 Dec 2026)
The owner asked for dark mode to be in the app for one bulk test.

1. **Profile has Appearance** for passengers and drivers: Light, Dark, Same as my phone.
2. **Light until someone picks another**, also on a phone set to dark, because the owner chose
   today's colours as the default. This replaces "Same as my phone" as the default in decision 85.
3. **Kill switch:** `--dart-define=DARK_MODE_ENABLED=false` takes the row out and keeps the app light.
4. **Boxes that stay white in the dark look** (the driver's boarding code, the logo card on the
   splash, the ticket's code) use fixed colours inside, so their text and loading blocks still read.
   The ticket's code gets a wider white edge there, for scanners.
5. **Pictures** of 13 dark screens are in `design/dark/derived/`. Each opens in light and is switched
   while it shows, as from Profile.
6. **The ticket's navy header** now fills the screen's width in both looks; it was only as wide as
   its text.

## 88. French, second after English (22 Dec 2026)
The owner asked for French right after English, then Twi, Ga and Ewe, all in one bulk test.

1. **English, then French**, in Profile > Language. It takes over at once and is remembered. A phone set
   to French opens in French; one in a language we lack opens in English.
2. **Written by a machine** and marked `needs-native-speaker-check`. The safety, payment and legal texts
   (237 lines) were reviewed for the owner on 22 Dec 2026 and corrected; the rest should still be checked
   by a French speaker before launch.
3. **Twi, Ga and Ewe are not in the list.** They have no real translations, and English under their
   names would mislead. They follow French once a native speaker has done them (decision 86).
4. **Dates** follow the app's language, also where a screen names none (`DateLanguageDelegate`).
5. **Amounts:** a comma typed in French is the decimal sign. It was dropped, so 10,50 became 1050
   (`amount_input.dart`). Amounts are shown the French way, 1 000,50 ₵ (`money_text.dart`), as ₵1,000
   could be read as one cedi. The amount fields and the API keep the point.
6. **Still English:** messages the server writes, the small labels in the onboarding drawings, Android's
   name for the booking alert channel, the map credit, and the columns of the driver's earnings file.
7. **Checked on screen:** 13 screens at 390 x 844, and 43 again after the corrections, none cut off. Four are kept as pictures in
   `design/fr/derived/`.
8. **The translators' sheet** has a French column too, until a French speaker has checked it. A space at
   the end of a line is put back if a cell loses it.
9. **The emergency text message** ("Send a text instead") is in English and French, as whoever gets it may
   not read French.
10. **Later:** the crash screen follows the phone's language, not the one picked in the app; "1h 30m" on
   Trip details; and the iOS project must list French before an iOS release.
11. **Seat screen, large text** (any language): Riders and Clear move to a line of their own, and the
    screen also scrolls on a phone both short and narrow for its text. French left the seats a letter's
    width there. Normal text is as drawn.
