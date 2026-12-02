# A planted crash, annotated (R38)

## The defect

`Country.fromJson` reads the nested `region` object with a cast:

```dart
region: CountryGroup.fromJson(
  json['region'] as Map<String, dynamic>? ?? const {},
),
```

The World Bank always sends an object there, but a broken proxy, a mock or a
changed contract can send a string. With the repository's guard removed, the
app dies with this trace (`dart run tool/planted_crash.dart`):

```
type 'String' is not a subtype of type 'Map<String, dynamic>?' in type cast
#0      new Country.fromJson (package:tripbook/features/catalogue/country.dart:38:22)
#1      main (file:///C:/Users/ARnur/Desktop/Flutter%20development/flutter-2026-Arnur/lib/lab-2/tool/planted_crash.dart:22:11)
#2      _delayEntrypointInvocation.<anonymous closure> (dart:isolate-patch/isolate_patch.dart:313:19)
#3      _RawReceivePort._handleMessage (dart:isolate-patch/isolate_patch.dart:192:12)
```

## Reading it

| Piece | Value |
|---|---|
| Message | `type 'String' is not a subtype of type 'Map<String, dynamic>?' in type cast` |
| First own frame | `new Country.fromJson` at `lib/features/catalogue/country.dart:38:22` |
| What is at 38:22 | the `as Map<String, dynamic>?` cast on `json['region']` |
| Package path | `package:tripbook/features/catalogue/country.dart` → `lib/features/catalogue/country.dart` |
| Frames #2–#3 | the Dart VM entrypoint, not our code |
| Trigger | `tool/planted_crash.dart` sends a string where the model expects an object |

## What the app does instead

`HttpCatalogueRepository._parseEnvelope` parses inside `try { … } on TypeError`
and rethrows `BadResponseException('countries: region, income or coordinates
has the wrong type')`. The repository is the only layer allowed to translate a
wire failure; the screen then renders it through the exhaustive `apiMessage`
switch, so the user sees "The server sent data the app cannot read" and a
Retry button — no red screen and no `catch (e) {}`.

The test that keeps it honest:
`test/features/catalogue/http_catalogue_repository_test.dart` →
"a wrong type is a BadResponseException naming the resource".

## Reproduce

```
dart run tool/planted_crash.dart
```
