"use client";

import { Banknote, CalendarDays, Repeat, Users } from "lucide-react";
import { useState } from "react";
import { Field, type Errors } from "@/components/forms/fields";
import { driverEarnings, earningsLimits, parseCedis, parseCount } from "@/lib/earnings";
import { cedis, fig } from "@/lib/facts";

type Name = "fare" | "seats" | "trips" | "days";

const limitError = (max: string) => `Please enter ${max} or less.`;

/**
 * A driver's share of the fares, worked out from the driver's own figures as
 * they type. The boxes start empty and give no example amounts: any figure
 * of ours would read as a promise.
 */
export function EarningsCalculator({ labels, empty, note }: { labels: string[]; empty: string; note: string }) {
  const [values, setValues] = useState<Record<Name, string>>({ fare: "", seats: "", trips: "", days: "" });
  /** Only boxes the driver has left show a mistake, so nothing turns red while they type. */
  const [left, setLeft] = useState<Partial<Record<Name, boolean>>>({});

  const fare = parseCedis(values.fare);
  const seats = parseCount(values.seats);
  const trips = parseCount(values.trips);
  const days = parseCount(values.days);

  const wrong: Errors = {};
  if (fare === 0) wrong.fare = "Please enter an amount above zero.";
  else if (values.fare && fare === null) wrong.fare = "Please enter an amount in cedis, using numbers only.";
  else if (fare && fare > earningsLimits.farePesewas) wrong.fare = limitError(cedis(earningsLimits.farePesewas));
  for (const [name, n] of [
    ["seats", seats],
    ["trips", trips],
    ["days", days],
  ] as const) {
    if (values[name] && !n) wrong[name] = "Please enter a whole number.";
    else if (n && n > earningsLimits[name]) wrong[name] = limitError(String(earningsLimits[name]));
  }

  const result =
    fare && seats && trips && days && Object.keys(wrong).length === 0
      ? driverEarnings({ farePesewas: fare, seats, trips, days })
      : null;

  const box = (name: Name) => ({
    name,
    value: values[name],
    onChange: (e: React.ChangeEvent<HTMLInputElement>) => setValues((v) => ({ ...v, [name]: e.target.value })),
    onBlur: () => setLeft((l) => ({ ...l, [name]: true })),
    error: left[name] ? wrong[name] : undefined,
    autoComplete: "off",
    maxLength: 9,
  });

  return (
    <div className="js-only grid gap-6 lg:grid-cols-[1.3fr_1fr]">
      <div
        role="group"
        aria-label="Your figures"
        className="grid content-start gap-5 rounded-[28px] border border-(--border) bg-(--surface) p-6 sm:grid-cols-2 sm:p-8"
      >
        <Field {...box("fare")} icon={Banknote} label="Average fare for one seat (GH₵)" inputMode="decimal" />
        <Field {...box("seats")} icon={Users} label="Seats booked on each trip" inputMode="numeric" />
        <Field {...box("trips")} icon={Repeat} label="Trips in a day" inputMode="numeric" />
        <Field {...box("days")} icon={CalendarDays} label="Days in a week" inputMode="numeric" />
      </div>

      <div className="rounded-[28px] bg-navy p-6 text-white sm:p-8 dark:bg-(--surface-raised)">
        <h3 className="text-xl font-bold">Your {fig.driverShare} share</h3>
        {/* Always in the page, so that screen readers announce the result when it changes. */}
        <div aria-live="polite" aria-atomic="true" className="mt-5">
          {result ? (
            <dl className="grid gap-4">
              {[result.trip, result.day, result.week].map((amount, i) => (
                <div key={labels[i]} className="flex flex-wrap items-baseline justify-between gap-x-4">
                  <dt className="text-[16px] text-white/80">{labels[i]}</dt>
                  <dd className="tabular text-2xl font-bold">{cedis(amount)}</dd>
                </div>
              ))}
            </dl>
          ) : (
            <p className="text-[17px] leading-7 text-white/80">{empty}</p>
          )}
        </div>
        <p className="mt-6 border-t border-white/20 pt-5 text-[15px] leading-6 text-white/80">{note}</p>
      </div>
    </div>
  );
}
