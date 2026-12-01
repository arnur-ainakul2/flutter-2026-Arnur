import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import 'user.dart';
import 'user_repository.dart';

/// The model never says `new HttpUserRepository`. It receives the interface.
class UsersModel extends ChangeNotifier {
  UsersModel(this._repo, {this.city, this.onCityChanged});

  final UserRepository _repo;

  /// Persistence is a callback: the model does not know about SharedPreferences.
  final Future<void> Function(String? city)? onCityChanged;

  List<User> _items = const [];
  bool _loading = false;
  bool _fromCache = false;
  bool _saving = false;
  Object? _error;

  String? city;

  List<User> get items => _items;
  bool get loading => _loading;
  bool get fromCache => _fromCache;
  bool get saving => _saving;
  Object? get error => _error;

  List<User> get visibleItems => city == null
      ? _items
      : _items.where((user) => user.city == city).toList();

  List<String> get cities =>
      ({for (final u in _items) u.city}.where((c) => c.isNotEmpty).toList()
        ..sort());

  Future<void> setCity(String? value) async {
    city = value;
    notifyListeners();
    await onCityChanged?.call(value);
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repo.getAll();
      _items = result.items;
      _fromCache = result.fromCache;
    } on ApiException catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> create(User draft) async {
    _saving = true;
    notifyListeners();
    try {
      final user = await _repo.create(draft);
      _items = [..._items, user];
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
