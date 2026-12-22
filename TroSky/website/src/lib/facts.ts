/**
 * Every number and rule the site states about TroSky, in one place. Pages
 * render these values instead of typing them, so no two pages can disagree.
 * Source: "TroSky website: content and requirements" (6 December 2026), which
 * describes what the app and server do today. Change a value here only when
 * TroSky confirms the change.
 *
 * Money is integer pesewas (100 pesewas = 1 cedi), never a float.
 */

export type VehicleType = { id: "bus" | "minibus" | "shuttle" | "sedan"; label: string; plural: string };

export const facts = {
  country: "Ghana",
  /** Booking fee TroSky adds per seat, in pesewas. */
  bookingFeePerSeat: 50,
  /** Share of each seat fare the driver earns, in percent. */
  driverSharePercent: 80,
  maxSeatsPerBooking: 10,
  /** How long a seat is held while the passenger pays. */
  seatHoldMinutes: 10,
  /** How quickly a driver usually accepts a booking. */
  driverAcceptTypicalMinutes: 2,
  /** Smallest withdrawal a driver can ask for, in pesewas. */
  minWithdrawal: 1000,
  /** Days a driver has to upload renewed insurance after it expires. */
  insuranceGraceDays: 30,
  paymentMethods: ["MTN Mobile Money", "TroSky Wallet"],
  cashOnBoard: false,
  /** The sign-up code goes by email today; SMS comes later. */
  signupCode: { channel: "email", digits: 6 },
  vehicleTypes: [
    { id: "bus", label: "Bus", plural: "buses" },
    { id: "minibus", label: "Minibus", plural: "minibuses" },
    { id: "shuttle", label: "Shuttle", plural: "shuttles" },
    { id: "sedan", label: "Sedan", plural: "sedans" },
  ] satisfies VehicleType[],
} as const;

/** Format pesewas as cedis: 50 -> "GH₵0.50", 1000 -> "GH₵10", 266760 -> "GH₵2,667.60". */
export function cedis(pesewas: number): string {
  if (!Number.isSafeInteger(pesewas) || pesewas < 0) throw new RangeError(`Not a pesewa amount: ${pesewas}`);
  const whole = String(Math.trunc(pesewas / 100)).replace(/\B(?=(\d{3})+$)/g, ",");
  const rest = pesewas % 100;
  return rest === 0 ? `GH₵${whole}` : `GH₵${whole}.${String(rest).padStart(2, "0")}`;
}

const WORDS = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"];

/** Small numbers in words, as the copy writes them ("about two minutes"). */
export function inWords(n: number): string {
  return WORDS[n] ?? String(n);
}

/** "a, b, c and d". */
export function listJoin(items: readonly string[]): string {
  return items.length < 2 ? (items[0] ?? "") : `${items.slice(0, -1).join(", ")} and ${items.at(-1)}`;
}

/** The figures as the copy prints them. */
export const fig = {
  bookingFee: cedis(facts.bookingFeePerSeat),
  minWithdrawal: cedis(facts.minWithdrawal),
  driverShare: `${facts.driverSharePercent}%`,
  maxSeats: String(facts.maxSeatsPerBooking),
  seatHold: `${facts.seatHoldMinutes} minutes`,
  driverAccept: `about ${inWords(facts.driverAcceptTypicalMinutes)} minutes`,
  insuranceGrace: `${facts.insuranceGraceDays} days`,
  codeDigits: `${facts.signupCode.digits}-digit`,
  vehicleTypes: listJoin(facts.vehicleTypes.map((v) => v.plural)),
};

/**
 * Every figure the site may print, for the end-to-end check that pages show
 * no number that is not in this file.
 */
export const allowedFigures = {
  money: [fig.bookingFee, fig.minWithdrawal],
  percent: [fig.driverShare],
  counts: [
    String(facts.maxSeatsPerBooking),
    String(facts.seatHoldMinutes),
    String(facts.insuranceGraceDays),
    String(facts.signupCode.digits),
  ],
};
