"use client";

import { ArrowRight, CheckCircle2, type LucideIcon } from "lucide-react";
import { useEffect, useRef, useState, type ReactNode } from "react";
import { Button } from "@/components/ui/Button";
import { ApiError, api, type EnquiryCreate } from "@/lib/api/client";
import { cn } from "@/lib/cn";
import { facts } from "@/lib/facts";
import { site } from "@/lib/site";

export type Errors = Record<string, string>;

/* Inputs keep the site's focus ring (globals.css :focus-visible, 2 px brand
   green, 2 px from the edge) and their border turns green as well. */
const control =
  "w-full rounded-xl border bg-(--surface-raised) px-4 text-[16px] text-(--heading) transition-colors duration-150 placeholder:text-(--muted) focus:border-emerald";

/** A labelled input with its error message wired up for screen readers. */
export function Field({
  name,
  label,
  error,
  hint,
  icon: Icon,
  className,
  ...input
}: {
  name: string;
  label: string;
  error?: string;
  hint?: string;
  /** Shown inside the box, at its start. The label still names the field. */
  icon?: LucideIcon;
  className?: string;
} & React.InputHTMLAttributes<HTMLInputElement>) {
  const describedBy = [error && `${name}-error`, hint && `${name}-hint`].filter(Boolean).join(" ") || undefined;
  return (
    <div className={className}>
      <label htmlFor={name} className="text-sm font-medium text-(--heading)">
        {label}
      </label>
      <div className="relative mt-1.5">
        {Icon && (
          <Icon
            aria-hidden
            className="pointer-events-none absolute top-1/2 left-4 size-5 -translate-y-1/2 text-(--muted)"
            strokeWidth={1.75}
          />
        )}
        <input
          id={name}
          name={name}
          aria-invalid={!!error}
          aria-describedby={describedBy}
          className={cn(control, "h-12", Icon && "pl-12", error ? "border-danger" : "border-(--border)")}
          {...input}
        />
      </div>
      {hint && !error && (
        <p id={`${name}-hint`} className="mt-1.5 text-sm text-(--muted)">
          {hint}
        </p>
      )}
      {error && (
        <p id={`${name}-error`} className="mt-1.5 text-sm font-medium text-danger">
          {error}
        </p>
      )}
    </div>
  );
}

export function TextArea({
  name,
  label,
  error,
  rows = 5,
  maxLength = 2000,
  className,
}: {
  name: string;
  label: string;
  error?: string;
  rows?: number;
  maxLength?: number;
  className?: string;
}) {
  return (
    <div className={className}>
      <label htmlFor={name} className="text-sm font-medium text-(--heading)">
        {label}
      </label>
      <textarea
        id={name}
        name={name}
        rows={rows}
        maxLength={maxLength}
        aria-invalid={!!error}
        aria-describedby={error ? `${name}-error` : undefined}
        className={cn(control, "mt-1.5 py-3", error ? "border-danger" : "border-(--border)")}
      />
      {error && (
        <p id={`${name}-error`} className="mt-1.5 text-sm font-medium text-danger">
          {error}
        </p>
      )}
    </div>
  );
}

/** Required agreement to be contacted, and what happens to the details (Data Protection Act, 2012, section 27). */
export function Consent({ error, children }: { error?: string; children: ReactNode }) {
  return (
    <div>
      <label className="flex cursor-pointer items-start gap-3 text-[15px] leading-6 text-(--text)">
        <input
          type="checkbox"
          name="consent"
          value="yes"
          aria-invalid={!!error}
          aria-describedby={error ? "consent-error" : undefined}
          className="mt-0.5 size-5 shrink-0 accent-route"
        />
        <span>{children}</span>
      </label>
      {error && (
        <p id="consent-error" className="mt-1.5 text-sm font-medium text-danger">
          {error}
        </p>
      )}
      <p className="mt-3 text-sm leading-6 text-(--muted)">
        TroSky uses these details only to deal with your message.
        {site.supportEmail && ` To see, correct or delete them, write to ${site.supportEmail}.`}
      </p>
    </div>
  );
}

/** Vehicle type checkboxes (`vehicle_types`), as pills. */
export function VehicleTypes({ legend, error, className }: { legend: string; error?: string; className?: string }) {
  return (
    <fieldset className={className} aria-describedby={error ? "vehicle_types-error" : undefined}>
      <legend className="text-sm font-medium text-(--heading)">{legend}</legend>
      <div className="mt-2 flex flex-wrap gap-2">
        {facts.vehicleTypes.map((v) => (
          <label
            key={v.id}
            className="flex h-12 cursor-pointer items-center gap-2 rounded-full border border-(--border) px-4 text-[15px] text-(--heading) has-checked:border-route has-checked:bg-emerald/12 has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-emerald"
          >
            <input
              type="checkbox"
              name="vehicle_types"
              value={v.id}
              className="size-4 shrink-0 accent-route focus-visible:outline-none"
            />
            {v.label}
          </label>
        ))}
      </div>
      {error && (
        <p id="vehicle_types-error" className="mt-1.5 text-sm font-medium text-danger">
          {error}
        </p>
      )}
    </fieldset>
  );
}

/** Honeypot: invisible to people and screen readers; bots fill it in. */
export function Honeypot() {
  return (
    <div aria-hidden="true" className="absolute left-[-9999px] h-px w-px overflow-hidden">
      <label htmlFor="website">Website</label>
      <input id="website" name="website" tabIndex={-1} autoComplete="off" />
    </div>
  );
}

export const isEmail = (v: string) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v);

/** After this long, the form says it is still sending. */
const SLOW_AFTER_MS = 6_000;
/** A sleeping API takes about a minute to wake; after this long the form gives up. */
const GIVE_UP_AFTER_MS = 75_000;

/**
 * Sends an enquiry and tracks the outcome. `validate` mirrors the server's
 * rules for instant feedback; the API checks everything again.
 */
export function useEnquiry() {
  const [errors, setErrors] = useState<Errors>({});
  const [busy, setBusy] = useState(false);
  const [slow, setSlow] = useState(false);
  const [reference, setReference] = useState<string | null>(null);

  // The forms are taller than most screens, so a message beside a field near the
  // top would be out of sight when the visitor presses Send at the bottom.
  useEffect(() => {
    const names = Object.keys(errors).filter((name) => name !== "form");
    if (!names.length) return;
    const first = document.querySelector<HTMLElement>(names.map((name) => `form [name="${name}"]`).join(","));
    first?.scrollIntoView({ block: "center" });
    first?.focus({ preventScroll: true });
  }, [errors]);

  async function send(found: Errors, body: EnquiryCreate | null) {
    setErrors(found);
    if (Object.keys(found).length || !body) return;
    setBusy(true);
    const stop = new AbortController();
    const slowTimer = setTimeout(() => setSlow(true), SLOW_AFTER_MS);
    const giveUpTimer = setTimeout(() => stop.abort(), GIVE_UP_AFTER_MS);
    try {
      setReference((await api.submitEnquiry(body, stop.signal)).reference);
    } catch (err) {
      if (stop.signal.aborted) {
        // The send may still have arrived, so this does not say it was lost.
        setErrors({ form: "TroSky did not respond in time. Please try again in a minute." });
      } else if (err instanceof ApiError && err.status === 429) {
        setErrors({ form: "Too many messages have been sent from this connection. Please try again in an hour." });
      } else if (err instanceof ApiError && err.status === 422) {
        const problems = (err.details?.errors as { loc: string[] }[] | undefined) ?? [];
        setErrors(
          problems.some((p) => p.loc.includes("phone_number"))
            ? { phone_number: "Please enter a valid Ghanaian phone number, for example 024 123 4567." }
            : { form: "Please check your details and try again." },
        );
      } else {
        setErrors({ form: "Your details could not be sent. Please check your internet connection and try again." });
      }
    } finally {
      clearTimeout(slowTimer);
      clearTimeout(giveUpTimer);
      setBusy(false);
      setSlow(false);
    }
  }

  return { errors, busy, slow, reference, send };
}

/**
 * The end of every form: what went wrong, the send button, and a note while
 * a send is slow (the API may be waking up). The note's live region is
 * always in the page, so screen readers announce it when it appears.
 */
export function FormFooter({ error, busy, slow }: { error?: string; busy: boolean; slow: boolean }) {
  return (
    <>
      <div className="mt-6 grid gap-4">
        <FormError message={error} />
        {/* Full colour while sending: the faded disabled look would put "Sending…" under 4.5:1. */}
        <Button type="submit" size="lg" disabled={busy} className="relative w-full disabled:opacity-100">
          {busy ? "Sending…" : "Send"}
          {!busy && (
            <ArrowRight
              aria-hidden
              className="absolute right-6 size-5 transition-transform duration-150 group-hover:translate-x-1"
            />
          )}
        </Button>
      </div>
      <p role="status" className="text-[15px] leading-6 text-(--text) not-empty:mt-4">
        {slow ? "Your details are still being sent. This can take up to a minute. Please keep this page open." : null}
      </p>
    </>
  );
}

export function FormError({ message }: { message?: string }) {
  if (!message) return null;
  return (
    <p role="alert" className="text-[15px] font-medium text-danger">
      {message}
    </p>
  );
}

/**
 * Shown in place of the form once it is sent. It is much shorter than the form
 * and starts where the form started, so it moves itself into view and takes the
 * focus; otherwise the visitor would be left looking at the next section.
 */
export function Sent({ title, body, reference }: { title: string; body: string; reference: string }) {
  const box = useRef<HTMLDivElement>(null);

  useEffect(() => {
    box.current?.scrollIntoView({ block: "nearest" });
    box.current?.focus({ preventScroll: true });
  }, []);

  return (
    <div
      ref={box}
      role="status"
      tabIndex={-1}
      className="scroll-my-28 rounded-[28px] border border-(--border) bg-(--surface) p-8 sm:p-10"
    >
      <CheckCircle2 className="size-10 text-success dark:text-emerald" aria-hidden />
      <h2 className="mt-5 text-2xl font-bold tracking-[-0.02em] text-(--heading)">{title}</h2>
      <p className="mt-3 text-[16px] leading-7 text-(--muted)">
        {body} Your reference is <strong className="tabular text-(--heading)">{reference}</strong>.
      </p>
    </div>
  );
}

/** Forms send with JavaScript; without it, say so instead of showing a form that cannot send. */
export function NoJsNote() {
  return (
    <p className="no-js-only rounded-2xl border border-(--border) bg-(--surface) p-5 text-[16px] text-(--text)">
      This form requires JavaScript. Please turn on JavaScript in your browser to send your details.
    </p>
  );
}

export const formClass = "js-only relative rounded-[28px] border border-(--border) bg-(--surface) p-6 sm:p-8";
