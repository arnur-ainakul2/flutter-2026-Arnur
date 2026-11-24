# Practice 12 — NOTES

## Level 1 — package review

Approximate package-page notes checked in November 2026; scores and issue activity can change. Publishers and licenses below are taken from the package pages.

1. **shared_preferences** — Verified publisher `flutter.dev`; version 2.5.6 was released around October 2026, supports Android, iOS, Linux, macOS, web and Windows, has about 160 pub points, BSD-3-Clause license, and depends on Flutter plus its platform implementation packages; the publisher maintains the package and links its issue tracker and repository.
2. **flutter_secure_storage** — Verified publisher `steenbakker.dev`; version 11.2.0 was released in September 2026, supports Android, iOS, macOS, Linux, web and Windows, has roughly 160 pub points, BSD-3-Clause license, and depends on Flutter plus platform-specific storage implementations; its repository has recent releases and an issue tracker.
3. **path_provider** — Verified publisher `flutter.dev`; version 2.1.6 was released around June 2026, supports Android, iOS, Linux, macOS and Windows, has about 160 pub points, BSD-3-Clause license, and depends on Flutter plus platform implementation packages; it is maintained in the Flutter plugins repository with an issue tracker.
4. **image_picker** — Verified publisher `flutter.dev`; version 1.2.4 was released around October 2026, supports Android, iOS, Linux, macOS, web and Windows, has about 160 pub points, Apache-2.0/BSD-3-Clause licensing, and depends on Flutter plus platform picker implementations; its repository shows active maintenance and a public issue tracker.
5. **permission_handler** — Verified publisher `baseflow.com`; version 12.0.3 was released around August 2026, supports Android, iOS, web and Windows, has about 160 pub points, MIT license, and depends on Flutter, meta and platform-specific permission packages; the repository is actively maintained and has an issue tracker.
6. **url_launcher** — Verified publisher `flutter.dev`; version 6.3.3 was released around October 2026, supports Android, iOS, Linux, macOS, web and Windows, has about 160 pub points, BSD-3-Clause license, and depends on Flutter plus platform implementations; it is maintained with a public issue tracker and recent releases.

The points and release months above are approximate snapshots, not permanent package properties. The project currently locks `permission_handler` to 12.0.3 because version 13 requires Android compile SDK 37, while this project is configured for SDK 35.

## Dependency constraints and lock file

- The current `pubspec.yaml` constraint for `http` is `^1.6.0`; `pubspec.lock` resolves it to exactly `1.6.0`.
- A caret constraint `^1.6.0` accepts compatible `1.x` releases from `1.6.0` up to (but not including) `2.0.0`; it rejects `1.5.x` and `2.0.0` or newer. For the exercise's example `^1.2.0`, the range would be `>=1.2.0 <2.0.0`.
- `pubspec.lock` records the exact versions resolved for the app, including transitive dependencies. Committing it lets other developers and CI resolve the same dependency set instead of silently selecting different compatible releases.
- `flutter pub outdated` reported newer packages. `permission_handler` 13.0.2 is newer, but the project remains on 12.0.3 because v13 requires compile SDK 37; `android/app/build.gradle.kts` uses SDK 35.

## Level 2 — settings that survive a restart

- `main()` calls `WidgetsFlutterBinding.ensureInitialized()` before plugins, creates `SharedPreferencesAsync`, reads `darkMode`, `cityFilter` and `avatarPath` with nullable reads/defaults, and only then calls `runApp()`.
- `SettingsModel.setDark()` updates the in-memory value and calls `notifyListeners()` before awaiting the preference write, so the UI can update immediately.
- `setCity(null)` removes the saved key; a non-null city is saved. `UsersScreen` filters loaded users by this city.
- `MaterialApp` selects `ThemeMode.dark` or `ThemeMode.light` from `SettingsModel`; the saved value is loaded before the first frame to avoid a flash of the wrong theme.

## Level 3 — token storage and sign-in

- `SecureStore` wraps `FlutterSecureStorage` and exposes save, read and clear operations. `AuthModel.login()` is a fake login: any password with at least 8 characters succeeds after one second and saves `tok_${email.hashCode}`. It does not authenticate against a real server.
- Startup reads the token from secure storage and initializes `AuthModel.signedIn`. `ApiClient` reads the token when building request headers and adds `Authorization: Bearer ...`; the repository and UI do not receive the header value.
- Sign out calls `SecureStore.clear()` and returns the app to the login screen. The debug-only detail button can copy the token to the clipboard for demonstration; the app does not print it to logs.
- If the token were saved with `prefs.setString`, it would be in ordinary app preferences (typically an XML preferences file on Android or a plist/preferences store on Apple platforms), not the secure key store. App sandbox, device backup and privileged/root access affect who can inspect app data; this is why secrets belong in platform secure storage.
- iOS Keychain items can sometimes remain after uninstall and be available after reinstall with the same app identity; do not promise that uninstall always deletes them. Android Keystore-backed keys can become unusable if the device's secure lock configuration changes, depending on key options. This app uses the plugin defaults and does not configure biometric-per-operation access.

## Level 4 — offline cache

- `UsersCache` uses `getApplicationDocumentsDirectory()` and stores `users.json`; it serializes each `User.toJson()` and reconstructs entries with `User.fromJson()`.
- `UserRepository.getAll()` fetches fresh data, saves it, and returns `fromCache: false`. On `NoConnectionException`, it loads the saved list and returns `fromCache: true`; if no file exists, it rethrows so the UI can show the honest offline state.
- `UsersModel` stores the returned list and `fromCache` flag. `UsersScreen` displays the saved-data banner and Retry action only for cached data.

## Level 5 — photo, permissions and links

- Android declares `android.permission.CAMERA` in `android/app/src/main/AndroidManifest.xml`; its `<queries>` lists the `https`, `mailto` and `tel` schemes used by external links.
- iOS declares `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` in `ios/Runner/Info.plist`, explaining why the app needs camera and photo-library access.
- Camera permission is requested when the user taps Take photo. The code handles granted, denied, permanentlyDenied, restricted, limited and provisional statuses. A permanent denial opens the app's own dialog; its Open settings action calls `openAppSettings()`.
- The picker can return `null` when the user cancels. The selected image is copied to Documents as `avatar.jpg`; its path is saved in preferences so the app can display it after restart. Gallery picking and camera capture can behave differently by platform; test camera capture on an actual Android/iOS device.
- User details build `mailto:`, `tel:` (using `phoneDigits`) and `https:` URIs. `_open()` checks the boolean returned by `launchUrl()` and shows a SnackBar when no app can open the link.

## Current project checks / items to verify

- The lock file currently resolves `http` 1.6.0, `permission_handler` 12.0.3 and the other direct package versions listed in `pubspec.lock`.
- `android/app/build.gradle.kts` is set to `compileSdk = 35` for the installed Android SDK and permission_handler v12.
- The project contains `screenshot_200.png` and `screenshot_timeout.png` from Practice 11. The Practice 12 submission asks for `screenshot_offline_banner.png` and `screenshot_permission_dialog.png`; those still need to be captured and committed if the requirement is being followed.
- Run `flutter analyze` and test the app on the target device before claiming those checks passed; package metadata notes above are not a substitute for runtime verification.
