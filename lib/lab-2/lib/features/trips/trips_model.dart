import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import 'trip.dart';
import 'trip_repository.dart';

/// Owns loading / error / items for the user's collection.
class TripsModel extends ChangeNotifier {
  TripsModel(this._repo);

  final TripRepository _repo;

  List<Trip> _items = const [];
  bool _loading = false;
  ApiException? _error;
  bool _saving = false;
  final Set<String> _deleting = <String>{};
  bool _disposed = false;

  List<Trip> get items => _items;
  bool get loading => _loading;
  ApiException? get error => _error;
  bool get saving => _saving;
  bool isDeleting(String id) => _deleting.contains(id);
  int get count => _items.length;

  Future<void> load() async {
    _loading = true;
    _error = null;
    _notify();
    try {
      _items = await _repo.getAll();
    } on ApiException catch (error) {
      _error = error;
      _items = const [];
    } finally {
      _loading = false;
      _notify();
    }
  }

  Future<Trip> create(Trip draft) async {
    _saving = true;
    _notify();
    try {
      final saved = await _repo.create(draft);
      _items = [..._items, saved]
        ..sort((a, b) => a.startDate.compareTo(b.startDate));
      return saved;
    } finally {
      _saving = false;
      _notify();
    }
  }

  Future<Trip> update(Trip trip) async {
    _saving = true;
    _notify();
    try {
      final saved = await _repo.update(trip);
      _items = [for (final item in _items) item.id == saved.id ? saved : item]
        ..sort((a, b) => a.startDate.compareTo(b.startDate));
      return saved;
    } finally {
      _saving = false;
      _notify();
    }
  }

  /// Returns true when the server confirmed the delete.
  Future<bool> delete(String id) async {
    _deleting.add(id);
    _notify();
    try {
      await _repo.delete(id);
      _items = [
        for (final item in _items)
          if (item.id != id) item,
      ];
      return true;
    } finally {
      _deleting.remove(id);
      _notify();
    }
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
