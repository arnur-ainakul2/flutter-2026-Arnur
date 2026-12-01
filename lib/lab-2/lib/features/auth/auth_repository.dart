import '../../core/api/api_exception.dart';

/// Fake sign-in: the lab allows it, and the defence machine has no network.
abstract interface class AuthRepository {
  Future<String> signIn(String email, String password);
}

class FakeAuthRepository implements AuthRepository {
  const FakeAuthRepository();

  @override
  Future<String> signIn(String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (password == 'wrongpass') {
      throw const UnauthorizedException('Invalid email or password');
    }
    return 'fake-token-${email.trim().toLowerCase()}';
  }
}
