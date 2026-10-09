import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Keeps a floor version's structure on the device; a version never changes, so its id is the whole key.
abstract interface class FloorStructureCache {
  Future<Map<String, dynamic>?> read(String floorVersionId);

  Future<void> write(String floorVersionId, Map<String, dynamic> structure);
}

/// Files in the app's cache directory; keeps nothing where there is none (web, tests).
class DiskFloorStructureCache implements FloorStructureCache {
  DiskFloorStructureCache({this.maxFiles = 40});

  /// Oldest files beyond this many are deleted.
  final int maxFiles;

  Directory? _directory;

  Future<Directory?> _dir() async {
    if (kIsWeb) return null;
    if (_directory != null) return _directory;
    try {
      final base = await getApplicationCacheDirectory();
      return _directory = await Directory(
        '${base.path}${Platform.pathSeparator}wayflo_map',
      ).create(recursive: true);
    } on Object {
      return null;
    }
  }

  File _file(Directory dir, String floorVersionId) {
    // The id comes from the server: keep it a plain file name.
    final safe = floorVersionId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return File('${dir.path}${Platform.pathSeparator}$safe.json');
  }

  @override
  Future<Map<String, dynamic>?> read(String floorVersionId) async {
    try {
      final dir = await _dir();
      if (dir == null) return null;
      final file = _file(dir, floorVersionId);
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on Object {
      return null; // a damaged file is the same as no file
    }
  }

  @override
  Future<void> write(
    String floorVersionId,
    Map<String, dynamic> structure,
  ) async {
    try {
      final dir = await _dir();
      if (dir == null) return;
      await _file(dir, floorVersionId).writeAsString(jsonEncode(structure));
      await _prune(dir);
    } on Object {
      // The cache is an optimisation: a full disk must not break the view.
    }
  }

  Future<void> _prune(Directory dir) async {
    final files = await dir
        .list()
        .where((entity) => entity is File && entity.path.endsWith('.json'))
        .cast<File>()
        .toList();
    if (files.length <= maxFiles) return;
    final stats = <File, DateTime>{
      for (final file in files) file: (await file.stat()).modified,
    };
    files.sort((a, b) => stats[a]!.compareTo(stats[b]!));
    for (final file in files.take(files.length - maxFiles)) {
      await file.delete();
    }
  }
}
