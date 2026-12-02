import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'trip.dart';

/// The trips this device created, kept in Documents.
///
/// The public CRUD service lists only its own sample rows and exposes a
/// created row by id. This cache remembers the rows Tripbook owns so the list
/// survives a restart and can be reconciled one id at a time; it is not a
/// source of truth and never hides a failed delete.
class TripCache {
  TripCache({Future<Directory> Function()? documents})
    : _documents = documents ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _documents;

  Future<File> _file() async {
    final dir = await _documents();
    return File('${dir.path}/tripbook_trips.json');
  }

  Future<void> save(List<Trip> items) async {
    final file = await _file();
    await file.writeAsString(
      jsonEncode([
        for (final trip in items) {...trip.toJson(), 'id': trip.id},
      ]),
    );
  }

  /// An unreadable or older file is an empty list, not a crash.
  Future<List<Trip>> load() async {
    final file = await _file();
    if (!await file.exists()) return const [];
    try {
      final raw = jsonDecode(await file.readAsString());
      if (raw is! List) return const [];
      return [
        for (final item in raw)
          if (item is Map<String, dynamic>) Trip.fromJson(item),
      ];
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }
}
