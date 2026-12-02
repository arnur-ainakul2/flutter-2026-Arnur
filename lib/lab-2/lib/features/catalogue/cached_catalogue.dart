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
