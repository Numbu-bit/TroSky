"use client";

import { MapPin, MessageCircle, UserRound } from "lucide-react";
import {
  Consent,
  Field,
  FormFooter,
  formClass,
  Honeypot,
  isEmail,
  NoJsNote,
  Sent,
  useEnquiry,
  type Errors,
} from "./fields";

/** "Would you like TroSky in your city?": shows TroSky where people want it next. */
export function CityRequestForm({ title }: { title: string }) {
  const { errors, busy, slow, reference, send } = useEnquiry();

  if (reference) {
    return <Sent title="Thank you" body="The TroSky team has received your request." reference={reference} />;
  }

  function submit(e: React.SubmitEvent<HTMLFormElement>) {
    e.preventDefault();
    const f = new FormData(e.currentTarget);
    const get = (k: string) => String(f.get(k) ?? "").trim();
    const contact = get("contact");
    const email = contact.includes("@") ? contact : "";
    const phone = email ? "" : contact;
    const found: Errors = {};
    if (get("full_name").length < 2) found.full_name = "Please enter your full name.";
    if (!contact) found.contact = "Please enter a phone number or an email address.";
    else if (email && !isEmail(email)) found.contact = "Please enter a valid email address.";
    if (get("city").length < 2) found.city = "Please enter your city or town.";
    if (!f.get("consent")) found.consent = "Please tick the box so that the TroSky team can contact you.";
    void send(found, {
      kind: "city_request",
      full_name: get("full_name"),
      phone_number: phone || null,
      email: email || null,
      city: get("city"),
      consent: true,
      source_page: window.location.pathname,
      website: get("website") || null,
    });
  }

  return (
    <>
      <form method="post" noValidate onSubmit={submit} aria-labelledby="city-form-title" className={formClass}>
        <h2 id="city-form-title" className="text-xl font-bold text-(--heading)">
          {title}
        </h2>
        <div className="mt-6 grid gap-5 sm:grid-cols-2">
          <Field
            name="full_name"
            icon={UserRound}
            label="Full name"
            autoComplete="name"
            maxLength={150}
            error={errors.full_name}
          />
          <Field
            name="city"
            icon={MapPin}
            label="City or town"
            autoComplete="address-level2"
            maxLength={80}
            error={errors.city}
          />
          <Field
            name="contact"
            icon={MessageCircle}
            label="Phone number or email address"
            autoComplete="email"
            maxLength={254}
            error={errors.contact ?? errors.phone_number}
            className="sm:col-span-2"
          />
          <div className="sm:col-span-2">
            <Consent error={errors.consent}>
              I agree that the TroSky team may contact me about TroSky in my city.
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
