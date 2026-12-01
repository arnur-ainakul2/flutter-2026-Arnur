import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import 'catalogue_cache.dart';
import 'country.dart';

typedef CatalogueResult = ({
  List<Country> items,
  bool fromCache,
  DateTime? savedAt,
});

/// The seam the model depends on; the HTTP and fake versions are swappable.
abstract interface class CatalogueRepository {
  Future<CatalogueResult> fetch({String query = '', String? region});
}

/// REST Countries: `/all`, `/name/{query}` and `/region/{region}`.
class HttpCatalogueRepository implements CatalogueRepository {
  HttpCatalogueRepository(this._api, this._cache);

  final ApiClient _api;
  final CatalogueCache _cache;

  static const _fields =
      'name,cca2,capital,region,subregion,population,area,flags,'
      'currencies,languages,latlng,timezones,maps';

  @override
  Future<CatalogueResult> fetch({String query = '', String? region}) async {
    final trimmed = query.trim();
    try {
      final json = await _api.getJson(_endpoint(trimmed, region));
      final items = _parseList(json);
      if (trimmed.isEmpty && (region == null || region.isEmpty)) {
        await _cache.save(items);
      }
      return (items: items, fromCache: false, savedAt: null);
    } on NotFoundException {
      // `/name/{nothing}` is a 404, but for the user it is an empty search.
      if (trimmed.isNotEmpty) {
        return (items: const <Country>[], fromCache: false, savedAt: null);
      }
      rethrow;
    } on NoConnectionException {
      final cached = await _cache.load();
      if (cached == null) rethrow; // honest offline view, not an empty list
      return (
        items: _filter(cached.items, trimmed, region),
        fromCache: true,
        savedAt: cached.savedAt,
      );
    }
  }

  Uri _endpoint(String query, String? region) {
    if (region != null && region.isNotEmpty) {
      return _api.uri('/v3.1/region/$region', {'fields': _fields});
    }
    if (query.isNotEmpty) {
      return _api.uri('/v3.1/name/${Uri.encodeComponent(query)}', {
        'fields': _fields,
      });
    }
    return _api.uri('/v3.1/all', {'fields': _fields});
  }

  List<Country> _parseList(dynamic json) {
    if (json is! List) {
      throw const BadResponseException('countries: expected a JSON array');
    }
    try {
      return [
        for (final item in json)
          if (item is Map<String, dynamic>) Country.fromJson(item),
      ];
    } on TypeError {
      throw const BadResponseException(
        'countries: name, capital or population has the wrong type',
      );
    }
  }

  List<Country> _filter(List<Country> items, String query, String? region) {
    final needle = query.toLowerCase();
    return [
      for (final country in items)
        if ((needle.isEmpty ||
                country.name.common.toLowerCase().contains(needle)) &&
            (region == null ||
                region.isEmpty ||
                country.region.toLowerCase() == region.toLowerCase()))
          country,
    ];
  }
}

/// Deterministic data for `--dart-define=USE_FAKES=true` and the defence.
class FakeCatalogueRepository implements CatalogueRepository {
  FakeCatalogueRepository({this.failOnDemand = false});

  bool failOnDemand;

  static final List<Country> _seed = [
    Country(
      code: 'KZ',
      name: const CountryName(
        common: 'Kazakhstan',
        official: 'Republic of Kazakhstan',
      ),
      capital: const ['Astana'],
      region: 'Asia',
      subregion: 'Central Asia',
      population: 19000000,
      area: 2724900,
      flags: const CountryFlags(
        png: 'https://flagcdn.com/w320/kz.png',
        svg: 'https://flagcdn.com/kz.svg',
        alt: 'Kazakhstan flag',
      ),
      currencies: const [
        Currency(code: 'KZT', name: 'Kazakhstani tenge', symbol: '₸'),
      ],
      languages: const ['Kazakh', 'Russian'],
      latlng: const [48.0, 68.0],
      timezones: const ['UTC+05:00'],
      mapUrl: 'https://goo.gl/maps/kz',
    ),
    Country(
      code: 'JP',
      name: const CountryName(common: 'Japan', official: 'Japan'),
      capital: const ['Tokyo'],
      region: 'Asia',
      subregion: 'Eastern Asia',
      population: 125000000,
      area: 377930,
      flags: const CountryFlags(
        png: 'https://flagcdn.com/w320/jp.png',
        svg: 'https://flagcdn.com/jp.svg',
        alt: 'Japan flag',
      ),
      currencies: const [
        Currency(code: 'JPY', name: 'Japanese yen', symbol: '¥'),
      ],
      languages: const ['Japanese'],
      latlng: const [36.0, 138.0],
      timezones: const ['UTC+09:00'],
      mapUrl: 'https://goo.gl/maps/jp',
    ),
    Country(
      code: 'BR',
      name: const CountryName(
        common: 'Brazil',
        official: 'Federative Republic of Brazil',
      ),
      capital: const ['Brasília'],
      region: 'Americas',
      subregion: 'South America',
      population: 212000000,
      area: 8515767,
      flags: const CountryFlags(
        png: 'https://flagcdn.com/w320/br.png',
        svg: 'https://flagcdn.com/br.svg',
        alt: 'Brazil flag',
      ),
      currencies: const [
        Currency(code: 'BRL', name: 'Brazilian real', symbol: r'R$'),
      ],
      languages: const ['Portuguese'],
      latlng: const [-10.0, -55.0],
      timezones: const ['UTC-02:00'],
      mapUrl: 'https://goo.gl/maps/br',
    ),
  ];

  @override
  Future<CatalogueResult> fetch({String query = '', String? region}) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    if (failOnDemand) throw const NoConnectionException();
    final needle = query.trim().toLowerCase();
    final items = [
      for (final country in _seed)
        if ((needle.isEmpty ||
                country.name.common.toLowerCase().contains(needle)) &&
            (region == null ||
                region.isEmpty ||
                country.region.toLowerCase() == region.toLowerCase()))
          country,
    ];
    return (items: items, fromCache: false, savedAt: null);
  }
}
