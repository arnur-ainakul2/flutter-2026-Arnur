import '../catalogue/country.dart';
import 'trip.dart';

/// Arguments for the form: an existing trip, a country to prefill, or neither.
class TripFormArgs {
  const TripFormArgs({this.trip, this.country});

  final Trip? trip;
  final Country? country;
}
