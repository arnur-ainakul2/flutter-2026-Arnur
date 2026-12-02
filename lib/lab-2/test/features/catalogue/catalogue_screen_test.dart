import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tripbook/core/api/api_exception.dart';
import 'package:tripbook/features/catalogue/catalogue_model.dart';
import 'package:tripbook/features/catalogue/catalogue_repository.dart';
import 'package:tripbook/features/catalogue/catalogue_screen.dart';
import 'package:tripbook/features/catalogue/fake_catalogue_repository.dart';

class _ServerRepo implements CatalogueRepository {
  @override
  Future<CatalogueResult> fetch({String query = '', String? region}) async =>
      throw const ServerException(503);
}

void main() {
  testWidgets('shows the 503 error and Retry', (tester) async {
    final model = CatalogueModel(_ServerRepo());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: const MaterialApp(home: CatalogueScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('503'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('Retry loads the list after a failure', (tester) async {
    final repo = FakeCatalogueRepository(failOnDemand: true);
    final model = CatalogueModel(repo);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: const MaterialApp(home: CatalogueScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('No connection'), findsOneWidget);

    repo.failOnDemand = false;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Kazakhstan'), findsOneWidget);
    expect(find.text('Japan'), findsOneWidget);
  });
}
