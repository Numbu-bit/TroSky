import type { StaticImageData } from "next/image";
import seatScreen from "@/assets/app/choose-your-seat.webp";
import homeScreen from "@/assets/app/home-with-sos.webp";
import resultsScreen from "@/assets/app/search-results.webp";
import accraFromTheAir from "@/assets/photos/accra-from-the-air.webp";
import interchange from "@/assets/photos/accra-interchange-from-above.webp";
import windscreen from "@/assets/photos/accra-street-through-a-trotro-windscreen.webp";
import morningBus from "@/assets/photos/bus-in-the-morning.webp";
import handOnWheel from "@/assets/photos/hand-on-a-steering-wheel.webp";
import stationFromAbove from "@/assets/photos/trotro-station-from-above.webp";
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
  interchange: {
    src: interchange,
    alt: "Flyovers of a road interchange at Kwabenya, Accra, from the air, with houses on the hills behind.",
    source: "Knobstudios Ghana, Pexels licence: https://www.pexels.com/photo/11601941/",
  },
  handOnWheel: {
    src: handOnWheel,
    alt: "A driver's hand on a worn steering wheel.",
    source: "Vikesh zen, Pexels licence: https://www.pexels.com/photo/41117683/",
  },
  stationFromAbove: {
    src: stationFromAbove,
    alt: "Rows of trotros and buses waiting at a busy station in Accra, beside a flyover, from the air.",
    source:
      "LG Sekyere, Pexels licence: https://www.pexels.com/video/29742817/ (a still from the video, cropped; billboards blurred)",
  },
} satisfies Record<string, Picture>;

export type Video = {
  /** A file in public/, served from this site (the CSP allows no other source). */
  src: string;
  /** The first frame, shown before the video plays and instead of it when motion is reduced. */
  poster: StaticImageData;
  /** Where it came from, for docs/content-needed.md. Never shown as a claim. */
  source: string;
};

/**
 * PLACEHOLDER video (docs/content-needed.md, section 6), under the same rules
 * as the photos: ten silent seconds, 1280 x 512, H.264, 1.9 MB. Taken from so
 * high that no person or number plate can be made out.
 */
export const streetVideo = {
  src: "/media/accra-from-the-air.mp4",
  poster: accraFromTheAir,
  source:
    "LG Sekyere, Pexels licence: https://www.pexels.com/video/29742817/ (the first 10 seconds, cropped to 5:2, sound removed)",
} satisfies Video;
