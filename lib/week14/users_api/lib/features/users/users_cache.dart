import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'user.dart';

/// Data lives in Documents. Temporary is temporary.
class UsersCache {
  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/users.json');
  }

  Future<void> save(List<User> list) async {
    final file = await _file();
    await file.writeAsString(jsonEncode([for (final u in list) u.toJson()]));
  }

  /// null when there is no file (or it is unreadable).
  Future<List<User>?> load() async {
    final file = await _file();
    if (!await file.exists()) return null;
    try {
      final raw = jsonDecode(await file.readAsString());
      if (raw is! List) return null;
      return [
        for (final item in raw)
          if (item is Map<String, dynamic>) User.fromJson(item),
      ];
    } catch (_) {
      // A cache from an older model shape is not worth a crash.
      return null;
    }
  }
}
