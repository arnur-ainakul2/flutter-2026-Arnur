import 'dart:convert';

import '../../core/api/api_exception.dart';
import 'user.dart';
import 'user_repository.dart';

/// Demo / test double. It owns no network and no disk: two users, in Dart.
class FakeUserRepository implements UserRepository {
  FakeUserRepository({this.fail = false, this.delay = Duration.zero});

  final bool fail;
  final Duration delay;

  static const usersJson = '''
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
      "geo": {"lat": "-37.3159", "lng": "81.1496"}
    },
    "phone": "1-770-736-8031 x56442",
    "website": "hildegard.org"
  },
  {
    "id": 2,
    "name": "Ervin Howell",
    "username": "Antonette",
    "email": "Shanna@melissa.tv",
    "address": {
      "street": "Victor Plains",
      "suite": "Suite 879",
      "city": "Wisokyburgh",
      "zipcode": "90566-7771",
      "geo": {"lat": "-43.9509", "lng": "-34.4618"}
    },
    "phone": "010-692-6593 x09125",
    "website": "anastasia.net"
  }
]
''';

  List<User> get _users {
    final raw = jsonDecode(usersJson) as List<dynamic>;
    return [
      for (final item in raw) User.fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  @override
  Future<UsersResult> getAll() async {
    await _wait();
    if (fail) throw const NoConnectionException();
    return (items: _users, fromCache: false);
  }

  @override
  Future<User> getById(int id) async {
    await _wait();
    if (fail) throw const NoConnectionException();
    return _users.firstWhere(
      (user) => user.id == id,
      orElse: () => _users.first,
    );
  }

  @override
  Future<User> create(User draft) async {
    await _wait();
    if (fail) throw const NoConnectionException();
    return User(
      id: 101,
      name: draft.name,
      username: draft.username,
      email: draft.email,
      phone: draft.phone,
      website: draft.website,
      address: draft.address,
    );
  }
}
