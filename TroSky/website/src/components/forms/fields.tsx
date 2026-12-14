"use client";

import { CheckCircle2 } from "lucide-react";
import { useState, type ReactNode } from "react";
import { ApiError, api, type EnquiryCreate } from "@/lib/api/client";
import { cn } from "@/lib/cn";
import { facts } from "@/lib/facts";

export type Errors = Record<string, string>;

const control =
  "mt-1.5 w-full rounded-xl border bg-(--surface-raised) px-4 text-[16px] text-(--heading) outline-none transition-colors duration-150 placeholder:text-(--muted) focus:border-emerald";

/** A labelled input with its error message wired up for screen readers. */
export function Field({
  name,
  label,
  error,
  hint,
  className,
  ...input
}: {
  name: string;
  label: string;
  error?: string;
  hint?: string;
  className?: string;
} & React.InputHTMLAttributes<HTMLInputElement>) {
  const describedBy = [error && `${name}-error`, hint && `${name}-hint`].filter(Boolean).join(" ") || undefined;
  return (
    <div className={className}>
      <label htmlFor={name} className="text-sm font-medium text-(--heading)">
        {label}
      </label>
      <input
        id={name}
        name={name}
        aria-invalid={!!error}
        aria-describedby={describedBy}
        className={cn(control, "h-12", error ? "border-danger" : "border-(--border)")}
        {...input}
      />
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
  className,
}: {
  name: string;
  label: string;
  error?: string;
  rows?: number;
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
        maxLength={2000}
        aria-invalid={!!error}
        aria-describedby={error ? `${name}-error` : undefined}
        className={cn(control, "py-3", error ? "border-danger" : "border-(--border)")}
      />
      {error && (
        <p id={`${name}-error`} className="mt-1.5 text-sm font-medium text-danger">
          {error}
        </p>
      )}
    </div>
  );
}

/** Required agreement to be contacted. */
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
            className="flex h-12 cursor-pointer items-center gap-2 rounded-full border border-(--border) px-4 text-[15px] text-(--heading) has-checked:border-route has-checked:bg-emerald/12 has-focus-visible:outline-2 has-focus-visible:outline-emerald"
          >
            <input type="checkbox" name="vehicle_types" value={v.id} className="size-4 accent-route" />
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

/**
 * Sends an enquiry and tracks the outcome. `validate` mirrors the server's
 * rules for instant feedback; the API checks everything again.
 */
export function useEnquiry() {
  const [errors, setErrors] = useState<Errors>({});
  const [busy, setBusy] = useState(false);
  const [reference, setReference] = useState<string | null>(null);

  async function send(found: Errors, body: EnquiryCreate | null) {
    setErrors(found);
    if (Object.keys(found).length || !body) return;
    setBusy(true);
    try {
      setReference((await api.submitEnquiry(body)).reference);
    } catch (err) {
      if (err instanceof ApiError && err.status === 429) {
        setErrors({ form: "Too many messages from this connection. Please try again in an hour." });
      } else if (err instanceof ApiError && err.status === 422) {
        const problems = (err.details?.errors as { loc: string[] }[] | undefined) ?? [];
        setErrors(
          problems.some((p) => p.loc.includes("phone_number"))
            ? { phone_number: "Enter a valid Ghana phone number, e.g. 024 123 4567." }
            : { form: "Check the details and try again." },
        );
      } else {
        setErrors({ form: "Your details could not be sent. Check your connection and try again." });
      }
    } finally {
      setBusy(false);
    }
  }

  return { errors, busy, reference, send };
}

export function FormError({ message }: { message?: string }) {
  if (!message) return null;
  return (
    <p role="alert" className="text-[15px] font-medium text-danger">
      {message}
    </p>
  );
}

/** Shown in place of the form once it is sent. */
export function Sent({ title, body, reference }: { title: string; body: string; reference: string }) {
  return (
    <div role="status" className="rounded-[28px] border border-(--border) bg-(--surface) p-8 sm:p-10">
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
      This form needs JavaScript. Turn it on in your browser to send your details.
    </p>
  );
}

export const formClass = "js-only relative rounded-[28px] border border-(--border) bg-(--surface) p-6 sm:p-8";
