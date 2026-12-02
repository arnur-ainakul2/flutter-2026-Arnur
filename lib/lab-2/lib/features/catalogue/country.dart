import 'country_group.dart';

/// A country from the World Bank API v2 (`/v2/country`).
///
/// The API nests four group objects (`region`, `adminregion`, `incomeLevel`,
/// `lendingType`); each is a [CountryGroup]. Coordinates arrive as strings and
/// are parsed once, at the edge, so no screen calls `double.parse`.
class Country {
  const Country({
    required this.id,
    required this.code,
    required this.name,
    required this.region,
    required this.adminRegion,
    required this.incomeLevel,
    required this.lendingType,
    required this.capitalCity,
    required this.latitude,
    required this.longitude,
  });

  final String id; // World Bank id, e.g. KAZ
  final String code; // ISO 3166-1 alpha-2, e.g. KZ
  final String name;
  final CountryGroup region;
  final CountryGroup adminRegion;
  final CountryGroup incomeLevel;
  final CountryGroup lendingType;
  final String capitalCity;
  final double? latitude;
  final double? longitude;

  factory Country.fromJson(Map<String, dynamic> json) => Country(
    id: json['id'] as String? ?? '',
    code: json['iso2Code'] as String? ?? '',
    name: json['name'] as String? ?? 'Unknown',
    region: CountryGroup.fromJson(
      json['region'] as Map<String, dynamic>? ?? const {},
    ),
    adminRegion: CountryGroup.fromJson(
      json['adminregion'] as Map<String, dynamic>? ?? const {},
    ),
    incomeLevel: CountryGroup.fromJson(
      json['incomeLevel'] as Map<String, dynamic>? ?? const {},
    ),
    lendingType: CountryGroup.fromJson(
      json['lendingType'] as Map<String, dynamic>? ?? const {},
    ),
    capitalCity: json['capitalCity'] as String? ?? '',
    latitude: _coordinate(json['latitude']),
    longitude: _coordinate(json['longitude']),
  );

  /// The API sends coordinates as strings; `null`/`""` means "not mapped".
  static double? _coordinate(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    throw const FormatException('coordinate is not a number');
  }

  /// The same shape the API sends, so `fromJson` reads our own cache back.
  Map<String, dynamic> toJson() => {
    'id': id,
    'iso2Code': code,
    'name': name,
    'region': region.toJson(),
    'adminregion': adminRegion.toJson(),
    'incomeLevel': incomeLevel.toJson(),
    'lendingType': lendingType.toJson(),
    'capitalCity': capitalCity,
    'longitude': longitude?.toString(),
    'latitude': latitude?.toString(),
  };

  String get capitalLabel =>
      capitalCity.trim().isEmpty ? 'No capital in the dataset' : capitalCity;

  String get codeLabel => code.trim().isEmpty ? id : code;

  bool get hasCoordinates => latitude != null && longitude != null;

  String get coordinatesLabel => hasCoordinates
      ? '${latitude!.toStringAsFixed(2)}, ${longitude!.toStringAsFixed(2)}'
      : 'No coordinates';

  /// Flags are not in the World Bank payload; flagcdn keys them by ISO-2.
  String get flagUrl => code.trim().isEmpty
      ? ''
      : 'https://flagcdn.com/w320/${code.trim().toLowerCase()}.png';

  String get flagAlt => '$name flag';

  /// Derived in the model, not in `build()`.
  String? get mapUrl => hasCoordinates
      ? 'https://www.google.com/maps?q=$latitude,$longitude'
      : null;

  Country copyWith({
    String? id,
    String? code,
    String? name,
    CountryGroup? region,
    CountryGroup? adminRegion,
    CountryGroup? incomeLevel,
    CountryGroup? lendingType,
    String? capitalCity,
    double? latitude,
    double? longitude,
  }) => Country(
    id: id ?? this.id,
    code: code ?? this.code,
    name: name ?? this.name,
    region: region ?? this.region,
    adminRegion: adminRegion ?? this.adminRegion,
    incomeLevel: incomeLevel ?? this.incomeLevel,
    lendingType: lendingType ?? this.lendingType,
    capitalCity: capitalCity ?? this.capitalCity,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
  );
}
