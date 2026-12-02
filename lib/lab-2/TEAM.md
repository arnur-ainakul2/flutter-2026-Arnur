# Team — Lab 2, Tripbook

> **Status of the pair.** Pairs are fixed by the end of week 12. This
> repository currently has one contributor, so the reviewer column and the
> 35 % rule (R3) cannot be satisfied yet. Fill the partner row and the reviewer
> column before the defence; everything else in this file is final.

## 1. Owners

Every folder under `lib/` and `test/` has one owner and one reviewer. Each
person owns at least one feature end-to-end and one shared area.

| Path | Owner | Reviewer |
|---|---|---|
| `lib/core/api/` | Arnur Ainakul | _partner (pending)_ |
| `lib/core/storage/` | Arnur Ainakul | _partner (pending)_ |
| `lib/core/ui/` | Arnur Ainakul | _partner (pending)_ |
| `lib/core/env.dart` | Arnur Ainakul | _partner (pending)_ |
| `lib/features/auth/` | Arnur Ainakul | _partner (pending)_ |
| `lib/features/catalogue/` | Arnur Ainakul | _partner (pending)_ |
| `lib/features/trips/` | Arnur Ainakul | _partner (pending)_ |
| `lib/features/settings/` | Arnur Ainakul | _partner (pending)_ |
| `lib/features/shell/` | Arnur Ainakul | _partner (pending)_ |
| `lib/app.dart`, `lib/main.dart` | Arnur Ainakul | _partner (pending)_ |
| `test/` | Arnur Ainakul | _partner (pending)_ |
| Release, signing, checklist | Arnur Ainakul | _partner (pending)_ |

## 2. Workflow

- Branches are named `feature/<name>`, one branch per feature or fix.
- Nothing reaches `main` without a pull request reviewed by the other person.
- The reviewer leaves at least one comment that changes the code or the
  reasoning; the author merges after the comment is resolved.
- Commit messages name the change (`add offline cache for trips`), never
  `fix`, `wip` or `final`.
- `flutter analyze`, `flutter test` and `tool/check_layers.sh` run before a PR
  is opened; the PR description pastes their output.

The current history is on `main` because the pair is not formed yet; it has to
be moved behind pull requests before the defence (R2).

## 3. Contributions

`git shortlog -sn` on the day this file was written:

```
    50  Arnur Ainakul
     1  arnur-ainakul2
```

R3 requires neither name below 35 %; with one contributor this is 100 % / 0 %
and is **blocked on the partner**.

## 4. Backend

| Resource | Service | Base URL |
|---|---|---|
| Catalogue (public, read-only) | World Bank API v2 | `https://api.worldbank.org` |
| Collection (full CRUD) | restful-api.dev | `https://api.restful-api.dev` |

Both are HTTPS, so no cleartext exception is needed. The app writes
`data.kind = "trip"` on every row it creates so the service's sample objects
never appear in the collection. The public `GET /objects` list is static, so
Tripbook keeps its own row ids in Documents and re-reads each by id; the CRUD
calls still go to the server. The catalogue endpoints and the CRUD status
codes are recorded in [`docs/api.md`](docs/api.md).

## 5. Decisions

Each decision has one owner who can defend it.

1. **World Bank API v2 for the catalogue, restful-api.dev for the collection** —
   the catalogue nests `region`, `adminregion`, `incomeLevel` and `lendingType`
   and needs no key; the collection has real POST/PUT/DELETE. REST Countries
   v3.1 was retired mid-project and v5 requires an account key, so the
   catalogue moved. *Arnur.*
2. **Travel planner, ten trip fields** — country, dates, budget, notes, rating,
   status, id, createdAt plus the country code and name; enough for a form with
   two date pickers, two dropdowns and a validator. *Arnur.*
3. **Fake sign-in with `wrongpass`** — the lab allows a fake, the defence has
   no network, and one magic password proves the 401 path end-to-end. *Arnur.*
4. **A sealed `ApiException` with one exhaustive `apiMessage` switch** — adding
   a subclass breaks the build until every screen has a message (R6, R22).
   *Arnur.*
5. **`Http…` and `Fake…` behind an interface, chosen only in `main.dart`** —
   `USE_FAKES=true` swaps the whole wire layer without touching a screen.
   *Arnur.*
6. **A JSON file in Documents as the offline cache, not a database** — one
   resource, one file, and the stale flag comes back with the timestamp.
   *Arnur.*
7. **`provider` + `ChangeNotifier`, no BLoC** — the course's `watch`/`read`/
   `select` rules map directly onto it and the models stay free of
   `BuildContext`. *Arnur.*
8. **The picked photo is copied to Documents** — `image_picker` returns a cache
   path the OS may clear; a profile photo is user data (R32). *Arnur.*
9. **Obfuscated `--split-per-abi` releases with symbols archived per version** —
   the arm64 APK is small and a stack trace from the phone can be symbolicated.
   *Arnur.*
10. **Version `1.0.1+2` for the second release** — both APKs were rebuilt after
    the catalogue moved to the World Bank API, so 1.0.0 and 1.0.1 differ by the
    version code and the second release records the migration. *Arnur.*
