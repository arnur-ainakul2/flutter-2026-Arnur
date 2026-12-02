# Packages — one verdict each (R33)

Every direct dependency in `pubspec.yaml`, at the version pinned in the
committed `pubspec.lock`. "Points" is pub.dev's score at the time of writing;
"deps" is the number of packages it pulls in itself.

| Package | Version | Publisher | Published | Platforms | Points | Deps | Verdict |
|---|---|---|---|---|---|---|---|
| `http` | 1.6.0 | dart.dev | 2025-11-10 | pure Dart | 160/160 | 4 | The official HTTP client: one dependency for the whole wire layer, and `MockClient` makes every status code testable without a server. |
| `provider` | 6.1.5+1 | dash-overflow.net | 2025-08-19 | pure Dart | 150/160 | 3 | `watch`/`read`/`select` map one-to-one onto R17–R18, and it adds no state machine of its own. |
| `shared_preferences` | 2.5.6 | flutter.dev | 2026-10-05 | Android, iOS, web, Linux, macOS, Windows | 160/160 | 7 | The smallest API for settings that must survive a restart; the async interface is read before `runApp`, so there is no flash of the wrong theme. |
| `flutter_secure_storage` | 11.2.0 | steenbakker.dev | 2026-09-16 | Android, iOS, web, Linux, macOS, Windows | 160/160 | 7 | Keystore/Keychain-backed storage is the only place a token belongs (R29), and it keeps the token out of every other layer. |
| `path_provider` | 2.1.6 | flutter.dev | 2026-06-15 | Android, iOS, Linux, macOS, Windows | 160/160 | 6 | Gives the Documents directory for the catalogue cache and for the copied profile photo — never Temporary (R30, R32). |
| `image_picker` | 1.2.4 | flutter.dev | 2026-10-06 | Android, iOS, web, Linux, macOS, Windows | 160/160 | 8 | The system gallery sheet, a `null` on Cancel, and no camera code of our own. |
| `permission_handler` | 12.0.3 | baseflow.com | 2026-09-04 | Android, iOS, web, Windows | 160/160 | 7 | It exposes every status, including `permanentlyDenied`, which is the branch that needs `openAppSettings()` (R31). |
| `url_launcher` | 6.3.3 | flutter.dev | 2026-10-02 | Android, iOS, web, Linux, macOS, Windows | 160/160 | 8 | Opens the country's map link outside the app and returns the bool the screen checks (R27). |
| `package_info_plus` | 10.2.2 | fluttercommunity.dev | 2026-10-01 | Android, iOS, web, Linux, macOS, Windows | 150/160 | 10 | Reads version, build number and `applicationId` from the built APK instead of a constant that drifts from pubspec (R41). |
| `intl` | 0.20.3 | dart.dev | 2026-06-25 | pure Dart | 160/160 | 3 | Number and date formatting in the user's locale; used by both lists and the form. |
| `cupertino_icons` | 1.0.9 | flutter.dev | 2026-09-29 | pure Dart | 160/160 | 1 | The template's iOS icon font; kept because `flutter create` ships it and it costs one asset. |
| `flutter_lints` | 6.0.0 | flutter.dev | 2025-05-27 | pure Dart | 160/160 | 1 | The lint set the course asks for; `flutter analyze` is clean with it and two extra rules on top. |
| `flutter_launcher_icons` | 0.14.4 | fluttercommunity.dev | 2025-06-10 | pure Dart (dev tool) | 150/160 | 7 | One 1024 px image becomes the adaptive Android icon and every iOS size (R42). |
| `flutter_native_splash` | 2.4.8 | jonhanson.net | 2026-05-29 | dev tool (generates Android/iOS assets) | 150/160 | 11 | Generates the Android 12 splash and the legacy launch background from the same brand image (R42). |
| `fake_async` | 1.3.3 | dart.dev | 2025-01-28 | pure Dart | 150/160 | 2 | Lets the timeout test elapse 11 seconds instantly, so the 10-second rule is tested without a 10-second test. |

Transitive packages are pinned by `pubspec.lock`, which is committed; they are
not listed here because the app never imports them.
