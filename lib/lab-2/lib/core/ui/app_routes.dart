import '../../features/catalogue/country.dart';
import '../../features/trips/trip.dart';

/// Route names are constants: no screen writes a string literal twice.
abstract final class Routes {
  static const login = '/login';
  static const home = '/';
  static const country = '/country';
  static const tripForm = '/trip-form';
  static const about = '/about';
}

class CountryArgs {
  const CountryArgs(this.country);

  final Country country;
}

class TripFormArgs {
  const TripFormArgs({this.trip, this.country});

  final Trip? trip;
  final Country? country;
}
