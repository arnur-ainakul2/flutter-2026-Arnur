import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsModel extends ChangeNotifier {
  factory SettingsModel(
    SharedPreferencesAsync prefs, {
    required bool dark,
    String? city,
    String? avatarPath,
    String? devApiHost,
  }) => SettingsModel._(
    prefs,
    dark: dark,
    city: city,
    avatarPath: avatarPath,
    devApiHost: devApiHost,
  );

  SettingsModel._(
    this._prefs, {
    required this._dark,
    this._city,
    this._avatarPath,
    this._devApiHost,
  });

  final SharedPreferencesAsync _prefs;

  bool _dark;
  String? _city;
  String? _avatarPath;
  String? _devApiHost;

  bool get dark => _dark;
  String? get city => _city;
  String? get avatarPath => _avatarPath;

  /// Debug-only runtime host override. `null` means "use Env.host".
  String? get devApiHost => _devApiHost;

  /// The screen must not wait for the disk: notify first, write after.
  Future<void> setDark(bool v) async {
    _dark = v;
    notifyListeners();
    await _prefs.setBool('darkMode', v);
  }

  Future<void> setCity(String? c) async {
    _city = c;
    notifyListeners();
    if (c == null) {
      await _prefs.remove('cityFilter');
    } else {
      await _prefs.setString('cityFilter', c);
    }
  }

  Future<void> setAvatarPath(String? p) async {
    _avatarPath = p;
    notifyListeners();
    if (p == null) {
      await _prefs.remove('avatarPath');
    } else {
      await _prefs.setString('avatarPath', p);
    }
  }

  /// Stores the debug-only host override so the choice survives a restart.
  /// `null` clears it and the next launch uses the value baked into Env.
  Future<void> setDevApiHost(String? host) async {
    _devApiHost = host;
    notifyListeners();
    if (host == null) {
      await _prefs.remove('devApiHost');
    } else {
      await _prefs.setString('devApiHost', host);
    }
  }
}
