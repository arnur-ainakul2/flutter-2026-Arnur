import '../../core/api/api_exception.dart';
import 'trip.dart';
import 'trip_repository.dart';
import 'trip_status.dart';

/// Deterministic in-memory CRUD for tests and `USE_FAKES=true`.
class FakeTripRepository implements TripRepository {
  FakeTripRepository({List<Trip>? seed, this.failOnDemand = false})
    : _trips = [...(seed ?? _defaultSeed)];

  bool failOnDemand;

  final List<Trip> _trips;
  int _nextId = 100;

  static final List<Trip> _defaultSeed = [
    Trip(
      id: 'fake-1',
      countryCode: 'JP',
      countryName: 'Japan',
      startDate: DateTime(2026, 4, 1),
      endDate: DateTime(2026, 4, 10),
      budget: 2400,
      notes: 'Cherry blossoms in Kyoto.',
      rating: 5,
      status: TripStatus.booked,
      createdAt: DateTime(2026, 1, 12),
    ),
    Trip(
      id: 'fake-2',
      countryCode: 'KZ',
      countryName: 'Kazakhstan',
      startDate: DateTime(2026, 7, 5),
      endDate: DateTime(2026, 7, 12),
      budget: 600,
      notes: 'Charyn Canyon and Kolsai lakes.',
      rating: 4,
      status: TripStatus.planned,
      createdAt: DateTime(2026, 2, 2),
    ),
  ];

  void _guard() {
    if (failOnDemand) throw const NoConnectionException();
  }

  @override
  Future<List<Trip>> getAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    _guard();
    return [..._trips]..sort((a, b) => a.startDate.compareTo(b.startDate));
  }

  @override
  Future<Trip> getById(String id) async {
    _guard();
    return _trips.firstWhere(
      (trip) => trip.id == id,
      orElse: () => throw const NotFoundException('trip not found'),
    );
  }

  @override
  Future<Trip> create(Trip trip) async {
    _guard();
    final saved = trip.copyWith(id: 'local-${_nextId++}');
    _trips.add(saved);
    return saved;
  }

  @override
  Future<Trip> update(Trip trip) async {
    _guard();
    final index = _trips.indexWhere((item) => item.id == trip.id);
    if (index < 0) throw const NotFoundException('trip not found');
    _trips[index] = trip;
    return trip;
  }

  @override
  Future<void> delete(String id) async {
    _guard();
    _trips.removeWhere((trip) => trip.id == id);
  }
}
