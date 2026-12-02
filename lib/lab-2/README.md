# Tripbook — Lab 2

A production-ready Flutter REST API client: a **catalogue** of countries from
the World Bank API v2, and a **collection** of trips with full create / read /
update / delete on a hosted CRUD service. Seven screens, one `MaterialApp`, four
states on every list, storage that survives a restart, 61 offline tests, and two
signed releases.

## What it does

- **Explore** — countries from `api.worldbank.org`, downloaded once and
  filtered by name, capital or ISO code, filtered by World Bank region,
  refreshed by pull-down, a grid at 600 px, and an offline cache that shows a
  "saved 2 h ago" banner.
- **Country detail** — nested `region`, `adminregion`, `incomeLevel` and
  `lendingType` objects, capital, coordinates, a flag from flagcdn, a map link
  opened with `url_launcher`, and "Add to my collection".
- **My trips** — the user's own resource on `api.restful-api.dev`; create,
  edit, swipe or menu to delete (with a confirmation), all four states.
- **Trip form** — validators beside the fields, two date pickers, rating and
  status dropdowns, `PopScope` on a dirty form, a disabled save button in
  flight, and the saved item returned through `pop`.
- **Settings** — dark mode, default region, a profile photo behind the
  permission flow, sign out. **About** — version, build mode, environment,
  hosts, applicationId and licences.

## Screenshots

| Catalogue | My trips |
|---|---|
| ![Catalogue list](docs/list.png) | ![My trips](docs/trips.png) |

| Error + Retry | Settings | About |
|---|---|---|
| ![Error state](docs/error.png) | ![Settings](docs/settings.png) | ![About](docs/about.png) |

## Run it

```bash
cd lib/lab-2
flutter pub get

# Offline demo and the defence: no network at all.
flutter run --dart-define=USE_FAKES=true

# Real APIs with the production environment file.
flutter run --dart-define-from-file=env/prod.json

# A different host without editing a file:
flutter run --dart-define=CATALOGUE_HOST=api.worldbank.org
```

Quality gates:

```bash
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test
bash tool/check_layers.sh      # prints nothing, exits 0
```

## Architecture (five lines)

1. `lib/core/api/` — `ApiClient` owns the wire: `Uri.https`, a 10-second
   timeout, the `Authorization: Bearer` header from secure storage when the
   host accepts it, debug logging of method/path/status/time, and the
   status-to-exception mapping.
2. `lib/core/ui/` — one shared `LoadingView` / `ErrorView` / `EmptyView` /
   `StaleBanner`, and one exhaustive `apiMessage` switch over the sealed
   `ApiException` hierarchy.
3. Models are immutable with `fromJson` / `toJson` / `copyWith`; the catalogue
   model nests four `CountryGroup` objects (`region`, `adminregion`,
   `incomeLevel`, `lendingType`), and derived values (`coordinatesLabel`,
   `nights`, `isUpcoming`) live in the model.
4. One repository interface per resource with an `Http…` and a `Fake…`
   implementation; the fakes are deterministic and can fail on demand.
5. One `ChangeNotifier` per feature owns loading / error / items and never sees
   `BuildContext`; `main.dart` is the only composition root and the only place
   that picks real or fake.

```
lib/
  core/            env.dart, api/, storage/, ui/
  features/        auth/ catalogue/ trips/ settings/ shell/
  app.dart         MaterialApp, routes, theme
  main.dart        composition root (USE_FAKES)
test/              mirrors lib/, plus support/
```

## Data, storage and the wire

| What | Where |
|---|---|
| Catalogue | `https://api.worldbank.org` — `/v2/country?format=json&per_page=400` |
| Collection | `https://api.restful-api.dev/objects` — GET / POST / PUT / DELETE |
| Catalogue cache | `getApplicationDocumentsDirectory()/tripbook_catalogue.json`, with `savedAt` |
| Owned trip ids | `getApplicationDocumentsDirectory()/tripbook_trips.json`, the cache to reconcile |
| Token | `flutter_secure_storage` only |
| Settings | `shared_preferences`, read before `runApp` |
| Profile photo | copied from the picker cache into Documents by `PhotoStore` |

The APIs, their nested objects and a live CRUD check are documented in
[`docs/api.md`](docs/api.md).

`api.restful-api.dev` answers **401 to any** `Authorization` header that it did
not issue — including the token from this app's fake sign-in. The trips client
therefore opts out with `sendToken: false`; the catalogue client keeps the
header path and World Bank ignores it. The token still lives only in
`flutter_secure_storage`, and `ApiClient`'s bearer-header test covers the
capability.

The same host's public `GET /objects` returns only its fixed sample rows;
objects created with `POST /objects` are readable at `GET /objects/{id}` but do
not join that list. Tripbook therefore keeps the ids it owns in
`tripbook_trips.json` (Documents) and reconciles each one on load: a row
deleted elsewhere disappears, an unreachable one keeps its last good copy, and
a confirmed create/update/delete writes through the cache. Full CRUD is real;
discovery of rows created by *another* client is the only thing this public
service cannot offer without an account key.

## Tests

**61 tests, all green, offline, ~4 seconds.** They cover the API client's status
mapping and 10-second timeout, both models' `fromJson` (valid, wrong type,
missing coordinates, round-trip), the HTTP repositories against `MockClient`
(envelope, aggregates, 404, 500, wrong type, create/delete status codes), both
`ChangeNotifier`s (data, no connection, disposal), the form validators, the
photo copy, and the four-state widget tests for both lists including Retry.

```
$ flutter test
00:04 +61: All tests passed!
```

## Quality gates

```
$ flutter analyze
Analyzing lab-2...
No issues found! (ran in 6.6s)

$ dart format --output=none --set-exit-if-changed .
Formatted 61 files (0 changed) in 0.24 seconds.

$ bash tool/check_layers.sh
(no output, exit 0)
```

`dart format .` walks the generated `build/` tree, which contains Gradle paths
Windows cannot list; delete `build/` (it is gitignored) before the format check.
The two commands above were run that way.

## Team

| Name | Owns | GitHub |
|---|---|---|
| Arnur Ainakul | catalogue + core/api + storage, release | @arnur-ainakul2 |
| _partner (pending)_ | _to be added by week 12_ | — |

The pair is not formed yet; `TEAM.md` records the owner table, the PR workflow,
`git shortlog -sn` and the backend URLs. R1–R3 need the partner.

## Decisions

1. The World Bank API v2 for the catalogue and restful-api.dev for the
   collection: the first has four nested objects and a stable public list, the
   second has real CRUD. REST Countries v3.1 was retired during the project and
   v5 needs an account key, so the catalogue moved. *Arnur.*
2. Travel planner with ten trip fields, so the form exercises two date pickers,
   two dropdowns and a cross-field validator. *Arnur.*
3. Fake sign-in with `wrongpass`: the defence machine has no network, and one
   magic password proves the 401 path. *Arnur.*
4. A sealed `ApiException` with one exhaustive `apiMessage` switch, so a new
   subclass breaks the build until every screen has a message. *Arnur.*
5. `Http…` and `Fake…` behind an interface, chosen only in `main.dart`, so
   `USE_FAKES=true` swaps the wire layer without touching a screen. *Arnur.*
6. A JSON file in Documents as the offline cache instead of a database: one
   resource, one file, and the timestamp travels with the items. *Arnur.*
7. `provider` + `ChangeNotifier` rather than BLoC: `watch` / `read` / `select`
   map onto the course's rules and the models stay free of `BuildContext`.
   *Arnur.*
8. The picked photo is copied to Documents because `image_picker` returns a
   cache path the OS may clear. *Arnur.*
9. Obfuscated `--split-per-abi` releases with symbols archived per version, so
   the arm64 APK stays small and a phone trace can be symbolicated. *Arnur.*
10. `1.0.1+2` for the second release: both APKs were rebuilt after REST
    Countries was retired, so 1.0.0 and 1.0.1 differ by the version code and the
    release page keeps the migration visible. *Arnur.*

## Pre-release checklist (14 boxes)

| # | Check | Proof |
|---|---|---|
| 1 | `flutter analyze` is 0 issues | output above |
| 2 | `dart format .` has no diff | output above |
| 3 | Tests are green, offline, under 10 s | 61 tests, ~4 s |
| 4 | `USE_FAKES=true` runs the whole app with no network | screenshots above |
| 5 | Postman screenshots of both APIs are in `docs/` | **owner task** — requests and live status codes in `docs/api.md` |
| 6 | Version bumped at least once | `1.0.1+2` in `pubspec.yaml` |
| 7 | Release signed with the upload key | `docs/signing.txt` (`apksigner --print-certs`) |
| 8 | `--release --split-per-abi --obfuscate --split-debug-info` | `releases/v1.0.0`, `releases/v1.0.1` |
| 9 | Symbols archived per version | `releases/v1.0.0/symbols`, `releases/v1.0.1/symbols` |
| 10 | Installed from the file on a real phone over mobile data | **owner task** — arm64 APK is attached to both releases |
| 11 | Two GitHub Releases with the arm64 APK | `lab2-v1.0.0` and `lab2-v1.0.1`; the plain `v1.0.1` tag belongs to Practice 14 |
| 12 | Icon, splash, app name, INTERNET, only used permissions | `assets/branding/`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist` |
| 13 | About shows version, mode, Env.name and hosts | `docs/about.png` (release build) |
| 14 | README / TEAM / CHANGELOG / docs complete | this file, `TEAM.md`, `CHANGELOG.md`, `docs/` |

## Where the requirements live

| Requirements | Files |
|---|---|
| R5–R12, R19 | `lib/core/api/api_client.dart`, `api_exception.dart`, `lib/main.dart`, `tool/check_layers.sh` |
| R13–R16 | `lib/features/catalogue/country.dart`, `country_group.dart`, `lib/features/trips/trip*.dart` |
| R17–R20 | `lib/features/*/*_model.dart`, `lib/features/shell/home_shell.dart`, `lib/main.dart` |
| R21–R28 | `lib/features/catalogue/*_screen.dart`, `lib/features/trips/*_screen.dart`, `lib/core/ui/` |
| R29–R32 | `lib/core/storage/`, `lib/features/settings/settings_screen.dart`, `lib/features/catalogue/catalogue_cache.dart` |
| R33 | `docs/packages.md`, `pubspec.lock` |
| R34–R38 | `lib/`, `test/`, `docs/trace.md` |
| R39–R44 | `android/app/build.gradle.kts`, `lib/core/env.dart`, `releases/`, `docs/signing.txt` |
| R45 | this file, `TEAM.md`, `CHANGELOG.md` |
