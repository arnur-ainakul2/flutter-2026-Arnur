import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/env.dart';
import 'core/storage/photo_store.dart';
import 'core/storage/secure_store.dart';
import 'features/auth/auth_model.dart';
import 'features/auth/fake_auth_repository.dart';
import 'features/catalogue/catalogue_cache.dart';
import 'features/catalogue/catalogue_model.dart';
import 'features/catalogue/catalogue_repository.dart';
import 'features/catalogue/fake_catalogue_repository.dart';
import 'features/catalogue/http_catalogue_repository.dart';
import 'features/settings/settings_model.dart';
import 'features/trips/fake_trip_repository.dart';
import 'features/trips/http_trip_repository.dart';
import 'features/trips/trip_cache.dart';
import 'features/trips/trip_repository.dart';
import 'features/trips/trips_model.dart';

/// The composition root: the only place that chooses real or fake and the
/// only place that names an `Http...` class.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = SharedPreferencesAsync();
  final dark = await prefs.getBool('darkMode') ?? false;
  final region = await prefs.getString('defaultRegion');
  final avatarPath = await prefs.getString('avatarPath');

  final store = SecureStore();
  final token = await store.readToken();

  final CatalogueRepository catalogueRepository;
  final TripRepository tripRepository;

  if (Env.useFakes) {
    catalogueRepository = FakeCatalogueRepository();
    tripRepository = FakeTripRepository();
  } else {
    catalogueRepository = HttpCatalogueRepository(
      ApiClient.create(host: Env.catalogueHost, store: store),
      CatalogueCache(),
    );
    tripRepository = HttpTripRepository(
      // api.restful-api.dev answers 401 to an Authorization header from a
      // different issuer, and this public host issued no token: send none.
      ApiClient.create(host: Env.tripsHost, store: store, sendToken: false),
      cache: TripCache(),
    );
  }

  final settings = SettingsModel(
    prefs,
    dark: dark,
    defaultRegion: region,
    avatarPath: avatarPath,
  );
  final catalogue = CatalogueModel(catalogueRepository, region: region);
  final trips = TripsModel(tripRepository);
  final auth = AuthModel(
    const FakeAuthRepository(),
    store,
    signedIn: token != null,
  );

  // The list screens load on first build; trips also feed the nav badge.
  unawaited(trips.load());

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: catalogue),
        ChangeNotifierProvider.value(value: trips),
        Provider<PhotoStore>.value(value: PhotoStore()),
      ],
      child: const TripbookApp(),
    ),
  );
}
