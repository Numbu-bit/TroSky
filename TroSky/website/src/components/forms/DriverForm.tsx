"use client";

import { Mail, MapPin, Phone, UserRound } from "lucide-react";
import type { DriverEnquiry } from "@/lib/api/client";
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
  VehicleTypes,
  type Errors,
} from "./fields";

type VehicleId = NonNullable<DriverEnquiry["vehicle_types"]>[number];
type VehicleAccess = DriverEnquiry["vehicle_access"];

/**
 * The vehicle question. It only asks: TroSky has no vehicles of its own (every
 * vehicle is a fleet owner's), so no answer promises the driver a vehicle.
 */
const vehicleAccess: { id: VehicleAccess; label: string }[] = [
  { id: "owns_vehicle", label: "Yes, I own a vehicle" },
  { id: "drives_for_owner", label: "Yes, I drive for a fleet owner" },
  { id: "needs_vehicle", label: "No, I do not have a vehicle yet" },
];

/**
 * Driver sign-up (/drive/sign-up) while the app is not in the stores: people
 * who want to drive leave their details, and the TroSky team calls them back.
 * Drivers still sign up and are verified in the app.
 */
export function DriverForm({ title, lead }: { title: string; lead?: string }) {
  const { errors, busy, slow, reference, send } = useEnquiry();

  if (reference) {
    return (
      <Sent
        title="Thank you"
        body="The TroSky team will call you when you can sign up to drive."
        reference={reference}
      />
    );
  }

  function submit(e: React.SubmitEvent<HTMLFormElement>) {
    e.preventDefault();
    const f = new FormData(e.currentTarget);
    const get = (k: string) => String(f.get(k) ?? "").trim();
    const found: Errors = {};
    if (get("full_name").length < 2) found.full_name = "Please enter your full name.";
    if (!get("phone_number"))
      found.phone_number = "Please enter your phone number so that the TroSky team can call you.";
    if (get("email") && !isEmail(get("email"))) found.email = "Please enter a valid email address.";
    if (get("area").length < 2) found.area = "Please enter the town or area where you drive.";
    const access = vehicleAccess.find((a) => a.id === get("vehicle_access"))?.id;
    if (!access) found.vehicle_access = "Please select whether you have a vehicle.";
    if (!f.get("consent")) found.consent = "Please tick the box so that the TroSky team can contact you.";
    if (!access) return void send(found, null);
    void send(found, {
      kind: "driver",
      full_name: get("full_name"),
      phone_number: get("phone_number"),
      email: get("email") || null,
      area: get("area"),
      vehicle_access: access,
      vehicle_types: f.getAll("vehicle_types").map(String) as VehicleId[],
      message: get("message") || null,
      consent: true,
      source_page: window.location.pathname,
      website: get("website") || null,
    });
  }

  return (
    <>
      <form method="post" noValidate onSubmit={submit} aria-labelledby="driver-form-title" className={formClass}>
        <h2 id="driver-form-title" className="text-xl font-bold text-(--heading)">
          {title}
        </h2>
        {lead && <p className="mt-2 text-[16px] leading-7 text-(--muted)">{lead}</p>}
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
            label="Email address (optional)"
            type="email"
            autoComplete="email"
            maxLength={254}
            error={errors.email}
          />
          <Field
            name="area"
            icon={MapPin}
            label="Where you drive"
            hint="Enter a town or area, for example Madina."
            autoComplete="address-level2"
            maxLength={120}
            error={errors.area}
            className="sm:col-span-2"
          />
          <fieldset
            className="sm:col-span-2"
            aria-describedby={errors.vehicle_access ? "vehicle_access-error" : undefined}
          >
            <legend className="text-sm font-medium text-(--heading)">Do you have a vehicle to drive?</legend>
            <div className="mt-2 grid gap-2">
              {vehicleAccess.map((a) => (
                <label
                  key={a.id}
                  className="flex min-h-12 cursor-pointer items-center gap-3 rounded-xl border border-(--border) px-4 py-2 text-[15px] text-(--heading) has-checked:border-route has-checked:bg-emerald/12 has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-emerald"
                >
                  <input
                    type="radio"
                    name="vehicle_access"
                    value={a.id}
                    className="size-4 shrink-0 accent-route focus-visible:outline-none"
                  />
                  {a.label}
                </label>
              ))}
            </div>
            {errors.vehicle_access && (
              <p id="vehicle_access-error" className="mt-1.5 text-sm font-medium text-danger">
                {errors.vehicle_access}
              </p>
            )}
          </fieldset>
          <VehicleTypes legend="Vehicle types you drive or can drive (optional)" className="sm:col-span-2" />
          <TextArea name="message" label="Additional information (optional)" rows={3} className="sm:col-span-2" />
          <div className="sm:col-span-2">
            <Consent error={errors.consent}>
              I agree that the TroSky team may contact me about driving with TroSky.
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
