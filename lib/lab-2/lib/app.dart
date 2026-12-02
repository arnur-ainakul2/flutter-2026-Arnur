import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/ui/app_routes.dart';
import 'features/auth/auth_model.dart';
import 'features/auth/login_screen.dart';
import 'features/catalogue/country_args.dart';
import 'features/catalogue/country_detail_screen.dart';
import 'features/settings/about_screen.dart';
import 'features/settings/settings_model.dart';
import 'features/shell/home_shell.dart';
import 'features/trips/trip_form_args.dart';
import 'features/trips/trip_form_screen.dart';

class TripbookApp extends StatelessWidget {
  const TripbookApp({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = context.watch<SettingsModel>().dark;
    final signedIn = context.watch<AuthModel>().signedIn;
    const seed = Color(0xFF0F3D3E);

    return MaterialApp(
      title: 'Tripbook',
      debugShowCheckedModeBanner: false,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      // The first screen depends on the token read before runApp.
      home: signedIn ? const HomeShell() : const LoginScreen(),
      onGenerateRoute: _route,
    );
  }

  Route<dynamic>? _route(RouteSettings settings) {
    final arguments = settings.arguments;
    if (settings.name == Routes.country && arguments is CountryArgs) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => CountryDetailScreen(country: arguments.country),
      );
    }
    if (settings.name == Routes.tripForm) {
      final args = arguments is TripFormArgs ? arguments : null;
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => TripFormScreen(
          trip: args?.trip,
          countryName: args?.country?.name,
          countryCode: args?.country?.code,
        ),
      );
    }
    if (settings.name == Routes.about) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AboutScreen(),
      );
    }
    return null;
  }
}
