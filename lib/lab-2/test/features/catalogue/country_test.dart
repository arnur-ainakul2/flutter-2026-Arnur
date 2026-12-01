import 'package:flutter_test/flutter_test.dart';
import 'package:tripbook/features/catalogue/country.dart';

void main() {
  final json = <String, dynamic>{
    'name': {'common': 'Kazakhstan', 'official': 'Republic of Kazakhstan'},
    'cca2': 'KZ',
    'capital': ['Astana'],
    'region': 'Asia',
    'subregion': 'Central Asia',
    'population': 19000000,
    'area': 2724900,
    'flags': {
      'png': 'https://flagcdn.com/w320/kz.png',
      'svg': 'https://flagcdn.com/kz.svg',
      'alt': 'Kazakhstan flag',
    },
    'currencies': {
      'KZT': {'name': 'Kazakhstani tenge', 'symbol': '₸'},
    },
    'languages': {'kaz': 'Kazakh', 'rus': 'Russian'},
    'latlng': [48, 68],
    'timezones': ['UTC+05:00'],
    'maps': {'googleMaps': 'https://goo.gl/maps/kz'},
  };

  group('Country.fromJson', () {
    test('reads the nested objects and numbers', () {
      final country = Country.fromJson(json);
      expect(country.code, 'KZ');
      expect(country.name.common, 'Kazakhstan');
      expect(country.name.official, 'Republic of Kazakhstan');
      expect(country.capital, ['Astana']);
      expect(country.flags.png, endsWith('kz.png'));
      expect(country.currencies.single.name, 'Kazakhstani tenge');
      expect(country.languages, ['Kazakh', 'Russian']);
      expect(country.latlng, [48.0, 68.0]);
      expect(country.mapUrl, 'https://goo.gl/maps/kz');
    });

    test('a wrong type throws at the edge', () {
      final broken = {...json, 'population': 'many'};
      expect(() => Country.fromJson(broken), throwsA(isA<TypeError>()));
    });

    test('derived values live in the model', () {
      final country = Country.fromJson(json);
      expect(country.capitalLabel, 'Astana');
      expect(country.populationPerKm2, closeTo(6.97, 0.01));
    });

    test('copyWith keeps the untouched fields', () {
      final country = Country.fromJson(json).copyWith(region: 'Europe');
      expect(country.region, 'Europe');
      expect(country.code, 'KZ');
    });
  });
}
