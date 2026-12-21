import type { StaticImageData } from "next/image";
import seatScreen from "@/assets/app/choose-your-seat.webp";
import homeScreen from "@/assets/app/home-with-sos.webp";
import resultsScreen from "@/assets/app/search-results.webp";
import stepSeat from "@/assets/app/step-seat.webp";
import tileArriving from "@/assets/app/tile-arriving.webp";
import tileGroup from "@/assets/app/tile-group.webp";
import tilePay from "@/assets/app/tile-pay.webp";
import accraFromTheAir from "@/assets/photos/accra-from-the-air.webp";
import interchange from "@/assets/photos/accra-interchange-from-above.webp";
import blueCoach from "@/assets/photos/blue-coach.webp";
import driverFromBehind from "@/assets/photos/bus-driver-from-behind.webp";
import driverHand from "@/assets/photos/driver-hand-on-a-bus-wheel.webp";
import coaches from "@/assets/photos/three-new-coaches.webp";
import stepBoard from "@/assets/photos/step-board.webp";
import stepPay from "@/assets/photos/step-pay.webp";
import stepSearch from "@/assets/photos/step-search.webp";
import stepSeats from "@/assets/photos/step-seats.webp";
import stepSignUp from "@/assets/photos/step-sign-up.webp";
import stepTravel from "@/assets/photos/step-travel.webp";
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
 *
 * Shown as on an iPhone, at the owner's request (21 Dec 2026): the test phone's
 * own status bar is replaced by an iOS one with the same time, a strip of empty
 * space is cut to fit an iPhone's 19.5:9, and the home indicator is added. The
 * app itself is untouched. IPhone.tsx draws the phone around them.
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

/**
 * Close-ups for the home page: parts of the same kind of screens, cut out and
 * otherwise untouched.
 */
export const appDetails = {
  seatMap: {
    src: stepSeat,
    alt: "The seat map in the TroSky app, with one seat selected.",
    source: "TroSky app, staging (design/P-05/built-seats-live.png)",
  },
  arriving: { src: tileArriving, alt: "", source: "TroSky app, staging (design/P-03/built-results-live.png)" },
  twoSeats: { src: tileGroup, alt: "", source: "TroSky app, staging (design/P-05/built-seats-group-live.png)" },
  payMethods: { src: tilePay, alt: "", source: "TroSky app, staging (design/P-07/built-method-sheet-live.png)" },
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

/**
 * PLACEHOLDER photos for the six steps on the home page, under the same rules
 * and licence as the photos above. Where someone holds an iPhone, the picture on
 * its screen is a real screen of the TroSky app, prepared like the ones
 * in appScreens; the hands and the rest of the photo are unchanged. One screen
 * shows the map, so the page must credit OpenStreetMap in text
 * (home.steps.note). The passenger in "board" is seen from behind.
 */
export const stepPhotos = {
  signUp: {
    src: stepSignUp,
    alt: "Two hands holding an iPhone that shows the TroSky welcome screen, with a box for a Ghanaian phone number.",
    source: "Pexels licence: https://www.pexels.com/photo/8217486/ (cropped); screen: design/S-04/built-welcome.png",
  },
  search: {
    src: stepSearch,
    alt: "A hand holding an iPhone outdoors. The TroSky app shows a search from Accra Madina to Accra Circle.",
    source:
      "Pexels licence: https://www.pexels.com/photo/27487608/ (cropped); screen: design/P-02/built-search-live.png",
  },
  seats: {
    src: stepSeats,
    alt: "Rows of empty seats on both sides of the aisle in a modern bus.",
    source: "Pexels licence: https://www.pexels.com/photo/40244778/ (cropped and brightened)",
  },
  pay: {
    src: stepPay,
    alt: "A hand holding an iPhone. The TroSky app says that the driver accepted the booking and shows MTN Mobile Money as the way to pay.",
    source:
      "Pexels licence: https://www.pexels.com/photo/6373210/ (cropped); screen: design/P-07/built-pay-momo-live.png",
  },
  board: {
    src: stepBoard,
    alt: "A passenger in a white blouse and a patterned headscarf boarding a white minibus, seen from behind.",
    source: "Pexels licence: https://www.pexels.com/photo/37562259/ (Jos, Nigeria; cropped)",
  },
  travel: {
    src: stepTravel,
    alt: "A hand holding an iPhone in the evening. The TroSky app shows a map of Accra with a vehicle on it and the red SOS button.",
    source:
      "Pexels licence: https://www.pexels.com/photo/14629408/ (cropped, its own screen replaced); screen: design/P-01/built-home-live.png, map © OpenStreetMap contributors",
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
