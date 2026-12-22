/**
 * Site-wide settings and the site map.
 *
 * PLACEHOLDERS: app-store links, support contact details, the privacy policy,
 * the terms and social accounts have not been supplied by TroSky. They are
 * `null`/empty here and the UI leaves them out rather than inventing them.
 * Every placeholder is listed in docs/content-needed.md.
 */
import type { LucideIcon } from "lucide-react";
import {
  Calculator,
  MapPinned,
  Banknote,
  CircleHelp,
  ClipboardList,
  Handshake,
  Info,
  LifeBuoy,
  ListOrdered,
  Mail,
  Scale,
  ShieldCheck,
  Sparkles,
  UserMinus,
  Bus,
  UserPlus,
  Wallet,
} from "lucide-react";
import { facts } from "./facts";

const tagline = "Book a seat, not a whole car.";

export const site = {
  name: "TroSky",
  tagline,
  /** The home page's title, and the title of pages that set none. */
  defaultTitle: `TroSky: ${tagline}`,
  description: `TroSky is ${facts.country}’s shared transport app. Find a trotro, minibus or bus travelling in your direction, book one seat and pay only for the distance you travel.`,
  /** The public address, for canonical links, link previews and the sitemap.
      A production build stops if NEXT_PUBLIC_SITE_URL is not set (see
      next.config.ts), so the fallback only ever applies to `next dev`. */
  url: process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3000",
  appStoreUrl: null as string | null,
  playStoreUrl: null as string | null,
  supportEmail: "troskiconnectgh@gmail.com" as string | null,
  supportPhone: "059 900 5939" as string | null,
  /** Privacy policy and terms: linked in the footer once they exist. */
  legal: [] as { label: string; href: string }[],
  /** Official social accounts: linked in the footer once confirmed. */
  socials: [] as { label: string; href: string }[],
};

export const appIsLive = Boolean(site.appStoreUrl || site.playStoreUrl);

export type MenuLink = { title: string; href: string; description: string; icon: LucideIcon };
export type MenuTab = { id: string; title: string; intro: string; links: MenuLink[] };

/**
 * The header's menu, one tab per audience. Link only pages that exist, and put
 * each new page in `footerMenu` as well (e2e/links.spec.ts checks that).
 */
export const siteMenu: MenuTab[] = [
  {
    id: "passengers",
    title: "Passengers",
    intro: "Book one seat on a vehicle travelling in your direction and pay only for the distance you travel.",
    links: [
      {
        title: "How it works",
        href: "/how-it-works",
        description: "Learn how to book a seat in eight steps.",
        icon: ListOrdered,
      },
      {
        title: "Fares and payments",
        href: "/fares",
        description: "Read about fares, payments, cancellations and refunds.",
        icon: Wallet,
      },
      {
        title: "Safety",
        href: "/safety",
        description: "Read about driver and vehicle checks, live tracking and the SOS button.",
        icon: ShieldCheck,
      },
      {
        title: "Where we operate",
        href: "/where-we-run",
        description: `TroSky operates in ${facts.country} only. Tell us where you would like TroSky next.`,
        icon: MapPinned,
      },
    ],
  },
  {
    id: "drivers",
    title: "Drivers",
    intro: "Drive with TroSky. Fill more seats on every trip.",
    links: [
      { title: "Drive with TroSky", href: "/drive", description: "Learn how driving with TroSky works.", icon: Bus },
      {
        title: "Sign up to drive",
        href: "/drive/sign-up",
        description: "Leave your details, and the TroSky team will call you.",
        icon: UserPlus,
      },
      {
        title: "Why drive with TroSky",
        href: "/drive#why-drive",
        description: "Passengers book in advance and pay in the app.",
        icon: Sparkles,
      },
      {
        title: "What you need",
        href: "/drive#what-you-need",
        description: "See which documents you and your vehicle need.",
        icon: ClipboardList,
      },
      {
        title: "How you are paid",
        href: "/drive#getting-paid",
        description: "Learn about your share of each fare and how to withdraw your earnings.",
        icon: Banknote,
      },
      {
        title: "Work out your earnings",
        href: "/drive#calculator",
        description: "Enter your own figures to see your share.",
        icon: Calculator,
      },
    ],
  },
  {
    id: "owners",
    title: "Fleet owners",
    intro: "Register your vehicles with TroSky, whether you own one vehicle or a fleet.",
    links: [
      {
        title: "TroSky for fleet owners",
        href: "/fleet-owners",
        description: "Learn what TroSky offers fleet owners.",
        icon: Bus,
      },
      {
        title: "Sign up as a fleet owner",
        href: "/fleet-owners/sign-up",
        description: "Tell us about your vehicles.",
        icon: Handshake,
      },
    ],
  },
  {
    id: "help",
    title: "Help",
    intro: "Find answers to common questions and learn how to contact the TroSky team.",
    links: [
      {
        title: "FAQ",
        href: "/faq",
        description: "Find answers for passengers, drivers and fleet owners.",
        icon: CircleHelp,
      },
      {
        title: "Help centre",
        href: "/help",
        description: "Search for answers and find out where to get help.",
        icon: LifeBuoy,
      },
      { title: "Contact us", href: "/contact", description: "Send the TroSky team a question.", icon: Mail },
      {
        title: "Community guidelines",
        href: "/community-guidelines",
        description: "Read what we expect from everyone on a trip.",
        icon: Scale,
      },
      {
        title: "Delete your account",
        href: "/delete-account",
        description: "Learn how, and what happens to your data.",
        icon: UserMinus,
      },
      {
        title: "About TroSky",
        href: "/about",
        description: "Learn about our mission, our values and our plan.",
        icon: Info,
      },
    ],
  },
];

/** Where "Get the app" points: the download section, until store links exist. */
export const getAppHref = "/#get-the-app";

export type PlainLink = { label: string; href: string };

/** The pages people open most, as links in the header on wide screens. */
export const headerLinks: PlainLink[] = [
  { label: "How it works", href: "/how-it-works" },
  { label: "Drive", href: "/drive" },
  { label: "Fleet owners", href: "/fleet-owners" },
  { label: "Safety", href: "/safety" },
  { label: "About", href: "/about" },
];

/** The footer's columns: every page of the site, once. */
export const footerMenu: { title: string; links: PlainLink[] }[] = [
  {
    title: "Company",
    links: [
      { label: "About TroSky", href: "/about" },
      { label: "Where we operate", href: "/where-we-run" },
      { label: "Contact us", href: "/contact" },
    ],
  },
  {
    title: "Travel",
    links: [
      { label: "How it works", href: "/how-it-works" },
      { label: "Fares and payments", href: "/fares" },
      { label: "Get the app", href: getAppHref },
    ],
  },
  {
    title: "Earn",
    links: [
      { label: "Drive with TroSky", href: "/drive" },
      { label: "Sign up to drive", href: "/drive/sign-up" },
      { label: "TroSky for fleet owners", href: "/fleet-owners" },
      { label: "Sign up as a fleet owner", href: "/fleet-owners/sign-up" },
    ],
  },
  {
    title: "Safety and help",
    links: [
      { label: "Safety", href: "/safety" },
      { label: "Community guidelines", href: "/community-guidelines" },
      { label: "Help centre", href: "/help" },
      { label: "Frequently asked questions", href: "/faq" },
      { label: "Delete your account", href: "/delete-account" },
      { label: "Report a security problem", href: "/security" },
    ],
  },
];
