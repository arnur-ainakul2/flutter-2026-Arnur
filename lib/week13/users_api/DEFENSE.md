# Practice 13 — полная подготовка к защите

Файл-шпаргалка по проекту `users_api`. Здесь: зачем нужен каждый файл, что делает
каждая строка, как данные идут от API до экрана, что именно проверяют тесты и как
отвечать на вопросы преподавателя.

Проект лежит в `lib/week13/users_api/`. Все команды ниже выполняются из этой папки.

---

## 0. Ответ за 30 секунд (выучить первым)

> Это приложение `users_api` из Practices 11–12, перестроенное по feature-first.
> Зависимости идут только вниз: экран смотрит на `ChangeNotifier`-модель, модель
> работает через интерфейс `UserRepository`, реальная реализация
> `HttpUserRepository` ходит в `ApiClient`, а `ApiClient` — единственный, кто знает
> `package:http`. `main.dart` — единственная точка сборки: там выбирается реальный
> или фейковый репозиторий. 11 тестов: JSON-модель, модель состояния, маппинг
> HTTP-ошибок через `MockClient` и один widget-тест offline-экрана. Отдельный
> скрипт `tool/check_layers.sh` проверяет правило слоёв регулярками, потому что
> компилятору слои безразличны. Плюс реальная трасса падения на `lat` из Level 5:
> прочитана, воспроизведена тестом и починена в репозитории.

Дальше — то же самое, но с деталями, чтобы можно было отвечать на любые вопросы.

---

## 1. Главная идея: зависимости идут вниз

```text
┌──────────────────────────────────────────────────────────────┐
│ UI / widgets                                                 │
│ UsersScreen, LoginScreen, SettingsScreen, ProfileScreen      │
│            │ context.watch / context.read                    │
│            ▼                                                 │
│ State / models                                               │
│ UsersModel, AuthModel, SettingsModel  (ChangeNotifier)       │
│            │ constructor injection                           │
│            ▼                                                 │
│ Contract                                                     │
│ UserRepository  (abstract interface class)                   │
│            │                                                 │
│            ▼                                                 │
│ Data / real implementation                                   │
│ HttpUserRepository  ──────►  UsersCache  (disk)              │
│            │                                                 │
│            ▼                                                 │
│ Transport                                                    │
│ ApiClient  ──────►  package:http                             │
│ Core storage                                                 │
│ SecureStore  ──────►  Keychain / Keystore                    │
└──────────────────────────────────────────────────────────────┘
```

Разрешённые стрелки:

- экран → модель (через Provider);
- модель → интерфейс репозитория;
- репозиторий → `ApiClient` и кэш;
- `ApiClient` → `package:http`;
- `main.dart` → все конкретные классы (это composition root).

Запрещённые стрелки:

- модель → `HttpUserRepository` (модель не знает, откуда данные);
- модель → `package:flutter/material` (модель не рисует);
- экран → `package:http` (экран не ходит в сеть);
- репозиторий → `package:flutter/material`;
- `ApiClient` → `User`/`UsersModel` (транспорт не знает про фичу).

Именно это и проверяет `tool/check_layers.sh`.

---

## 2. Карта файлов

```text
lib/
  main.dart                       // composition root: единственное место выбора реализации
  app.dart                        // MaterialApp, тема, переключение Login/Users
  core/
    api/
      api_client.dart             // HTTP-транспорт: Uri, timeout, _send, _check, _decode
      api_exception.dart          // sealed-иерархия ошибок
    storage/
      secure_store.dart           // токен в Keychain/Keystore
  features/
    users/
      user.dart                   // User, Address, Geo + fromJson/toJson
      user_repository.dart        // интерфейс + HttpUserRepository
      fake_user_repository.dart   // FakeUserRepository для тестов и demo-режима
      users_cache.dart            // users.json в Documents
      users_model.dart            // состояние: loading / error / items / фильтр
      users_screen.dart           // экран списка, build() < 60 строк
      user_detail_screen.dart     // карточка пользователя
      new_user_screen.dart        // форма создания (бонус из Practice 12)
      widgets/
        users_header.dart         // AppBar + две кнопки
        city_filter.dart          // ряд чипов All/city
        user_tile.dart            // одна строка списка
        offline_banner.dart       // «данные из кэша»
        offline_view.dart         // «No connection» + Retry
        error_view.dart           // generic error + Retry
        empty_view.dart           // пустой список
    auth/
      auth_model.dart             // вход/выход, токен через SecureStore
      login_screen.dart           // форма входа
    settings/
      settings_model.dart         // тема, город, аватар через SharedPreferences
      settings_screen.dart        // переключатели и фильтр
    profile/
      profile_screen.dart         // выбор/съёмка аватара
test/
  features/users/user_test.dart
  features/users/users_model_test.dart
  features/users/user_repository_test.dart
  features/users/users_screen_test.dart
  features/auth/login_screen_test.dart
  fakes/fake_user_repository.dart // re-export фейка
tool/
  check_layers.sh                 // правило слоёв одной командой
NOTES.md                          // трасса Level 5 + объяснения
README.md                         // структура + вывод четырёх команд
```

---

## 3. Путь одного запроса (главная схема для ответа)

### 3.1. Старт приложения

```text
main()
 ├─ WidgetsFlutterBinding.ensureInitialized()
 ├─ SharedPreferencesAsync: читаем тему, город, аватар ДО первого кадра
 ├─ SecureStore.readToken()
 ├─ ApiClient()
 ├─ HttpUserRepository(api, UsersCache())
 ├─ SettingsModel(prefs, ...)
 ├─ AuthModel(store, signedIn: token != null)
 ├─ UsersModel(repo, city: ..., onCityChanged: settings.setCity)..load()
 └─ runApp(MultiProvider(..., child: App()))
```

После `..load()` модель асинхронно просит данные. Первый кадр рисуется сразу:
`UsersModel.loading == true`, поэтому виден `CircularProgressIndicator`.

### 3.2. Загрузка списка

```text
UsersModel.load()
  → repository.getAll()                  // интерфейс
      → HttpUserRepository.getAll()
          → _fetchAll()
              → ApiClient.getJson(uri)
                  → http.Client.get()
                  → _send: timeout + перехват SocketException
                  → _check: 2xx? 401? 404? 5xx?
                  → _decode: jsonDecode(utf8.decode(bodyBytes))
              → User.fromJson для каждого элемента
              → TypeError? → BadResponseException
          → UsersCache.save(fresh)       // диск, только после успеха
          → return (items, fromCache: false)
  → _items = result.items
  → notifyListeners()
```

При отсутствии сети:

```text
ApiClient._send ловит SocketException/TimeoutException
  → NoConnectionException
HttpUserRepository.getAll ловит NoConnectionException
  → UsersCache.load()
      ├─ есть файл  → (items: saved, fromCache: true)
      └─ нет файла  → rethrow  (честный offline, а не пустой список)
UsersModel.load ловит ApiException
  → _error = e
```

### 3.3. Показ

```text
UsersScreen.build
  context.watch<UsersModel>()   // подписка: notifyListeners → rebuild
  _content(model):
     loading && items.isEmpty  → CircularProgressIndicator
     error is NoConnectionException → OfflineView (No connection + Retry)
     error is ApiException     → ErrorView(message)
     error != null             → ErrorView('$error')
     visibleItems.isEmpty      → EmptyView
     иначе                     → ListView.builder(UserTile)
```

### 3.4. Retry

```text
tap Retry
  → model.load()
  → _loading = true, _error = null, notifyListeners()
  → экран снова показывает спиннер
  → запрос завершается
  → _loading = false, notifyListeners()
  → снова offline / список / ошибка
```

### 3.5. Создание пользователя

```text
NewUserScreen._save
  → validate()
  → model.create(User.draft(...))
      → _saving = true, notifyListeners()
      → repository.create(draft)
          → ApiClient.postJson('/users', draft.toJson())
          → _check + ожидание 201
          → User.fromJson(response)
      → _items = [..._items, created]
      → finally _saving = false, notifyListeners()
  → Navigator.pop()
ошибка ApiException → SnackBar с message
```

### 3.6. Вход и выход

```text
LoginScreen._submit
  → form.validate()
  → AuthModel.login(email, password)
      → задержка 1 секунда (имитация сети)
      → пароль < 8 → AuthException
      → SecureStore.saveToken('tok_<hash>')
      → signedIn = true, notifyListeners()
  → App.watch<AuthModel>() перестраивается
  → home: UsersScreen вместо LoginScreen (никакого Navigator.push)
```

Выход: `AuthModel.logout()` → `SecureStore.clear()` → `signedIn = false` →
`App` снова показывает `LoginScreen`.

### 3.7. Фильтр по городу

```text
CityFilter / SettingsScreen
  → usersModel.setCity(city)
      → city = value
      → notifyListeners()          // UI сразу
      → onCityChanged(value)       // callback
          → settings.setCity(value)
              → SharedPreferences.setString/remove
```

Модель не импортирует `SharedPreferences`: она получает функцию-колбэк. Это тоже
инъекция зависимости, только в виде функции.

---

## 4. Пофайловый разбор

Ниже — реальные номера строк из финальных файлов.

---

### 4.1. `lib/main.dart` — composition root

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
```

`material` — потому что `runApp`/`WidgetsFlutterBinding`; `provider` — дерево
зависимостей; `shared_preferences` — чтение настроек до `runApp`.

```dart
import 'app.dart';
import 'core/api/api_client.dart';
import 'core/storage/secure_store.dart';
import 'features/auth/auth_model.dart';
import 'features/settings/settings_model.dart';
import 'features/users/user_repository.dart';
import 'features/users/users_cache.dart';
import 'features/users/users_model.dart';
```

Важно: **нет** `import 'package:http/http.dart'`. Транспорт спрятан в `ApiClient`.

```dart
// import 'features/users/fake_user_repository.dart';
```

Строка 15. Закомментирована вместе с демо-репозиторием. Чтобы включить demo-режим,
нужно раскомментировать **две** строки: эту и строку 33.

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
```

Строки 18–19. `async` нужен, потому что до `runApp` читаются диск и Keychain.
`ensureInitialized` обязателен до вызова плагинов (`SharedPreferences`,
`FlutterSecureStorage`), иначе native-канал ещё не готов.

```dart
  final prefs = SharedPreferencesAsync();
  final dark = await prefs.getBool('darkMode') ?? false;
  final city = await prefs.getString('cityFilter');
  final avatarPath = await prefs.getString('avatarPath');
```

Строки 22–25. Настройки читаются **до** первого кадра, чтобы не было вспышки
светлой темы при тёмной. `?? false` — значение по умолчанию.

```dart
  final store = SecureStore();
  final token = await store.readToken();
```

Строки 27–28. Токен определяет, показывать `LoginScreen` или `UsersScreen`.
Сам токен в UI не передаётся: `AuthModel` знает только `signedIn`.

```dart
  final api = ApiClient();
  final UserRepository repo = HttpUserRepository(api, UsersCache());
  // final UserRepository repo = FakeUserRepository(); // demo: no network
```

Строки 31–33. Здесь и только здесь выбирается реализация.
`ApiClient()` сам создаёт `http.Client`, поэтому `main.dart` не импортирует http.
Тип переменной — `UserRepository`, а не `HttpUserRepository`: дальше все видят
только интерфейс.

```dart
  final settings = SettingsModel(prefs, dark: dark, city: city, avatarPath: avatarPath);
```

Строки 35–40. Настройки создаются один раз и дальше раздаются через Provider.

```dart
  runApp(
    MultiProvider(
      providers: [
        Provider<SecureStore>.value(value: store),
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => AuthModel(store, signedIn: token != null)),
        ChangeNotifierProvider(
          create: (_) => UsersModel(
            repo,
            city: city,
            onCityChanged: settings.setCity,
          )..load(),
        ),
      ],
      child: const App(),
    ),
  );
```

Строки 42–60.

- `Provider<SecureStore>.value` — отдаём уже созданный объект, а не создаём новый.
- `ChangeNotifierProvider.value` — для `settings`, потому что объект создан нами.
- `AuthModel` создаёт Provider; `token != null` = пользователь уже входил.
- `UsersModel` получает интерфейс, стартовый город и колбэк сохранения.
- `..load()` — каскад: вызвать `load()` и вернуть саму модель.
- `child: const App()` — всё дерево ниже.

Почему `MultiProvider`? Одна точка регистрации зависимостей; любой экран ниже
делает `context.watch<T>()` и получает нужный объект без ручной передачи через
конструкторы.

---

### 4.2. `lib/app.dart` — корневой виджет

```dart
final dark = context.watch<SettingsModel>().dark;
final signedIn = context.watch<AuthModel>().signedIn;
```

Строки 14–15. `watch` = подписка. Когда `SettingsModel` или `AuthModel` вызывает
`notifyListeners()`, `App` перестраивается.

```dart
return MaterialApp(
  title: 'Users',
  debugShowCheckedModeBanner: false,
  themeMode: dark ? ThemeMode.dark : ThemeMode.light,
  theme: ...,
  darkTheme: ...,
  home: signedIn ? const UsersScreen() : const LoginScreen(),
);
```

Строки 17–33. Тема выбирается по `dark`; стартовый экран — по `signedIn`.
После логина `AuthModel.notifyListeners()` перестраивает `App`, и `home`
автоматически становится `UsersScreen`. Поэтому `LoginScreen` не делает
`Navigator.push`.

---

### 4.3. `lib/core/api/api_exception.dart` — ошибки с именами

```dart
sealed class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => '$runtimeType: $message';
}
```

Строки 3–9. `sealed` значит: набор наследников известен компилятору. Если где-то
написать `switch` по `ApiException`, компилятор проверит, что все случаи покрыты.
`message` — то, что можно показать пользователю.

```dart
final class NoConnectionException extends ApiException {
  const NoConnectionException() : super('No connection');
}
```

Строки 12–14. Нет сети/таймаут. Именно `'No connection'` ищет widget-тест.

```dart
final class NotFoundException extends ApiException { ... }   // 404
final class UnauthorizedException extends ApiException { ... } // 401
final class ServerException extends ApiException {
  const ServerException(this.statusCode) : super('Server error');
  final int statusCode;
}
```

Строки 17–30. `ServerException` хранит код, чтобы в логе/отладке было видно 500/503.

```dart
final class BadResponseException extends ApiException {
  const BadResponseException(super.message);
}
```

Строки 33–35. Сервер ответил 2xx, но данные нарушили контракт (например, `lat`
числом вместо строки). Это не «нет сети» и не «сервер упал», поэтому отдельный тип.

Зачем иерархия, а не строки? По типу можно принять решение: `NoConnection` →
offline-экран с Retry, `BadResponse` → generic error, `Unauthorized` → разлогинить
(в этом проекте не реализовано, но тип уже есть).

---

### 4.4. `lib/core/api/api_client.dart` — транспорт

```dart
ApiClient({http.Client? client, this.host = 'jsonplaceholder.typicode.com'})
  : _client = client ?? http.Client();
```

Строки 14–15. Если клиент не передали — создаётся настоящий. В тесте передаётся
`MockClient`. `host` вынесен, чтобы тест/другой сервер могли его заменить.

```dart
final http.Client _client;
final String host;
static const _timeout = Duration(seconds: 10);
Map<String, String> get _headers => const {'Accept': 'application/json'};
```

Строки 17–22. Приватный клиент снаружи не виден: никто не может случайно сделать
запрос в обход `ApiClient`. Таймаут 10 секунд. Заголовок Accept — JSON.

```dart
Uri uri(String path, [Map<String, String>? query]) =>
    Uri.https(host, path, query);
```

Строки 24–25. Собирает `https://jsonplaceholder.typicode.com/users`.
`Uri.https` сам экранирует путь и query-параметры.

```dart
Future<dynamic> getJson(Uri uri) async {
  final response = await _send(() => _client.get(uri, headers: _headers));
  _check(response);
  return _decode(response);
}
```

Строки 27–31. Три шага строго по порядку: отправить → проверить статус → разобрать
тело. Если 404, до `_decode` дело не дойдёт.

```dart
Future<dynamic> postJson(Uri uri, Object body, {int expect = 201}) async {
  final response = await _send(() => _client.post(
    uri,
    headers: {..._headers, 'Content-Type': 'application/json'},
    body: jsonEncode(body),
  ));
  _check(response);
  if (response.statusCode != expect) {
    throw BadResponseException('${uri.path}: expected $expect, got ${response.statusCode}');
  }
  return _decode(response);
}
```

Строки 33–48. Для создания нужен `Content-Type` и `jsonEncode`. Успех POST — 201,
поэтому есть отдельная проверка `expect`.

```dart
Future<http.Response> _send(Future<http.Response> Function() call) async {
  try {
    final response = await call().timeout(_timeout);
    if (kDebugMode) {
      log('${response.request?.method} ${response.request?.url} -> ${response.statusCode}', name: 'api');
    }
    return response;
  } on SocketException {
    throw const NoConnectionException();
  } on http.ClientException {
    throw const NoConnectionException();
  } on TimeoutException {
    throw const NoConnectionException();
  }
}
```

Строки 50–68. Здесь низкоуровневые сетевые ошибки превращаются в одну понятную
`NoConnectionException`. `log(..., name: 'api')` пишет в DevTools/лог с именем
категории; `print` запрещён линтером.

```dart
void _check(http.Response response) {
  final status = response.statusCode;
  if (status >= 200 && status < 300) return;
  if (status == 401) throw const UnauthorizedException();
  if (status == 404) throw const NotFoundException();
  throw ServerException(status);
}
```

Строки 71–77. Статус — раньше тела. 2xx — ок; 401/404 — именованные ошибки;
всё остальное (в том числе 500) — `ServerException`.

```dart
dynamic _decode(http.Response response) {
  try {
    return jsonDecode(utf8.decode(response.bodyBytes));
  } on FormatException {
    throw const BadResponseException('invalid JSON');
  }
}
```

Строки 79–85. `utf8.decode(bodyBytes)` вместо `response.body` — чтобы не зависеть
от заголовка charset и не получить кракозябры. Битый JSON — `BadResponseException`.

---

### 4.5. `lib/core/storage/secure_store.dart` — токен

```dart
SecureStore() : _storage = const FlutterSecureStorage();
final FlutterSecureStorage _storage;
static const _tokenKey = 'auth_token';
Future<void> saveToken(String token) => _storage.write(key: _tokenKey, value: token);
Future<String?> readToken() => _storage.read(key: _tokenKey);
Future<void> clear() => _storage.delete(key: _tokenKey);
```

Строки 5–15. Обёртка над Keychain (iOS) / Keystore (Android). Наружу — только
`save/read/clear`, без знания о плагине. Токен — секрет, поэтому не
`SharedPreferences`; настройки (тема, город) — не секрет, поэтому там обычные prefs.

---

### 4.6. `lib/features/users/user.dart` — модели данных

```dart
class User {
  const User({required this.id, required this.name, required this.username,
    required this.email, required this.phone, required this.website,
    required this.address});
  final int id; ...
  final Address address;
  String get city => address.city;
```

Строки 5–25. `const`-конструктор: объект можно создать на этапе компиляции,
это дешевле и разрешает `const`-виджеты. `city` — удобный геттер, потому что в API
город лежит внутри `address`, а экранам нужен просто город.

```dart
factory User.fromJson(Map<String, dynamic> json) => User(
  id: json['id'] as int,
  name: json['name'] as String,
  ...
  address: Address.fromJson(json['address'] as Map<String, dynamic>),
);
```

Строки 27–35. Каждый `as` — это **утверждение о контракте сервера**. Если сервер
пришлёт `"id": "1"`, будет `TypeError`. Это лучше, чем молча получить `0`:
ошибка видна сразу на границе.

```dart
factory User.draft({required String name, required String username, required String email}) => User(
  id: 0, ..., address: const Address(street: '', suite: '', city: '', zipcode: '',
    geo: Geo(lat: 0, lng: 0)),
);
```

Строки 37–56. Заготовка для POST: id назначит сервер, остальные поля пустые.
Форма создания не обязана заполнять адрес.

```dart
Map<String, dynamic> toJson() => {
  'id': id, 'name': name, ..., 'address': address.toJson(),
};
```

Строки 58–66. Обратное преобразование — для POST и для кэша.

```dart
String get phoneDigits => phone.split('x').first.replaceAll(RegExp(r'[^0-9+]'), '');
```

Строки 68–70. `"1-770-736-8031 x56442"` → `"17707368031"` для `tel:` ссылки.

```dart
class Address { ... }
```

Строки 73–103. Те же поля + `fromJson/toJson`, вложенный `Geo`.

```dart
class Geo {
  const Geo({required this.lat, required this.lng});
  final double lat;
  final double lng;

  factory Geo.fromJson(Map<String, dynamic> json) => Geo(
    lat: double.parse(json['lat'] as String),
    lng: double.parse(json['lng'] as String),
  );

  Map<String, dynamic> toJson() => {'lat': lat.toString(), 'lng': lng.toString()};
}
```

Строки 105–123. Ключевой момент Level 5: jsonplaceholder присылает координаты
**строками** (`"-37.3159"`), поэтому `as String` + `double.parse`. Если пришло
число — `TypeError` на строке 114, колонка 35. `toJson` снова делает строки,
чтобы кэш читался тем же `fromJson` (round-trip).

---

### 4.7. `lib/features/users/user_repository.dart` — контракт и реальная реализация

```dart
typedef UsersResult = ({List<User> items, bool fromCache});
```

Строка 6. Запись (record) из двух полей. Позволяет вернуть и список, и признак
«это кэш» одним значением, без отдельного класса.

```dart
abstract interface class UserRepository {
  Future<UsersResult> getAll();
  Future<User> getById(int id);
  Future<User> create(User draft);
}
```

Строки 9–13. Контракт. Слово `interface` запрещает наследовать реализацию:
класс обязан реализовать все три метода. Модель видит только это.

```dart
class HttpUserRepository implements UserRepository {
  HttpUserRepository(this._api, this._cache);
  final ApiClient _api;
  final UsersCache _cache;
```

Строки 16–20. Реальная реализация получает транспорт и кэш через конструктор.
Она не создаёт их сама — значит, в тесте можно подменить.

```dart
Future<UsersResult> getAll() async {
  try {
    final fresh = await _fetchAll();
    await _cache.save(fresh);
    return (items: fresh, fromCache: false);
  } on NoConnectionException {
    final saved = await _cache.load();
    if (saved == null) rethrow;
    return (items: saved, fromCache: true);
  }
}
```

Строки 23–33. Сначала сеть. Успех → сохранить в кэш → `fromCache: false`.
Нет сети → попытаться прочитать кэш. Нет кэша → `rethrow`, чтобы экран показал
честный offline, а не пустой список.

```dart
Future<User> getById(int id) async {
  final json = await _api.getJson(_api.uri('/users/$id'));
  return _parseUser(json);
}
```

Строки 36–39. `GET /users/99`.

```dart
Future<User> create(User draft) async {
  final json = await _api.postJson(_api.uri('/users'), draft.toJson());
  return _parseUser(json);
}
```

Строки 42–45. `POST /users`, тело — JSON черновика.

```dart
Future<List<User>> _fetchAll() async {
  final json = await _api.getJson(_api.uri('/users'));
  if (json is! List) throw const BadResponseException('users: expected a JSON array');
  try {
    return [
      for (final item in json)
        if (item is Map<String, dynamic>) User.fromJson(item),
    ];
  } on TypeError {
    throw const BadResponseException('users: lat is not a String');
  }
}
```

Строки 47–61. Проверка формы ответа, затем разбор каждого элемента. `TypeError`
из `fromJson` превращается в `BadResponseException`: приложение не падает, а
показывает ошибку. Это и есть фикс Level 5.

```dart
User _parseUser(dynamic json) {
  if (json is! Map<String, dynamic>) throw const BadResponseException('users: expected a JSON object');
  try {
    return User.fromJson(json);
  } on TypeError {
    throw const BadResponseException('users: lat is not a String');
  }
}
```

Строки 63–72. То же для одиночного пользователя (`getById`, `create`).

Почему маппинг здесь, а не в модели? Репозиторий знает контекст: это ответ
`/users`, это контракт users. Модель не должна знать про JSON и поля. Экран тем
более.

---

### 4.8. `lib/features/users/fake_user_repository.dart` — фейк

```dart
class FakeUserRepository implements UserRepository {
  FakeUserRepository({this.fail = false, this.delay = Duration.zero});
  final bool fail;
  final Duration delay;
```

Строки 8–12. Два рычага: `fail` — имитировать отсутствие сети, `delay` —
имитировать задержку, чтобы в widget-тесте успеть увидеть спиннер.

```dart
static const usersJson = '''[ ... 2 пользователя ... ]''';
```

Строки 14–47. Данные в том же формате, что у сервера: Леанна Грэм и Эрвин Хауэлл.
Это позволяет использовать настоящий `User.fromJson`, а не собирать объекты
вручную. В демо-режиме фейк показывает ровно двух пользователей.

```dart
List<User> get _users {
  final raw = jsonDecode(usersJson) as List<dynamic>;
  return [for (final item in raw) User.fromJson(item as Map<String, dynamic>)];
}
```

Строки 49–54. Разбор при каждом вызове — просто и без состояния.

```dart
Future<void> _wait() async {
  if (delay > Duration.zero) await Future<void>.delayed(delay);
}
```

Строки 56–58. Если задержка не задана, таймер не создаётся вовсе — unit-тесты
модели не ждут.

```dart
Future<UsersResult> getAll() async {
  await _wait();
  if (fail) throw const NoConnectionException();
  return (items: _users, fromCache: false);
}
```

Строки 61–65. Успех — два пользователя; `fail` — та же ошибка, что даёт реальный
транспорт без сети.

```dart
Future<User> getById(int id) async {
  await _wait();
  if (fail) throw const NoConnectionException();
  return _users.firstWhere((user) => user.id == id, orElse: () => _users.first);
}
```

Строки 68–75. Для тестов detail-экрана.

```dart
Future<User> create(User draft) async {
  await _wait();
  if (fail) throw const NoConnectionException();
  return User(id: 101, name: draft.name, ..., address: draft.address);
}
```

Строки 78–90. Имитация сервера: выдаёт id 101.

Файл лежит в `lib`, потому что нужен demo-режиму в `main.dart`.
`test/fakes/fake_user_repository.dart` — просто `export`, чтобы тесты
импортировали его из ожидаемого места.

---

### 4.9. `lib/features/users/users_cache.dart` — кэш на диске

```dart
Future<File> _file() async {
  final dir = await getApplicationDocumentsDirectory();
  return File('${dir.path}/users.json');
}
```

Строки 10–13. Documents — постоянные данные приложения, не Temporary: кэш должен
пережить перезапуск.

```dart
Future<void> save(List<User> list) async {
  final file = await _file();
  await file.writeAsString(jsonEncode([for (final u in list) u.toJson()]));
}
```

Строки 15–18. Список → JSON-массив → файл.

```dart
Future<List<User>?> load() async {
  final file = await _file();
  if (!await file.exists()) return null;
  try {
    final raw = jsonDecode(await file.readAsString());
    if (raw is! List) return null;
    return [for (final item in raw) if (item is Map<String, dynamic>) User.fromJson(item)];
  } catch (_) {
    return null;
  }
}
```

Строки 21–35. `null` = «кэша нет или он нечитаем». Общий `catch` защищает от
файла старого формата (например, из Practice 12, где `city` был плоским).
Кэш не должен ронять приложение.

Кто вызывает? Только `HttpUserRepository`: `save` после успешной сети, `load`
после `NoConnectionException`.

---

### 4.10. `lib/features/users/users_model.dart` — состояние экрана

```dart
class UsersModel extends ChangeNotifier {
  UsersModel(this._repo, {this.city, this.onCityChanged});
  final UserRepository _repo;
  final Future<void> Function(String? city)? onCityChanged;
```

Строки 8–14. `ChangeNotifier` даёт `notifyListeners()`. Модель принимает
**интерфейс**, а не `HttpUserRepository`. `onCityChanged` — необязательный
колбэк сохранения.

```dart
List<User> _items = const [];
bool _loading = false;
bool _fromCache = false;
bool _saving = false;
Object? _error;
String? city;
```

Строки 16–22. Приватные поля состояния + публичный `city` (фильтр).
`_error` типа `Object?`, потому что хранит конкретное исключение
(`NoConnectionException` или `ApiException`), а не только текст.

```dart
List<User> get items => _items;
bool get loading => _loading;
bool get fromCache => _fromCache;
bool get saving => _saving;
Object? get error => _error;
```

Строки 24–28. Только чтение снаружи. Изменить состояние можно только методами
модели — это защищает инварианты.

```dart
List<User> get visibleItems => city == null
    ? _items
    : _items.where((user) => user.city == city).toList();
```

Строки 30–32. Фильтр не меняет исходный список: `items` остаётся полным,
`visibleItems` — то, что видно.

```dart
List<String> get cities => ({for (final u in _items) u.city}
    .where((c) => c.isNotEmpty).toList()..sort());
```

Строки 34–36. Set убирает дубли, пустые города отбрасываются, список сортируется.

```dart
Future<void> setCity(String? value) async {
  city = value;
  notifyListeners();
  await onCityChanged?.call(value);
}
```

Строки 38–42. Сначала UI (notify), потом диск (callback). Пользователь не ждёт
запись в SharedPreferences.

```dart
Future<void> load() async {
  _loading = true;
  _error = null;
  notifyListeners();
  try {
    final result = await _repo.getAll();
    _items = result.items;
    _fromCache = result.fromCache;
  } on ApiException catch (e) {
    _error = e;
  } finally {
    _loading = false;
    notifyListeners();
  }
}
```

Строки 44–58. Главный метод:

1. Включить спиннер и сбросить старую ошибку.
2. Дождаться репозитория.
3. Успех — заменить items и fromCache.
4. `ApiException` — запомнить ошибку, экран покажет нужный вид.
5. `finally` — выключить спиннер в любом случае.

`finally` важен: если бы его не было, при ошибке `_loading` остался бы `true`.
Тест «NoConnection sets error» проверяет и `error`, и `loading == false`.

```dart
Future<void> create(User draft) async {
  _saving = true;
  notifyListeners();
  try {
    final user = await _repo.create(draft);
    _items = [..._items, user];
  } finally {
    _saving = false;
    notifyListeners();
  }
}
```

Строки 60–70. Пока идёт создание — кнопка заблокирована (`saving`). Новый элемент
добавляется к списку. `finally` снова гарантирует сброс флага.

---

### 4.11. `lib/features/users/users_screen.dart` — экран списка

```dart
final model = context.watch<UsersModel>();
```

Строка 19. Подписка на модель: любое `notifyListeners()` перестроит экран.

```dart
return Scaffold(
  appBar: const UsersHeader(),
  body: Column(children: [
    CityFilter(cities: model.cities, selected: model.city, onChanged: model.setCity),
    if (model.fromCache && model.error == null) OfflineBanner(onRetry: model.load),
    Expanded(child: _content(model)),
  ]),
);
```

Строки 20–34. Экран собирается из мелких виджетов. Баннер показывается, когда
данные пришли из кэша и при этом нет ошибки.

```dart
Widget _content(UsersModel model) {
  if (model.loading && model.items.isEmpty) return const Center(child: CircularProgressIndicator());
  final error = model.error;
  if (error is NoConnectionException) return OfflineView(onRetry: model.load);
  if (error is ApiException) return ErrorView(message: error.message, onRetry: model.load);
  if (error != null) return ErrorView(message: '$error', onRetry: model.load);
  final visible = model.visibleItems;
  if (visible.isEmpty) return const EmptyView();
  return ListView.builder(
    itemCount: visible.length,
    itemBuilder: (context, index) => UserTile(user: visible[index]),
  );
}
```

Строки 37–57. Приоритет состояний:

1. Первая загрузка — спиннер.
2. Нет сети — `OfflineView` с текстом `No connection` и `Retry`.
3. Другая `ApiException` — `ErrorView` с `message`.
4. Неизвестная ошибка — `ErrorView` со строкой.
5. Данные есть, но фильтр ничего не оставил — `EmptyView`.
6. Иначе — ленивый `ListView.builder`.

`build()` занимает около 18 строк, весь файл — 58. Поэтому требование «не больше
60 строк на build» выполнено с запасом.

Важно: экран **не знает** `SettingsModel`. Город живёт в `UsersModel`.
Именно поэтому widget-тест может обойтись одним `ChangeNotifierProvider`.

---

### 4.12. `lib/features/users/widgets/` — вынесенные листья

Зачем виджеты, а не `_buildHeader()`:

- могут быть `const` (создаются один раз, не пересоздаются при каждом rebuild);
- имеют собственный rebuild scope;
- видны по имени в DevTools («Track widget rebuilds»);
- тестируются отдельно;
- не раздувают `build()` родителя.

#### `users_header.dart`

`UsersHeader extends StatelessWidget implements PreferredSizeWidget`.
`preferredSize` нужен, потому что `Scaffold.appBar` требует виджет с известной
высотой (`kToolbarHeight`). Внутри — `AppBar` с заголовком и двумя `IconButton`,
которые делают `Navigator.push` на Profile/Settings.

#### `city_filter.dart`

Принимает `cities`, `selected`, `onChanged`. Если городов нет — `SizedBox.shrink`.
Иначе горизонтальный скролл с `ChoiceChip`: «All» + каждый город. Нажатие вызывает
`onChanged(null)` или `onChanged(city)`, то есть `UsersModel.setCity`.

#### `user_tile.dart`

Принимает `User`. Показывает аватар с первой буквой, имя, `email - city`.
`onTap` открывает `UserDetailScreen(user: user)`.

#### `offline_banner.dart`

`MaterialBanner` с текстом `Saved data - no connection` и кнопкой Retry.
Показывается, когда репозиторий отдал кэш.

#### `offline_view.dart`

Центральный столбец: иконка `wifi_off`, текст `No connection`, кнопка `Retry`.
Именно этот текст ищет widget-тест.

#### `error_view.dart`

То же, но с произвольным `message` (например, `BadResponseException: users: lat
is not a String`) и иконкой `error_outline`.

#### `empty_view.dart`

Просто `Center(Text('No users for this city'))`. Полностью `const`.

---

### 4.13. `lib/features/users/user_detail_screen.dart` — карточка

```dart
class UserDetailScreen extends StatelessWidget {
  const UserDetailScreen({super.key, required this.user});
  final User user;
```

Строки 10–13. Данные приходят через конструктор, экран ничего не запрашивает.

- `_open` (16–29): `launchUrl`; если `false` или `PlatformException` — SnackBar.
- `_copyToken` (31–41): читает `SecureStore` через `context.read`, копирует
  `Bearer <token>` в буфер. Кнопка видна только в debug (`kDebugMode`).
- `build` (43–82): `ListView` с email/phone/website/city. Для телефона
  используется `phoneDigits`, чтобы убрать пробелы и добавочный номер.

---

### 4.14. `lib/features/users/new_user_screen.dart` — создание

- `StatefulWidget` + `State` — потому что есть контроллеры и `setState`.
- Строки 16–19: `GlobalKey<FormState>` и три `TextEditingController`.
- Строки 21–27: `dispose()` освобождает контроллеры — иначе утечка.
- Строки 29–38: валидаторы «Required» и regex email.
- Строки 40–63: `_save`:
  - `validate()`;
  - сохранить `ScaffoldMessenger`/`Navigator` до `await` (после `await` контекст
    может быть уже недействителен);
  - `model.create(User.draft(...))`;
  - `pop()` при успехе;
  - `ApiException` → SnackBar с `message`;
  - прочее → общий текст.
- Строки 66–106: форма, кнопка блокируется на время `saving`, внутри — спиннер.

Этот экран не входит в минимальное дерево лабы, но оставлен из Practice 12, чтобы
не терять функцию создания.

---

### 4.15. `lib/features/auth/auth_model.dart` — вход

```dart
class AuthException implements Exception { const AuthException(this.message); ... }
```

Строки 5–10. Отдельная ошибка домена авторизации, не `ApiException`.

```dart
class AuthModel extends ChangeNotifier {
  factory AuthModel(SecureStore store, {required bool signedIn}) =>
      AuthModel._(store, signedIn: signedIn);
  AuthModel._(this._store, {required this._signedIn});
```

Строки 12–16. Публичная factory + приватный конструктор: снаружи нельзя создать
модель без явного `signedIn`. Это делает состояние предсказуемым.

```dart
Future<void> login(String email, String password) async {
  await Future<void>.delayed(const Duration(seconds: 1));
  if (password.length < 8) throw const AuthException('Password must be at least 8 characters');
  await _store.saveToken('tok_${email.hashCode}');
  _signedIn = true;
  notifyListeners();
}
```

Строки 24–32. Имитация сети, проверка пароля, сохранение токена, уведомление UI.
`email.hashCode` — только демонстрация, настоящий сервер вернул бы токен.

```dart
Future<void> logout() async {
  await _store.clear();
  _signedIn = false;
  notifyListeners();
}
```

Строки 34–38. Удаляем токен и переключаем экран.

`login_screen.dart` — форма с валидацией, `_busy` для спиннера, `_error` для
сообщения. После успеха ничего не навигирует: `App` сам поменяет `home`.

---

### 4.16. `lib/features/settings/settings_model.dart` — настройки

```dart
factory SettingsModel(SharedPreferencesAsync prefs, {required bool dark, String? city, String? avatarPath})
    => SettingsModel._(prefs, dark: dark, city: city, avatarPath: avatarPath);
```

Строки 5–10. Значения приходят уже прочитанными из `main`, поэтому первый кадр
сразу правильный.

```dart
Future<void> setDark(bool v) async {
  _dark = v;
  notifyListeners();
  await _prefs.setBool('darkMode', v);
}
```

Строки 30–34. Сначала UI, потом диск. Если запись упадёт, интерфейс уже обновлён;
для настроек это приемлемо.

`setCity` и `setAvatarPath` аналогично, с `remove` для `null`.

### 4.17. `lib/features/settings/settings_screen.dart`

- Строки 13–16: `watch` настроек и модели users; город берётся из `UsersModel`,
  потому что он же фильтрует список.
- Строки 19–22: в выпадающий список добавляется выбранный город, даже если его
  нет в текущих данных. Иначе `DropdownButton` бросает assert: значение должно
  быть среди items.
- Строки 28–49: переключатель темы и dropdown города. `onChanged: users.setCity`.
- Строки 53–61: выход — `AuthModel.logout()` и `popUntil` к корню.

---

### 4.18. `lib/features/profile/profile_screen.dart`

- `_pick` (22–39):
  - `ImagePicker().pickImage`;
  - `picked == null` → пользователь отменил, выходим;
  - `mounted` проверяется после каждого `await`;
  - копирует файл в Documents (`avatar.jpg`);
  - `FileImage(saved).evict()` — сбрасывает кэш картинки, потому что путь тот же,
    а байты новые;
  - сохраняет путь через `SettingsModel`.
- `_takePhoto` (41–68): разрешение запрашивается **в момент нажатия**, не в
  `initState`; `switch` по всем статусам.
- `_showSettingsDialog` (70–94): если доступ запрещён навсегда — диалог с кнопкой
  «Open settings».
- `build` (97–134): аватар, спиннер или две кнопки.

Это не центр лабы, но показывает работу с платформенными разрешениями и диском.

---

## 5. Как всё связано (короткие ответы на «покажи связь»)

1. **Кто создаёт зависимости?** `main.dart`. Больше никто.
2. **Как экран получает модель?** `context.watch<UsersModel>()` из Provider.
3. **Как модель получает данные?** Через `UserRepository`, переданный в
   конструктор.
4. **Кто выбирает real/fake?** `main.dart`, строки 32–33.
5. **Как тест подменяет сеть?** `FakeUserRepository` или `MockClient` внутри
   `ApiClient`.
6. **Как тест подменяет диск?** Никак: тесты не вызывают `UsersCache` (кроме
   неудачного `getAll`, который падает до записи). Для `SettingsModel` в тестах
   не нужен диск, потому что тестов на него нет.
7. **Кто знает про `package:http`?** `ApiClient` и (теоретически) файлы
   `*_repository.dart`. Фактически — только `ApiClient`.
8. **Кто знает про `package:flutter/material`?** Экраны и виджеты. Не модели,
   не репозитории, не `core/api`.
9. **Почему `notifyListeners()` работает?** `ChangeNotifier` хранит список
   слушателей; Provider подписывается на него и вызывает `setState` внутри.
10. **Почему `watch`, а не `read`?** `watch` подписывает на изменения; `read` —
    одноразово, для действий (например, `logout()` в обработчике).

---

## 6. Тесты: что именно проверяется и что сломает каждый

Все тесты лежат в `test/` и запускаются `flutter test`. Итого **11**.

### 6.1. `test/features/users/user_test.dart` — 3 теста

1. **`parses the real user 1 payload`**
   - Arrange: JSON user 1.
   - Act: `User.fromJson`.
   - Assert: имя, город, `lat == -37.3159` (double).
   - Сломается, если перепутать вложенность `address/geo` или не парсить строку
     в double.

2. **`a string id is a contract violation`**
   - Меняем `"id": 1` на `"id": "1"`.
   - Ожидаем `TypeError`.
   - Сломается, если заменить `as int` на `int.tryParse`/`toString`: тогда тест
     станет зелёным, а контракт — «мягким». Лаба требует строгости.

3. **`a numeric lat is not a String`**
   - Ставим `lat: -37.3159` числом.
   - Ожидаем `TypeError`.
   - Это воспроизведение бага Level 5 на уровне модели.

Почему `throwsA(isA<TypeError>())`, а не `throwsException`? Потому что проверяем
именно тип ошибки: `TypeError` — это каст, а не сетевая ошибка.

### 6.2. `test/features/users/users_model_test.dart` — 2 теста

1. **`fills items from the repository`**
   - `UsersModel(FakeUserRepository())`.
   - `await model.load()`.
   - `items.length == 2`, `loading == false`, `error == null`.
   - Сломается, если модель не сохранит `result.items` или забудет
     `loading = false`.

2. **`NoConnection sets error`**
   - `FakeUserRepository(fail: true)`.
   - `await model.load()`.
   - `error is NoConnectionException`, `loading == false`.
   - Сломается, если убрать `catch`, если поймать и не сохранить ошибку, если
     забыть `finally`. Это тот самый тест из задания: заменили
     `on ApiException catch (e) { _error = e; }` на `catch (_) {}` — тест красный.

Почему это unit-тест? Нет сети, нет диска, нет таймера: фейк отвечает мгновенно.

### 6.3. `test/features/users/user_repository_test.dart` — 4 теста

Хелпер:

```dart
HttpUserRepository repositoryThat(Future<http.Response> Function() call) {
  return HttpUserRepository(
    ApiClient(client: MockClient((_) => call())),
    UsersCache(),
  );
}
```

`MockClient` — реализация `http.Client` из `package:http/testing`, которая вместо
сети вызывает функцию. Поэтому `ApiClient` и принимает клиент в конструкторе.

1. **404** → `NotFoundException`. `_check` видит 404.
2. **500** → `ServerException`. `_check` бросает `ServerException(500)`.
3. **SocketException** → `NoConnectionException`. `_send` ловит.
4. **numeric lat** → `BadResponseException`. `_fetchAll` ловит `TypeError` и
   переводит в именованную ошибку. Это тест фикса Level 5 на уровне репозитория.

Почему не проверяем 404 через `getAll`? Потому что `getAll` при сетевой ошибке
лезет в кэш и трогает диск; `getById` — чистый путь без кэша.

### 6.4. `test/features/users/users_screen_test.dart` — 1 widget-тест

```dart
final model = UsersModel(FakeUserRepository(fail: true, delay: Duration(milliseconds: 20)));
await tester.runAsync(model.load);
await tester.pumpWidget(MaterialApp(home: ChangeNotifierProvider<UsersModel>.value(
  value: model,
  child: const UsersScreen(),
)));
expect(find.text('No connection'), findsOneWidget);
expect(find.text('Retry'), findsOneWidget);
await tester.tap(find.text('Retry'));
await tester.pump();
expect(find.byType(CircularProgressIndicator), findsOneWidget);
```

- `runAsync` нужен, потому что `FakeUserRepository` использует `Future.delayed`,
  а widget-тест живёт на фейковых часах.
- После `pumpWidget` модель уже в состоянии ошибки → `OfflineView`.
- Tap → `load()` → `loading = true` → `pump()` рисует спиннер.
- Последний `pump(50ms)` даёт таймеру завершиться, чтобы тест не оставил
  «pending timer».

Сломается, если переименовать `Retry` в `Try again`: `Expected: exactly one
matching candidate, Actual: zero`. Это и есть доказательство, что тест живой.

### 6.5. `test/features/auth/login_screen_test.dart` — 1 widget-тест

Проверяет, что форма входа вообще собирается: два `TextFormField`, `Sign in`
в AppBar и на кнопке. `AuthModel` создаётся с `SecureStore`, но ни один метод
не вызывается — диск не трогается.

### 6.6. Почему тесты не трогают сеть/диск/часы

- Сеть: `FakeUserRepository` / `MockClient`.
- Диск: `getById` не использует кэш; `getAll` с ошибкой падает до `save`.
- Часы: нет `DateTime.now`, нет реальных задержек в unit-тестах; в widget-тесте
  задержка управляется `pump`.
- Поэтому тесты зелёные в самолёте и на «медленном» CI.

---

## 7. Level 5: трасса, разбор и фикс

### 7.1. Что было посажено

В `FakeUserRepository.usersJson` у первого пользователя:

```json
"geo": { "lat": -37.3159, "lng": "81.1496" }
```

Вместо строки `"-37.3159"` — число.

### 7.2. Реальная трасса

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
```

### 7.3. Как читать за 30 секунд

1. **Message** — `type 'double' is not a subtype of type 'String' in type cast`.
   Значит, где-то `as String` получил число.
2. **Первый свой кадр** — `#0 Geo.fromJson`, файл `user.dart`, строка 114,
   колонка 35. Это `double.parse(json['lat'] as String)`.
3. **Путь** — `Geo.fromJson` ← `Address.fromJson` ← `User.fromJson` ←
   `FakeUserRepository.getAll` ← (асинхронно) `UsersModel.load`. То есть данные
   пришли из репозитория в модель, а упали на разборе JSON.
4. **Данные** — пользователь 1, Leanne Graham, поле `address.geo.lat`,
   пришло `-37.3159` числом, ожидалась строка.

`<asynchronous suspension>` означает: выполнение шло через `await`, и стек
«перепрыгнул» из синхронного разбора в асинхронный `load`. Это не ошибка, это
пометка асинхронного перехода.

### 7.4. Почему #0 — правильное место бросить, но неправильное чинить

`Geo.fromJson` — граница, где JSON превращается в типизированный Dart. Именно
здесь контракт должен проверяться: если `lat` не строка, лучше узнать об этом
немедленно и точно. Но «чинить» там нельзя: если `fromJson` начнёт принимать
любой тип (`toString()`, `tryParse`), приложение перестанет замечать, что сервер
сломал контракт. Ошибка расползётся дальше и всплывёт в другом месте.

Правильное место фикса — репозиторий, который знает контекст «это users»:
он переводит `TypeError` в `BadResponseException('users: lat is not a String')`.
Модель ловит `ApiException`, экран показывает `ErrorView`, приложение не падает.

### 7.5. Два теста на баг

- `user_test.dart` — падает `TypeError` в модели.
- `user_repository_test.dart` — репозиторий отдаёт `BadResponseException`.
- Плюс `NOTES.md` содержит аннотированную трассу.

---

## 8. `tool/check_layers.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

violations=0

http=$(grep -rl "package:http" lib/ | grep -v -e 'core/api' -e '_repository.dart' || true)
if [ -n "$http" ]; then
  echo "package:http leaked outside core/api and *_repository.dart:"
  echo "$http"
  violations=1
fi

ui=$(grep -rl "package:flutter/material" lib/ | grep -e '_model.dart' -e '_repository.dart' -e 'core/api' || true)
if [ -n "$ui" ]; then
  echo "package:flutter/material leaked into a model/repository/core/api:"
  echo "$ui"
  violations=1
fi

exit "$violations"
```

Построчно:

- `set -euo pipefail` — скрипт останавливается на ошибках, неопределённых
  переменных и в пайпах.
- `cd "$(dirname "$0")/.."` — работаем из корня проекта, откуда бы скрипт ни
  запустили.
- Первый `grep -rl` ищет файлы с `package:http`; второй отфильтровывает
  разрешённые (`core/api`, `*_repository.dart`).
- Второй `grep` ищет `material` и оставляет только модели/репозитории/`core/api`
  — если что-то нашлось, это нарушение.
- `exit 0` при чистоте, `exit 1` при нарушении.

Проверка «сломать нарочно»: добавить в `users_screen.dart`
`import 'package:http/http.dart' as http;` → скрипт печатает файл. Убрать.
Компилятор при этом молчит: слои — это архитектурное правило, а не синтаксис.

---

## 9. Вопросы на защите и готовые ответы

**1. Почему feature-first, а не папки `models/`, `screens/`, `services/`?**
Потому что фича — единица изменения. Всё про users лежит в `features/users`,
всё про auth — в `features/auth`. При добавлении фичи не нужно трогать пять
общих папок; код, который меняется вместе, лежит вместе.

**2. Что такое composition root?**
Единственное место, где создаются конкретные реализации и связываются
зависимости. У нас это `main.dart`. Остальной код получает готовые объекты.

**3. Почему `abstract interface class`, а не просто класс?**
Интерфейс описывает контракт и запрещает наследовать реализацию. Модель зависит
от трёх методов, а не от `Http`, `http.Client` и кэша. Это и есть seam для тестов.

**4. Почему модель не создаёт репозиторий сама?**
Тогда её нельзя протестировать без сети. Первая строка arrange в тесте
«NoConnection sets error» была бы невозможна: некуда передать
`FakeUserRepository(fail: true)`.

**5. Почему `UsersModel` принимает `UserRepository`, а не `HttpUserRepository`?**
Принцип инверсии зависимостей: модель не должна знать, откуда данные. В
production придёт HTTP, в тесте — фейк, в demo — фейк.

**6. Почему `onCityChanged` — колбэк, а не `SettingsModel`?**
Модель не должна импортировать `shared_preferences` и настройки. Ей достаточно
функции «сохрани город». Это тоже внедрение зависимости, но в виде функции.

**7. Почему `error` имеет тип `Object?`, а не `String?`?**
Чтобы экран различал `NoConnectionException` (offline + Retry) и другие
`ApiException` (generic error). Если хранить только строку, эта информация
теряется.

**8. Почему `ApiClient` принимает `http.Client`?**
Для `MockClient` в тестах. В production аргумент не передаётся, и создаётся
настоящий клиент. Это позволяет тестировать коды 404/500/socket без сети.

**9. Почему статус проверяется до `jsonDecode`?**
На 404 тело может быть HTML или пустым. Сначала статус → именованная ошибка,
потом разбор тела. Иначе `FormatException` замаскирует настоящую причину.

**10. Почему `NoConnectionException` создаётся в `_send`, а не в репозитории?**
`SocketException`, `ClientException`, `TimeoutException` — детали транспорта.
Только `ApiClient` знает `package:http`/`dart:io`. Наружу он отдаёт одну
доменную ошибку.

**11. Почему `TypeError` маппится в `BadResponseException` в репозитории?**
Репозиторий знает, что парсит users, и может дать осмысленное сообщение. Модель
и экран не должны знать про `lat` и `as String`.

**12. Почему не сделать `double.tryParse` и не подставить 0?**
Это скрыло бы нарушение контракта. Сервер прислал неверный тип — приложение
должно показать ошибку, а не тихо нарисовать координату 0. Строгий каст — это
проверка контракта.

**13. Почему в JSON `lat` строка, а в модели double?**
Так устроен jsonplaceholder: координаты приходят строками. Модель приводит их к
удобному типу `double`, а `toJson` возвращает строки для round-trip кэша.

**14. Как работает кэш?**
`getAll`: успех сети → `UsersCache.save` в Documents; `NoConnectionException` →
`UsersCache.load`. Если кэша нет — ошибка уходит наверх, экран показывает offline.
`fromCache: true` включает баннер.

**15. Почему кэш в Documents, а не Temporary?**
Temporary может быть очищен системой в любой момент. Кэш пользователей должен
переживать перезапуск, поэтому Documents.

**16. Почему токен в `SecureStore`, а настройки в `SharedPreferences`?**
Токен — секрет, ему место в Keychain/Keystore. Тема и город — не секреты, для них
достаточно обычных prefs.

**17. Почему `AuthModel` использует factory и приватный конструктор?**
Чтобы снаружи нельзя было создать модель без явного `signedIn`. Это делает
начальное состояние явным и предотвращает «забыл передать».

**18. Почему после логина нет `Navigator.push`?**
`App` слушает `AuthModel` и меняет `home`. Это декларативный подход: состояние
изменилось — UI перестроился. Навигация не знает про бизнес-правило входа.

**19. `watch` и `read` — в чём разница?**
`watch` подписывает на изменения и перестраивает виджет. `read` читает один раз
без подписки — для обработчиков (`onPressed`, `_save`).

**20. Почему виджеты, а не методы `_buildHeader()`?**
Виджет может быть `const`, имеет свой rebuild scope, виден в DevTools по имени,
тестируется отдельно. Метод — просто часть `build()` родителя.

**21. Что даёт `const`?**
Виджет создаётся один раз и переиспользуется, если параметры не изменились.
Меньше аллокаций и rebuild. Анализатор `prefer_const_constructors` следит за этим.

**22. Почему `build()` должен быть меньше 60 строк?**
Это эвристика читаемости: длинный `build` трудно понимать и тестировать. Мы
разнесли состояния и шапку по виджетам, поэтому у `UsersScreen` остался только
выбор состояния.

**23. Как тест ловит переименование `Retry`?**
`find.text('Retry')` ищет текст в дереве. Если заменить на «Try again», finder
вернёт 0, тест упадёт с `Expected: exactly one matching candidate`.
Это доказывает, что тест проверяет поведение, а не просто «что-то нарисовалось».

**24. Почему widget-тест не требует эмулятора?**
`flutter test` поднимает headless-окружение и рендерит дерево в память. Поэтому
тест идёт около секунды и не зависит от Android/iOS.

**25. Почему 404/500/socket тестируются на репозитории, а не на экране?**
Это unit-уровень: проверить маппинг ошибок дешевле и точнее. Экран тестируется
отдельно, на состоянии ошибки. Так тесты не дублируют друг друга.

**26. Что такое `<asynchronous suspension>`?**
Пометка в стеке, что выполнение прошло через `await`: синхронный стек
«прерывается» и продолжается позже в другом микротаске. Это помогает понять,
что ошибка произошла уже после асинхронного вызова.

**27. Как прочитать трассу за 30 секунд?**
Сверху вниз: message → первый кадр с нашим файлом (строка и колонка) → путь до
нашего кода → данные. В нашем случае: `double` вместо `String` → `Geo.fromJson`
114:35 → `User.fromJson` → `getAll` → `UsersModel.load` → поле `address.geo.lat`.

**28. Почему #0 — правильное место бросить, но неправильное чинить?**
На границе JSON→Dart видно нарушение контракта, поэтому бросать там правильно.
Но если «починить» там, приняв любой тип, ошибка станет невидимой. Чинить нужно
в репозитории: перевести в именованную ошибку и показать пользователю.

**29. Что будет, если убрать `catch TypeError` в репозитории?**
`TypeError` долетит до `UsersModel.load`, который ловит только `ApiException`.
Исключение станет необработанным, приложение упадёт. Тест
`a numeric lat becomes BadResponseException` станет красным.

**30. Что будет, если импортировать `package:http` в экран?**
Код скомпилируется и приложение запустится, но `tool/check_layers.sh` напечатает
файл и вернёт код 1. Слои — архитектурное правило, компилятор его не проверяет.

**31. Что будет, если `UsersModel` начнёт создавать `HttpUserRepository` сам?**
Тест «NoConnection sets error» нельзя будет написать: некуда передать фейк.
Придётся либо поднимать сеть, либо подменять глобальные синглтоны. Это и есть
причина, почему в лабе первым делом вводят интерфейс.

**32. Почему фейк лежит в `lib`, а не только в `test`?**
Он нужен demo-режиму в `main.dart` (показать приложение без сети на защите).
В `test/fakes/` лежит re-export, чтобы тесты импортировали его из ожидаемого
места. Реализация одна, дублирования нет.

**33. Почему `ListView.builder`, а не `ListView(children: ...)`?**
`builder` создаёт элементы лениво, по мере прокрутки. Для двух пользователей
разницы нет, но для большого списка — принципиально.

**34. Почему `User.city` — геттер, а не поле?**
В API город вложен в `address`. Дублировать поле в `User` означало бы два
источника правды. Геттер читает из `address.city`.

**35. Почему `User.draft`, а не `User(...)` с пустыми полями в форме?**
Черновик — отдельное намерение: id ещё нет, адрес пустой, сервер назначит id.
Фабрика скрывает эти детали от формы.

**36. Почему `Uri.https(host, path)`, а не склейка строк?**
`Uri` корректно экранирует спецсимволы и query-параметры. Склейка строк ломается
на пробелах и `&`.

**37. Почему `utf8.decode(bodyBytes)`?**
`http.Response.body` зависит от заголовка charset; если сервер его не прислал,
можно получить неправильную кодировку. Мы декодируем байты как UTF-8 явно.

**38. Почему таймаут 10 секунд?**
Чтобы запрос не висел бесконечно. 10 секунд — разумный компромисс для мобильного
приложения. Таймаут превращается в `NoConnectionException`.

**39. Почему `SettingsModel` читается до `runApp`?**
Иначе первый кадр будет светлым, а потом резко тёмным. Чтение до `runApp` даёт
правильную тему сразу.

**40. Почему `Provider<SecureStore>.value`?**
Объект уже создан в `main`; `.value` говорит Provider «не создавай и не
уничтожай, просто отдай этот экземпляр».

---

## 10. Что показать на защите (демо-сценарий)

### 10.1. Четыре команды (30 секунд)

```bash
cd lib/week13/users_api
flutter analyze
dart format .
flutter test
bash tool/check_layers.sh
```

Ожидаемо:

```text
No issues found!
Formatted 31 files (0 changed)
+11: All tests passed!
(пусто, exit 0)
```

### 10.2. Показать, что тест живой (30 секунд)

1. В `lib/features/users/users_model.dart`, строка 52, заменить:
   ```dart
   } on ApiException catch (e) {
     _error = e;
   ```
   на:
   ```dart
   } catch (_) {
   ```
2. `flutter test test/features/users/users_model_test.dart` → красный
   `NoConnection sets error`.
3. Вернуть обратно → зелёный.

### 10.3. Показать, что слои проверяются (20 секунд)

1. Добавить в `users_screen.dart`: `import 'package:http/http.dart' as http;`
2. `bash tool/check_layers.sh` → печатает `users_screen.dart`, exit 1.
3. Убрать импорт → пусто.

### 10.4. Показать demo-режим (30 секунд)

В `main.dart` раскомментировать:
```dart
import 'features/users/fake_user_repository.dart';
...
final UserRepository repo = FakeUserRepository();
```
Запустить → два пользователя без сети. Вернуть обратно.

### 10.5. Показать трассу (30 секунд)

Открыть `NOTES.md`, раздел Level 5:
- message;
- `#0 user.dart:114:35`;
- путь до `UsersModel.load`;
- данные: `lat` числом;
- фикс: `BadResponseException`.

---

## 11. Слабые места и как честно отвечать

1. **`grep -rn "HttpUserRepository(" lib/` даёт две строки, а не одну.**
   Первая — объявление конструктора в `user_repository.dart`, вторая —
   единственное место создания в `main.dart`. Это нормально для Dart: конструктор
   не может называться иначе. Смысл требования — «одна точка сборки», и она одна.
   Если спросят, показать `main.dart:32` и сказать: «вот единственное создание;
   вторая строка — сигнатура класса».

2. **Фейк лежит в `lib`, а не в `test`.** Нужен для demo-режима. В `test/fakes`
   — re-export. Реализация одна.

3. **`AuthModel` зависит от конкретного `SecureStore`, а не от интерфейса.**
   `SecureStore` — тонкая обёртка над плагином, без бизнес-логики. Для лабы
   достаточно; если развивать, можно сделать `TokenStore` интерфейсом и
   `FakeTokenStore`.

4. **`SettingsModel` не тестируется.** В лабе обязательны 7 тестов, у нас 11;
   настройки — не правило, которое ломается тихо. При желании добавить
   `InMemoryPrefs` сложно: `SharedPreferencesAsync` — плагин; можно вынести
   интерфейс.

5. **`new_user_screen.dart` есть, хотя его нет в минимальном дереве.** Оставлен
   из Practice 12, чтобы не терять функцию. Это плюс, а не минус.

6. **`env.dart` нет.** Это Practice 14 (`--dart-define`). В Practice 13 demo
   переключается комментарием, как требует задание.

7. **`HttpUserRepository.create` маппит любой `TypeError` в сообщение про lat.**
   В реальном проекте сообщение было бы общее (`users: invalid shape`). В лабе
   важна конкретная формулировка для трассы; можно сказать, что сообщение можно
   уточнить по имени поля.

---

## 12. План рассказа на 5 минут

1. **0:00–0:30** — что это за проект и главная фраза: зависимости идут вниз,
   `main` — composition root.
2. **0:30–1:30** — дерево: core / features / test; показать `check_layers.sh`
   и объяснить два grep.
3. **1:30–2:30** — путь запроса: `UsersScreen` → `UsersModel` →
   `UserRepository` → `HttpUserRepository` → `ApiClient` → http. Показать
   `FakeUserRepository` и сказать, почему модель не знает, кто перед ней.
4. **2:30–3:30** — тесты: 11, три уровня (JSON, модель, HTTP-маппинг) + widget.
   Показать красный тест при удалении `catch`.
5. **3:30–4:30** — трасса Level 5: message, `#0 114:35`, путь, данные, фикс в
   репозитории.
6. **4:30–5:00** — вывод четырёх команд и `git log` как история шагов.

---

## 13. Мини-шпаргалка «одна строка на файл»

| Файл | Одной строкой |
|---|---|
| `main.dart` | Собирает всё: prefs, token, ApiClient, repo, модели, Provider. |
| `app.dart` | MaterialApp; тема из SettingsModel, экран из AuthModel. |
| `api_client.dart` | HTTP: timeout, статус → исключение, JSON → dynamic. |
| `api_exception.dart` | Именованные ошибки: no connection, 404, 401, 5xx, bad JSON. |
| `secure_store.dart` | Токен в Keychain/Keystore. |
| `user.dart` | User/Address/Geo, строгий fromJson, toJson, draft. |
| `user_repository.dart` | Контракт + HTTP-реализация + кэш + маппинг TypeError. |
| `fake_user_repository.dart` | Два пользователя в памяти, fail/delay. |
| `users_cache.dart` | users.json в Documents, save/load, null при проблеме. |
| `users_model.dart` | loading/error/items/fromCache + фильтр + load/create. |
| `users_screen.dart` | Выбор состояния: spinner/offline/error/empty/list. |
| `users_header.dart` | AppBar и переходы в Profile/Settings. |
| `city_filter.dart` | Чипы All/город → `setCity`. |
| `user_tile.dart` | Строка списка → detail. |
| `offline_banner.dart` | «Данные из кэша» + Retry. |
| `offline_view.dart` | «No connection» + Retry. |
| `error_view.dart` | Текст ошибки + Retry. |
| `empty_view.dart` | «No users for this city». |
| `user_detail_screen.dart` | Контакты, запуск mailto/tel/http, debug-токен. |
| `new_user_screen.dart` | Форма → draft → create → pop. |
| `auth_model.dart` | login/logout, токен, signedIn. |
| `login_screen.dart` | Форма, валидация, busy, ошибка. |
| `settings_model.dart` | Тема/город/аватар, notify → диск. |
| `settings_screen.dart` | Переключатели, фильтр, выход. |
| `profile_screen.dart` | Галерея/камера, permissions, копия в Documents. |
| `user_repository_test.dart` | MockClient: 404, 500, socket, lat. |
| `users_model_test.dart` | items и NoConnection через фейк. |
| `user_test.dart` | fromJson: валидный, string id, numeric lat. |
| `users_screen_test.dart` | Offline + Retry + спиннер. |
| `login_screen_test.dart` | Форма входа собирается. |

---

## 14. Финальный чек-лист перед защитой

- [ ] `flutter analyze` → `No issues found!`
- [ ] `dart format .` → `0 changed`
- [ ] `flutter test` → `+11: All tests passed!`
- [ ] `bash tool/check_layers.sh` → пусто, exit 0
- [ ] `git log --oneline` → история из именованных шагов
- [ ] `NOTES.md` → трасса с `#0 ...:114:35` и объяснением
- [ ] `README.md` → в конце вывод четырёх команд
- [ ] уметь без подглядывания нарисовать схему
      `Screen → Model → Repository → ApiClient → http`
- [ ] уметь объяснить одну ошибку, один тест и один виджет
- [ ] уметь включить demo-режим и вернуть обратно
- [ ] `git status` чистый (или только осознанные изменения)
- [ ] `git push` сделан
```
