/**
 * The FAQ. The facts come from "TroSky website: content and requirements",
 * reworded in professional English with the owner's approval (README.md,
 * "Writing style"), and every figure from lib/facts.ts. Pages render these in
 * the FAQ accordion and in FAQPage structured data from the same objects, so
 * the two can never disagree.
 */
import { facts, fig } from "@/lib/facts";
import { site } from "@/lib/site";
import { home } from "./copy";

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
        `TroSky is an app for booking a seat on shared transport in ${facts.country}. You book one seat on a vehicle travelling in your direction and pay only for your part of the trip.`,
      ),
      entry(
        "different",
        "passengers",
        "How is TroSky different from ride-hailing apps?",
        `${home.different.rideHailing} ${home.different.trosky}`,
      ),
      entry(
        "cost",
        "passengers",
        "How much does a trip cost?",
        `You pay for the distance you travel, and the fare decreases as more seats are booked. The app shows your exact price before you pay, with no fee added on top.`,
      ),
      entry(
        "fare-change",
        "passengers",
        "Can my fare change after I book?",
        "No. The fare you see when you book is the fare you pay.",
      ),
      entry(
        "pay",
        "passengers",
        "How do I pay? Can I pay in cash?",
        "You pay in the app with MTN Mobile Money or your TroSky Wallet. You pay before boarding, so there is no cash payment on board.",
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
        "What happens if the driver does not accept my booking?",
        "You will not have paid anything at that point. TroSky offers you another vehicle travelling in the same direction.",
      ),
      entry(
        "board",
        "passengers",
        "How do I board?",
        "Open your ticket in the app and show the QR code. The driver scans it as you board.",
      ),
      entry(
        "cancel",
        "passengers",
        "Can I cancel my booking?",
        "Yes. If you cancel before the trip starts, you qualify for a refund. After the trip starts, the TroSky team reviews your request.",
      ),
      entry(
        "missed",
        "passengers",
        "What happens if I miss my vehicle?",
        "We move you to the next vehicle on the same route, up to three times, and tell you which one. If you cancel while you can still be moved, there is no refund. If you miss the last vehicle too, the booking ends and we refund 90% of what you paid.",
      ),
      entry(
        "money-back",
        "passengers",
        "How do I receive a refund?",
        "The TroSky team approves each refund. The money is returned to the MTN Mobile Money number or TroSky Wallet you paid from.",
      ),
      entry(
        "safe",
        "passengers",
        "Is TroSky safe?",
        "The TroSky team checks every driver and vehicle before they carry passengers. You can track your trip, share it with your family and press the SOS button to alert the TroSky safety team.",
      ),
      entry(
        "family-follow",
        "passengers",
        "Can my family follow my trip?",
        "Yes. When you share your trip from the app, your family receives a link that opens in any web browser.",
      ),
      entry(
        "email",
        "passengers",
        "Why does TroSky need my email address?",
        "TroSky sends your sign-up code, account messages and payment messages to your email address.",
      ),
      entry(
        "where",
        "passengers",
        "Where can I use TroSky?",
        `You can use TroSky in ${facts.country} only. Please see the list of cities and routes on this website.`,
      ),
      entry(
        "payment-problem",
        "passengers",
        "What should I do if my payment does not go through?",
        `Your seat is held for up to ${fig.seatHold} while you pay, so you can try again in that time. If money left your account but you have no ticket, open Help in the app and make a complaint.`,
      ),
      entry(
        "lost-item",
        "passengers",
        "I left something in the vehicle. What should I do?",
        `Contact the TroSky team as soon as you can${site.supportPhone ? ` on ${site.supportPhone}` : ""} or through the contact page. Give your name, the date, the route and what you left behind.`,
      ),
    ],
  },
  {
    id: "drivers-and-owners",
    title: "For drivers and fleet owners",
    entries: [
      entry(
        "become-driver",
        "drivers",
        "How do I become a TroSky driver?",
        "Download the app, sign up to drive and upload your driver’s licence, Ghana Card, photo and vehicle documents. The TroSky team checks them, and then you can start to accept trips.",
      ),
      entry(
        "driver-pay",
        "drivers",
        "How are drivers paid?",
        `You earn ${fig.driverShare} of the fare for each seat. You can withdraw ${fig.minWithdrawal} or more to your MTN Mobile Money number once the TroSky team approves the withdrawal.`,
      ),
      entry(
        "one-account",
        "drivers",
        "Can I use one account to drive and to travel as a passenger?",
        "No. You need a work account to drive and a passenger account to travel, each with its own phone number and email address.",
      ),
      entry(
        "owners-join",
        "owners",
        "I own vehicles. How do I join TroSky?",
        "Complete the form on the “Sign up as a fleet owner” page, and the TroSky team will contact you.",
      ),
    ],
  },
  {
    id: "help",
    title: "Help",
    entries: [
      entry(
        "account-security",
        "help",
        "I think someone else is using my account. What should I do?",
        "Change your password in the app. Then open Privacy & security in your profile, select Devices & sessions and sign out of all other devices. Never share your password or your sign-up code with anyone.",
      ),
      entry(
        "delete-account",
        "help",
        "How do I delete my account?",
        "In the app, open Privacy & security in your profile and select Delete account. If you cannot use the app, complete the form on the “Delete your account” page of this website.",
      ),
      entry(
        "contact",
        "help",
        "How do I contact TroSky?",
        `In the app, open Help to make a complaint and send messages to the support team. The help centre on this website answers common questions${site.supportEmail ? `, and you can email the TroSky team at ${site.supportEmail}` : ""}.`,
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
