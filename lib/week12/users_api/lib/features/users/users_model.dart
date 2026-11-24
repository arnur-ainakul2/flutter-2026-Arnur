import 'package:flutter/foundation.dart';

import '../../core/network/api_client.dart';
import 'user.dart';
import 'user_repository.dart';

enum LoadStatus { loading, ready, offline, error }

class UsersModel extends ChangeNotifier {
  UsersModel(this._repo);

  final UserRepository _repo;

  List<User> _items = const [];
  bool _fromCache = false;
  bool _saving = false;
  LoadStatus _status = LoadStatus.loading;
  String? _error;

  List<User> get items => _items;
  bool get fromCache => _fromCache;
  bool get saving => _saving;
  LoadStatus get status => _status;
  String? get error => _error;

  List<String> get cities =>
      ({for (final u in _items) u.city}.where((c) => c.isNotEmpty).toList()
        ..sort());

  Future<void> load() async {
    if (_items.isEmpty) {
      _status = LoadStatus.loading;
      notifyListeners();
    }
    try {
      final result = await _repo.getAll();
      _items = result.items;
      _fromCache = result.fromCache;
      _status = LoadStatus.ready;
      _error = null;
    } on NoConnectionException {
      _status = LoadStatus.offline;
    } on ApiException catch (e) {
      _status = LoadStatus.error;
      _error = e.message;
    }
    notifyListeners();
  }

  Future<void> create({
    required String name,
    required String username,
    required String email,
  }) async {
    _saving = true;
    notifyListeners();
    try {
      final user = await _repo.create(
        name: name,
        username: username,
        email: email,
      );
      _items = [..._items, user];
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
