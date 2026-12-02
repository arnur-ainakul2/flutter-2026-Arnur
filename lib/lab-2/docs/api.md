# APIs — the two resources

Both are public HTTPS services, so the release build needs no cleartext
exception and no local server. The host names live in `lib/core/env.dart` and
are overridable with `--dart-define` / `--dart-define-from-file`.

## Catalogue — World Bank API v2

`https://api.worldbank.org`

| What | Request |
|---|---|
| All countries | `GET /v2/country?format=json&per_page=400` |

The response is a two-element array: `[meta, rows]`. `rows` mixes 217 real
countries with 79 aggregates ("Africa", "Arab World", …). An aggregate row has
`region.value == "Aggregates"`; the repository drops those rows, so the app
never shows an aggregate as a country.

Nested objects used by the model: `region { id, iso2code, value }`,
`adminregion { … }`, `incomeLevel { … }`, `lendingType { … }`. Flat fields:
`id`, `iso2Code`, `name`, `capitalCity`, `longitude`, `latitude` (the last two
arrive as strings and are parsed to `double?` at the edge).

The free World Bank API has no server-side search endpoint. The repository
downloads the full list once (about 114 KB) and filters it on the device by
name, capital or ISO code; the region dropdown compares `region.value` after
trimming. The full list is cached in Documents, so the same filter works
offline.

A real single-country response is saved in
[`worldbank-kazakhstan.json`](worldbank-kazakhstan.json) (HTTP 200, fetched
2026-12-01), and a five-row list sample in
[`worldbank-countries.json`](worldbank-countries.json).

Flags are not part of the World Bank payload; `Country.flagUrl` derives
`https://flagcdn.com/w320/{iso2}.png` from the ISO-2 code, and the widget shows
a neutral placeholder if flagcdn is unreachable.

## Collection — restful-api.dev

`https://api.restful-api.dev`

The service stores `{ id, name, data }` objects. Tripbook writes
`data.kind = "trip"` and ignores every row whose `kind` is different, so the
public sample objects never appear in the collection.

| Operation | Request | Expected |
|---|---|---|
| Read all | `GET /objects` | 200, JSON array |
| Read one | `GET /objects/{id}` | 200; 404 when gone |
| Create | `POST /objects` with `{name, data}` | 200 (the service does not use 201) |
| Update | `PUT /objects/{id}` with `{name, data}` | 200 |
| Delete | `DELETE /objects/{id}` | 200 (the code also accepts 204) |

The public `GET /objects` is a fixed sample collection: a row created with
`POST /objects` answers at `GET /objects/{id}` but never appears in that list.
Tripbook stores the ids it created in `tripbook_trips.json` and reconciles
them on load; the app's own collection therefore survives a restart and a
delete from another client is detected as a 404. The authenticated service
would list them directly, but it needs an account key, which this build does
not use.

### Live check, 2026-12-01

```
POST   /objects       -> 200, id ff808181a2289a8e01a232e9b1a74501
PUT    /objects/{id}  -> 200
DELETE /objects/{id}  -> 200
GET    /objects/{id}  -> 404
```

Request and response bodies: [`restful-api-created.json`](restful-api-created.json).
The sample list response is in [`restful-api-objects.json`](restful-api-objects.json).

This host rejects any foreign credential: sending an `Authorization: Bearer`
header returns **401** even on `GET /objects`, while the same request without
the header returns 200. The trips client therefore sets `sendToken: false`
(see `lib/main.dart`); the app's token is a local fake and this service issued
none.

## Postman

The lab asks for Postman screenshots of both APIs in `docs/`. The requests
above are the ones to save: `GET /v2/country` for the catalogue, and
GET/POST/PUT/DELETE for the collection. `docs/api.md` records the status codes
the app expects; the screenshots are an owner task (see the checklist in the
README).
