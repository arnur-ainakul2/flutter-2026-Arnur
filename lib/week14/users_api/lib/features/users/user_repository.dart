import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import 'user.dart';
import 'users_cache.dart';

typedef UsersResult = ({List<User> items, bool fromCache});

/// The seam: the model depends on this, never on HttpUserRepository.
abstract interface class UserRepository {
  Future<UsersResult> getAll();
  Future<User> getById(int id);
  Future<User> create(User draft);
}

/// The real one. It owns the network and the cache; the model owns neither.
class HttpUserRepository implements UserRepository {
  HttpUserRepository(this._api, this._cache);

  final ApiClient _api;
  final UsersCache _cache;

  @override
  Future<UsersResult> getAll() async {
    try {
      final fresh = await _fetchAll();
      await _cache.save(fresh);
      return (items: fresh, fromCache: false);
    } on NoConnectionException {
      final saved = await _cache.load();
      if (saved == null) rethrow; // honest Offline screen, not an empty list
      return (items: saved, fromCache: true);
    }
  }

  @override
  Future<User> getById(int id) async {
    final json = await _api.getJson(_api.uri('/users/$id'));
    return _parseUser(json);
  }

  @override
  Future<User> create(User draft) async {
    final json = await _api.postJson(_api.uri('/users'), draft.toJson());
    return _parseUser(json);
  }

  Future<List<User>> _fetchAll() async {
    final json = await _api.getJson(_api.uri('/users'));
    if (json is! List) {
      throw const BadResponseException('users: expected a JSON array');
    }
    try {
      return [
        for (final item in json)
          if (item is Map<String, dynamic>) User.fromJson(item),
      ];
    } on TypeError {
      // The server broke the contract; the screen shows an error, not a crash.
      throw const BadResponseException('users: lat is not a String');
    }
  }

  User _parseUser(dynamic json) {
    if (json is! Map<String, dynamic>) {
      throw const BadResponseException('users: expected a JSON object');
    }
    try {
      return User.fromJson(json);
    } on TypeError {
      throw const BadResponseException('users: lat is not a String');
    }
  }
}
