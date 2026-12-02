import 'trip.dart';

/// Full CRUD for the user's own resource.
abstract interface class TripRepository {
  Future<List<Trip>> getAll();
  Future<Trip> getById(String id);
  Future<Trip> create(Trip trip);
  Future<Trip> update(Trip trip);
  Future<void> delete(String id);
}
