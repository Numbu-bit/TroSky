/**
 * Page copy. The facts come from "TroSky website: content and requirements"
 * (6 December 2026); the owner approved rewording it in professional English
 * (20 December 2026; the rules are in README.md, "Writing style"). Every figure
 * comes from lib/facts.ts. Change the wording if you must, never a fact, a
 * figure, a condition or a promise.
 */
import { facts, fig } from "@/lib/facts";

export type Item = { title: string; body: string };

export const home = {
  headline: "Book a seat, not a whole car.",
  subheadline: "Find a trotro, minibus or bus going your way. Book one seat and pay only for the distance you travel.",
  /** On the hero pictures. */
  newHere: { question: "New to TroSky?", action: "See how it works" },
  explore: {
    title: "What you can do with TroSky",
    items: {
      book: { title: "Book a seat", body: "Choose a vehicle going your way, then choose your seat." },
      share: { title: "Share the fare", body: "Every booking makes the next seat cheaper." },
      pay: { title: "Pay with your phone", body: "Use MTN Mobile Money or your TroSky Wallet." },
      follow: { title: "Follow your vehicle", body: "See it live on a map, before and during your trip." },
      others: {
        title: "Book for others",
        body: `Book up to ${fig.maxSeats} seats at once for family or friends.`,
      },
      family: { title: "Share your trip", body: "Send your family a link. They can follow your trip without the app." },
    } satisfies Record<string, Item>,
  },
  /** The eight steps of /how-it-works in six short ones; `id` is the step each links to. */
  steps: {
    title: "How to book a seat",
    items: {
      signUp: {
        id: "sign-up",
        title: "Sign up",
        body: "Create your account with your phone number and email address.",
      },
      search: { id: "search", title: "Search", body: "Enter where you are going. See departure times and fares." },
      seat: { id: "choose-your-seat", title: "Choose your seat", body: "Tap the seat you want on the seat map." },
      pay: {
        id: "pay",
        title: "Pay",
        body: "When the driver accepts, pay with MTN Mobile Money or your TroSky Wallet.",
      },
      board: { id: "board", title: "Board", body: "Show the QR ticket on your phone. The driver scans it." },
      travel: {
        id: "travel",
        title: "Travel",
        body: "Follow the vehicle live and rate the driver at the end.",
      },
    } satisfies Record<string, Item & { id: string }>,
    more: "See all eight steps",
    note: "The app screens show example trips and fares. Map data © OpenStreetMap contributors.",
  },
  different: {
    title: "How TroSky is different",
    body: "TroSky vehicles follow set routes and times between stops, like a trotro or a bus. You book one seat in a vehicle, so you pay a fraction of the cost of a private ride.",
    /** The side-by-side comparison on the home page; the FAQ "different" says the same. */
    rideHailing: "Ride-hailing apps send a car for you alone.",
    trosky:
      "TroSky vehicles follow set routes at set times, and you share them with other passengers. This makes each seat much cheaper.",
  },
  city: {
    title: "Is TroSky in your city?",
    body: `TroSky operates in ${facts.country} only. See where, or tell us which city should be next.`,
    action: "See where we operate",
    suggest: "Suggest your city",
  },
  earn: {
    title: "Earn with TroSky",
    drive: {
      title: "Drive with TroSky",
      body: `Passengers pay before they board, and you keep ${fig.driverShare} of every fare.`,
    },
    own: {
      title: "Register your vehicles",
      body: "Own one vehicle or a whole fleet? TroSky helps you to fill seats on every trip.",
    },
  },
  safety: {
    title: "Safety on every trip",
    intro: "The TroSky team checks every driver and vehicle before they carry passengers.",
  },
  getTheApp: "Search, book, pay and follow your trip, all in one app.",
};

/** The eight passenger steps, from sign-up to a seat. */
export const passengerSteps: (Item & { id: string })[] = [
  {
    id: "sign-up",
    title: "Sign up",
    body: `Enter your phone number, name, email address and a password. TroSky emails you a ${fig.codeDigits} code to confirm your account. You must be in ${facts.country}.`,
  },
  {
    id: "search",
    title: "Search",
    body: "Enter your starting point, your destination and when you would like to travel.",
  },
  {
    id: "choose-a-trip",
    title: "Choose a trip",
    body: "See the vehicles travelling in your direction, their departure times and the fare for your distance.",
  },
  {
    id: "choose-your-seat",
    title: "Choose your seat",
    body: `Tap a seat on the vehicle’s seat map. You can book up to ${fig.maxSeats} seats at once for family or friends.`,
  },
  {
    id: "driver-confirms",
    title: "The driver confirms",
    body: `The driver accepts your booking, usually within ${fig.driverAccept}. If the driver does not accept, TroSky offers you another vehicle travelling in the same direction.`,
  },
  {
    id: "pay",
    title: "Pay",
    body: `Pay with MTN Mobile Money or your TroSky Wallet. Your seat is held for up to ${fig.seatHold} while you pay.`,
  },
  { id: "board", title: "Board", body: "Show the QR ticket on your phone. The driver scans it as you board." },
  {
    id: "travel",
    title: "Travel",
    body: "Track the vehicle live, share your trip and rate the driver at the end. The app also shows onward trips from the stop where you get off.",
  },
];

export const fares = {
  howFaresWork: [
    {
      title: "You pay for the distance you travel",
      body: "If you travel half of the route, you pay for half of it, not for the whole trip.",
    },
    {
      title: "Sharing reduces the fare",
      body: "Everyone on board shares the cost of the trip according to distance. The more seats that are already booked, the lower the fare you are quoted.",
    },
    {
      title: "Never more than travelling alone",
      body: "Your fare is never higher than the price for one person travelling alone on that part of the route.",
    },
    {
      title: "Your fare is confirmed when you book",
      body: "The fare you see when you book is the fare you pay. The fare will not increase after you book.",
    },
    {
      title: "A small booking fee",
      body: `TroSky adds a booking fee of ${fig.bookingFee} per seat. The app shows it before you pay.`,
    },
  ] satisfies Item[],
  savings: "The app also shows how much you saved compared with travelling alone.",
  howToPay: [
    { title: "MTN Mobile Money", body: "Approve the payment on your phone." },
    { title: "TroSky Wallet", body: "Top up your wallet, then pay for trips with one tap." },
  ] satisfies Item[],
  seatHold: `Your seat is held for up to ${fig.seatHold} while you pay. If the payment is not completed in that time, the seat is released.`,
  refunds: [
    {
      title: "Before the trip starts",
      body: "You can cancel in the app, and you qualify for a refund immediately.",
    },
    {
      title: "After the trip starts",
      body: "You can still request a refund. The TroSky team reviews each request.",
    },
    {
      title: "How refunds are paid",
      body: "The TroSky team approves each refund. The money is returned to the account you paid from: your MTN Mobile Money number or your TroSky Wallet.",
    },
  ] satisfies Item[],
};

const reportProblem: Item = {
  title: "Report a problem",
  body: "Report an incident from the trip screen, and add a photo if you can.",
};

/** Safety features in trip order (the content doc's list, grouped as the brief asks). */
export const safety = {
  /** Approved by TroSky 2026-12-09. 112 is Ghana's national emergency number. */
  emergency: {
    title: "In an emergency",
    number: "112",
    before: "If you are in danger, call",
    after: "first. Then report what happened in the TroSky app.",
  },
  before: [
    {
      title: "Checked drivers",
      body: "Before a driver carries passengers, the TroSky team checks the driver’s licence, profile photo and police report.",
    },
    {
      title: "Checked vehicles",
      body: "The TroSky team also checks each vehicle’s insurance, registration and roadworthiness certificate.",
    },
    { title: "Emergency contacts", body: "Save the details of the people to contact in an emergency." },
  ] satisfies Item[],
  during: [
    {
      title: "The right vehicle",
      body: "Your ticket is valid only on the vehicle you booked. The driver scans it as you board.",
    },
    { title: "Live tracking", body: "Follow the vehicle on a map before and during your trip." },
    {
      title: "Share your trip",
      body: "Send your family a link. They can follow your trip in a web browser without the app.",
    },
    {
      title: "SOS button",
      body: "Press the SOS button during a trip to alert the TroSky safety team immediately.",
    },
    reportProblem,
  ] satisfies Item[],
  after: [
    { title: "Ratings", body: "Rate each trip. Ratings help the TroSky team to identify problems early." },
    reportProblem,
  ],
  otherFeatures: [
    { title: "Saved places and routes", body: "Save your home, your workplace and the trips you take often." },
    { title: "Onward trips", body: "When you get off, the app shows the next vehicles leaving from that stop." },
    { title: "Trip history", body: "See all your trips, tickets and payments in one place." },
    {
      title: "Notifications you control",
      body: "Choose which updates you receive. Safety and account messages are always sent.",
    },
    { title: "Help in the app", body: "Make a complaint and send messages to the support team about it." },
  ] satisfies Item[],
};

export const drive = {
  headline: "Drive with TroSky. Fill more seats on every trip.",
  button: "Sign up to drive",
  // Shown while the app is not in the stores (no store links in site.ts).
  interest: {
    lead: "The TroSky app is not available in the app stores yet. Leave your details, and the TroSky team will call you when you can sign up.",
  },
  /** /drive/sign-up. */
  signUp: {
    headline: "Sign up to drive",
    leadLive: "Download the TroSky app and sign up for a work account.",
    next: [
      { title: "Leave your details", body: "Tell us where you drive and whether you have a vehicle." },
      {
        title: "The TroSky team calls you",
        body: "When you can sign up in the app, the TroSky team will call you on the number you provided.",
      },
      {
        title: "Sign up in the app",
        body: "Create a work account and upload your driver’s licence, photo, police report and vehicle documents.",
      },
      {
        title: "Receive approval",
        body: "The TroSky team checks your documents. You will see a “Verified” badge once they are approved.",
      },
    ] satisfies Item[],
    owners: "Do you own vehicles that you do not drive yourself?",
  },
  why: [
    {
      title: "Passengers book in advance",
      body: "You know who will board, and where, before you leave.",
    },
    {
      title: "Payment before boarding",
      body: "Every passenger pays in the app before boarding, so there is no cash to collect.",
    },
    {
      title: `Keep ${fig.driverShare} of every fare`,
      body: `You earn ${fig.driverShare} of the fare for each seat. The booking fee goes to TroSky.`,
    },
    { title: "See what each trip earned", body: "The app shows your earnings for each trip." },
    { title: "Withdraw to mobile money", body: "Withdraw your earnings to your MTN Mobile Money number." },
  ] satisfies Item[],
  needYou: ["A valid driver’s licence (number, expiry date and class)", "A clear profile photo", "A police report"],
  needVehicle: ["Valid insurance", "Vehicle registration", "A roadworthiness certificate"],
  vehicleTypes: `TroSky accepts ${fig.vehicleTypes}.`,
  steps: [
    {
      title: "Sign up for a work account",
      body: "Driver accounts are separate from passenger accounts. If you also travel as a passenger, use a different phone number and email address for that account.",
    },
    { title: "Upload your documents", body: "Use the app to send photos or PDFs of each document." },
    {
      title: "Receive approval",
      body: "The TroSky team checks your documents. You will see a “Verified” badge once they are approved.",
    },
    {
      title: "Accept trips",
      body: "TroSky or your fleet owner schedules trips. You accept or decline each trip in the app.",
    },
    {
      title: "Accept bookings",
      body: "Passengers book seats on your trip. You accept each booking, and then the passenger pays.",
    },
    {
      title: "Scan tickets",
      body: "Scan each passenger’s QR ticket as they board. The app uses your phone’s location to track the trip.",
    },
    {
      title: "Receive payment",
      body: `Your earnings increase as you complete trips. You can request a withdrawal of ${fig.minWithdrawal} or more. The TroSky team approves each withdrawal before it is paid.`,
    },
  ] satisfies Item[],
  documents: `The app reminds you before your insurance expires. If it expires, you have ${fig.insuranceGrace} to upload a renewal. After that, you cannot take trips until you renew your insurance.`,
};

export const partners = {
  headline: "Register your vehicles with TroSky.",
  body: "Whether you own one vehicle or a fleet, TroSky helps you to fill seats on every trip. Passengers book and pay in the app.",
  willBeAble: [
    "Add their vehicles and upload each vehicle’s documents",
    "Set each vehicle’s seat layout",
    "Assign their drivers to vehicles",
    "Follow their vehicles’ trips live",
    "See how each vehicle and driver is performing",
  ],
  oneAccount: "A fleet owner who also drives uses one account for both roles.",
};

export const whereWeRun = {
  note: `TroSky operates in ${facts.country} only. You must be in ${facts.country} to sign up and book.`,
  formTitle: "Would you like TroSky in your city?",
  /**
   * On route and city pages, in place of a price. Built from the fare rules in
   * the content doc; no figure until TroSky confirms one (docs/content-needed.md).
   */
  fareLine:
    "You pay for the distance you travel, and the fare decreases as more seats are booked. The app shows your exact price before you pay.",
};

/** /about. The owner's wording, approved 20 December 2026: change it only with their approval. */
export const about = {
  title: "About TroSky",
  lead: `TroSky is a digital platform that makes travelling by trotro, minibus or bus in ${facts.country} easier to plan, book and pay for.`,
  why: {
    title: "Why TroSky exists",
    intro:
      "The trotro is central to urban transport in Ghana. In Accra, more than half of motorised trips to work are made by trotro. People also depend on it to reach school, the market and the hospital, yet travelling by trotro still presents daily challenges.",
    source: "Source: World Bank, Connecting the Dots, 2021.",
    passengers: [
      {
        title: "Unpredictable waiting times",
        body: "Many vehicles leave only when they are full, so departure times are difficult to predict.",
      },
      {
        title: "Limited transport at busy times",
        body: "Finding a seat is hardest during rush hour and in bad weather.",
      },
      {
        title: "Cash payments",
        body: "Passengers often need to carry the exact fare, and disputes over change are common.",
      },
      {
        title: "Limited support",
        body: "It can be difficult to report an incident or to know whether a vehicle has been checked.",
      },
    ] satisfies Item[],
    drivers: [
      { title: "Cash handling", body: "Carrying large amounts of cash exposes drivers to the risk of theft." },
      { title: "Unclear earnings", body: "Without records, it is difficult to see what each trip has earned." },
      { title: "Limited feedback", body: "Drivers have few ways to build a reputation for good service." },
    ] satisfies Item[],
  },
  offers: {
    title: "What TroSky offers",
    items: [
      {
        title: "Passengers",
        body: "Choose a seat and see the fare before you travel, pay in the app and board with a QR ticket.",
      },
      {
        title: "Drivers",
        body: "Know which passengers have booked, avoid handling cash and view the earnings from each trip.",
      },
      {
        title: "Fleet owners",
        body: "Register your vehicles with the support of the TroSky team and fill more seats on every trip.",
      },
    ] satisfies Item[],
    /** One per item, in the same order. */
    links: [
      { label: "How it works", href: "/how-it-works" },
      { label: "Drive with TroSky", href: "/drive" },
      { label: "TroSky for fleet owners", href: "/fleet-owners" },
    ],
  },
  name: {
    title: "Our name",
    body: "TroSky combines “trotro”, Ghana’s iconic minibus, with “Sky”, which represents ambition, visibility and the potential of digital technology.",
  },
  mission: {
    title: "Mission and vision",
    items: [
      {
        title: "Our mission",
        body: "To make public transportation in Ghana predictable, safe, affordable and digitally accessible for everyone.",
      },
      {
        title: "Our vision",
        body: "To become Ghana’s leading intelligent mobility platform and eventually expand across West Africa.",
      },
    ] satisfies Item[],
  },
  values: {
    title: "Our values",
    items: [
      {
        title: "Safety first",
        body: "Every passenger deserves a secure journey. The TroSky team checks every driver and vehicle before they carry passengers.",
      },
      {
        title: "Transparency",
        body: "Clear information builds trust. Passengers see the full price before they pay.",
      },
      {
        title: "Inclusion",
        body: "Digital transport services should be available to all Ghanaians, regardless of income.",
      },
      { title: "Innovation", body: "Technology should serve people, not the other way around." },
      {
        title: "Partnership",
        body: "We aim to work closely with drivers, transport unions and communities.",
      },
    ] satisfies Item[],
  },
  plan: {
    title: "Our plan",
    steps: [
      {
        title: "Launch in Accra",
        body: "TroSky will begin with a small number of routes, using approved drivers and vehicles.",
      },
      {
        title: "Learn and improve",
        body: "Feedback from passengers and drivers will guide improvements before more routes are added.",
      },
      {
        title: "Expand across Ghana",
        body: "Planned cities include Kumasi, Takoradi, Cape Coast and Tamale.",
      },
      {
        title: "Introduce new services",
        body: "Future plans include intercity travel, corporate transport and parcel delivery.",
      },
      {
        title: "Expand across West Africa",
        body: "In the long term, TroSky aims to serve other West African cities.",
      },
    ] satisfies Item[],
    note: "These plans may change as TroSky develops.",
  },
  workWithUs: {
    title: "Work with us",
    body: "TroSky welcomes enquiries from drivers, fleet owners, transport unions, station managers, employers and payment providers.",
    links: [
      { label: "Sign up to drive", href: "/drive/sign-up" },
      { label: "Sign up as a fleet owner", href: "/fleet-owners/sign-up" },
      { label: "Contact us", href: "/contact" },
    ],
  },
};
