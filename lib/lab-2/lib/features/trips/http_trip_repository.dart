import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import 'trip.dart';
import 'trip_cache.dart';
import 'trip_repository.dart';

/// The collection lives on a hosted CRUD service:
/// `https://api.restful-api.dev/objects` (named in TEAM.md).
///
/// Its objects are `{id, name, data}`; Tripbook writes `data.kind = 'trip'`
/// so its rows can be told apart from the service's sample objects.
///
/// The public listing is static: it returns only the service's samples, while
/// a row this app created is available at `GET /objects/{id}`. [TripCache]
/// remembers the ids Tripbook owns, and [getAll] reconciles them one by one —
/// a deleted row disappears, an unreachable one keeps its last good copy.
class HttpTripRepository implements TripRepository {
  HttpTripRepository(this._api, {this.cache});

  final ApiClient _api;
  final TripCache? cache;

  static const _kind = 'trip';

  @override
  Future<List<Trip>> getAll() async {
    final cached = await cache?.load() ?? const <Trip>[];
    try {
      final json = await _api.getJson(_api.uri('/objects'));
      if (json is! List) {
        throw const BadResponseException('trips: expected a JSON array');
      }
      final byId = <String, Trip>{};
      for (final item in json) {
        if (item is! Map<String, dynamic>) continue;
        final data = item['data'];
        if (data is! Map<String, dynamic> || data['kind'] != _kind) continue;
        final trip = _parse(item);
        byId[trip.id] = trip;
      }
      await _reconcile(cached, byId);
      final trips = byId.values.toList()
        ..sort((a, b) => a.startDate.compareTo(b.startDate));
      await cache?.save(trips);
      return trips;
    } on NoConnectionException {
      if (cached.isNotEmpty) return cached;
      rethrow; // an empty offline list would lie about a lost collection
    }
  }

  /// The listing cannot show created rows, so ask for each owned id.
  Future<void> _reconcile(List<Trip> cached, Map<String, Trip> byId) async {
    for (final old in cached) {
      if (byId.containsKey(old.id)) continue;
      try {
        byId[old.id] = await getById(old.id);
      } on NotFoundException {
        // Deleted elsewhere: drop it from the next save.
      } on NoConnectionException {
        byId[old.id] = old; // keep the last good copy for the offline list
      }
    }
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
    final saved = _parseObject(json);
    await _remember((items) => [...items, saved]);
    return saved;
  }

  @override
  Future<Trip> update(Trip trip) async {
    final json = await _api.putJson(
      _api.uri('/objects/${trip.id}'),
      _body(trip),
      expected: const {200},
    );
    final saved = _parseObject(json);
    await _remember(
      (items) => [for (final item in items) item.id == saved.id ? saved : item],
    );
    return saved;
  }

  @override
  Future<void> delete(String id) async {
    await _api.delete(_api.uri('/objects/$id'), expected: const {200, 204});
    await _remember(
      (items) => [
        for (final item in items)
          if (item.id != id) item,
      ],
    );
  }

  /// Writes through the cache after the server confirmed the mutation.
  Future<void> _remember(List<Trip> Function(List<Trip>) change) async {
    final store = cache;
    if (store == null) return;
    final items = change(await store.load())
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    await store.save(items);
  }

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
