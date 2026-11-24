import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/storage/secure_store.dart';
import 'features/auth/auth_model.dart';
import 'features/settings/settings_model.dart';
import 'features/users/user_repository.dart';
import 'features/users/users_cache.dart';
import 'features/users/users_model.dart';

// Demo mode: uncomment the import together with the fake repository below.
// import 'features/users/fake_user_repository.dart';

/// The composition root: the ONLY place that chooses real or fake.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // before any plugin

  // Read from disk BEFORE runApp -> no flash of the wrong theme.
  final prefs = SharedPreferencesAsync();
  final dark = await prefs.getBool('darkMode') ?? false;
  final city = await prefs.getString('cityFilter');
  final avatarPath = await prefs.getString('avatarPath');

  final store = SecureStore();
  final token = await store.readToken();

  // ApiClient -> HttpUserRepository -> UsersModel -> MultiProvider
  final api = ApiClient();
  final UserRepository repo = HttpUserRepository(api, UsersCache());
  // final UserRepository repo = FakeUserRepository(); // demo: no network

  final settings = SettingsModel(
    prefs,
    dark: dark,
    city: city,
    avatarPath: avatarPath,
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<SecureStore>.value(value: store),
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
