# Design decisions 80 to 84: contrast, sizes and shared states (22 Dec 2026)

The continuation of `design-decisions.md` for the design and accessibility part of the 20 Dec audit,
kept in its own file because several changes landed that night.

## 80. Darker text and button colours
In its own change, waiting for the owner.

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
