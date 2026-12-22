/**
 * Copy for the trust pages: deleting an account, the community guidelines and
 * reporting a security problem. What deletion removes and keeps is what the
 * backend does today (UserService.delete_account and
 * backend/docs/data-retention-notes.md): change these lists with it, never
 * ahead of it. The guidelines wait for the owner's approval
 * (docs/content-needed.md, section 10).
 */
import type { Item } from "./copy";

export const deleteAccount = {
  title: "Delete your TroSky account",
  lead: "You can delete your account in the TroSky app, or ask the TroSky team to delete it for you with the form on this page.",
  beforeYouStart: {
    title: "Before you delete your account",
    intro: "Deleting an account is permanent. Please check these points first.",
    items: [
      "Finish or cancel your upcoming trips.",
      "Use the money in your TroSky Wallet.",
      "If you drive, withdraw your earnings.",
    ],
  },
  steps: {
    title: "Delete your account in the app",
    intro: "The steps are the same for passengers and drivers.",
    items: [
      { title: "Open your profile", body: "Sign in to the TroSky app and open Profile." },
      { title: "Open Privacy & security", body: "Then select Delete account." },
      { title: "Confirm", body: "Type DELETE, enter your password and select Delete my account." },
    ] satisfies Item[],
  },
  data: {
    title: "What happens to your data",
    deletedTitle: "Deleted or ended",
    deleted: [
      "Your access: the account is closed and signed out on every device",
      "Your saved places, such as home and work",
      "Your Ghana Card number and photos, if you verified your account as a passenger",
    ],
    keptTitle: "Kept after the account is closed",
    kept: [
      "Your bookings, tickets, payments and refunds",
      "Your ratings, complaints, and safety and SOS reports",
      "Your name, phone number, email address and other profile details, with the closed account",
      "Your emergency contacts, saved mobile money numbers, favourite routes and notifications",
      "The list of devices you used for TroSky",
      "If you drive, your driver’s licence details and documents",
      "If you own vehicles, their details and documents",
    ],
    why: "TroSky keeps records of trips, payments and safety reports so that it can handle disputes, prevent fraud and meet its legal duties. You can use the same phone number and email address to open a new account.",
    more: "Would you like TroSky to erase your profile details as well? Please say so in the form. The TroSky team reviews each request and tells you if the law requires a record to be kept.",
  },
  form: {
    title: "Ask us to delete your account",
    lead: "Use this form if you no longer have the app or cannot sign in.",
    next: "The TroSky team will contact you to confirm that the account is yours. Nothing is deleted before that.",
  },
};

export const guidelines = {
  title: "Community guidelines",
  lead: "Every trip is shared. These guidelines help passengers, drivers and fleet owners to travel safely and with respect.",
  everyone: [
    { title: "Treat people with respect", body: "Be polite to everyone on board, at the stop and on the phone." },
    {
      title: "No discrimination",
      body: "Do not refuse or treat anyone differently because of their ethnic group, religion, sex, age, disability or nationality.",
    },
    {
      title: "No harassment or violence",
      body: "Threats, insults, unwanted touching, sexual comments and violence are never acceptable.",
    },
    { title: "No weapons or illegal items", body: "Do not carry them on a TroSky trip." },
    {
      title: "Respect privacy",
      body: "Do not share photos or contact details of other people without their permission.",
    },
    { title: "Be honest", body: "Use your own account and give true information, documents and reports." },
  ] satisfies Item[],
  passengers: [
    { title: "Be at the stop in time", body: "The vehicle follows a set route and carries other passengers." },
    {
      title: "Check the vehicle",
      body: "Compare the number plate with the one in the app before you board.",
    },
    { title: "Use the seat you booked", body: "Show your QR ticket when you board, and sit in your own seat." },
    { title: "Wear a seat belt", body: "Use it whenever your seat has one." },
    { title: "Look after the vehicle", body: "Take your rubbish and your belongings with you." },
  ] satisfies Item[],
  drivers: [
    {
      title: "Drive safely",
      body: "Follow the speed limit and road signs. Never hold a phone while you drive.",
    },
    { title: "Never drive after alcohol or drugs", body: "Do not drive when you are ill or tired either." },
    {
      title: "Drive with your own account",
      body: "Only the approved driver may drive the trip. Never lend your account.",
    },
    {
      title: "Scan every ticket",
      body: "Do not ask passengers for extra money. They have already paid in the app.",
    },
    { title: "Follow the route", body: "Stop at the stops on the route, and let passengers board and get off safely." },
    { title: "Keep the vehicle safe and clean", body: "Do not carry more people than there are seats." },
  ] satisfies Item[],
  breaking: {
    title: "When someone breaks these guidelines",
    body: "The TroSky team reviews each report. It may give a warning, or suspend or close an account. TroSky may report a serious case to the police.",
  },
  report: {
    title: "Report a problem",
    body: "Report a problem from the trip screen in the app, or open Help. If you cannot use the app, send us a message on this website.",
    action: "Send us a message",
  },
};

export const security = {
  title: "Report a security problem",
  lead: "Have you found a weakness in the TroSky app, website or server? Please tell us so that we can fix it.",
  include: {
    title: "What to send us",
    items: [
      "Where the problem is: the app, a page address or a server address",
      "The steps to repeat it",
      "What someone could do with it",
      "Screenshots, if they help",
    ],
  },
  rules: {
    title: "Please do not",
    items: [
      "Open, change or delete other people’s data",
      "Slow down or stop TroSky for others",
      "Trick or pressure passengers, drivers or TroSky staff",
      "Tell others about the problem before it is fixed",
    ],
  },
  note: "TroSky has no reward programme for reports.",
  account: {
    title: "Is it about your own account?",
    body: "If you think someone else is using your account, change your password in the app. Then open Privacy & security, select Devices & sessions and sign out of all other devices.",
  },
};
