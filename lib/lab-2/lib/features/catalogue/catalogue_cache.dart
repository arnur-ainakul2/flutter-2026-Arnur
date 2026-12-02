import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'cached_catalogue.dart';
import 'country.dart';

/// The last good catalogue lives in Documents, not Temporary.
class CatalogueCache {
  CatalogueCache({Future<Directory> Function()? documents})
    : _documents = documents ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _documents;

  Future<File> _file() async {
    final dir = await _documents();
    return File('${dir.path}/tripbook_catalogue.json');
  }

  Future<void> save(List<Country> items) async {
    final file = await _file();
    await file.writeAsString(
      jsonEncode({
        'savedAt': DateTime.now().toIso8601String(),
        'items': [for (final country in items) country.toJson()],
      }),
    );
  }

  /// null when there is no file or it was written by an older shape.
  Future<CachedCatalogue?> load() async {
    final file = await _file();
    if (!await file.exists()) return null;
    try {
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map<String, dynamic>) return null;
      final items = raw['items'];
      if (items is! List) return null;
      final savedAt = DateTime.tryParse(raw['savedAt'] as String? ?? '');
      if (savedAt == null) return null;
      return CachedCatalogue(
        items: [
          for (final item in items)
            if (item is Map<String, dynamic>) Country.fromJson(item),
        ],
        savedAt: savedAt,
      );
    } on FormatException {
      return null; // unreadable cache is not worth a crash
    } on TypeError {
      return null; // an old model shape is not worth a crash
    }
  }
}
