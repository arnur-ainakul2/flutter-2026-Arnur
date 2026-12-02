import '../../core/api/api_exception.dart';
import 'catalogue_repository.dart';
import 'country.dart';
import 'country_group.dart';

/// Deterministic data for `--dart-define=USE_FAKES=true` and the defence.
class FakeCatalogueRepository implements CatalogueRepository {
  FakeCatalogueRepository({this.failOnDemand = false});

  bool failOnDemand;

  static final List<Country> _seed = [
    Country(
      id: 'KAZ',
      code: 'KZ',
      name: 'Kazakhstan',
      region: const CountryGroup(
        id: 'ECS',
        iso2code: 'Z7',
        value: 'Europe & Central Asia',
      ),
      adminRegion: const CountryGroup(
        id: 'ECA',
        iso2code: '7E',
        value: 'Europe & Central Asia (excluding high income)',
      ),
      incomeLevel: const CountryGroup(
        id: 'UMC',
        iso2code: 'XT',
        value: 'Upper middle income',
      ),
      lendingType: const CountryGroup(id: 'IBD', iso2code: 'XF', value: 'IBRD'),
      capitalCity: 'Astana',
      latitude: 51.1879,
      longitude: 71.4382,
    ),
    Country(
      id: 'JPN',
      code: 'JP',
      name: 'Japan',
      region: const CountryGroup(
        id: 'EAS',
        iso2code: 'Z4',
        value: 'East Asia & Pacific',
      ),
      adminRegion: const CountryGroup(id: '', iso2code: '', value: ''),
      incomeLevel: const CountryGroup(
        id: 'HIC',
        iso2code: 'XD',
        value: 'High income',
      ),
      lendingType: const CountryGroup(
        id: 'LNX',
        iso2code: 'XX',
        value: 'Not classified',
      ),
      capitalCity: 'Tokyo',
      latitude: 35.67,
      longitude: 139.77,
    ),
    Country(
      id: 'BRA',
      code: 'BR',
      name: 'Brazil',
      region: const CountryGroup(
        id: 'LCN',
        iso2code: 'ZJ',
        value: 'Latin America & Caribbean',
      ),
      adminRegion: const CountryGroup(
        id: 'LAC',
        iso2code: 'XJ',
        value: 'Latin America & Caribbean (excluding high income)',
      ),
      incomeLevel: const CountryGroup(
        id: 'UMC',
        iso2code: 'XT',
        value: 'Upper middle income',
      ),
      lendingType: const CountryGroup(id: 'IBD', iso2code: 'XF', value: 'IBRD'),
      capitalCity: 'Brasilia',
      latitude: -15.7801,
      longitude: -47.9292,
    ),
  ];

  @override
  Future<CatalogueResult> fetch({String query = '', String? region}) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    if (failOnDemand) throw const NoConnectionException();
    final needle = query.trim().toLowerCase();
    final wanted = region?.trim().toLowerCase() ?? '';
    final items = [
      for (final country in _seed)
        if ((needle.isEmpty || _matches(country, needle)) &&
            (wanted.isEmpty ||
                country.region.value.trim().toLowerCase() == wanted))
          country,
    ];
    return (items: items, fromCache: false, savedAt: null);
  }

  bool _matches(Country country, String needle) =>
      country.name.toLowerCase().contains(needle) ||
      country.capitalCity.toLowerCase().contains(needle) ||
      country.code.toLowerCase().contains(needle);
}
