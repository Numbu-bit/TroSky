"use client";

import { Button } from "@/components/ui/Button";
import {
  Consent,
  Field,
  FormError,
  formClass,
  Honeypot,
  isEmail,
  NoJsNote,
  Sent,
  TextArea,
  useEnquiry,
  type Errors,
} from "./fields";

/** A general question for the TroSky team. */
export function ContactForm() {
  const { errors, busy, reference, send } = useEnquiry();

  if (reference) {
    return <Sent title="Message sent" body="The TroSky team will reply by phone or email." reference={reference} />;
  }

  function submit(e: React.SubmitEvent<HTMLFormElement>) {
    e.preventDefault();
    const f = new FormData(e.currentTarget);
    const get = (k: string) => String(f.get(k) ?? "").trim();
    const found: Errors = {};
    if (get("full_name").length < 2) found.full_name = "Enter your full name.";
    if (!get("phone_number") && !get("email"))
      found.phone_number = "Enter a phone number or an email address so we can reply.";
    if (get("email") && !isEmail(get("email"))) found.email = "Check the email address.";
    if (get("message").length < 10) found.message = "Write at least 10 characters.";
    if (!f.get("consent")) found.consent = "Tick the box so the TroSky team can reply.";
    void send(found, {
      kind: "general",
      full_name: get("full_name"),
      phone_number: get("phone_number") || null,
      email: get("email") || null,
      message: get("message"),
      consent: true,
      source_page: window.location.pathname,
      website: get("website") || null,
    });
  }

  return (
    <>
      <form noValidate onSubmit={submit} aria-label="Send the TroSky team a question" className={formClass}>
        <div className="grid gap-5 sm:grid-cols-2">
          <Field
            name="full_name"
            label="Full name"
            autoComplete="name"
            maxLength={150}
            error={errors.full_name}
            className="sm:col-span-2"
          />
          <Field
            name="phone_number"
            label="Phone number"
            type="tel"
            inputMode="tel"
            autoComplete="tel"
            placeholder="024 123 4567"
            maxLength={20}
            hint="A phone number or an email, so we can reply."
            error={errors.phone_number}
          />
          <Field name="email" label="Email" type="email" autoComplete="email" maxLength={254} error={errors.email} />
          <div className="sm:col-span-2">
            <TextArea name="message" label="Your question" error={errors.message} />
          </div>
          <div className="sm:col-span-2">
            <Consent error={errors.consent}>I agree that the TroSky team may contact me about my question.</Consent>
          </div>
          <Honeypot />
        </div>
        <div className="mt-6 grid gap-4">
          <FormError message={errors.form} />
          <Button type="submit" size="lg" disabled={busy} className="w-full sm:w-auto">
            {busy ? "Sending…" : "Send"}
          </Button>
        </div>
      </form>
      <NoJsNote />
    </>
  );
}
