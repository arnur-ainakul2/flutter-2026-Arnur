// A deliberate defect for docs/trace.md (R38): the server sends a string where
// the model expects the nested `region` object. Run it with:
//   dart run tool/planted_crash.dart
//
// The repository catches this TypeError at the edge and rethrows a
// BadResponseException; the raw trace below is what the crash looks like when
// the catch is removed, and it is what the annotation in docs/trace.md reads.
import 'package:tripbook/features/catalogue/country.dart';

void main() {
  final broken = <String, dynamic>{
    'id': 'JPN',
    'iso2Code': 'JP',
    'name': 'Japan',
    'region': 'East Asia & Pacific', // the defect: a string, not an object
    'incomeLevel': {'id': 'HIC', 'iso2code': 'XD', 'value': 'High income'},
    'lendingType': {'id': 'LNX', 'iso2code': 'XX', 'value': 'Not classified'},
    'capitalCity': 'Tokyo',
    'latitude': '35.67',
    'longitude': '139.77',
  };
  Country.fromJson(broken);
}
