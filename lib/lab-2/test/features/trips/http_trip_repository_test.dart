import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tripbook/core/api/api_client.dart';
import 'package:tripbook/core/api/api_exception.dart';
import 'package:tripbook/features/trips/http_trip_repository.dart';
import 'package:tripbook/features/trips/trip.dart';
import 'package:tripbook/features/trips/trip_cache.dart';
import 'package:tripbook/features/trips/trip_status.dart';

void main() {
  final trip = Trip(
    id: '42',
    countryCode: 'JP',
    countryName: 'Japan',
    startDate: DateTime(2026, 4, 1),
    endDate: DateTime(2026, 4, 10),
    budget: 2400,
    notes: 'Kyoto',
    rating: 5,
    status: TripStatus.booked,
    createdAt: DateTime(2026, 1, 12),
  );

  ApiClient apiWith(MockClient client) =>
      ApiClient(client, host: 'example.test');

  test('create posts JSON to /objects and reads the saved row', () async {
    late http.Request seen;
    final repo = HttpTripRepository(
      apiWith(
        MockClient((request) async {
          seen = request;
          return http.Response(
            jsonEncode({
              'id': '42',
              'name': 'trip: Japan',
              'data': trip.toJson(),
            }),
            200,
          );
        }),
      ),
    );

    final saved = await repo.create(trip);

    expect(seen.method, 'POST');
    expect(seen.url.path, '/objects');
    expect(seen.headers['Content-Type'], contains('application/json'));
    expect(jsonDecode(seen.body)['data']['kind'], 'trip');
    expect(saved.id, '42');
    expect(saved.status, TripStatus.booked);
  });

  test('delete accepts 204 and sends DELETE to the row', () async {
    late http.Request seen;
    final repo = HttpTripRepository(
      apiWith(
        MockClient((request) async {
          seen = request;
          return http.Response('', 204);
        }),
      ),
    );

    await repo.delete('42');

    expect(seen.method, 'DELETE');
    expect(seen.url.path, '/objects/42');
  });

  test('a 404 from getById is a NotFoundException', () async {
    final repo = HttpTripRepository(
      apiWith(MockClient((_) async => http.Response('', 404))),
    );
    expect(() => repo.getById('9'), throwsA(isA<NotFoundException>()));
  });

  test(
    'a wrong type in data is a BadResponseException with the field',
    () async {
      final repo = HttpTripRepository(
        apiWith(
          MockClient(
            (_) async => http.Response(
              jsonEncode([
                {
                  'id': '1',
                  'data': {...trip.toJson(), 'budget': 'lots'},
                },
              ]),
              200,
            ),
          ),
        ),
      );

      await expectLater(
        repo.getAll(),
        throwsA(
          isA<BadResponseException>().having(
            (error) => error.message,
            'message',
            contains('budget'),
          ),
        ),
      );
    },
  );

  test('rows that are not trips are ignored', () async {
    final repo = HttpTripRepository(
      apiWith(
        MockClient(
          (_) async => http.Response(
            jsonEncode([
              {
                'id': '1',
                'name': 'not a trip',
                'data': {'kind': 'other'},
              },
            ]),
            200,
          ),
        ),
      ),
    );

    expect(await repo.getAll(), isEmpty);
  });

  group('the public listing is static, so owned rows come back by id', () {
    late Directory dir;
    late TripCache cache;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('tripbook_cache_test');
      cache = TripCache(documents: () async => dir);
      addTearDown(() => dir.delete(recursive: true));
    });

    test('a cached row missing from /objects is refreshed by id', () async {
      await cache.save([trip]);
      final repo = HttpTripRepository(
        apiWith(
          MockClient((request) async {
            if (request.url.path == '/objects/42') {
              return http.Response(
                jsonEncode({'id': '42', 'data': trip.toJson()}),
                200,
              );
            }
            return http.Response('[]', 200);
          }),
        ),
        cache: cache,
      );

      final items = await repo.getAll();

      expect(items.single.id, '42');
      expect((await cache.load()).single.countryName, 'Japan');
    });

    test('a cached row the server no longer has is dropped', () async {
      await cache.save([trip]);
      final repo = HttpTripRepository(
        apiWith(
          MockClient((request) async {
            if (request.url.path == '/objects/42') {
              return http.Response('', 404);
            }
            return http.Response('[]', 200);
          }),
        ),
        cache: cache,
      );

      expect(await repo.getAll(), isEmpty);
      expect(await cache.load(), isEmpty);
    });

    test('an offline load returns the cached collection', () async {
      await cache.save([trip]);
      final repo = HttpTripRepository(
        apiWith(
          MockClient((_) async => throw const SocketException('offline')),
        ),
        cache: cache,
      );

      expect((await repo.getAll()).single.id, '42');
    });

    test('a confirmed delete removes the row from the cache', () async {
      await cache.save([trip]);
      final repo = HttpTripRepository(
        apiWith(MockClient((_) async => http.Response('', 204))),
        cache: cache,
      );

      await repo.delete('42');

      expect(await cache.load(), isEmpty);
    });
  });
}
