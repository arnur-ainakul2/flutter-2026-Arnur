import 'package:flutter/foundation.dart';

import '../../core/storage/secure_store.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AuthModel extends ChangeNotifier {
  factory AuthModel(SecureStore store, {required bool signedIn}) =>
      AuthModel._(store, signedIn: signedIn);

  AuthModel._(this._store, {required this._signedIn});

  final SecureStore _store;
  bool _signedIn;

  bool get signedIn => _signedIn;

  /// Fake login: any password of 8+ characters works, after one second.
  Future<void> login(String email, String password) async {
    await Future<void>.delayed(const Duration(seconds: 1));
    if (password.length < 8) {
      throw const AuthException('Password must be at least 8 characters');
    }
    await _store.saveToken('tok_${email.hashCode}');
    _signedIn = true;
    notifyListeners();
  }

  Future<void> logout() async {
    await _store.clear();
    _signedIn = false;
    notifyListeners();
  }
}
