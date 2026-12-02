import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tripbook/features/trips/fake_trip_repository.dart';
import 'package:tripbook/features/trips/trip.dart';
import 'package:tripbook/features/trips/trips_model.dart';
import 'package:tripbook/features/trips/trips_screen.dart';

void main() {
  testWidgets('shows the empty state with an action', (tester) async {
    final model = TripsModel(FakeTripRepository(seed: const <Trip>[]));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: const MaterialApp(home: TripsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('No trips yet'), findsOneWidget);
    expect(find.text('Add a trip'), findsOneWidget);
  });

  testWidgets('shows the saved trips', (tester) async {
    final model = TripsModel(FakeTripRepository());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: const MaterialApp(home: TripsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Japan'), findsOneWidget);
    expect(find.text('Kazakhstan'), findsOneWidget);
  });

  testWidgets('shows the error and Retry when the server is down', (
    tester,
  ) async {
    final repo = FakeTripRepository(failOnDemand: true);
    final model = TripsModel(repo);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: const MaterialApp(home: TripsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('No connection'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    repo.failOnDemand = false;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Japan'), findsOneWidget);
  });

  testWidgets('a future trip shows the Upcoming chip', (tester) async {
    final future = Trip.draft(
      countryCode: 'JP',
      countryName: 'Japan',
      startDate: DateTime.now().add(const Duration(days: 10)),
      endDate: DateTime.now().add(const Duration(days: 20)),
    );
    final model = TripsModel(FakeTripRepository(seed: [future]));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: const MaterialApp(home: TripsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Upcoming'), findsOneWidget);
  });

  testWidgets('delete asks before calling the server', (tester) async {
    final model = TripsModel(FakeTripRepository());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: const MaterialApp(home: TripsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();

    expect(find.text('Delete this trip?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(model.items, hasLength(2));
  });
}
