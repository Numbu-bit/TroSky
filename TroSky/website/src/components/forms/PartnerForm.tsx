"use client";

import { Button } from "@/components/ui/Button";
import type { PartnerEnquiry } from "@/lib/api/client";
import {
  Consent,
  Field,
  FormError,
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

/** Fleet owner sign-up (/fleet-owners): one vehicle or many. The TroSky team sets owners up directly. */
export function PartnerForm() {
  const { errors, busy, reference, send } = useEnquiry();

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
    if (get("full_name").length < 2) found.full_name = "Enter your full name.";
    if (!get("phone_number")) found.phone_number = "Enter your phone number.";
    if (!isEmail(get("email"))) found.email = "Enter your email address.";
    if (!Number.isInteger(count) || count < 1 || count > 10000)
      found.vehicle_count = "Enter how many vehicles you have.";
    if (types.length === 0) found.vehicle_types = "Choose at least one vehicle type.";
    if (get("area").length < 2) found.area = "Enter the area your vehicles run in.";
    if (!f.get("consent")) found.consent = "Tick the box so the TroSky team can contact you.";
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
      <form noValidate onSubmit={submit} aria-labelledby="partner-form-title" className={formClass}>
        <h2 id="partner-form-title" className="text-xl font-bold text-(--heading)">
          Tell us about your vehicles
        </h2>
        <div className="mt-6 grid gap-5 sm:grid-cols-2">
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
            error={errors.phone_number}
          />
          <Field name="email" label="Email" type="email" autoComplete="email" maxLength={254} error={errors.email} />
          <Field
            name="vehicle_count"
            label="Number of vehicles"
            type="number"
            inputMode="numeric"
            min={1}
            max={10000}
            error={errors.vehicle_count}
          />
          <Field name="area" label="Area" hint="Where your vehicles run" maxLength={120} error={errors.area} />
          <VehicleTypes legend="Vehicle types" error={errors.vehicle_types} className="sm:col-span-2" />
          <div className="sm:col-span-2">
            <Consent error={errors.consent}>
              I agree that the TroSky team may contact me about partnering with TroSky.
            </Consent>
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
