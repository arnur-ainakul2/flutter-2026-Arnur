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
