import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import 'catalogue_cache.dart';
import 'catalogue_repository.dart';
import 'country.dart';

/// World Bank API v2: one list endpoint, filtered on the device.
///
/// `GET /v2/country?format=json&per_page=400` returns `[meta, rows]`. The
/// public list mixes real countries with 79 aggregates ("Africa", "Arab
/// World"); aggregate rows carry `region.value == "Aggregates"` and are
/// dropped here, not in a screen.
class HttpCatalogueRepository implements CatalogueRepository {
  HttpCatalogueRepository(this._api, this._cache);

  final ApiClient _api;
  final CatalogueCache _cache;

  @override
  Future<CatalogueResult> fetch({String query = '', String? region}) async {
    final trimmed = query.trim();
    try {
      final json = await _api.getJson(_endpoint());
      final items = _parseEnvelope(json);
      if (trimmed.isEmpty && (region == null || region.trim().isEmpty)) {
        await _cache.save(items);
      }
      return (
        items: _filter(items, trimmed, region),
        fromCache: false,
        savedAt: null,
      );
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

  Uri _endpoint() =>
      _api.uri('/v2/country', {'format': 'json', 'per_page': '400'});

  List<Country> _parseEnvelope(dynamic json) {
    if (json is! List || json.length < 2 || json[1] is! List) {
      throw const BadResponseException('countries: expected [meta, rows]');
    }
    try {
      final items = <Country>[];
      for (final row in json[1] as List<dynamic>) {
        if (row is! Map<String, dynamic>) continue;
        final group = row['region'];
        if (group is Map<String, dynamic> &&
            (group['value'] as String? ?? '').trim() == 'Aggregates') {
          continue;
        }
        items.add(Country.fromJson(row));
      }
      items.sort((a, b) => a.name.compareTo(b.name));
      return items;
    } on TypeError {
      throw const BadResponseException(
        'countries: region, income or coordinates has the wrong type',
      );
    } on FormatException {
      throw const BadResponseException(
        'countries: a coordinate is not a number',
      );
    }
  }

  List<Country> _filter(List<Country> items, String query, String? region) {
    final needle = query.toLowerCase();
    final wanted = region?.trim().toLowerCase() ?? '';
    return [
      for (final country in items)
        if ((needle.isEmpty || _matches(country, needle)) &&
            (wanted.isEmpty ||
                country.region.value.trim().toLowerCase() == wanted))
          country,
    ];
  }

  bool _matches(Country country, String needle) =>
      country.name.toLowerCase().contains(needle) ||
      country.capitalCity.toLowerCase().contains(needle) ||
      country.code.toLowerCase().contains(needle);
}
