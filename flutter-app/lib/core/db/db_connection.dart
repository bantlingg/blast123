import 'package:drift/drift.dart';

// Conditional import: uses web implementation in browsers, native elsewhere.
import 'db_connection_native.dart'
    if (dart.library.html) 'db_connection_web.dart';

DatabaseConnection openDatabaseConnection() => openConnection();
