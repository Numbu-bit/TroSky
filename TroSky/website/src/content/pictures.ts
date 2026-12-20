import type { StaticImageData } from "next/image";
import seatScreen from "@/assets/app/choose-your-seat.webp";
import homeScreen from "@/assets/app/home-with-sos.webp";
import resultsScreen from "@/assets/app/search-results.webp";
import accraFromTheAir from "@/assets/photos/accra-from-the-air.webp";
import interchange from "@/assets/photos/accra-interchange-from-above.webp";
import blueCoach from "@/assets/photos/blue-coach.webp";
import driverFromBehind from "@/assets/photos/bus-driver-from-behind.webp";
import driverHand from "@/assets/photos/driver-hand-on-a-bus-wheel.webp";
import coaches from "@/assets/photos/three-new-coaches.webp";
import whiteCoach from "@/assets/photos/white-coach.webp";
import whiteMinibus from "@/assets/photos/white-minibus.webp";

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
    alt: "The TroSky app’s Choose Your Seat screen, showing a minibus seat map with available seats in green and seat B2 selected.",
    source: "TroSky app, staging (design/P-05/built-seats-live.png)",
  },
  searchResults: {
    src: resultsScreen,
    alt: "TroSky search results for Accra Legon to Accra Circle, showing two minibuses with their departure times, estimated arrival times, available seats and fares.",
    source: "TroSky app, staging (design/P-03/built-results-live.png)",
  },
  homeWithSos: {
    src: homeScreen,
    alt: "The TroSky app’s home screen, showing a search box, a live map of Accra with a vehicle on it and the red SOS button.",
    source: "TroSky app, staging (design/P-01/built-home-live.png)",
  },
} satisfies Record<string, Picture>;

/** The screens beside the eight steps on /how-it-works, each named after its step. */
export const appTour: { title: string; picture: Picture }[] = [
  { title: "Search", picture: appScreens.homeWithSos },
  { title: "Choose a trip", picture: appScreens.searchResults },
  { title: "Choose your seat", picture: appScreens.chooseSeat },
];

/**
 * PLACEHOLDER photos (docs/content-needed.md, section 6): real photographs,
 * free to use under the Pexels licence, until TroSky has its own. The owner
 * asked for newer vehicles (18 Dec 2026): modern minibuses and coaches. People:
 * drivers may appear, but never with a recognisable face as the subject (seen
 * from behind, or only their hands), so nobody can be taken for a real TroSky
 * driver or rider and no stranger seems to endorse TroSky; no private cars.
 * Number plates are blurred in the files here.
 */
export const photos = {
  driverHand: {
    src: driverHand,
    alt: "A bus driver’s hand on the steering wheel of a modern bus, beside the dashboard.",
    source: "Nimit N, Pexels licence: https://www.pexels.com/photo/40350223/",
  },
  driverFromBehind: {
    src: driverFromBehind,
    alt: "A bus driver in a work shirt at the wheel, seen from behind, on a rainy day.",
    source: "Gonzalo 8a, Pexels licence: https://www.pexels.com/photo/34107472/",
  },
  coaches: {
    src: coaches,
    alt: "Three new coaches, two white and one blue, parked side by side.",
    source: "Safi Erneste, Pexels licence: https://www.pexels.com/photo/18029643/ (number plates blurred)",
  },
  blueCoach: {
    src: blueCoach,
    alt: "A new blue coach parked beside trees.",
    source: "Safi Erneste, Pexels licence: https://www.pexels.com/photo/18029611/ (number plate blurred)",
  },
  whiteCoach: {
    src: whiteCoach,
    alt: "A new white coach parked on a paved yard.",
    source: "Safi Erneste, Pexels licence: https://www.pexels.com/photo/18029614/ (number plate blurred)",
  },
  whiteMinibus: {
    src: whiteMinibus,
    alt: "A white minibus waiting at a drop-off point.",
    source: "Yazid N, Pexels licence: https://www.pexels.com/photo/39075475/ (cropped)",
  },
  interchange: {
    src: interchange,
    alt: "An aerial view of the flyovers at a road interchange in Kwabenya, Accra, with houses on the hills behind.",
    source: "Knobstudios Ghana, Pexels licence: https://www.pexels.com/photo/11601941/",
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
