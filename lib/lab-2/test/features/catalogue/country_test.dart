import 'package:flutter_test/flutter_test.dart';
import 'package:tripbook/features/catalogue/country.dart';
import 'package:tripbook/features/catalogue/country_group.dart';

void main() {
  final json = <String, dynamic>{
    'id': 'KAZ',
    'iso2Code': 'KZ',
    'name': 'Kazakhstan',
    'region': {'id': 'ECS', 'iso2code': 'Z7', 'value': 'Europe & Central Asia'},
    'adminregion': {
      'id': 'ECA',
      'iso2code': '7E',
      'value': 'Europe & Central Asia (excluding high income)',
    },
    'incomeLevel': {
      'id': 'UMC',
      'iso2code': 'XT',
      'value': 'Upper middle income',
    },
    'lendingType': {'id': 'IBD', 'iso2code': 'XF', 'value': 'IBRD'},
    'capitalCity': 'Astana',
    'longitude': '71.4382',
    'latitude': '51.1879',
  };

  group('Country.fromJson', () {
    test('reads the nested group objects and coordinates', () {
      final country = Country.fromJson(json);
      expect(country.id, 'KAZ');
      expect(country.code, 'KZ');
      expect(country.name, 'Kazakhstan');
      expect(country.region.value, 'Europe & Central Asia');
      expect(country.adminRegion.value, contains('excluding high income'));
      expect(country.incomeLevel.value, 'Upper middle income');
      expect(country.lendingType.value, 'IBRD');
      expect(country.capitalCity, 'Astana');
      expect(country.latitude, closeTo(51.1879, 0.0001));
      expect(country.longitude, closeTo(71.4382, 0.0001));
    });

    test('a wrong type throws at the edge', () {
      final broken = {...json, 'region': 'Europe'};
      expect(() => Country.fromJson(broken), throwsA(isA<TypeError>()));
    });

    test('derived values live in the model', () {
      final country = Country.fromJson(json);
      expect(country.capitalLabel, 'Astana');
      expect(country.codeLabel, 'KZ');
      expect(country.flagUrl, 'https://flagcdn.com/w320/kz.png');
      expect(country.flagAlt, 'Kazakhstan flag');
      expect(country.coordinatesLabel, '51.19, 71.44');
      expect(country.mapUrl, contains('51.1879'));
      expect(country.hasCoordinates, isTrue);
    });

    test('missing coordinates become null, not a crash', () {
      final country = Country.fromJson({
        ...json,
        'latitude': '',
        'longitude': null,
      });
      expect(country.hasCoordinates, isFalse);
      expect(country.coordinatesLabel, 'No coordinates');
      expect(country.mapUrl, isNull);
    });

    test('copyWith keeps the untouched fields', () {
      final country = Country.fromJson(json).copyWith(
        region: const CountryGroup(id: 'ECS', iso2code: 'Z7', value: 'Europe'),
      );
      expect(country.region.value, 'Europe');
      expect(country.code, 'KZ');
    });

    test('toJson round-trips through fromJson', () {
      final country = Country.fromJson(json);
      final again = Country.fromJson(country.toJson());
      expect(again.code, country.code);
      expect(again.name, country.name);
      expect(again.region.value, country.region.value);
      expect(again.incomeLevel.value, country.incomeLevel.value);
      expect(again.capitalCity, country.capitalCity);
      expect(again.latitude, country.latitude);
      expect(again.longitude, country.longitude);
    });
  });
}
