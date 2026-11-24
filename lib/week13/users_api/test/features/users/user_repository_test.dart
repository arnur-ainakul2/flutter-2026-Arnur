import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:users_api/core/api/api_client.dart';
import 'package:users_api/core/api/api_exception.dart';
import 'package:users_api/features/users/user_repository.dart';
import 'package:users_api/features/users/users_cache.dart';

/// The MockClient is why ApiClient takes an http.Client in its constructor:
/// no Wi-Fi, no server, no clock. Three lines to make a repository fail.
HttpUserRepository repositoryThat(Future<http.Response> Function() call) {
  return HttpUserRepository(
    ApiClient(client: MockClient((_) => call())),
    UsersCache(),
  );
}

const brokenLatJson = '''
[
  {
    "id": 1,
    "name": "Leanne Graham",
    "username": "Bret",
    "email": "Sincere@april.biz",
    "address": {
      "street": "Kulas Light",
      "suite": "Apt. 556",
      "city": "Gwenborough",
      "zipcode": "92998-3874",
      "geo": {"lat": -37.3159, "lng": 81.1496}
    },
    "phone": "1-770-736-8031 x56442",
    "website": "hildegard.org"
  }
]
''';

void main() {
  group('HttpUserRepository maps failures', () {
    test('404 becomes NotFoundException', () {
      final repo = repositoryThat(
        () async => http.Response('{"error":"gone"}', 404),
      );

      expect(repo.getById(99), throwsA(isA<NotFoundException>()));
    });

    test('500 becomes ServerException', () {
      final repo = repositoryThat(
        () async => http.Response('{"error":"boom"}', 500),
      );

      expect(repo.getById(1), throwsA(isA<ServerException>()));
    });

    test('a SocketException becomes NoConnectionException', () {
      final repo = repositoryThat(
        () async => throw const SocketException('down'),
      );

      expect(repo.getById(1), throwsA(isA<NoConnectionException>()));
    });

    test('a numeric lat becomes BadResponseException', () {
      // Arrange: the server broke the contract (lat is a number)
      final repo = repositoryThat(
        () async => http.Response(
          brokenLatJson,
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );

      // Act + Assert: not a TypeError crash, a named exception
      expect(repo.getAll(), throwsA(isA<BadResponseException>()));
    });
  });
}
