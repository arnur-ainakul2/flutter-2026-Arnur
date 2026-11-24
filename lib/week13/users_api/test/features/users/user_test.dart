import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:users_api/features/users/user.dart';

/// The real JSON of jsonplaceholder user 1, pasted as a string.
const user1Json = '''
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
    "geo": {"lat": "-37.3159", "lng": "81.1496"}
  },
  "phone": "1-770-736-8031 x56442",
  "website": "hildegard.org"
}
''';

Map<String, dynamic> user1() => jsonDecode(user1Json) as Map<String, dynamic>;

void main() {
  group('User.fromJson', () {
    test('parses the real user 1 payload', () {
      // Arrange
      final json = user1();

      // Act
      final user = User.fromJson(json);

      // Assert
      expect(user.name, 'Leanne Graham');
      expect(user.address.city, 'Gwenborough');
      expect(user.address.geo.lat, -37.3159);
    });

    test('a string id is a contract violation', () {
      // Arrange: the same payload, one field changed
      final json = user1()..['id'] = '1';

      // Act + Assert: the cast is a claim, so the test says so
      expect(() => User.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('a numeric lat is not a String', () {
      // Arrange: the planted Level 5 bug, reproduced
      final json = user1();
      (json['address'] as Map<String, dynamic>)['geo'] = {
        'lat': -37.3159,
        'lng': 81.1496,
      };

      // Act + Assert
      expect(() => User.fromJson(json), throwsA(isA<TypeError>()));
    });
  });
}
