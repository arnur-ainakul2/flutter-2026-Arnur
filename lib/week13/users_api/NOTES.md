# Practice 13 - Where Things Go

## Level 2 - interfaces, fakes, one composition root

`UsersModel` used to build its own repository (`UserRepository(api, cache)` inside
the class). That is why the "NoConnection sets error" test could not be written:
the first line I cannot write is the **arrange** step - there is no constructor
parameter that lets me hand the model `FakeUserRepository(fail: true)`. The model
would always create the real network client, so the test would need Wi-Fi to fail.

Now the seam is explicit:

```dart
abstract interface class UserRepository {
  Future<UsersResult> getAll();
  Future<User> getById(int id);
  Future<User> create(User draft);
}
```

`HttpUserRepository implements UserRepository`, `FakeUserRepository implements
UserRepository`, and `main.dart` is the only composition root:

```dart
final api = ApiClient();
final UserRepository repo = HttpUserRepository(api, UsersCache());
// final UserRepository repo = FakeUserRepository(); // demo: no network
```

Swap the comment and the app runs with two users, instantly, without a network.

## Level 4 - why widgets instead of `_buildHeader()` methods

A widget can be `const`, has its own rebuild scope (it does not rebuild because
the screen rebuilt), appears by name in DevTools, and can be pumped and found in
a widget test. A private method can do none of those things.

The extracted leaves are `UsersHeader`, `CityFilter`, `UserTile`, `OfflineBanner`,
`OfflineView`, `ErrorView`, `EmptyView` - all `StatelessWidget`s taking only the
data they need.

## Level 5 - the planted lat bug, read in the lecture order

**Plant it:** in `FakeUserRepository.usersJson`, user 1's latitude was changed
from a JSON string to a JSON number:

```json
"geo": { "lat": -37.3159, "lng": "81.1496" }
```

The app then crashed in `User.fromJson`; this is the real trace, copied from
`flutter test` (the scratch test only called `UsersModel(FakeUserRepository()).load()`):

```text
MESSAGE: type 'double' is not a subtype of type 'String' in type cast
TRACE:
#0      new Geo.fromJson (package:users_api/features/users/user.dart:114:35)
#1      new Address.fromJson (package:users_api/features/users/user.dart:93:14)
#2      new User.fromJson (package:users_api/features/users/user.dart:34:22)
#3      FakeUserRepository._users (package:users_api/features/users/fake_user_repository.dart:52:36)
#4      FakeUserRepository.getAll (package:users_api/features/users/fake_user_repository.dart:64:20)
<asynchronous suspension>
#5      UsersModel.load (package:users_api/features/users/users_model.dart:49:22)
<asynchronous suspension>
#6      main.<anonymous closure> (file:///.../test/_trace_test.dart:10:7)
<asynchronous suspension>
```

**Read it in three lines:**

1. **Message** - `type 'double' is not a subtype of type 'String' in type cast`.
2. **My first frame** - `#0 new Geo.fromJson (package:users_api/features/users/user.dart:114:35)`:
   line 114, column 35 - the `as String` cast on `json['lat']`.
3. **The path** - `Geo.fromJson` -> `Address.fromJson` -> `User.fromJson` ->
   `FakeUserRepository.getAll`, then `<asynchronous suspension>` and
   `UsersModel.load` at `users_model.dart:49:22`.

**The data that went in:** user 1, `Leanne Graham`; field `address.geo.lat`;
value `-37.3159` as a JSON **number**, while the contract says it is the string
`"-37.3159"`. `double.parse(json['lat'] as String)` never reached `double.parse`.

**Right place to throw, wrong place to fix:** `#0` is the edge where JSON becomes
Dart, so it is the right place to *detect* the broken contract and throw; it is
the wrong place to *fix* it, because a parser that silently accepts any type
would hide the server's contract break from every caller.

**Fix as in the lecture:** the server broke the contract, so `HttpUserRepository`
maps the `TypeError` to `BadResponseException('users: lat is not a String')`.
`UsersModel` stores it in `error`, and the screen shows the generic error view
instead of crashing.

**Reproduce it:** `test/features/users/user_test.dart` has the planted JSON and
expects `TypeError`; `test/features/users/user_repository_test.dart` has the same
JSON through a `MockClient` and expects `BadResponseException` from the
repository. Both are green now, and both would go red if the mapping were removed.

## The rule in one command

`tool/check_layers.sh` prints nothing when the layers are clean:

- `package:http` only in `core/api/` and `*_repository.dart`;
- `package:flutter/material` never in a `*_model.dart`, `*_repository.dart`, or
  `core/api/`.

Try it on purpose: add `import 'package:http/http.dart' as http;` to
`users_screen.dart`. It compiles and the app runs, but the script prints the file.
