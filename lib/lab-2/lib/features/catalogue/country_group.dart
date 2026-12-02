/// One of the four nested group objects the World Bank sends:
/// `region`, `adminregion`, `incomeLevel` and `lendingType`.
///
/// All four share the same wire shape (`id`, `iso2code`, `value`), so one
/// immutable class models them instead of four near-identical copies.
class CountryGroup {
  const CountryGroup({
    required this.id,
    required this.iso2code,
    required this.value,
  });

  final String id;
  final String iso2code;
  final String value;

  factory CountryGroup.fromJson(Map<String, dynamic> json) => CountryGroup(
    id: json['id'] as String? ?? '',
    iso2code: json['iso2code'] as String? ?? '',
    value: json['value'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'iso2code': iso2code,
    'value': value,
  };

  /// Some API values carry a trailing space; the UI never shows it.
  String get label => value.trim().isEmpty ? 'Not classified' : value.trim();

  bool get isEmpty => value.trim().isEmpty;

  CountryGroup copyWith({String? id, String? iso2code, String? value}) =>
      CountryGroup(
        id: id ?? this.id,
        iso2code: iso2code ?? this.iso2code,
        value: value ?? this.value,
      );
}
