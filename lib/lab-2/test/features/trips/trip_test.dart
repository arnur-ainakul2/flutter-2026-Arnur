import 'package:flutter_test/flutter_test.dart';
import 'package:tripbook/features/trips/trip.dart';
import 'package:tripbook/features/trips/trip_status.dart';

void main() {
  final json = <String, dynamic>{
    'id': '7',
    'countryCode': 'JP',
    'countryName': 'Japan',
    'startDate': '2026-04-01T00:00:00.000',
    'endDate': '2026-04-10T00:00:00.000',
    'budget': 2400,
    'notes': 'Kyoto',
    'rating': 5,
    'status': 'booked',
    'createdAt': '2026-01-12T00:00:00.000',
  };

  test('fromJson reads dates, numbers and the enum', () {
    final trip = Trip.fromJson(json);
    expect(trip.id, '7');
    expect(trip.startDate, DateTime(2026, 4, 1));
    expect(trip.endDate, DateTime(2026, 4, 10));
    expect(trip.budget, 2400);
    expect(trip.status, TripStatus.booked);
    expect(trip.nights, 9);
  });

  test('toJson round-trips through fromJson', () {
    final trip = Trip.fromJson(json);
    final again = Trip.fromJson({...trip.toJson(), 'id': trip.id});
    expect(again.countryName, trip.countryName);
    expect(again.startDate, trip.startDate);
    expect(again.status, trip.status);
    expect(again.createdAt, trip.createdAt);
  });

  test('a number sent as a string throws at the edge', () {
    final broken = {...json, 'budget': '2400'};
    expect(() => Trip.fromJson(broken), throwsA(isA<TypeError>()));
  });

  test('an unknown status falls back to planned', () {
    final trip = Trip.fromJson({...json, 'status': 'archived'});
    expect(trip.status, TripStatus.planned);
  });

  test('isUpcoming is true only while the end date is ahead', () {
    final future = Trip.fromJson({
      ...json,
      'endDate': DateTime.now().add(const Duration(days: 2)).toIso8601String(),
    });
    final past = Trip.fromJson({
      ...json,
      'endDate': DateTime.now()
          .subtract(const Duration(days: 2))
          .toIso8601String(),
    });
    expect(future.isUpcoming, isTrue);
    expect(past.isUpcoming, isFalse);
  });
}
