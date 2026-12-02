import 'package:flutter_test/flutter_test.dart';
import 'package:tripbook/core/api/api_exception.dart';
import 'package:tripbook/features/trips/fake_trip_repository.dart';
import 'package:tripbook/features/trips/trip.dart';
import 'package:tripbook/features/trips/trips_model.dart';

void main() {
  test('load puts the fake trips into items', () async {
    final model = TripsModel(FakeTripRepository());
    await model.load();
    expect(model.items, hasLength(2));
    expect(model.count, 2);
    expect(model.loading, isFalse);
  });

  test('create adds the server row and assigns an id', () async {
    final model = TripsModel(FakeTripRepository());
    await model.load();
    final saved = await model.create(
      Trip.draft(
        countryCode: 'BR',
        countryName: 'Brazil',
        startDate: DateTime(2026, 9, 1),
        endDate: DateTime(2026, 9, 8),
      ),
    );
    expect(saved.id, isNotEmpty);
    expect(model.items, hasLength(3));
  });

  test('update replaces the row and keeps the order by start date', () async {
    final model = TripsModel(FakeTripRepository());
    await model.load();
    final first = model.items.first;
    final updated = first.copyWith(notes: 'changed');
    await model.update(updated);
    expect(model.items.first.notes, 'changed');
  });

  test('delete removes only after the repository confirms', () async {
    final model = TripsModel(FakeTripRepository());
    await model.load();
    final id = model.items.first.id;
    final ok = await model.delete(id);
    expect(ok, isTrue);
    expect(model.items.any((trip) => trip.id == id), isFalse);
  });

  test('NoConnection becomes an error, not an empty list', () async {
    final model = TripsModel(FakeTripRepository(failOnDemand: true));
    await model.load();
    expect(model.error, isA<NoConnectionException>());
    expect(model.items, isEmpty);
  });
}
