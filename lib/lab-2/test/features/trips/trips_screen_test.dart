import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tripbook/features/trips/trip.dart';
import 'package:tripbook/features/trips/trip_repository.dart';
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
