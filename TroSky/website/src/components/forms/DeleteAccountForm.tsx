"use client";

import { Mail, Phone, UserRound } from "lucide-react";
import {
  Consent,
  Field,
  FormFooter,
  formClass,
  Honeypot,
  isEmail,
  NoJsNote,
  Sent,
  TextArea,
  useEnquiry,
  type Errors,
} from "./fields";

const accountTypes = ["Passenger", "Driver", "Fleet owner"] as const;

/** Leaves room for the lines this form adds before the visitor's own words (the API allows 2000). */
const DETAILS_MAX = 1700;

/**
 * Asks the TroSky team to delete an account, for people who cannot do it in
 * the app (Google Play requires a way to ask on the web). It sends a `general`
 * enquiry whose first line says what it is, because the API has no kind for it
 * yet (G75). Anyone can type anyone's number here, so the request deletes
 * nothing by itself: the team first confirms it with the account's holder.
 */
export function DeleteAccountForm({ title, lead, next }: { title: string; lead: string; next: string }) {
  const { errors, busy, slow, reference, send } = useEnquiry();

  if (reference) return <Sent title="Request received" body={next} reference={reference} />;

  function submit(e: React.SubmitEvent<HTMLFormElement>) {
    e.preventDefault();
    const f = new FormData(e.currentTarget);
    const get = (k: string) => String(f.get(k) ?? "").trim();
    const found: Errors = {};
    if (get("full_name").length < 2) found.full_name = "Please enter your full name.";
    if (!get("phone_number")) found.phone_number = "Please enter the phone number of the account.";
    if (get("email") && !isEmail(get("email"))) found.email = "Please enter a valid email address.";
    const type = accountTypes.find((t) => t === get("account_type"));
    if (!type) found.account_type = "Please select the type of account.";
    if (!f.get("consent")) found.consent = "Please tick the box so that the TroSky team can act on your request.";
    void send(found, {
      kind: "general",
      full_name: get("full_name"),
      phone_number: get("phone_number"),
      email: get("email") || null,
      message: [
        "ACCOUNT DELETION REQUEST",
        "Not verified. Confirm it only on the phone number or email address stored with the account, not on the ones given here.",
        `Account type: ${type}`,
        `Also erase profile details: ${f.get("erase") ? "yes" : "no"}`,
        ...(get("message") ? [`Details: ${get("message").slice(0, DETAILS_MAX)}`] : []),
      ].join("\n"),
      consent: true,
      source_page: window.location.pathname,
      website: get("website") || null,
    });
  }

  return (
    <>
      <form method="post" noValidate onSubmit={submit} aria-labelledby="delete-form-title" className={formClass}>
        <h2 id="delete-form-title" className="type-h3 text-(--heading)">
          {title}
        </h2>
        <p className="mt-3 text-[16px] leading-7 text-(--muted)">
          {lead} {next}
        </p>
        <div className="mt-6 grid gap-5 sm:grid-cols-2">
          <Field
            name="full_name"
            icon={UserRound}
            label="Full name"
            autoComplete="name"
            maxLength={150}
            error={errors.full_name}
            className="sm:col-span-2"
          />
          <Field
            name="phone_number"
            icon={Phone}
            label="Phone number of the account"
            type="tel"
            inputMode="tel"
            autoComplete="tel"
            placeholder="024 123 4567"
            maxLength={20}
            error={errors.phone_number}
          />
          <Field
            name="email"
            icon={Mail}
            label="Email address (optional)"
            type="email"
            autoComplete="email"
            maxLength={254}
            error={errors.email}
          />
          <fieldset className="sm:col-span-2" aria-describedby={errors.account_type ? "account_type-error" : undefined}>
            <legend className="text-sm font-medium text-(--heading)">Type of account</legend>
            <div className="mt-2 flex flex-wrap gap-2">
              {accountTypes.map((t) => (
                <label
                  key={t}
                  className="flex h-12 cursor-pointer items-center gap-2 rounded-full border border-(--border) px-4 text-[15px] text-(--heading) has-checked:border-route has-checked:bg-emerald/12 has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-emerald"
                >
                  <input
                    type="radio"
                    name="account_type"
                    value={t}
                    className="size-4 shrink-0 accent-route focus-visible:outline-none"
                  />
                  {t}
                </label>
              ))}
            </div>
            {errors.account_type && (
              <p id="account_type-error" className="mt-1.5 text-sm font-medium text-danger">
                {errors.account_type}
              </p>
            )}
          </fieldset>
          <label className="flex cursor-pointer items-start gap-3 text-[15px] leading-6 text-(--text) sm:col-span-2">
            <input type="checkbox" name="erase" value="yes" className="mt-0.5 size-5 shrink-0 accent-route" />
            <span>Please erase my profile details as well.</span>
          </label>
          <TextArea
            name="message"
            label="Additional information (optional)"
            rows={3}
            maxLength={DETAILS_MAX}
            className="sm:col-span-2"
          />
          <div className="sm:col-span-2">
            <Consent error={errors.consent}>
              This is my account. I understand that deleting it is permanent, and I agree that the TroSky team may
              contact me about this request.
            </Consent>
          </div>
          <Honeypot />
        </div>
        <FormFooter error={errors.form} busy={busy} slow={slow} />
      </form>
      <NoJsNote />
    </>
  );
}
