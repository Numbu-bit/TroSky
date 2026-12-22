"""Live-trip links opened by family and friends: no account needed.

``GET /api/v1/shared-trips/{token}`` is the data; ``GET /share/{token}`` is a
small page that shows it in any browser, for people without the app: a
live map, the ETA and the trip. Both answer 404 for a link that was never
valid, and 410 once it has stopped (``details.reason`` says why: expired,
stopped by the passenger, arrived, ended or cancelled).

Messaging apps (WhatsApp, Telegram, X) turn a ``/share`` link into a preview
card from the page's Open Graph and Twitter tags. Every trip gets the same
card, the picture at ``/share/link-preview.png`` and generic words, never a
name, route or place: anyone the link is forwarded to sees it. ``noindex``
keeps search engines out.
"""

from __future__ import annotations

import html
import pathlib
from typing import Annotated

from fastapi import APIRouter, Depends, Path, Request
from fastapi.responses import FileResponse, HTMLResponse

from app.api.common_dependencies import DbSession, RedisClient
from app.core.config import get_settings
from app.core.ratelimit import rate_limit
from app.schemas.trip import (
    SharedStopPointResponse,
    SharedTripLocationResponse,
    SharedTripResponse,
    TripVehicleResponse,
)
from app.services.trip_share_service import TripShareService, first_name

router = APIRouter()
page_router = APIRouter(include_in_schema=False)

Token = Annotated[str, Path(min_length=20, max_length=80, pattern=r"^[A-Za-z0-9_-]+$")]

# The preview card's picture, 1200 x 630, the same for every trip. Apps keep
# a copy for days, so a changed picture needs a new file name, here and in
# the route below.
_PREVIEW_IMAGE = pathlib.Path(__file__).resolve().parents[2] / "static" / "share-link-preview.png"


def trip_share_url(request: Request, token: str) -> str:
    """The page that opens a shared trip, on our own domain once
    ``TRIP_SHARE_BASE_URL`` is set."""
    base = get_settings().TRIP_SHARE_BASE_URL
    if base:
        return f"{base.rstrip('/')}/{token}"
    return str(request.url_for("shared_trip_page", token=token))


def get_trip_share_service(db: DbSession, redis: RedisClient) -> TripShareService:
    return TripShareService(db, redis)


TripShareServiceDep = Annotated[TripShareService, Depends(get_trip_share_service)]


@router.get(
    "/{token}",
    response_model=SharedTripResponse,
    dependencies=[Depends(rate_limit("shared_trips:read"))],
)
async def get_shared_trip(token: Token, service: TripShareServiceDep) -> SharedTripResponse:
    """A shared trip as its link shows it. Public: the token is the key."""
    shared = await service.open_link(token)
    summary = shared.summary
    vehicle = None
    if summary.vehicle_registration_number and summary.vehicle_type:
        vehicle = TripVehicleResponse(
            registration_number=summary.vehicle_registration_number,
            type=summary.vehicle_type,
            make_model=summary.vehicle_make_model,
            capacity=summary.vehicle_capacity,
        )
    location = None
    if shared.location is not None:
        location = SharedTripLocationResponse(
            latitude=shared.location.latitude,
            longitude=shared.location.longitude,
            updated_at=shared.location.recorded_at,
            is_stale=shared.location.is_stale,
        )
    return SharedTripResponse(
        trip_id=summary.trip_id,
        status=summary.status,
        route_name=summary.route_name,
        driver_first_name=first_name(summary.driver_name),
        boarding_stop_name=shared.boarding_stop_name,
        alighting_stop_name=shared.alighting_stop_name,
        alighting_stop_location=(
            SharedStopPointResponse(
                latitude=shared.alighting_point[0], longitude=shared.alighting_point[1]
            )
            if shared.alighting_point
            else None
        ),
        scheduled_departure_at=summary.scheduled_departure_at,
        scheduled_arrival_at=summary.scheduled_arrival_at,
        vehicle=vehicle,
        location=location,
        minutes_to_dropoff=shared.minutes_to_dropoff,
        expires_at=shared.expires_at,
    )


# Before /share/{token}, which would otherwise take the file name for a token
# and answer 422.
@page_router.get("/share/link-preview.png", name="shared_trip_preview_image")
async def shared_trip_preview_image() -> FileResponse:
    """The picture on a shared link's preview card."""
    return FileResponse(
        _PREVIEW_IMAGE,
        media_type="image/png",
        headers={"Cache-Control": "public, max-age=604800"},
    )


@page_router.get("/share/{token}", response_class=HTMLResponse)
async def shared_trip_page(token: Token, request: Request) -> HTMLResponse:
    # The token only reaches the page through the regex-checked path
    # parameter above, so it is safe to embed; everything shown is fetched
    # by the page and written with textContent, never as HTML. The token
    # goes in last, so nothing in it is taken for another placeholder.
    page = (
        _PAGE.replace("__API__", get_settings().API_PREFIX)
        .replace("__IMAGE__", html.escape(_preview_image_url(request)))
        .replace("__TOKEN__", token)
    )
    return HTMLResponse(page)


def _preview_image_url(request: Request) -> str:
    """The picture's full address, which preview cards need. Behind Render's
    proxy the app sees plain HTTP (Uvicorn trusts no forwarded headers
    there), so the scheme comes from X-Forwarded-Proto. A client that fakes
    it only changes the address in its own copy of the page."""
    url = request.url_for("shared_trip_preview_image")
    if request.headers.get("x-forwarded-proto") == "https":
        url = url.replace(scheme="https")
    return str(url)


_PAGE = """<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<title>TroSky live trip</title>
<meta name="description"
      content="Follow this trip live: where the vehicle is and roughly when it reaches the stop.">
<!-- The link's preview card: the same for every trip, no name, route or place. -->
<meta property="og:type" content="website">
<meta property="og:site_name" content="TroSky">
<meta property="og:title" content="TroSky live trip">
<meta property="og:description"
      content="Follow this trip live: where the vehicle is and roughly when it reaches the stop.">
<meta property="og:image" content="__IMAGE__">
<meta property="og:image:type" content="image/png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt"
      content="The TroSky logo, the words Follow this trip live, and a vehicle on a line of stops.">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="TroSky live trip">
<meta name="twitter:description"
      content="Follow this trip live: where the vehicle is and roughly when it reaches the stop.">
<meta name="twitter:image" content="__IMAGE__">
<meta name="twitter:image:alt"
      content="The TroSky logo, the words Follow this trip live, and a vehicle on a line of stops.">
<link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css"
      integrity="sha384-sHL9NAb7lN7rfvG5lfHpm643Xkcjzp4jFvuavGOndn6pjVqS6ny56CAt3nsEVT4H"
      crossorigin="anonymous">
<style>
  :root { --bg:#f6f7f9; --card:#fff; --ink:#14181f; --muted:#5b6472; --accent:#0a7d4f; }
  @media (prefers-color-scheme: dark) {
    :root { --bg:#0f1216; --card:#181c22; --ink:#e8ebf0; --muted:#9aa3b2; --accent:#3ccf8e; }
    /* OpenStreetMap has no dark tiles: darken the light ones. */
    #livemap .leaflet-tile-pane { filter: invert(1) hue-rotate(180deg) brightness(.85); }
  }
  body { margin:0; font:16px/1.5 system-ui, sans-serif; background:var(--bg); color:var(--ink); }
  main { max-width:30rem; margin:0 auto; padding:1.25rem 1rem; }
  .card { background:var(--card); border-radius:14px; padding:1.1rem 1.2rem; margin-bottom:.9rem; }
  h1 { font-size:1.25rem; margin:.2rem 0 .1rem; }
  .muted { color:var(--muted); font-size:.92rem; }
  .big { font-size:2rem; font-weight:700; color:var(--accent); }
  dl { display:grid; grid-template-columns:auto 1fr; gap:.3rem .9rem; margin:0; }
  dt { color:var(--muted); }
  dd { margin:0; }
  a.button { display:inline-block; margin-top:.6rem; padding:.55rem .9rem; border-radius:10px;
             background:var(--accent); color:#fff; text-decoration:none; font-weight:600; }
  #livemap { height:16rem; border-radius:10px; }
</style>
</head>
<body>
<main>
  <div class="card">
    <div class="muted">TroSky live trip</div>
    <h1 id="headline">Loading&hellip;</h1>
    <div class="muted" id="route"></div>
  </div>
  <div class="card" id="map-card" hidden><div id="livemap" role="img"
       aria-label="Map of where the vehicle is now"></div></div>
  <div class="card" id="eta-card" hidden>
    <div class="muted" id="eta-label"></div>
    <div class="big" id="eta"></div>
    <div class="muted" id="seen"></div>
    <a class="button" id="map" target="_blank" rel="noopener" hidden>Open in Google Maps</a>
  </div>
  <div class="card">
    <dl>
      <dt>From</dt><dd id="from"></dd>
      <dt>To</dt><dd id="to"></dd>
      <dt>Departs</dt><dd id="departs"></dd>
      <dt>Vehicle</dt><dd id="vehicle"></dd>
      <dt>Driver</dt><dd id="driver"></dd>
    </dl>
  </div>
  <p class="muted" id="footer"></p>
</main>
<script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"
        integrity="sha384-cxOPjt7s7Iz04uaHJceBmS+qpjv2JkIHNVcuOrM+YHwZOmJGBXI00mdUXEq65HTH"
        crossorigin="anonymous"></script>
<script>
const token = "__TOKEN__";
const $ = (id) => document.getElementById(id);
const statusText = {
  scheduled: "hasn't set off yet", boarding: "is boarding", in_progress: "is on the way",
  paused: "has stopped for a moment", completed: "has arrived", cancelled: "was cancelled",
};
const endedText = {
  expired: "This link has expired.",
  stopped: "This trip is no longer being shared.",
  arrived: "They have arrived.",
  ended: "This trip has ended.",
  cancelled: "This trip was cancelled.",
};
let map = null, bus = null, stop = null;
function showMap(where, dropoff) {
  // Without the map library (offline CDN), the Google Maps link still works.
  if (typeof L === "undefined") return;
  $("map-card").hidden = false;
  const at = [where.latitude, where.longitude];
  if (!map) {
    map = L.map("livemap").setView(at, 15);
    // OpenStreetMap's own tiles: free for light use like this, with credit.
    L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
      maxZoom: 19,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>' +
                   " contributors",
    }).addTo(map);
    const accent = getComputedStyle(document.documentElement).getPropertyValue("--accent").trim();
    bus = L.circleMarker(at, { radius: 9, color: "#fff", weight: 3, fillColor: accent,
                               fillOpacity: 1 }).addTo(map).bindTooltip("Vehicle");
    if (dropoff) {
      stop = L.circleMarker([dropoff.latitude, dropoff.longitude], { radius: 7, color: accent,
        weight: 3, fillColor: "#fff", fillOpacity: 1 }).addTo(map).bindTooltip("Gets off here");
      map.fitBounds(L.latLngBounds([at, [dropoff.latitude, dropoff.longitude]]),
                    { padding: [30, 30], maxZoom: 16 });
    }
  } else {
    bus.setLatLng(at);
    if (!map.getBounds().contains(at)) map.panTo(at);
  }
}
function time(iso) {
  return new Date(iso).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
}
async function refresh() {
  let response;
  try { response = await fetch("__API__/shared-trips/" + token, { cache: "no-store" }); }
  catch (e) { $("footer").textContent = "Can't reach TroSky. Retrying..."; return true; }
  if (response.status === 404 || response.status === 410) {
    let reason = null;
    if (response.status === 410) {
      try { reason = (await response.json()).error.details.reason; } catch (e) { reason = null; }
    }
    $("headline").textContent = response.status === 404 ? "This link isn't valid."
      : (endedText[reason] || "This trip is no longer being shared.");
    $("route").textContent = ""; $("eta-card").hidden = true; $("map-card").hidden = true;
    $("footer").textContent = "";
    return false;
  }
  if (!response.ok) { $("footer").textContent = "Couldn't refresh. Retrying..."; return true; }
  const trip = await response.json();
  $("headline").textContent = "The trip " + (statusText[trip.status] || trip.status);
  $("route").textContent = trip.route_name;
  $("from").textContent = trip.boarding_stop_name;
  $("to").textContent = trip.alighting_stop_name;
  $("departs").textContent = time(trip.scheduled_departure_at);
  $("vehicle").textContent = trip.vehicle
    ? [trip.vehicle.make_model, trip.vehicle.registration_number].filter(Boolean).join(" · ")
    : "Not assigned yet";
  $("driver").textContent = trip.driver_first_name || "Not assigned yet";
  const where = trip.location;
  $("eta-card").hidden = !where;
  if (!where) $("map-card").hidden = true;
  if (where) {
    $("eta-label").textContent = "Arrives at " + trip.alighting_stop_name + " in about";
    $("eta").textContent = trip.minutes_to_dropoff === null ? "—"
      : trip.minutes_to_dropoff + " min";
    $("seen").textContent = (where.is_stale ? "Last seen " : "Updated ") + time(where.updated_at);
    const link = $("map");
    link.href = "https://www.google.com/maps?q=" + where.latitude + "," + where.longitude;
    link.hidden = false;
    showMap(where, trip.alighting_stop_location);
  }
  $("footer").textContent = "Link valid until " + new Date(trip.expires_at).toLocaleString();
  return trip.status !== "completed" && trip.status !== "cancelled";
}
(async function loop() { if (await refresh()) setTimeout(loop, 15000); })();
</script>
</body>
</html>
"""
