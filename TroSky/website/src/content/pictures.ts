import type { StaticImageData } from "next/image";
import seatScreen from "@/assets/app/choose-your-seat.webp";
import homeScreen from "@/assets/app/home-with-sos.webp";
import resultsScreen from "@/assets/app/search-results.webp";
import accraFromAbove from "@/assets/photos/accra-from-above.webp";
import windscreen from "@/assets/photos/accra-street-through-a-trotro-windscreen.webp";
import morningBus from "@/assets/photos/bus-in-the-morning.webp";
import trotroOnRoad from "@/assets/photos/trotro-on-an-accra-road.webp";

export type Picture = {
  src: StaticImageData;
  alt: string;
  /** Where it came from, for docs/content-needed.md. Never shown as a claim. */
  source: string;
};

/**
 * Screens of the real TroSky app, captured on the test phone against the
 * staging server (TroSky/frontend/design/*\/built-*-live.png). Demo data only:
 * "Kwame Asante" is a seeded test account.
 */
export const appScreens = {
  chooseSeat: {
    src: seatScreen,
    alt: "The TroSky app's Choose Your Seat screen: a minibus seat map with free seats in green and seat B2 selected.",
    source: "TroSky app, staging (design/P-05/built-seats-live.png)",
  },
  searchResults: {
    src: resultsScreen,
    alt: "TroSky search results for Accra Legon to Accra Circle: two minibuses with their departure times, arrival estimates, seats left and fares.",
    source: "TroSky app, staging (design/P-03/built-results-live.png)",
  },
  homeWithSos: {
    src: homeScreen,
    alt: "The TroSky app's home screen: a search box, a live map of Accra with a vehicle on it, and the red SOS button.",
    source: "TroSky app, staging (design/P-01/built-home-live.png)",
  },
} satisfies Record<string, Picture>;

/**
 * PLACEHOLDER photos (docs/content-needed.md, section 6): real photographs of
 * Ghana's roads and trotros, free to use under the Unsplash or Pexels
 * licence, until TroSky has its own. Chosen so that nobody in them can be
 * taken for a TroSky driver or rider: streets and vehicles, no posed people.
 * Number plates, faces in windows and on the street, a billboard's faces and
 * a police sign are blurred in the files here (17 Dec 2026), so no vehicle or
 * person can be identified and no partnership is suggested.
 */
export const photos = {
  windscreen: {
    src: windscreen,
    alt: "A busy Accra street seen through a minibus windscreen, past the driver and the steering wheel.",
    source: "Ato Aikins, Unsplash licence: https://unsplash.com/photos/69hPjGwapwg",
  },
  trotroOnRoad: {
    src: trotroOnRoad,
    alt: "A white trotro carrying passengers along a wide road in Ghana.",
    source: "Kwaku Griffin, Pexels licence: https://www.pexels.com/photo/14346809/",
  },
  morningBus: {
    src: morningBus,
    alt: "A green passenger bus on a quiet Ghanaian street in the morning sun.",
    source: "Melvin Ankrah, Unsplash licence: https://unsplash.com/photos/ORCbSOf_wtA",
  },
  accraFromAbove: {
    src: accraFromAbove,
    alt: "Houses, roads and trees of Sowutoum, a neighbourhood of Accra, from the air.",
    source: "cphaso, Pexels licence: https://www.pexels.com/photo/35175022/",
  },
} satisfies Record<string, Picture>;
