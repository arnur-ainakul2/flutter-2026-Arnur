import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'country.dart';

/// A cached catalogue plus the moment it was saved.
class CachedCatalogue {
  const CachedCatalogue({required this.items, required this.savedAt});

  final List<Country> items;
  final DateTime savedAt;

  CachedCatalogue copyWith({List<Country>? items, DateTime? savedAt}) =>
      CachedCatalogue(
        items: items ?? this.items,
        savedAt: savedAt ?? this.savedAt,
      );
}

/// The last good catalogue lives in Documents, not Temporary.
class CatalogueCache {
  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/tripbook_catalogue.json');
  }

  Future<void> save(List<Country> items) async {
    final file = await _file();
    await file.writeAsString(
      jsonEncode({
        'savedAt': DateTime.now().toIso8601String(),
        'items': [for (final country in items) _toJson(country)],
      }),
    );
  }

  /// null when there is no file or it was written by an older shape.
  Future<CachedCatalogue?> load() async {
    final file = await _file();
    if (!await file.exists()) return null;
    try {
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map<String, dynamic>) return null;
      final items = raw['items'];
      if (items is! List) return null;
      final savedAt = DateTime.tryParse(raw['savedAt'] as String? ?? '');
      if (savedAt == null) return null;
      return CachedCatalogue(
        items: [
          for (final item in items)
            if (item is Map<String, dynamic>) Country.fromJson(item),
        ],
        savedAt: savedAt,
      );
    } on FormatException {
      return null; // unreadable cache is not worth a crash
    } on TypeError {
      return null; // an old model shape is not worth a crash
    }
  }

  /// The API shape, so `Country.fromJson` reads the cache back unchanged.
  Map<String, dynamic> _toJson(Country country) => {
    'cca2': country.code,
    'name': {'common': country.name.common, 'official': country.name.official},
    'capital': country.capital,
    'region': country.region,
    'subregion': country.subregion,
    'population': country.population,
    'area': country.area,
    'flags': {
      'png': country.flags.png,
      'svg': country.flags.svg,
      'alt': country.flags.alt,
    },
    'currencies': {
      for (final currency in country.currencies)
        currency.code: {'name': currency.name, 'symbol': currency.symbol},
    },
    'languages': {
      for (var i = 0; i < country.languages.length; i++)
        'l$i': country.languages[i],
    },
    'latlng': country.latlng,
    'timezones': country.timezones,
    'maps': {'googleMaps': country.mapUrl},
  };
}
