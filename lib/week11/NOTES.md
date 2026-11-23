# Practice 11 — NOTES

## Postman
- `GET /users` → 200, `application/json`, list of 10 users. `GET /users/1` → one object.
- `GET /users?id=3` → list of one, not an object.
- `GET /users/999` → **404**, body `{}`.
- `POST /users` with JSON → **201**, the server echoes my body and adds `id: 11`.

| field | JSON | Dart | nullable? |
|---|---|---|---|
| id | number | int | no |
| name, username, email, phone | string | String | no (`phoneDigits` getter strips non-digits) |
| website | string | String? | yes, the only optional one |
| address | object | Address | no |
| company | object | record `({name, catchPhrase})` | no |
| address.street/suite/city/zipcode | string | String | no |
| address.geo | object | Geo | no |
| geo.lat / geo.lng | string ("-37.3159") | double | no, `double.parse` |

## Broke it on purpose
- `lat as double` → `type 'String' is not a subtype of type 'double'`. Server sends a string; put `double.parse` back.
- `_check` without 404 → `getById(999)` decodes `{}` and fails on `id` as `BadResponseException`: right class, wrong cause. Status must be checked before the body. Restored.
- Removed the `BadResponseException()` arm → compile error, switch not exhaustive (sealed class). Restored.
- Host `.typicode.co` → `NoConnectionException`, Offline view with Retry in ~0.04 s (42 ms). Fixed host, Retry worked.

## No network (Windows desktop, DevTools → Network)
- Network disabled → requests fail at once: DevTools shows `Error` in 1–2 ms (27–54 ms in an earlier run), Offline view appears immediately (< 1 s).
- Request that never gets an answer (host `10.255.255.1`) → no status. Offline view appeared after 10.02 s by stopwatch (the 10 s timeout). DevTools shows 21 s for that row because the OS keeps the connection open after the app gave up at 10 s.
- Screenshots: `screenshot_timeout.png`, `screenshot_200.png`.