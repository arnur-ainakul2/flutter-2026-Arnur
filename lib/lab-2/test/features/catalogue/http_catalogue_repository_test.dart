import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tripbook/core/api/api_client.dart';
import 'package:tripbook/core/api/api_exception.dart';
import 'package:tripbook/features/catalogue/catalogue_cache.dart';
import 'package:tripbook/features/catalogue/http_catalogue_repository.dart';

void main() {
  late Directory cacheDir;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('tripbook_cache');
  });

  tearDown(() async {
    if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
  });

  ApiClient apiWith(MockClient client) =>
      ApiClient(client, host: 'example.test');

  HttpCatalogueRepository repoWith(MockClient client) =>
      HttpCatalogueRepository(
        apiWith(client),
        CatalogueCache(documents: () async => cacheDir),
      );

  Map<String, dynamic> row({
    String id = 'JPN',
    String code = 'JP',
    String name = 'Japan',
    String region = 'East Asia & Pacific',
    String capital = 'Tokyo',
  }) => {
    'id': id,
    'iso2Code': code,
    'name': name,
    'region': {'id': 'EAS', 'iso2code': 'Z4', 'value': region},
    'adminregion': {'id': '', 'iso2code': '', 'value': ''},
    'incomeLevel': {'id': 'HIC', 'iso2code': 'XD', 'value': 'High income'},
    'lendingType': {'id': 'LNX', 'iso2code': 'XX', 'value': 'Not classified'},
    'capitalCity': capital,
    'longitude': '139.77',
    'latitude': '35.67',
  };

  String envelope(List<Map<String, dynamic>> rows) => jsonEncode([
    {'page': 1, 'pages': 1, 'per_page': '400', 'total': rows.length},
    rows,
  ]);

  test('a search filters the downloaded list, not a second endpoint', () async {
    late Uri seen;
    final repo = repoWith(
      MockClient((request) async {
        seen = request.url;
        return http.Response(envelope([row()]), 200);
      }),
    );

    final result = await repo.fetch(query: 'jap');

    expect(seen.path, '/v2/country');
    expect(seen.queryParameters['format'], 'json');
    expect(seen.queryParameters['per_page'], '400');
    expect(result.items.single.name, 'Japan');
    expect(result.fromCache, isFalse);
  });

  test('a region filter keeps only that region', () async {
    final repo = repoWith(
      MockClient(
        (_) async => http.Response(
          envelope([
            row(),
            row(
              id: 'BRA',
              code: 'BR',
              name: 'Brazil',
              region: 'Latin America & Caribbean',
              capital: 'Brasilia',
            ),
          ]),
          200,
        ),
      ),
    );

    final result = await repo.fetch(region: 'East Asia & Pacific');

    expect(result.items.single.name, 'Japan');
  });

  test('aggregate rows are dropped from the public list', () async {
    final repo = repoWith(
      MockClient(
        (_) async => http.Response(
          envelope([
            row(id: 'AFR', code: 'A9', name: 'Africa', region: 'Aggregates'),
            row(),
          ]),
          200,
        ),
      ),
    );

    final result = await repo.fetch();

    expect(result.items.single.name, 'Japan');
  });

  test('a search with no match is an empty list, not an error', () async {
    final repo = repoWith(
      MockClient((_) async => http.Response(envelope([row()]), 200)),
    );

    final result = await repo.fetch(query: 'atlantis');

    expect(result.items, isEmpty);
  });

  test('a wrong type is a BadResponseException naming the resource', () async {
    final repo = repoWith(
      MockClient(
        (_) async => http.Response(
          envelope([
            {...row(), 'region': 'Europe'},
          ]),
          200,
        ),
      ),
    );

    await expectLater(
      repo.fetch(),
      throwsA(
        isA<BadResponseException>().having(
          (error) => error.message,
          'message',
          contains('countries'),
        ),
      ),
    );
  });

  test('a non-envelope body is a BadResponseException', () async {
    final repo = repoWith(
      MockClient((_) async => http.Response('{"error":"nope"}', 200)),
    );
    await expectLater(repo.fetch(), throwsA(isA<BadResponseException>()));
  });
}
