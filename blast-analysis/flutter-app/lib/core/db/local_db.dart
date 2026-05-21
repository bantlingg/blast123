import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

part 'local_db.g.dart';

// Offline drafts for BlastPassport
class LocalBlastPassportDrafts extends Table {
  TextColumn get id => text()();
  TextColumn get blastEventId => text()();
  TextColumn get fieldsJson => text().withDefault(const Constant('{}'))();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// Offline queue for media assets pending upload
class LocalMediaAssetQueue extends Table {
  TextColumn get id => text()();
  TextColumn get blastEventId => text()();
  TextColumn get localFilePath => text()();
  TextColumn get assetType => text().withDefault(const Constant('stereo_image'))();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// Generic sync action queue
class LocalSyncActions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();     // e.g. confirm_upload, create_blast_event
  TextColumn get payloadJson => text()();
  TextColumn get clientId => text()();
  IntColumn get sequenceNumber => integer()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get createdAt => dateTime()();
}

// Cache of recently opened blast events so the user can navigate back to them
class RecentBlastEventsCache extends Table {
  TextColumn get id => text()();
  TextColumn get siteId => text()();
  TextColumn get blastDate => text()();
  TextColumn get status => text()();
  DateTimeColumn get lastVisited => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [LocalBlastPassportDrafts, LocalMediaAssetQueue, LocalSyncActions, RecentBlastEventsCache])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'blast_local.db'));
    return NativeDatabase.createInBackground(file);
  });
}
