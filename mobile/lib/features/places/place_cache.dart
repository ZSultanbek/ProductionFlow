import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:productionflow/features/places/place.dart';

/// The last good answer to each search, as JSON files in the documents
/// directory (R30, R32: not the temporary directory, which the OS may clear).
// ponytail: one small file per search and none is ever deleted; cap the
// count here if the folder ever shows up in the app's storage size.
class PlaceCache {
  PlaceCache(this._directory);

  /// getApplicationDocumentsDirectory in the app; injected so it stays testable.
  final Future<Directory> Function() _directory;

  // 'Kok-Tobe park' -> places_kok-tobe%20park.json
  Future<File> _file(String query) async {
    final name = Uri.encodeComponent(query.toLowerCase());
    return File('${(await _directory()).path}/places_$name.json');
  }

  /// Never throws: a search that worked must not fail because of its cache.
  Future<void> write(String query, List<Place> items) async {
    try {
      final file = await _file(query);
      await file.writeAsString(jsonEncode([for (final p in items) p.toJson()]));
    } on FileSystemException catch (e) {
      log('not cached: $e', name: 'cache');
    }
  }

  /// null when this search was never saved, or its file cannot be read.
  Future<List<Place>?> read(String query) async {
    try {
      final file = await _file(query);
      if (!await file.exists()) return null;
      final json = jsonDecode(await file.readAsString()) as List<dynamic>;
      return [for (final e in json) Place.fromJson(e as Map<String, dynamic>)];
    } on Exception catch (e) {
      log('cache unreadable: $e', name: 'cache');
      return null; // a broken cache is the same as no cache
    } on TypeError catch (e) {
      log('cache unreadable: $e', name: 'cache');
      return null;
    }
  }
}
