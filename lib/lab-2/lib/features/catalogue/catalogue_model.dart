import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import 'catalogue_repository.dart';
import 'country.dart';

/// Owns loading / error / items for the catalogue. No BuildContext here.
class CatalogueModel extends ChangeNotifier {
  CatalogueModel(this._repo, {this.region});

  final CatalogueRepository _repo;

  /// The region filter from Settings, applied on the first load.
  String? region;

  List<Country> _items = const [];
  bool _loading = false;
  ApiException? _error;
  bool _fromCache = false;
  DateTime? _savedAt;
  String _query = '';
  int _generation = 0;
  bool _disposed = false;

  List<Country> get items => _items;
  bool get loading => _loading;
  ApiException? get error => _error;
  bool get fromCache => _fromCache;
  DateTime? get savedAt => _savedAt;
  String get query => _query;

  Future<void> load({String? query}) async {
    final generation = ++_generation;
    if (query != null) _query = query;
    _loading = true;
    _error = null;
    _notify();
    try {
      final result = await _repo.fetch(query: _query, region: region);
      if (_disposed || generation != _generation) return;
      _items = result.items;
      _fromCache = result.fromCache;
      _savedAt = result.savedAt;
    } on ApiException catch (error) {
      if (_disposed || generation != _generation) return;
      _error = error;
      _items = const [];
      _fromCache = false;
    } finally {
      if (!_disposed && generation == _generation) {
        _loading = false;
        _notify();
      }
    }
  }

  void setRegion(String? value) {
    region = value;
    unawaited(load());
  }

  void retry() => unawaited(load());

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
