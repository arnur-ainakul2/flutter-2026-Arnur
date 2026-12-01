import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:users_api/features/users/users_model.dart';
import 'package:users_api/features/users/users_screen.dart';

import '../../fakes/fake_user_repository.dart';

void main() {
  testWidgets('shows the offline view and Retry', (tester) async {
    // Arrange: a model that is already offline. The fake waits 20 ms on retry,
    // so the loading frame after the tap is observable.
    final model = UsersModel(
      FakeUserRepository(fail: true, delay: const Duration(milliseconds: 20)),
    );
    await tester.runAsync(model.load);

    // Act
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<UsersModel>.value(
          value: model,
          child: const UsersScreen(),
        ),
      ),
    );

    // Assert
    expect(find.text('No connection'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Let the retry finish so no timer is left pending.
    await tester.pump(const Duration(milliseconds: 50));
  });
}
