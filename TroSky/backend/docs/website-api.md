# API for the public website

The public website (`TroSky/website`) reads the same database as the app,
through these endpoints. It needs one setting: `NEXT_PUBLIC_API_URL`, the
backend's address (for example `https://trosky-api.onrender.com`). Code:
`app/api/v1/website.py`, `app/services/website_service.py`.

## What the website reads

No account needed. Answers carry `Cache-Control: public, max-age=300,
stale-while-revalidate=600`; the website rebuilds these pages every five
minutes, so a change shows within about five minutes.

| Method | Path | Used for |
|---|---|---|
| GET | `/api/v1/network/cities` | `/where-we-run`: published cities, each with `route_count` |
| GET | `/api/v1/network/cities/{slug}` | `/where-we-run/{city}`: the city and the routes listed in it |
| GET | `/api/v1/network/routes/{slug}` | `/routes/{slug}`: the route and its stops, in order |
| GET | `/api/v1/network/stops/{slug}` | Route pages: `routes_from` (board here) and `routes_to` (ride to here) |
| POST | `/api/v1/enquiries` | The contact, partner, city-request, driver and account-deletion forms (202 and a `reference`) |

These answers carry **no fares, coordinates or ids**: only what the pages
print. A stop's `locality` is its address, or its city when it has none. A
city, route or stop the website may not show answers 404, the same as one
that does not exist. The network endpoints allow 600 requests a minute per
address (`website:network`).

## What is public

Nothing is public until staff publish it.

- A **city** shows once staff publish it, even before it has routes.
- A **route** shows while staff have published it, it is active, and the city
  it is listed under is published. Retiring a route takes it off the website.
- A **stop** shows while a route that shows calls at it.

## Publishing (staff, `routes:manage`)

From the admin dashboard, or:

| Method | Path | Body |
|---|---|---|
| GET | `/api/v1/admin/website/cities` | Every city, with `route_count` and `public_route_count` |
| POST | `/api/v1/admin/website/cities` | `{"name": "Kumasi", "region": "Ashanti", "published": false}`; `slug` optional |
| PATCH | `/api/v1/admin/website/cities/{id}` | Any of `name`, `region`, `published` |
| GET | `/api/v1/admin/routes/{id}/website` | The route's website state, with `is_public` and `url_path` |
| PUT | `/api/v1/admin/routes/{id}/website` | `{"city_id": "<uuid>", "published": true}` |

Steps: create the city, list each route under it with `published: true`,
then publish the city. Routes can be listed before the city goes live; they
appear together.

Publishing without a city answers 422 `ROUTE_NEEDS_CITY`; publishing a
retired route, 409 `ROUTE_INACTIVE`.

**Page addresses (slugs).** Every stop and route has one, made from its name
when it is created (a stop's city is added, then a number, when two names
clash). Existing stops and routes got theirs in migration `20261207_0026`. A
slug never changes, even when the stop or route is renamed, so links keep
working. `GET /routes` and the admin route and stop responses include it.

## The forms (`POST /api/v1/enquiries`)

`kind` chooses the fields; unknown fields are refused (422).

```json
{"kind": "general", "full_name": "Kwame Asante", "phone_number": "0241234567",
 "email": null, "message": "10 to 2000 characters", "consent": true,
 "source_page": "/contact", "website": ""}

{"kind": "partner", "full_name": "Ama Mensah", "phone_number": "0241234567",
 "email": "ama@example.com", "vehicle_count": 3, "vehicle_types": ["bus", "minibus"],
 "area": "Kasoa", "consent": true, "source_page": "/fleet-owners", "website": ""}

{"kind": "city_request", "full_name": "Efua Owusu", "phone_number": null,
 "email": "efua@example.com", "city": "Cape Coast", "consent": true,
 "source_page": "/where-we-run", "website": ""}

{"kind": "driver", "full_name": "Yaw Boateng", "phone_number": "0241234567",
 "email": null, "area": "Madina", "vehicle_access": "drives_for_owner",
 "vehicle_types": ["minibus"], "message": null, "consent": true,
 "source_page": "/drive/sign-up", "website": ""}

{"kind": "account_deletion", "full_name": "Abena Darko", "phone_number": "0241234567",
 "email": null, "account_type": "passenger", "message": null, "consent": true,
 "source_page": "/account/delete", "website": ""}
```

- `general` and `city_request` need a phone number **or** an email; `partner`
  needs both; `driver` needs a phone number (the team calls back), `area`
  (where they drive, 2 to 120 characters) and `vehicle_access`.
- `vehicle_access` (`driver`): `owns_vehicle`, `drives_for_owner` or
  `needs_vehicle`. Asking promises nothing: TroSky has no vehicles of its own,
  and every vehicle belongs to a fleet owner. The inbox returns it
  (`null` for other kinds). Ghana numbers in any format are stored as `+233...`; a bad one
  answers 422 with `phone_number` in the error's `loc`.
- `vehicle_types`: one to four of `bus`, `minibus`, `shuttle`, `sedan`, each once
  (`driver` may send none).
- `consent` must be `true`; the time is stored as `consented_at`.
- `source_page` must be a path on the site (`/contact`), never another site.
- `website` is a **honeypot**: the page keeps it hidden and empty. When it is
  filled in, the answer is the same 202 with a reference, but nothing is kept.
- 5 per hour per address (`website:enquiry`); 429 after that.
- `driver` is for people who want to drive while the app is not yet in the
  stores. Drivers still sign up and are verified in the app; this only
  collects their details for the team to call.
- `account_deletion` asks the team to delete an account: `phone_number` (the
  account's number) and `account_type` (`passenger`, `driver` or
  `fleet_owner`) are required, `message` is optional. It deletes nothing by
  itself: the team checks the account is the person's first. In the app an
  account is deleted at once (`DELETE /users/me`).
- No IP address is stored.
- Enquiries the team has closed are deleted
  `WEBSITE_ENQUIRY_RETENTION_MONTHS` (12) months after they were last handled,
  by a daily job. New and in-progress ones are kept.

## The team's inbox (staff, `complaints:manage`)

| Method | Path | |
|---|---|---|
| GET | `/api/v1/admin/website/enquiries` | Newest first; `kind`, `status`, `limit`, `offset` |
| GET | `/api/v1/admin/website/enquiries/{id}` | One enquiry |
| PATCH | `/api/v1/admin/website/enquiries/{id}` | `status` (`new`, `in_progress`, `closed`) and/or `internal_notes`; records who and when |

Each new enquiry is announced on the admin stream as `enquiry.received`
(topic `complaints`), with its id, reference and kind, and no personal details.

## CORS

The forms post from the visitor's browser, so the website's address must be
in `CORS_ALLOWED_ORIGINS`: its Render address (for example
`https://troskiconnectgh.onrender.com`) until TroSky has a domain, then the domain
with and without `www.`.
The network pages are fetched by the website's server, which needs no CORS.
