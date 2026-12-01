import 'package:flutter_test/flutter_test.dart';
import 'package:users_api/core/api/api_exception.dart';
import 'package:users_api/features/users/users_model.dart';

import '../../fakes/fake_user_repository.dart';

void main() {
  group('UsersModel.load', () {
    test('fills items from the repository', () async {
      // Arrange
      final model = UsersModel(FakeUserRepository());

      // Act
      await model.load();

      // Assert
      expect(model.items, hasLength(2));
      expect(model.loading, isFalse);
      expect(model.error, isNull);
    });

    test('NoConnection sets error', () async {
      // Arrange
      final model = UsersModel(FakeUserRepository(fail: true));

      // Act
      await model.load();

      // Assert
      expect(model.error, isA<NoConnectionException>());
      expect(model.loading, isFalse);
    });
  });
}
