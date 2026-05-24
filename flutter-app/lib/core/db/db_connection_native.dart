import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

DatabaseConnection openConnection() {
  final lazy = LazyDatabase(() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'blast_local.db'));
      return NativeDatabase.createInBackground(file);
    } catch (e) {
      // Fallback to in-memory DB if file system is unavailable
      debugPrint('SQLite file open failed ($e), falling back to in-memory DB');
      return NativeDatabase.memory();
    }
  });
  return DatabaseConnection(lazy);
}
