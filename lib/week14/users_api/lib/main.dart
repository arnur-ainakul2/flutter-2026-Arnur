import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/env.dart';
import 'core/storage/secure_store.dart';
import 'features/auth/auth_model.dart';
import 'features/settings/settings_model.dart';
import 'features/users/fake_user_repository.dart';
import 'features/users/user_repository.dart';
import 'features/users/users_cache.dart';
import 'features/users/users_model.dart';

/// The composition root: the ONLY place that chooses real or fake, and the
/// only place that turns compile-time [Env] constants into objects.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // before any plugin

  // Read from disk BEFORE runApp -> no flash of the wrong theme.
  final prefs = SharedPreferencesAsync();
  final dark = await prefs.getBool('darkMode') ?? false;
  final city = await prefs.getString('cityFilter');
  final avatarPath = await prefs.getString('avatarPath');
  final devApiHost = await prefs.getString('devApiHost');

  final store = SecureStore();
  final token = await store.readToken();

  // The host is baked in by --dart-define / --dart-define-from-file.
  // In debug a tester may override it from Settings; the value is persisted.
  final api = ApiClient(host: devApiHost ?? Env.host);

  // Practice 14: the commented demo line became a const switch.
  // USE_FAKES=true builds an app that never touches the network.
  final UserRepository repo = Env.useFakes
      ? FakeUserRepository()
      : HttpUserRepository(api, UsersCache());

  final settings = SettingsModel(
    prefs,
    dark: dark,
    city: city,
    avatarPath: avatarPath,
    devApiHost: devApiHost,
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<SecureStore>.value(value: store),
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(
          create: (_) => AuthModel(store, signedIn: token != null),
        ),
        ChangeNotifierProvider(
          create: (_) => UsersModel(
            repo,
            city: city,
            onCityChanged: settings.setCity, // persists the filter
          )..load(),
        ),
      ],
      child: const App(),
    ),
  );
}
