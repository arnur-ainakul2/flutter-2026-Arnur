# users_api - Practice 13: Where Things Go

The users app from Practices 11-12, reorganised feature-first, with an
interface seam for every repository, a fake for every test, extracted widgets,
and a real stack trace read and fixed.

The project lives in `lib/week13/users_api/` of the course repository.

## Structure

```text
lib/
  main.dart                      // composition root: the only HttpUserRepository(
  app.dart
  core/
    api/api_client.dart          // http.Client, host, _send, _check, _decode
    api/api_exception.dart       // sealed hierarchy
    storage/secure_store.dart
  features/
    users/
      user.dart                  // User, Address, Geo + fromJson / toJson
      user_repository.dart       // interface + HttpUserRepository
      fake_user_repository.dart  // FakeUserRepository (demo / tests)
      users_cache.dart
      users_model.dart           // ChangeNotifier: loading / error / items
      users_screen.dart          // build() under 60 lines
      user_detail_screen.dart
      new_user_screen.dart
      widgets/                   // header, filter, tile, banner, states
    auth/     auth_model.dart      login_screen.dart
    settings/ settings_model.dart  settings_screen.dart
    profile/  profile_screen.dart
test/
  features/users/user_test.dart
  features/users/users_model_test.dart
  features/users/user_repository_test.dart
  features/users/users_screen_test.dart
  features/auth/login_screen_test.dart
  fakes/fake_user_repository.dart
tool/check_layers.sh
```

## Dependencies point down

Screens watch models, models use repositories, repositories touch the world:

```text
UsersScreen -> UsersModel -> UserRepository (interface) -> HttpUserRepository -> ApiClient
```

`main.dart` chooses the real implementation. To show the demo mode, swap the
comment next to the real line:

```dart
final UserRepository repo = HttpUserRepository(api, UsersCache());
// final UserRepository repo = FakeUserRepository(); // demo: two users, no network
```

## Run

```bash
flutter pub get
flutter run
flutter test
bash tool/check_layers.sh
```

## Quality checklist

### `flutter analyze`

```text
Analyzing users_api...
No issues found! (ran in 1.8s)
```

### `dart format .`

```text
Formatted 31 files (0 changed) in 0.21 seconds.
```

### `flutter test`

```text
00:00 +0: loading test/features/auth/login_screen_test.dart
00:00 +1: UsersModel.load fills items from the repository
00:00 +2: UsersModel.load NoConnection sets error
00:00 +3: User.fromJson parses the real user 1 payload
00:00 +4: User.fromJson a string id is a contract violation
00:00 +5: User.fromJson a numeric lat is not a String
00:00 +6: HttpUserRepository maps failures 404 becomes NotFoundException
00:00 +7: HttpUserRepository maps failures 500 becomes ServerException
00:00 +8: HttpUserRepository maps failures a SocketException becomes NoConnectionException
00:00 +9: HttpUserRepository maps failures a numeric lat becomes BadResponseException
00:00 +10: login screen displays its form
00:00 +11: shows the offline view and Retry
00:01 +11: All tests passed!
```

### `bash tool/check_layers.sh`

```text
(no output, exit code 0)
```
