# Changelog

Both entries match a GitHub Release with the arm64 APK attached (R4, R44).
Both APKs were rebuilt from the final source after the catalogue moved from
REST Countries v3.1 (retired mid-project) to the World Bank API v2, so the
code is identical except for `version` in `pubspec.yaml`.

## 1.0.1 (build 2) — 2026-12-02

### Changed

- The catalogue now reads `GET /v2/country?format=json&per_page=400` from the
  World Bank API v2 and drops the 79 `region.value == "Aggregates"` rows, so
  only real countries reach the UI (R13–R16).
- The country model nests four objects (`region`, `adminregion`, `incomeLevel`,
  `lendingType`) and parses the string `latitude`/`longitude` at the edge; the
  detail screen shows all four groups plus capital and coordinates.
- Search moved to the device: the list is downloaded once, cached, and filtered
  locally by name, capital or ISO code. `SettingsModel.regions` now lists the
  seven World Bank regions.
- `Country.flagUrl` derives a flagcdn URL because the World Bank payload has no
  flag field; an unreachable image falls back to a neutral placeholder.

### Fixed

- `api.restful-api.dev` rejects a foreign `Authorization` header with 401, so
  the trips client sends none; the token stays in secure storage and the
  catalogue path still covers the header (R29).
- The public CRUD listing is static and never includes created rows, so
  Tripbook keeps its own ids in Documents and reconciles each by id. Trips now
  survive a restart, a server-side delete is detected, and an offline load
  shows the last good collection.
- The profile photo is copied from the image picker's cache into the
  application Documents directory before its path is stored, so it survives a
  kill-and-reopen (R32).
- `Country.toJson` round-trips through `fromJson`; the offline cache uses it
  instead of a private copy of the mapping (R13).

### Added

- An **Upcoming** chip on trips whose end date is still ahead; the rule lives
  in `Trip.isUpcoming`, not in `build()` (R16).
- Tests for the World Bank envelope, the aggregate filter, the wrong-type
  failure, the new derived labels, the chip and the photo copy.

### Internal

- One class per file for the models, repositories and shared views; every
  `build()` stays under 60 lines (R34).
- `version: 1.0.1+2`; 61 offline tests.

## 1.0.0 (build 1) — 2026-12-02

### Added

- Login with validation, a disabled button in flight and a server error.
- Country catalogue with region filter, local search, pull to refresh, four
  states, a 600 px grid and an offline cache with a stale banner.
- Country detail with the four nested World Bank groups, a flag, a map link
  through `url_launcher` and "Add to my collection".
- Trips CRUD on restful-api.dev with create/edit form, date pickers,
  dropdowns, `PopScope`, delete confirmation and four states.
- Settings with dark mode, default region, profile photo permission flow and
  sign out; About with version, mode, environment, hosts and licences.
- Fake repositories for `--dart-define=USE_FAKES=true`.
- 61 offline tests, layer check, signed obfuscated release APK.
