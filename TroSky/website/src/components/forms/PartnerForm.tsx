"use client";

import { Bus, Mail, MapPin, Phone, UserRound } from "lucide-react";
import type { PartnerEnquiry } from "@/lib/api/client";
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
  VehicleTypes,
  type Errors,
} from "./fields";

type VehicleId = PartnerEnquiry["vehicle_types"][number];

/** Fleet owner sign-up (/fleet-owners/sign-up): one vehicle or many. The TroSky team sets owners up directly. */
export function PartnerForm() {
  const { errors, busy, slow, reference, send } = useEnquiry();

  if (reference) {
    return (
      <Sent title="Thank you" body="The TroSky team will contact you to set up your vehicles." reference={reference} />
    );
  }

  function submit(e: React.SubmitEvent<HTMLFormElement>) {
    e.preventDefault();
    const f = new FormData(e.currentTarget);
    const get = (k: string) => String(f.get(k) ?? "").trim();
    const types = f.getAll("vehicle_types").map(String) as VehicleId[];
    const count = Number(get("vehicle_count"));
    const found: Errors = {};
    if (get("full_name").length < 2) found.full_name = "Please enter your full name.";
    if (!get("phone_number")) found.phone_number = "Please enter your phone number.";
    if (!isEmail(get("email"))) found.email = "Please enter a valid email address.";
    if (!Number.isInteger(count) || count < 1 || count > 10000)
      found.vehicle_count = "Please enter the number of vehicles you have.";
    if (types.length === 0) found.vehicle_types = "Please select at least one vehicle type.";
    if (get("area").length < 2) found.area = "Please enter the area where your vehicles operate.";
    if (!f.get("consent")) found.consent = "Please tick the box so that the TroSky team can contact you.";
    void send(found, {
      kind: "partner",
      full_name: get("full_name"),
      phone_number: get("phone_number"),
      email: get("email"),
      vehicle_count: count,
      vehicle_types: types,
      area: get("area"),
      consent: true,
      source_page: window.location.pathname,
      website: get("website") || null,
    });
  }

  return (
    <>
      <form method="post" noValidate onSubmit={submit} aria-labelledby="partner-form-title" className={formClass}>
        <h2 id="partner-form-title" className="type-h3 text-(--heading)">
          Tell us about your vehicles
        </h2>
        <p className="mt-2 text-[16px] leading-7 text-(--muted)">
          The TroSky team uses your details to contact you about setting up your vehicles.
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
            label="Phone number"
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
            label="Email address"
            type="email"
            autoComplete="email"
            maxLength={254}
            error={errors.email}
          />
          <Field
            name="vehicle_count"
            icon={Bus}
            label="Number of vehicles"
            type="number"
            inputMode="numeric"
            min={1}
            max={10000}
            error={errors.vehicle_count}
          />
          <Field
            name="area"
            icon={MapPin}
            label="Area"
            hint="Enter the area where your vehicles operate."
            maxLength={120}
            error={errors.area}
          />
          <VehicleTypes legend="Vehicle types" error={errors.vehicle_types} className="sm:col-span-2" />
          <div className="sm:col-span-2">
            <Consent error={errors.consent}>
              I agree that the TroSky team may contact me about partnering with TroSky.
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
