import 'package:flutter_test/flutter_test.dart';
import 'package:tripbook/core/api/api_exception.dart';
import 'package:tripbook/features/catalogue/catalogue_model.dart';
import 'package:tripbook/features/catalogue/fake_catalogue_repository.dart';

void main() {
  test('load puts the fake countries into items', () async {
    final model = CatalogueModel(FakeCatalogueRepository());
    await model.load();
    expect(model.items, hasLength(3));
    expect(model.loading, isFalse);
    expect(model.error, isNull);
  });

  test('a query asks the repository for the filtered list', () async {
    final model = CatalogueModel(FakeCatalogueRepository());
    await model.load(query: 'jap');
    expect(model.items.single.name, 'Japan');
    expect(model.query, 'jap');
  });

  test('a region filters through the repository', () async {
    final model = CatalogueModel(
      FakeCatalogueRepository(),
      region: 'Latin America & Caribbean',
    );
    await model.load();
    expect(model.items.single.name, 'Brazil');
  });

  test('NoConnection becomes an error, not an empty list', () async {
    final model = CatalogueModel(FakeCatalogueRepository(failOnDemand: true));
    await model.load();
    expect(model.error, isA<NoConnectionException>());
    expect(model.items, isEmpty);
  });

  test('a disposed model does not notify after the request finishes', () async {
    final model = CatalogueModel(FakeCatalogueRepository());
    final loading = model.load();
    model.dispose();
    await loading; // must not throw "used after being disposed"
    expect(model.items, isEmpty);
  });
}
