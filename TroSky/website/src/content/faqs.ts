/**
 * The FAQ, word for word from "TroSky website: content and requirements",
 * with every figure taken from lib/facts.ts. Pages render these in the FAQ
 * accordion and in FAQPage structured data from the same objects, so the two
 * can never disagree.
 */
import { facts, fig } from "@/lib/facts";
import { site } from "@/lib/site";

export type Faq = { q: string; a: string };
export type FaqAudience = "passengers" | "drivers" | "owners" | "help";
export type FaqEntry = Faq & { id: string; audience: FaqAudience };
export type FaqGroup = { id: string; title: string; entries: FaqEntry[] };

const entry = (id: string, audience: FaqAudience, q: string, a: string): FaqEntry => ({ id, audience, q, a });

export const faqGroups: FaqGroup[] = [
  {
    id: "passengers",
    title: "For passengers",
    entries: [
      entry(
        "what-is-trosky",
        "passengers",
        "What is TroSky?",
        `TroSky is an app for booking a seat on shared transport in ${facts.country}. You book one seat on a vehicle going your way, and pay only for your part of the trip.`,
      ),
      entry(
        "different",
        "passengers",
        "How is TroSky different from ride-hailing apps?",
        "Ride-hailing sends a car just for you. TroSky vehicles run set routes at set times, and you share them with other passengers. That makes each seat much cheaper.",
      ),
      entry(
        "cost",
        "passengers",
        "How much does a trip cost?",
        `You pay for the distance you ride, and the fare drops as more seats are booked. The app shows your exact price, including a ${fig.bookingFee} booking fee per seat, before you pay.`,
      ),
      entry(
        "fare-change",
        "passengers",
        "Can my fare change after I book?",
        "No. The price you see when you book is the price you pay.",
      ),
      entry(
        "pay",
        "passengers",
        "How do I pay? Can I pay cash?",
        "Pay in the app with MTN Mobile Money or your TroSky Wallet. You pay before boarding, so there’s no cash on board.",
      ),
      entry(
        "book-for-others",
        "passengers",
        "Can I book for other people?",
        `Yes. You can book up to ${fig.maxSeats} seats in one booking for people travelling with you.`,
      ),
      entry(
        "driver-declines",
        "passengers",
        "What if the driver doesn’t accept my booking?",
        "You haven’t paid anything yet. TroSky offers you another vehicle going the same way.",
      ),
      entry(
        "board",
        "passengers",
        "How do I board?",
        "Open your ticket in the app and show the QR code. The driver scans it as you get on.",
      ),
      entry(
        "cancel",
        "passengers",
        "Can I cancel?",
        "Yes. If you cancel before the trip starts, you qualify for a refund. After it starts, the TroSky team looks at your request.",
      ),
      entry(
        "money-back",
        "passengers",
        "How do I get my money back?",
        "The TroSky team approves each refund. The money goes back to the MoMo number or TroSky Wallet you paid with.",
      ),
      entry(
        "safe",
        "passengers",
        "Is TroSky safe?",
        "The team checks every driver and vehicle before they carry passengers. You can track your trip, share it with family, and press SOS to alert the safety team.",
      ),
      entry(
        "family-follow",
        "passengers",
        "Can my family follow my trip?",
        "Yes. Share your trip from the app. They get a link that opens in any web browser.",
      ),
      entry(
        "email",
        "passengers",
        "Why does TroSky need my email?",
        "Your sign-up code is sent there, and so are your account and payment messages.",
      ),
      entry(
        "where",
        "passengers",
        "Where can I use TroSky?",
        `In ${facts.country} only. See the list of cities and routes on this site.`,
      ),
    ],
  },
  {
    id: "drivers-and-owners",
    title: "For drivers and owners",
    entries: [
      entry(
        "become-driver",
        "drivers",
        "How do I become a TroSky driver?",
        "Download the app, sign up to drive, and upload your licence, photo, police report and vehicle documents. The team checks them, then you can start accepting trips.",
      ),
      entry(
        "driver-pay",
        "drivers",
        "How do drivers get paid?",
        `You earn ${fig.driverShare} of the fare for each seat. Withdraw to your MTN Mobile Money number from ${fig.minWithdrawal}, once the team approves the withdrawal.`,
      ),
      entry(
        "one-account",
        "drivers",
        "Can I use one account to drive and to ride?",
        "No. Driving needs a work account, and riding needs a passenger account, each with its own phone number and email.",
      ),
      entry(
        "owners-join",
        "owners",
        "I own vehicles. How do I join?",
        "Fill in the form on the Fleet owners page, and the TroSky team will contact you.",
      ),
    ],
  },
  {
    id: "help",
    title: "Help",
    entries: [
      entry(
        "contact",
        "help",
        "How do I contact TroSky?",
        `In the app, open Help to raise a complaint and message the support team. The help centre on this website answers common questions${site.supportEmail ? `, and you can email the team at ${site.supportEmail}` : ""}.`,
      ),
    ],
  },
];

const all = faqGroups.flatMap((g) => g.entries);

/** The named entries, in the order given; throws on a typo so a page never shows a gap. */
export function faqs(...ids: string[]): FaqEntry[] {
  return ids.map((id) => {
    const found = all.find((e) => e.id === id);
    if (!found) throw new Error(`No FAQ entry "${id}"`);
    return found;
  });
}

export const allFaqs = all;
