/// A country from REST Countries (v3.1).
///
/// The API nests `name`, `flags`, `currencies` and `maps`; each nested object
/// gets its own class and its own `fromJson`, so the model mirrors the wire.
class Country {
  const Country({
    required this.code,
    required this.name,
    required this.capital,
    required this.region,
    required this.subregion,
    required this.population,
    required this.area,
    required this.flags,
    required this.currencies,
    required this.languages,
    required this.latlng,
    required this.timezones,
    required this.mapUrl,
  });

  final String code;
  final CountryName name;
  final List<String> capital;
  final String region;
  final String? subregion;
  final int population;
  final double? area;
  final CountryFlags flags;
  final List<Currency> currencies;
  final List<String> languages;
  final List<double> latlng;
  final List<String> timezones;
  final String? mapUrl;

  factory Country.fromJson(Map<String, dynamic> json) {
    final nameJson = json['name'] as Map<String, dynamic>;
    final flagsJson = json['flags'] as Map<String, dynamic>? ?? const {};
    final currenciesJson =
        json['currencies'] as Map<String, dynamic>? ?? const {};
    final languagesJson =
        json['languages'] as Map<String, dynamic>? ?? const {};
    final mapsJson = json['maps'] as Map<String, dynamic>? ?? const {};
    final capitalJson = json['capital'] as List<dynamic>? ?? const [];
    final latlngJson = json['latlng'] as List<dynamic>? ?? const [];
    final timezonesJson = json['timezones'] as List<dynamic>? ?? const [];

    return Country(
      code: json['cca2'] as String? ?? '',
      name: CountryName.fromJson(nameJson),
      capital: [for (final value in capitalJson) value as String],
      region: json['region'] as String? ?? 'Unknown',
      subregion: json['subregion'] as String?,
      population: (json['population'] as num?)?.toInt() ?? 0,
      area: (json['area'] as num?)?.toDouble(),
      flags: CountryFlags.fromJson(flagsJson),
      currencies: [
        for (final entry in currenciesJson.entries)
          Currency.fromJson(
            entry.key,
            entry.value as Map<String, dynamic>? ?? const {},
          ),
      ],
      languages: [for (final value in languagesJson.values) value as String],
      latlng: [for (final value in latlngJson) (value as num).toDouble()],
      timezones: [for (final value in timezonesJson) value as String],
      mapUrl: mapsJson['googleMaps'] as String?,
    );
  }

  /// A value a tutorial usually leaves in `build()`.
  double? get populationPerKm2 {
    final squareKm = area;
    if (squareKm == null || squareKm == 0) return null;
    return population / squareKm;
  }

  String get capitalLabel =>
      capital.isEmpty ? 'No official capital' : capital.join(', ');

  String get currencyLabel => currencies.isEmpty
      ? 'No currency data'
      : currencies
            .map((currency) => '${currency.name} (${currency.symbol})')
            .join(', ');

  String get languageLabel =>
      languages.isEmpty ? 'No language data' : languages.join(', ');

  Country copyWith({
    String? code,
    CountryName? name,
    List<String>? capital,
    String? region,
    String? subregion,
    int? population,
    double? area,
    CountryFlags? flags,
    List<Currency>? currencies,
    List<String>? languages,
    List<double>? latlng,
    List<String>? timezones,
    String? mapUrl,
  }) => Country(
    code: code ?? this.code,
    name: name ?? this.name,
    capital: capital ?? this.capital,
    region: region ?? this.region,
    subregion: subregion ?? this.subregion,
    population: population ?? this.population,
    area: area ?? this.area,
    flags: flags ?? this.flags,
    currencies: currencies ?? this.currencies,
    languages: languages ?? this.languages,
    latlng: latlng ?? this.latlng,
    timezones: timezones ?? this.timezones,
    mapUrl: mapUrl ?? this.mapUrl,
  );
}

class CountryName {
  const CountryName({required this.common, required this.official});

  final String common;
  final String official;

  factory CountryName.fromJson(Map<String, dynamic> json) => CountryName(
    common: json['common'] as String? ?? 'Unknown',
    official: json['official'] as String? ?? 'Unknown',
  );

  CountryName copyWith({String? common, String? official}) => CountryName(
    common: common ?? this.common,
    official: official ?? this.official,
  );
}

class CountryFlags {
  const CountryFlags({required this.png, required this.svg, required this.alt});

  final String png;
  final String svg;
  final String alt;

  factory CountryFlags.fromJson(Map<String, dynamic> json) => CountryFlags(
    png: json['png'] as String? ?? '',
    svg: json['svg'] as String? ?? '',
    alt: json['alt'] as String? ?? '',
  );

  CountryFlags copyWith({String? png, String? svg, String? alt}) =>
      CountryFlags(
        png: png ?? this.png,
        svg: svg ?? this.svg,
        alt: alt ?? this.alt,
      );
}

class Currency {
  const Currency({
    required this.code,
    required this.name,
    required this.symbol,
  });

  final String code;
  final String name;
  final String symbol;

  factory Currency.fromJson(String code, Map<String, dynamic> json) => Currency(
    code: code,
    name: json['name'] as String? ?? code,
    symbol: json['symbol'] as String? ?? '',
  );

  Currency copyWith({String? code, String? name, String? symbol}) => Currency(
    code: code ?? this.code,
    name: name ?? this.name,
    symbol: symbol ?? this.symbol,
  );
}
