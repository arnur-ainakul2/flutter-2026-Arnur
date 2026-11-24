import '../../core/network/api_client.dart';
import 'user.dart';
import 'users_cache.dart';

typedef UsersResult = ({List<User> items, bool fromCache});

class UserRepository {
  UserRepository(this._api, this._cache);

  final ApiClient _api;
  final UsersCache _cache;

  Future<List<User>> _fetch() async {
    final json = await _api.getJson(
      'https://jsonplaceholder.typicode.com/users',
    );
    if (json is! List) {
      throw const ApiException('Unexpected response shape');
    }
    return [
      for (final item in json)
        if (item is Map<String, dynamic>) User.fromApi(item),
    ];
  }

  Future<UsersResult> getAll() async {
    try {
      final fresh = await _fetch();
      await _cache.save(fresh);
      return (items: fresh, fromCache: false);
    } on NoConnectionException {
      final saved = await _cache.load();
      if (saved == null) rethrow; // honest Offline screen, not an empty list
      return (items: saved, fromCache: true);
    }
  }

  Future<User> create({
    required String name,
    required String username,
    required String email,
  }) async {
    final json = await _api.postJson(
      'https://jsonplaceholder.typicode.com/users',
      {'name': name, 'username': username, 'email': email},
    );
    if (json is! Map<String, dynamic>) {
      throw const ApiException('Unexpected response shape');
    }
    return User(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? name,
      email: json['email'] as String? ?? email,
      phone: '',
      website: '',
      city: '',
    );
  }
}
