import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import 'trip.dart';

/// Full CRUD for the user's own resource.
abstract interface class TripRepository {
  Future<List<Trip>> getAll();
  Future<Trip> getById(String id);
  Future<Trip> create(Trip trip);
  Future<Trip> update(Trip trip);
  Future<void> delete(String id);
}

/// The collection lives on a hosted CRUD service:
/// `https://api.restful-api.dev/objects` (named in TEAM.md).
///
/// Its objects are `{id, name, data}`; Tripbook writes `data.kind = 'trip'`
/// so its rows can be told apart from the service's sample objects.
class HttpTripRepository implements TripRepository {
  HttpTripRepository(this._api);

  final ApiClient _api;

  static const _kind = 'trip';

  @override
  Future<List<Trip>> getAll() async {
    final json = await _api.getJson(_api.uri('/objects'));
    if (json is! List) {
      throw const BadResponseException('trips: expected a JSON array');
    }
    final trips = <Trip>[];
    for (final item in json) {
      if (item is! Map<String, dynamic>) continue;
      final data = item['data'];
      if (data is! Map<String, dynamic> || data['kind'] != _kind) continue;
      trips.add(_parse(item));
    }
    trips.sort((a, b) => a.startDate.compareTo(b.startDate));
    return trips;
  }

  @override
  Future<Trip> getById(String id) async {
    final json = await _api.getJson(_api.uri('/objects/$id'));
    if (json is! Map<String, dynamic>) {
      throw const BadResponseException('trip: expected a JSON object');
    }
    final data = json['data'];
    if (data is! Map<String, dynamic> || data['kind'] != _kind) {
      throw const NotFoundException('trip not found');
    }
    return _parse(json);
  }

  @override
  Future<Trip> create(Trip trip) async {
    final json = await _api.postJson(
      _api.uri('/objects'),
      _body(trip),
      expected: const {200, 201},
    );
    return _parseObject(json);
  }

  @override
  Future<Trip> update(Trip trip) async {
    final json = await _api.putJson(
      _api.uri('/objects/${trip.id}'),
      _body(trip),
      expected: const {200},
    );
    return _parseObject(json);
  }

  @override
  Future<void> delete(String id) =>
      _api.delete(_api.uri('/objects/$id'), expected: const {200, 204});

  Map<String, dynamic> _body(Trip trip) => {
    'name': 'trip: ${trip.countryName}',
    'data': trip.toJson(),
  };

  Trip _parseObject(dynamic json) {
    if (json is! Map<String, dynamic>) {
      throw const BadResponseException('trip: expected a JSON object');
    }
    return _parse(json);
  }

  Trip _parse(Map<String, dynamic> wrapper) {
    final data = wrapper['data'];
    if (data is! Map<String, dynamic>) {
      throw const BadResponseException('trip: data is not an object');
    }
    try {
      return Trip.fromJson({...data, 'id': wrapper['id'] as String? ?? ''});
    } on TypeError {
      throw const BadResponseException(
        'trip: startDate, budget or rating has the wrong type',
      );
    } on FormatException {
      throw const BadResponseException('trip: a date is not ISO-8601');
    }
  }
}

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
