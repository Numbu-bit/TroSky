# Data for the scripts

## accra_places.csv

190 trotro places in and around Accra, Tema and Kasoa. 181 are new and 9
are already on the server under the demo seed's codes (`already_on_server`
names the stop there). `scripts/import_stops.py` adds them as stops, and
the demo seed (`scripts/seed_demo_data.py`) takes the stops on the road to
Kasoa from it.

| Column | What it holds |
| --- | --- |
| `name`, `code`, `city`, `region` | As in `StopCreateRequest`. Codes are unique, 20 characters at most. |
| `latitude`, `longitude` | The position, in degrees. |
| `other_names` | Other spellings, separated by `; ` (`Kwame Nkrumah Circle; Nkrumah Circle`). Search finds a stop by these too. |
| `source`, `source_ref` | Where the position comes from, and its id or name there. |
| `checked_against` | How far the other source puts the same place, or `one source` when only one has it. |
| `already_on_server` | The name of the stop already on the server, for the 9 places it has. |

### Where the positions come from

- **World Bank, Accra trotro survey (2015).** A survey of Accra's trotro
  routes and terminals, published by the World Bank under the
  [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/)
  licence (CC BY 4.0). `source_ref` gives its terminal id (`T2880`).
- **OpenStreetMap.** © OpenStreetMap contributors, available under the
  [Open Database Licence](https://opendatacommons.org/licenses/odbl/) (ODbL).
  "OpenStreetMap (2020 copy)" means a 2020 copy of its trotro data.

Keep both credits wherever this list, or stops taken from it, is shared or
shown.

### How far to trust it

Many positions mark the middle of an area or a market, not the roadside spot
where trotros stop. `one source` means nobody else confirms the place.
Pickup by GPS depends on these positions, so someone local should check each
stop, and move it if needed (`PATCH /admin/stops/{id}`), when a route through
it goes live.

Add stops together with a route and trips that serve them. Passengers do not
see a stop until an active route uses it, so a stop on its own only waits
for the operations team.
