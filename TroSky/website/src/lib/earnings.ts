import { facts } from "./facts";

/** What a driver types: the average fare in pesewas, and three whole numbers. */
export type EarningsInput = { farePesewas: number; seats: number; trips: number; days: number };

/** The most each box takes, so that a slip of the finger cannot show a fortune. */
export const earningsLimits = { farePesewas: 100_000, seats: 100, trips: 50, days: 7 } as const;

/** "8", "8.5" and "8.50" as pesewas; null for anything else. Never goes through a float. */
export function parseCedis(text: string): number | null {
  const m = text.trim().match(/^(\d{1,6})(?:\.(\d{1,2}))?$/);
  return m ? Number(m[1]) * 100 + Number((m[2] ?? "").padEnd(2, "0")) : null;
}

/** A whole number from 1 up; null for anything else. */
export function parseCount(text: string): number | null {
  const t = text.trim();
  return /^\d{1,4}$/.test(t) && Number(t) > 0 ? Number(t) : null;
}

/**
 * The driver's share of the fares, in pesewas, rounded down to a pesewa for
 * each trip. TroSky rounds each booking to the nearest pesewa, so the real
 * amount can be a few pesewas more or less. Arithmetic only:
 * TroSky promises no fares and no number of passengers.
 */
export function driverEarnings({ farePesewas, seats, trips, days }: EarningsInput) {
  const trip = Math.floor((farePesewas * seats * facts.driverSharePercent) / 100);
  return { trip, day: trip * trips, week: trip * trips * days };
}
