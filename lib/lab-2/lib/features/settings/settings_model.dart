// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Settings that survive a kill-and-reopen; read before `runApp`.
class SettingsModel extends ChangeNotifier {
  SettingsModel(
    this._prefs, {
    bool dark = false,
    String? defaultRegion,
    String? avatarPath,
  }) : _dark = dark,
       _defaultRegion = defaultRegion,
       _avatarPath = avatarPath;

  /// The seven World Bank regions, exactly as the API spells them.
  static const regions = <String>[
    'East Asia & Pacific',
    'Europe & Central Asia',
    'Latin America & Caribbean',
    'Middle East, North Africa, Afghanistan & Pakistan',
    'North America',
    'South Asia',
    'Sub-Saharan Africa',
  ];

  final SharedPreferencesAsync _prefs;

  bool _dark;
  String? _defaultRegion;
  String? _avatarPath;

  bool get dark => _dark;
  String? get defaultRegion => _defaultRegion;
  String? get avatarPath => _avatarPath;

  Future<void> setDark(bool value) async {
    _dark = value;
    notifyListeners();
    await _prefs.setBool('darkMode', value);
  }

  Future<void> setDefaultRegion(String? value) async {
    _defaultRegion = value;
    notifyListeners();
    if (value == null) {
      await _prefs.remove('defaultRegion');
    } else {
      await _prefs.setString('defaultRegion', value);
    }
  }

  Future<void> setAvatarPath(String? value) async {
    _avatarPath = value;
    notifyListeners();
    if (value == null) {
      await _prefs.remove('avatarPath');
    } else {
      await _prefs.setString('avatarPath', value);
    }
  }
}
