/**
 * Page copy, word for word from "TroSky website: content and requirements"
 * (6 December 2026). Every figure comes from lib/facts.ts. Edit only for
 * length, and never change a fact while doing so.
 */
import { facts, fig } from "@/lib/facts";

export type Item = { title: string; body: string };

export const home = {
  headline: "Book a seat, not a whole car.",
  subheadline: `TroSky is ${facts.country}’s shared transport app. Find a trotro, minibus or bus going your way, book one seat, and pay only for the distance you ride.`,
  reasons: [
    {
      title: "Pay less as the vehicle fills",
      body: "Riders share the trip’s cost, so every booking makes the next seat cheaper.",
    },
    { title: "A guaranteed seat", body: "You book and pay before you board, and your ticket is on your phone." },
    {
      title: "Know where your ride is",
      body: "Follow the vehicle live on a map, and share your trip with family.",
    },
  ] satisfies Item[],
  different: {
    title: "How TroSky is different",
    body: "TroSky vehicles follow set routes and times between stops, like a trotro or a bus. You book a seat in one, so you pay a fraction of what a private ride costs.",
  },
};

/** The eight passenger steps, from sign-up to a seat. */
export const passengerSteps: (Item & { id: string })[] = [
  {
    id: "sign-up",
    title: "Sign up",
    body: `Enter your phone number, name, email and a password. TroSky emails you a ${fig.codeDigits} code to confirm the account. You need to be in ${facts.country}.`,
  },
  { id: "search", title: "Search", body: "Enter where you are starting from, where you are going and when." },
  {
    id: "pick-a-trip",
    title: "Pick a trip",
    body: "See the vehicles going your way, their departure times and the fare for your distance.",
  },
  {
    id: "choose-your-seat",
    title: "Choose your seat",
    body: `Tap a seat on the vehicle’s seat map. You can book up to ${fig.maxSeats} seats at once for family or friends.`,
  },
  {
    id: "driver-confirms",
    title: "The driver confirms",
    body: `The driver accepts your booking, usually within ${fig.driverAccept}. If they don’t, TroSky offers you another vehicle going the same way.`,
  },
  {
    id: "pay",
    title: "Pay",
    body: `Pay with MTN Mobile Money or your TroSky Wallet. Your seat is held for up to ${fig.seatHold} while you pay.`,
  },
  { id: "board", title: "Board", body: "Show the QR ticket on your phone. The driver scans it as you get on." },
  {
    id: "ride",
    title: "Ride",
    body: "Track the vehicle live, share your trip, and rate the driver at the end. The app also shows onward trips from where you get off.",
  },
];

export const fares = {
  howFaresWork: [
    {
      title: "You pay for the distance you ride",
      body: "If you ride half the route, you pay for half of it, not the whole trip.",
    },
    {
      title: "Sharing makes it cheaper",
      body: "Everyone on board shares the cost of the trip by distance. The more seats already booked, the lower the fare you are quoted.",
    },
    {
      title: "Never more than riding alone",
      body: "Your fare is never higher than the price for one person on that stretch.",
    },
    {
      title: "Your price is locked when you book",
      body: "The fare you see when you book is the fare you pay. It won’t go up later.",
    },
    {
      title: "A small booking fee",
      body: `TroSky adds ${fig.bookingFee} per seat. The app shows it before you pay.`,
    },
  ] satisfies Item[],
  savings: "The app also shows how much you saved compared with riding alone.",
  howToPay: [
    { title: "MTN Mobile Money", body: "Approve the payment on your phone." },
    { title: "TroSky Wallet", body: "Top up your wallet, then pay for trips in one tap." },
  ] satisfies Item[],
  seatHold: `Your seat is held for up to ${fig.seatHold} while you pay. If payment doesn’t go through in that time, the seat is released.`,
  refunds: [
    { title: "Before the trip starts", body: "Cancel in the app. You qualify for a refund straight away." },
    { title: "After the trip starts", body: "You can still ask. The TroSky team looks at each case." },
    {
      title: "How refunds are paid",
      body: "The TroSky team approves each refund. The money goes back the way you paid: to your MoMo number or your TroSky Wallet.",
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
      body: "Before a driver takes a trip, the TroSky team checks their licence, profile photo and police report.",
    },
    {
      title: "Checked vehicles",
      body: "The team also checks each vehicle’s insurance, registration and roadworthiness certificate.",
    },
    { title: "Emergency contacts", body: "Save the people to contact if something goes wrong." },
  ] satisfies Item[],
  during: [
    {
      title: "The right vehicle",
      body: "Your ticket only works on the vehicle you booked. The driver scans it as you board.",
    },
    { title: "Live tracking", body: "Follow the vehicle on a map before and during your trip." },
    {
      title: "Share your trip",
      body: "Send family a link. They can follow your ride in a web browser without the app.",
    },
    { title: "SOS button", body: "Press it during a trip to alert the TroSky safety team at once." },
    reportProblem,
  ] satisfies Item[],
  after: [{ title: "Ratings", body: "Rate each trip. Ratings help the team spot problems early." }, reportProblem],
  otherFeatures: [
    { title: "Saved places and routes", body: "Save home, work and the trips you take often." },
    { title: "Onward trips", body: "When you get off, see the next vehicles leaving from that stop." },
    { title: "Trip history", body: "See every trip, ticket and payment in one place." },
    {
      title: "Notifications you control",
      body: "Choose which updates you get. Safety and account messages always come through.",
    },
    { title: "Help in the app", body: "Raise a complaint and message the support team about it." },
  ] satisfies Item[],
};

export const drive = {
  headline: "Drive with TroSky. Fill more seats on every trip.",
  button: "Sign up to drive",
  // Shown while the app is not in the stores (no store links in site.ts).
  interest: {
    lead: "The TroSky app isn’t in the stores yet. Leave your details and the TroSky team will call you when you can sign up.",
  },
  /** /drive/sign-up. */
  signUp: {
    headline: "Sign up to drive",
    leadLive: "Download the TroSky app and sign up for a work account.",
    next: [
      { title: "Leave your details", body: "Tell us where you drive and whether you have a vehicle." },
      { title: "The TroSky team calls you", body: "On the number you give, when you can sign up in the app." },
      {
        title: "Sign up in the app",
        body: "Create a work account and upload your licence, photo, police report and vehicle documents.",
      },
      {
        title: "Get approved",
        body: "The TroSky team checks your documents. You’ll see a “Verified” badge once they are approved.",
      },
    ] satisfies Item[],
    owners: "Own vehicles but don’t drive them?",
  },
  why: [
    {
      title: "Passengers book ahead",
      body: "You know who is getting on, and where, before you leave.",
    },
    {
      title: "Paid before boarding",
      body: "Every passenger has paid in the app before they board, so there’s no cash to collect.",
    },
    {
      title: `Keep ${fig.driverShare} of every fare`,
      body: `You earn ${fig.driverShare} of the fare for each seat. The booking fee goes to TroSky.`,
    },
    { title: "See what each trip earned", body: "The app shows your earnings trip by trip." },
    { title: "Cash out to MoMo", body: "Withdraw your earnings to your MTN Mobile Money number." },
  ] satisfies Item[],
  needYou: ["A valid driver’s licence (number, expiry date and class)", "A clear profile photo", "A police report"],
  needVehicle: ["Valid insurance", "Vehicle registration", "A roadworthiness certificate"],
  vehicleTypes: `TroSky takes ${fig.vehicleTypes}.`,
  steps: [
    {
      title: "Sign up for a work account",
      body: "Driver accounts are separate from passenger accounts. If you also ride as a passenger, use a different phone number and email for that account.",
    },
    { title: "Upload your documents", body: "Use the app to send photos or PDFs of each document." },
    {
      title: "Get approved",
      body: "The TroSky team checks your documents. You’ll see a “Verified” badge once they are approved.",
    },
    {
      title: "Accept trips",
      body: "TroSky or your vehicle owner schedules trips. You accept or decline each one in the app.",
    },
    {
      title: "Accept bookings",
      body: "Passengers book seats on your trip. You accept each booking, then the passenger pays.",
    },
    {
      title: "Scan tickets",
      body: "Scan each passenger’s QR ticket as they board. The app tracks the trip from your phone’s location.",
    },
    {
      title: "Get paid",
      body: `Your earnings build up as you complete trips. Ask to withdraw them, from ${fig.minWithdrawal}. The TroSky team approves each withdrawal before it is paid.`,
    },
  ] satisfies Item[],
  documents: `The app reminds you before your insurance expires. If it expires, you have ${fig.insuranceGrace} to upload a renewal. After that, you can’t take trips until you renew.`,
};

export const partners = {
  headline: "Put your vehicles on TroSky.",
  body: "Own one vehicle or a fleet? TroSky helps you fill seats on every trip. Passengers book and pay in the app.",
  willBeAble: [
    "Add their vehicles and upload each vehicle’s documents",
    "Set each vehicle’s seat layout",
    "Assign their drivers to vehicles",
    "Follow their vehicles’ trips live",
    "See how each vehicle and driver is doing",
  ],
  oneAccount: "An owner who also drives keeps one account for both.",
};

export const whereWeRun = {
  note: `TroSky runs in ${facts.country} only. You need to be in ${facts.country} to sign up and book.`,
  formTitle: "Coming to your city? Tell us",
  /**
   * On route and city pages, in place of a price. Built from the fare rules in
   * the content doc; no figure until TroSky confirms one (docs/content-needed.md).
   */
  fareLine:
    "You pay for the distance you ride, and the fare drops as seats fill. The app shows your exact price before you pay.",
};
