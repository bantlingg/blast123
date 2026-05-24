// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_db.dart';

// ignore_for_file: type=lint
class $LocalBlastPassportDraftsTable extends LocalBlastPassportDrafts
    with TableInfo<$LocalBlastPassportDraftsTable, LocalBlastPassportDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalBlastPassportDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _blastEventIdMeta =
      const VerificationMeta('blastEventId');
  @override
  late final GeneratedColumn<String> blastEventId = GeneratedColumn<String>(
      'blast_event_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _fieldsJsonMeta =
      const VerificationMeta('fieldsJson');
  @override
  late final GeneratedColumn<String> fieldsJson = GeneratedColumn<String>(
      'fields_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('{}'));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, blastEventId, fieldsJson, syncStatus, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_blast_passport_drafts';
  @override
  VerificationContext validateIntegrity(
      Insertable<LocalBlastPassportDraft> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('blast_event_id')) {
      context.handle(
          _blastEventIdMeta,
          blastEventId.isAcceptableOrUnknown(
              data['blast_event_id']!, _blastEventIdMeta));
    } else if (isInserting) {
      context.missing(_blastEventIdMeta);
    }
    if (data.containsKey('fields_json')) {
      context.handle(
          _fieldsJsonMeta,
          fieldsJson.isAcceptableOrUnknown(
              data['fields_json']!, _fieldsJsonMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalBlastPassportDraft map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalBlastPassportDraft(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      blastEventId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}blast_event_id'])!,
      fieldsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}fields_json'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $LocalBlastPassportDraftsTable createAlias(String alias) {
    return $LocalBlastPassportDraftsTable(attachedDatabase, alias);
  }
}

class LocalBlastPassportDraft extends DataClass
    implements Insertable<LocalBlastPassportDraft> {
  final String id;
  final String blastEventId;
  final String fieldsJson;
  final String syncStatus;
  final DateTime updatedAt;
  const LocalBlastPassportDraft(
      {required this.id,
      required this.blastEventId,
      required this.fieldsJson,
      required this.syncStatus,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['blast_event_id'] = Variable<String>(blastEventId);
    map['fields_json'] = Variable<String>(fieldsJson);
    map['sync_status'] = Variable<String>(syncStatus);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalBlastPassportDraftsCompanion toCompanion(bool nullToAbsent) {
    return LocalBlastPassportDraftsCompanion(
      id: Value(id),
      blastEventId: Value(blastEventId),
      fieldsJson: Value(fieldsJson),
      syncStatus: Value(syncStatus),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalBlastPassportDraft.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalBlastPassportDraft(
      id: serializer.fromJson<String>(json['id']),
      blastEventId: serializer.fromJson<String>(json['blastEventId']),
      fieldsJson: serializer.fromJson<String>(json['fieldsJson']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'blastEventId': serializer.toJson<String>(blastEventId),
      'fieldsJson': serializer.toJson<String>(fieldsJson),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalBlastPassportDraft copyWith(
          {String? id,
          String? blastEventId,
          String? fieldsJson,
          String? syncStatus,
          DateTime? updatedAt}) =>
      LocalBlastPassportDraft(
        id: id ?? this.id,
        blastEventId: blastEventId ?? this.blastEventId,
        fieldsJson: fieldsJson ?? this.fieldsJson,
        syncStatus: syncStatus ?? this.syncStatus,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  LocalBlastPassportDraft copyWithCompanion(
      LocalBlastPassportDraftsCompanion data) {
    return LocalBlastPassportDraft(
      id: data.id.present ? data.id.value : this.id,
      blastEventId: data.blastEventId.present
          ? data.blastEventId.value
          : this.blastEventId,
      fieldsJson:
          data.fieldsJson.present ? data.fieldsJson.value : this.fieldsJson,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalBlastPassportDraft(')
          ..write('id: $id, ')
          ..write('blastEventId: $blastEventId, ')
          ..write('fieldsJson: $fieldsJson, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, blastEventId, fieldsJson, syncStatus, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalBlastPassportDraft &&
          other.id == this.id &&
          other.blastEventId == this.blastEventId &&
          other.fieldsJson == this.fieldsJson &&
          other.syncStatus == this.syncStatus &&
          other.updatedAt == this.updatedAt);
}

class LocalBlastPassportDraftsCompanion
    extends UpdateCompanion<LocalBlastPassportDraft> {
  final Value<String> id;
  final Value<String> blastEventId;
  final Value<String> fieldsJson;
  final Value<String> syncStatus;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalBlastPassportDraftsCompanion({
    this.id = const Value.absent(),
    this.blastEventId = const Value.absent(),
    this.fieldsJson = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalBlastPassportDraftsCompanion.insert({
    required String id,
    required String blastEventId,
    this.fieldsJson = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        blastEventId = Value(blastEventId),
        updatedAt = Value(updatedAt);
  static Insertable<LocalBlastPassportDraft> custom({
    Expression<String>? id,
    Expression<String>? blastEventId,
    Expression<String>? fieldsJson,
    Expression<String>? syncStatus,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (blastEventId != null) 'blast_event_id': blastEventId,
      if (fieldsJson != null) 'fields_json': fieldsJson,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalBlastPassportDraftsCompanion copyWith(
      {Value<String>? id,
      Value<String>? blastEventId,
      Value<String>? fieldsJson,
      Value<String>? syncStatus,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return LocalBlastPassportDraftsCompanion(
      id: id ?? this.id,
      blastEventId: blastEventId ?? this.blastEventId,
      fieldsJson: fieldsJson ?? this.fieldsJson,
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (blastEventId.present) {
      map['blast_event_id'] = Variable<String>(blastEventId.value);
    }
    if (fieldsJson.present) {
      map['fields_json'] = Variable<String>(fieldsJson.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalBlastPassportDraftsCompanion(')
          ..write('id: $id, ')
          ..write('blastEventId: $blastEventId, ')
          ..write('fieldsJson: $fieldsJson, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalMediaAssetQueueTable extends LocalMediaAssetQueue
    with TableInfo<$LocalMediaAssetQueueTable, LocalMediaAssetQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMediaAssetQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _blastEventIdMeta =
      const VerificationMeta('blastEventId');
  @override
  late final GeneratedColumn<String> blastEventId = GeneratedColumn<String>(
      'blast_event_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _localFilePathMeta =
      const VerificationMeta('localFilePath');
  @override
  late final GeneratedColumn<String> localFilePath = GeneratedColumn<String>(
      'local_file_path', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _assetTypeMeta =
      const VerificationMeta('assetType');
  @override
  late final GeneratedColumn<String> assetType = GeneratedColumn<String>(
      'asset_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('stereo_image'));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, blastEventId, localFilePath, assetType, syncStatus, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_media_asset_queue';
  @override
  VerificationContext validateIntegrity(
      Insertable<LocalMediaAssetQueueData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('blast_event_id')) {
      context.handle(
          _blastEventIdMeta,
          blastEventId.isAcceptableOrUnknown(
              data['blast_event_id']!, _blastEventIdMeta));
    } else if (isInserting) {
      context.missing(_blastEventIdMeta);
    }
    if (data.containsKey('local_file_path')) {
      context.handle(
          _localFilePathMeta,
          localFilePath.isAcceptableOrUnknown(
              data['local_file_path']!, _localFilePathMeta));
    } else if (isInserting) {
      context.missing(_localFilePathMeta);
    }
    if (data.containsKey('asset_type')) {
      context.handle(_assetTypeMeta,
          assetType.isAcceptableOrUnknown(data['asset_type']!, _assetTypeMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalMediaAssetQueueData map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMediaAssetQueueData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      blastEventId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}blast_event_id'])!,
      localFilePath: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}local_file_path'])!,
      assetType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}asset_type'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $LocalMediaAssetQueueTable createAlias(String alias) {
    return $LocalMediaAssetQueueTable(attachedDatabase, alias);
  }
}

class LocalMediaAssetQueueData extends DataClass
    implements Insertable<LocalMediaAssetQueueData> {
  final String id;
  final String blastEventId;
  final String localFilePath;
  final String assetType;
  final String syncStatus;
  final DateTime createdAt;
  const LocalMediaAssetQueueData(
      {required this.id,
      required this.blastEventId,
      required this.localFilePath,
      required this.assetType,
      required this.syncStatus,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['blast_event_id'] = Variable<String>(blastEventId);
    map['local_file_path'] = Variable<String>(localFilePath);
    map['asset_type'] = Variable<String>(assetType);
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalMediaAssetQueueCompanion toCompanion(bool nullToAbsent) {
    return LocalMediaAssetQueueCompanion(
      id: Value(id),
      blastEventId: Value(blastEventId),
      localFilePath: Value(localFilePath),
      assetType: Value(assetType),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
    );
  }

  factory LocalMediaAssetQueueData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMediaAssetQueueData(
      id: serializer.fromJson<String>(json['id']),
      blastEventId: serializer.fromJson<String>(json['blastEventId']),
      localFilePath: serializer.fromJson<String>(json['localFilePath']),
      assetType: serializer.fromJson<String>(json['assetType']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'blastEventId': serializer.toJson<String>(blastEventId),
      'localFilePath': serializer.toJson<String>(localFilePath),
      'assetType': serializer.toJson<String>(assetType),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalMediaAssetQueueData copyWith(
          {String? id,
          String? blastEventId,
          String? localFilePath,
          String? assetType,
          String? syncStatus,
          DateTime? createdAt}) =>
      LocalMediaAssetQueueData(
        id: id ?? this.id,
        blastEventId: blastEventId ?? this.blastEventId,
        localFilePath: localFilePath ?? this.localFilePath,
        assetType: assetType ?? this.assetType,
        syncStatus: syncStatus ?? this.syncStatus,
        createdAt: createdAt ?? this.createdAt,
      );
  LocalMediaAssetQueueData copyWithCompanion(
      LocalMediaAssetQueueCompanion data) {
    return LocalMediaAssetQueueData(
      id: data.id.present ? data.id.value : this.id,
      blastEventId: data.blastEventId.present
          ? data.blastEventId.value
          : this.blastEventId,
      localFilePath: data.localFilePath.present
          ? data.localFilePath.value
          : this.localFilePath,
      assetType: data.assetType.present ? data.assetType.value : this.assetType,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMediaAssetQueueData(')
          ..write('id: $id, ')
          ..write('blastEventId: $blastEventId, ')
          ..write('localFilePath: $localFilePath, ')
          ..write('assetType: $assetType, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, blastEventId, localFilePath, assetType, syncStatus, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMediaAssetQueueData &&
          other.id == this.id &&
          other.blastEventId == this.blastEventId &&
          other.localFilePath == this.localFilePath &&
          other.assetType == this.assetType &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt);
}

class LocalMediaAssetQueueCompanion
    extends UpdateCompanion<LocalMediaAssetQueueData> {
  final Value<String> id;
  final Value<String> blastEventId;
  final Value<String> localFilePath;
  final Value<String> assetType;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const LocalMediaAssetQueueCompanion({
    this.id = const Value.absent(),
    this.blastEventId = const Value.absent(),
    this.localFilePath = const Value.absent(),
    this.assetType = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMediaAssetQueueCompanion.insert({
    required String id,
    required String blastEventId,
    required String localFilePath,
    this.assetType = const Value.absent(),
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        blastEventId = Value(blastEventId),
        localFilePath = Value(localFilePath),
        createdAt = Value(createdAt);
  static Insertable<LocalMediaAssetQueueData> custom({
    Expression<String>? id,
    Expression<String>? blastEventId,
    Expression<String>? localFilePath,
    Expression<String>? assetType,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (blastEventId != null) 'blast_event_id': blastEventId,
      if (localFilePath != null) 'local_file_path': localFilePath,
      if (assetType != null) 'asset_type': assetType,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMediaAssetQueueCompanion copyWith(
      {Value<String>? id,
      Value<String>? blastEventId,
      Value<String>? localFilePath,
      Value<String>? assetType,
      Value<String>? syncStatus,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return LocalMediaAssetQueueCompanion(
      id: id ?? this.id,
      blastEventId: blastEventId ?? this.blastEventId,
      localFilePath: localFilePath ?? this.localFilePath,
      assetType: assetType ?? this.assetType,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (blastEventId.present) {
      map['blast_event_id'] = Variable<String>(blastEventId.value);
    }
    if (localFilePath.present) {
      map['local_file_path'] = Variable<String>(localFilePath.value);
    }
    if (assetType.present) {
      map['asset_type'] = Variable<String>(assetType.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMediaAssetQueueCompanion(')
          ..write('id: $id, ')
          ..write('blastEventId: $blastEventId, ')
          ..write('localFilePath: $localFilePath, ')
          ..write('assetType: $assetType, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSyncActionsTable extends LocalSyncActions
    with TableInfo<$LocalSyncActionsTable, LocalSyncAction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSyncActionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _payloadJsonMeta =
      const VerificationMeta('payloadJson');
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
      'payload_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _clientIdMeta =
      const VerificationMeta('clientId');
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
      'client_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sequenceNumberMeta =
      const VerificationMeta('sequenceNumber');
  @override
  late final GeneratedColumn<int> sequenceNumber = GeneratedColumn<int>(
      'sequence_number', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, type, payloadJson, clientId, sequenceNumber, syncStatus, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_sync_actions';
  @override
  VerificationContext validateIntegrity(Insertable<LocalSyncAction> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
          _payloadJsonMeta,
          payloadJson.isAcceptableOrUnknown(
              data['payload_json']!, _payloadJsonMeta));
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('client_id')) {
      context.handle(_clientIdMeta,
          clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta));
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('sequence_number')) {
      context.handle(
          _sequenceNumberMeta,
          sequenceNumber.isAcceptableOrUnknown(
              data['sequence_number']!, _sequenceNumberMeta));
    } else if (isInserting) {
      context.missing(_sequenceNumberMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSyncAction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSyncAction(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      payloadJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload_json'])!,
      clientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}client_id'])!,
      sequenceNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sequence_number'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $LocalSyncActionsTable createAlias(String alias) {
    return $LocalSyncActionsTable(attachedDatabase, alias);
  }
}

class LocalSyncAction extends DataClass implements Insertable<LocalSyncAction> {
  final int id;
  final String type;
  final String payloadJson;
  final String clientId;
  final int sequenceNumber;
  final String syncStatus;
  final DateTime createdAt;
  const LocalSyncAction(
      {required this.id,
      required this.type,
      required this.payloadJson,
      required this.clientId,
      required this.sequenceNumber,
      required this.syncStatus,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['type'] = Variable<String>(type);
    map['payload_json'] = Variable<String>(payloadJson);
    map['client_id'] = Variable<String>(clientId);
    map['sequence_number'] = Variable<int>(sequenceNumber);
    map['sync_status'] = Variable<String>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalSyncActionsCompanion toCompanion(bool nullToAbsent) {
    return LocalSyncActionsCompanion(
      id: Value(id),
      type: Value(type),
      payloadJson: Value(payloadJson),
      clientId: Value(clientId),
      sequenceNumber: Value(sequenceNumber),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
    );
  }

  factory LocalSyncAction.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSyncAction(
      id: serializer.fromJson<int>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      clientId: serializer.fromJson<String>(json['clientId']),
      sequenceNumber: serializer.fromJson<int>(json['sequenceNumber']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'type': serializer.toJson<String>(type),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'clientId': serializer.toJson<String>(clientId),
      'sequenceNumber': serializer.toJson<int>(sequenceNumber),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalSyncAction copyWith(
          {int? id,
          String? type,
          String? payloadJson,
          String? clientId,
          int? sequenceNumber,
          String? syncStatus,
          DateTime? createdAt}) =>
      LocalSyncAction(
        id: id ?? this.id,
        type: type ?? this.type,
        payloadJson: payloadJson ?? this.payloadJson,
        clientId: clientId ?? this.clientId,
        sequenceNumber: sequenceNumber ?? this.sequenceNumber,
        syncStatus: syncStatus ?? this.syncStatus,
        createdAt: createdAt ?? this.createdAt,
      );
  LocalSyncAction copyWithCompanion(LocalSyncActionsCompanion data) {
    return LocalSyncAction(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      payloadJson:
          data.payloadJson.present ? data.payloadJson.value : this.payloadJson,
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      sequenceNumber: data.sequenceNumber.present
          ? data.sequenceNumber.value
          : this.sequenceNumber,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSyncAction(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('clientId: $clientId, ')
          ..write('sequenceNumber: $sequenceNumber, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, type, payloadJson, clientId, sequenceNumber, syncStatus, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSyncAction &&
          other.id == this.id &&
          other.type == this.type &&
          other.payloadJson == this.payloadJson &&
          other.clientId == this.clientId &&
          other.sequenceNumber == this.sequenceNumber &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt);
}

class LocalSyncActionsCompanion extends UpdateCompanion<LocalSyncAction> {
  final Value<int> id;
  final Value<String> type;
  final Value<String> payloadJson;
  final Value<String> clientId;
  final Value<int> sequenceNumber;
  final Value<String> syncStatus;
  final Value<DateTime> createdAt;
  const LocalSyncActionsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.clientId = const Value.absent(),
    this.sequenceNumber = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  LocalSyncActionsCompanion.insert({
    this.id = const Value.absent(),
    required String type,
    required String payloadJson,
    required String clientId,
    required int sequenceNumber,
    this.syncStatus = const Value.absent(),
    required DateTime createdAt,
  })  : type = Value(type),
        payloadJson = Value(payloadJson),
        clientId = Value(clientId),
        sequenceNumber = Value(sequenceNumber),
        createdAt = Value(createdAt);
  static Insertable<LocalSyncAction> custom({
    Expression<int>? id,
    Expression<String>? type,
    Expression<String>? payloadJson,
    Expression<String>? clientId,
    Expression<int>? sequenceNumber,
    Expression<String>? syncStatus,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (clientId != null) 'client_id': clientId,
      if (sequenceNumber != null) 'sequence_number': sequenceNumber,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  LocalSyncActionsCompanion copyWith(
      {Value<int>? id,
      Value<String>? type,
      Value<String>? payloadJson,
      Value<String>? clientId,
      Value<int>? sequenceNumber,
      Value<String>? syncStatus,
      Value<DateTime>? createdAt}) {
    return LocalSyncActionsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      payloadJson: payloadJson ?? this.payloadJson,
      clientId: clientId ?? this.clientId,
      sequenceNumber: sequenceNumber ?? this.sequenceNumber,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (sequenceNumber.present) {
      map['sequence_number'] = Variable<int>(sequenceNumber.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSyncActionsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('clientId: $clientId, ')
          ..write('sequenceNumber: $sequenceNumber, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $RecentBlastEventsCacheTable extends RecentBlastEventsCache
    with TableInfo<$RecentBlastEventsCacheTable, RecentBlastEventsCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecentBlastEventsCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _siteIdMeta = const VerificationMeta('siteId');
  @override
  late final GeneratedColumn<String> siteId = GeneratedColumn<String>(
      'site_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _blastDateMeta =
      const VerificationMeta('blastDate');
  @override
  late final GeneratedColumn<String> blastDate = GeneratedColumn<String>(
      'blast_date', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _lastVisitedMeta =
      const VerificationMeta('lastVisited');
  @override
  late final GeneratedColumn<DateTime> lastVisited = GeneratedColumn<DateTime>(
      'last_visited', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, siteId, blastDate, status, lastVisited];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recent_blast_events_cache';
  @override
  VerificationContext validateIntegrity(
      Insertable<RecentBlastEventsCacheData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('site_id')) {
      context.handle(_siteIdMeta,
          siteId.isAcceptableOrUnknown(data['site_id']!, _siteIdMeta));
    } else if (isInserting) {
      context.missing(_siteIdMeta);
    }
    if (data.containsKey('blast_date')) {
      context.handle(_blastDateMeta,
          blastDate.isAcceptableOrUnknown(data['blast_date']!, _blastDateMeta));
    } else if (isInserting) {
      context.missing(_blastDateMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('last_visited')) {
      context.handle(
          _lastVisitedMeta,
          lastVisited.isAcceptableOrUnknown(
              data['last_visited']!, _lastVisitedMeta));
    } else if (isInserting) {
      context.missing(_lastVisitedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecentBlastEventsCacheData map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecentBlastEventsCacheData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      siteId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}site_id'])!,
      blastDate: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}blast_date'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      lastVisited: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}last_visited'])!,
    );
  }

  @override
  $RecentBlastEventsCacheTable createAlias(String alias) {
    return $RecentBlastEventsCacheTable(attachedDatabase, alias);
  }
}

class RecentBlastEventsCacheData extends DataClass
    implements Insertable<RecentBlastEventsCacheData> {
  final String id;
  final String siteId;
  final String blastDate;
  final String status;
  final DateTime lastVisited;
  const RecentBlastEventsCacheData(
      {required this.id,
      required this.siteId,
      required this.blastDate,
      required this.status,
      required this.lastVisited});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['site_id'] = Variable<String>(siteId);
    map['blast_date'] = Variable<String>(blastDate);
    map['status'] = Variable<String>(status);
    map['last_visited'] = Variable<DateTime>(lastVisited);
    return map;
  }

  RecentBlastEventsCacheCompanion toCompanion(bool nullToAbsent) {
    return RecentBlastEventsCacheCompanion(
      id: Value(id),
      siteId: Value(siteId),
      blastDate: Value(blastDate),
      status: Value(status),
      lastVisited: Value(lastVisited),
    );
  }

  factory RecentBlastEventsCacheData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecentBlastEventsCacheData(
      id: serializer.fromJson<String>(json['id']),
      siteId: serializer.fromJson<String>(json['siteId']),
      blastDate: serializer.fromJson<String>(json['blastDate']),
      status: serializer.fromJson<String>(json['status']),
      lastVisited: serializer.fromJson<DateTime>(json['lastVisited']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'siteId': serializer.toJson<String>(siteId),
      'blastDate': serializer.toJson<String>(blastDate),
      'status': serializer.toJson<String>(status),
      'lastVisited': serializer.toJson<DateTime>(lastVisited),
    };
  }

  RecentBlastEventsCacheData copyWith(
          {String? id,
          String? siteId,
          String? blastDate,
          String? status,
          DateTime? lastVisited}) =>
      RecentBlastEventsCacheData(
        id: id ?? this.id,
        siteId: siteId ?? this.siteId,
        blastDate: blastDate ?? this.blastDate,
        status: status ?? this.status,
        lastVisited: lastVisited ?? this.lastVisited,
      );
  RecentBlastEventsCacheData copyWithCompanion(
      RecentBlastEventsCacheCompanion data) {
    return RecentBlastEventsCacheData(
      id: data.id.present ? data.id.value : this.id,
      siteId: data.siteId.present ? data.siteId.value : this.siteId,
      blastDate: data.blastDate.present ? data.blastDate.value : this.blastDate,
      status: data.status.present ? data.status.value : this.status,
      lastVisited:
          data.lastVisited.present ? data.lastVisited.value : this.lastVisited,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecentBlastEventsCacheData(')
          ..write('id: $id, ')
          ..write('siteId: $siteId, ')
          ..write('blastDate: $blastDate, ')
          ..write('status: $status, ')
          ..write('lastVisited: $lastVisited')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, siteId, blastDate, status, lastVisited);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecentBlastEventsCacheData &&
          other.id == this.id &&
          other.siteId == this.siteId &&
          other.blastDate == this.blastDate &&
          other.status == this.status &&
          other.lastVisited == this.lastVisited);
}

class RecentBlastEventsCacheCompanion
    extends UpdateCompanion<RecentBlastEventsCacheData> {
  final Value<String> id;
  final Value<String> siteId;
  final Value<String> blastDate;
  final Value<String> status;
  final Value<DateTime> lastVisited;
  final Value<int> rowid;
  const RecentBlastEventsCacheCompanion({
    this.id = const Value.absent(),
    this.siteId = const Value.absent(),
    this.blastDate = const Value.absent(),
    this.status = const Value.absent(),
    this.lastVisited = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecentBlastEventsCacheCompanion.insert({
    required String id,
    required String siteId,
    required String blastDate,
    required String status,
    required DateTime lastVisited,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        siteId = Value(siteId),
        blastDate = Value(blastDate),
        status = Value(status),
        lastVisited = Value(lastVisited);
  static Insertable<RecentBlastEventsCacheData> custom({
    Expression<String>? id,
    Expression<String>? siteId,
    Expression<String>? blastDate,
    Expression<String>? status,
    Expression<DateTime>? lastVisited,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (siteId != null) 'site_id': siteId,
      if (blastDate != null) 'blast_date': blastDate,
      if (status != null) 'status': status,
      if (lastVisited != null) 'last_visited': lastVisited,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecentBlastEventsCacheCompanion copyWith(
      {Value<String>? id,
      Value<String>? siteId,
      Value<String>? blastDate,
      Value<String>? status,
      Value<DateTime>? lastVisited,
      Value<int>? rowid}) {
    return RecentBlastEventsCacheCompanion(
      id: id ?? this.id,
      siteId: siteId ?? this.siteId,
      blastDate: blastDate ?? this.blastDate,
      status: status ?? this.status,
      lastVisited: lastVisited ?? this.lastVisited,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (siteId.present) {
      map['site_id'] = Variable<String>(siteId.value);
    }
    if (blastDate.present) {
      map['blast_date'] = Variable<String>(blastDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (lastVisited.present) {
      map['last_visited'] = Variable<DateTime>(lastVisited.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecentBlastEventsCacheCompanion(')
          ..write('id: $id, ')
          ..write('siteId: $siteId, ')
          ..write('blastDate: $blastDate, ')
          ..write('status: $status, ')
          ..write('lastVisited: $lastVisited, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalDatabase extends GeneratedDatabase {
  _$LocalDatabase(QueryExecutor e) : super(e);
  $LocalDatabaseManager get managers => $LocalDatabaseManager(this);
  late final $LocalBlastPassportDraftsTable localBlastPassportDrafts =
      $LocalBlastPassportDraftsTable(this);
  late final $LocalMediaAssetQueueTable localMediaAssetQueue =
      $LocalMediaAssetQueueTable(this);
  late final $LocalSyncActionsTable localSyncActions =
      $LocalSyncActionsTable(this);
  late final $RecentBlastEventsCacheTable recentBlastEventsCache =
      $RecentBlastEventsCacheTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        localBlastPassportDrafts,
        localMediaAssetQueue,
        localSyncActions,
        recentBlastEventsCache
      ];
}

typedef $$LocalBlastPassportDraftsTableCreateCompanionBuilder
    = LocalBlastPassportDraftsCompanion Function({
  required String id,
  required String blastEventId,
  Value<String> fieldsJson,
  Value<String> syncStatus,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$LocalBlastPassportDraftsTableUpdateCompanionBuilder
    = LocalBlastPassportDraftsCompanion Function({
  Value<String> id,
  Value<String> blastEventId,
  Value<String> fieldsJson,
  Value<String> syncStatus,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$LocalBlastPassportDraftsTableFilterComposer
    extends Composer<_$LocalDatabase, $LocalBlastPassportDraftsTable> {
  $$LocalBlastPassportDraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get blastEventId => $composableBuilder(
      column: $table.blastEventId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fieldsJson => $composableBuilder(
      column: $table.fieldsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalBlastPassportDraftsTableOrderingComposer
    extends Composer<_$LocalDatabase, $LocalBlastPassportDraftsTable> {
  $$LocalBlastPassportDraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get blastEventId => $composableBuilder(
      column: $table.blastEventId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fieldsJson => $composableBuilder(
      column: $table.fieldsJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalBlastPassportDraftsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $LocalBlastPassportDraftsTable> {
  $$LocalBlastPassportDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get blastEventId => $composableBuilder(
      column: $table.blastEventId, builder: (column) => column);

  GeneratedColumn<String> get fieldsJson => $composableBuilder(
      column: $table.fieldsJson, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalBlastPassportDraftsTableTableManager extends RootTableManager<
    _$LocalDatabase,
    $LocalBlastPassportDraftsTable,
    LocalBlastPassportDraft,
    $$LocalBlastPassportDraftsTableFilterComposer,
    $$LocalBlastPassportDraftsTableOrderingComposer,
    $$LocalBlastPassportDraftsTableAnnotationComposer,
    $$LocalBlastPassportDraftsTableCreateCompanionBuilder,
    $$LocalBlastPassportDraftsTableUpdateCompanionBuilder,
    (
      LocalBlastPassportDraft,
      BaseReferences<_$LocalDatabase, $LocalBlastPassportDraftsTable,
          LocalBlastPassportDraft>
    ),
    LocalBlastPassportDraft,
    PrefetchHooks Function()> {
  $$LocalBlastPassportDraftsTableTableManager(
      _$LocalDatabase db, $LocalBlastPassportDraftsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalBlastPassportDraftsTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalBlastPassportDraftsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalBlastPassportDraftsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> blastEventId = const Value.absent(),
            Value<String> fieldsJson = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalBlastPassportDraftsCompanion(
            id: id,
            blastEventId: blastEventId,
            fieldsJson: fieldsJson,
            syncStatus: syncStatus,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String blastEventId,
            Value<String> fieldsJson = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalBlastPassportDraftsCompanion.insert(
            id: id,
            blastEventId: blastEventId,
            fieldsJson: fieldsJson,
            syncStatus: syncStatus,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalBlastPassportDraftsTableProcessedTableManager
    = ProcessedTableManager<
        _$LocalDatabase,
        $LocalBlastPassportDraftsTable,
        LocalBlastPassportDraft,
        $$LocalBlastPassportDraftsTableFilterComposer,
        $$LocalBlastPassportDraftsTableOrderingComposer,
        $$LocalBlastPassportDraftsTableAnnotationComposer,
        $$LocalBlastPassportDraftsTableCreateCompanionBuilder,
        $$LocalBlastPassportDraftsTableUpdateCompanionBuilder,
        (
          LocalBlastPassportDraft,
          BaseReferences<_$LocalDatabase, $LocalBlastPassportDraftsTable,
              LocalBlastPassportDraft>
        ),
        LocalBlastPassportDraft,
        PrefetchHooks Function()>;
typedef $$LocalMediaAssetQueueTableCreateCompanionBuilder
    = LocalMediaAssetQueueCompanion Function({
  required String id,
  required String blastEventId,
  required String localFilePath,
  Value<String> assetType,
  Value<String> syncStatus,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$LocalMediaAssetQueueTableUpdateCompanionBuilder
    = LocalMediaAssetQueueCompanion Function({
  Value<String> id,
  Value<String> blastEventId,
  Value<String> localFilePath,
  Value<String> assetType,
  Value<String> syncStatus,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$LocalMediaAssetQueueTableFilterComposer
    extends Composer<_$LocalDatabase, $LocalMediaAssetQueueTable> {
  $$LocalMediaAssetQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get blastEventId => $composableBuilder(
      column: $table.blastEventId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localFilePath => $composableBuilder(
      column: $table.localFilePath, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get assetType => $composableBuilder(
      column: $table.assetType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$LocalMediaAssetQueueTableOrderingComposer
    extends Composer<_$LocalDatabase, $LocalMediaAssetQueueTable> {
  $$LocalMediaAssetQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get blastEventId => $composableBuilder(
      column: $table.blastEventId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localFilePath => $composableBuilder(
      column: $table.localFilePath,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get assetType => $composableBuilder(
      column: $table.assetType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalMediaAssetQueueTableAnnotationComposer
    extends Composer<_$LocalDatabase, $LocalMediaAssetQueueTable> {
  $$LocalMediaAssetQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get blastEventId => $composableBuilder(
      column: $table.blastEventId, builder: (column) => column);

  GeneratedColumn<String> get localFilePath => $composableBuilder(
      column: $table.localFilePath, builder: (column) => column);

  GeneratedColumn<String> get assetType =>
      $composableBuilder(column: $table.assetType, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$LocalMediaAssetQueueTableTableManager extends RootTableManager<
    _$LocalDatabase,
    $LocalMediaAssetQueueTable,
    LocalMediaAssetQueueData,
    $$LocalMediaAssetQueueTableFilterComposer,
    $$LocalMediaAssetQueueTableOrderingComposer,
    $$LocalMediaAssetQueueTableAnnotationComposer,
    $$LocalMediaAssetQueueTableCreateCompanionBuilder,
    $$LocalMediaAssetQueueTableUpdateCompanionBuilder,
    (
      LocalMediaAssetQueueData,
      BaseReferences<_$LocalDatabase, $LocalMediaAssetQueueTable,
          LocalMediaAssetQueueData>
    ),
    LocalMediaAssetQueueData,
    PrefetchHooks Function()> {
  $$LocalMediaAssetQueueTableTableManager(
      _$LocalDatabase db, $LocalMediaAssetQueueTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalMediaAssetQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalMediaAssetQueueTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalMediaAssetQueueTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> blastEventId = const Value.absent(),
            Value<String> localFilePath = const Value.absent(),
            Value<String> assetType = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalMediaAssetQueueCompanion(
            id: id,
            blastEventId: blastEventId,
            localFilePath: localFilePath,
            assetType: assetType,
            syncStatus: syncStatus,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String blastEventId,
            required String localFilePath,
            Value<String> assetType = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            required DateTime createdAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalMediaAssetQueueCompanion.insert(
            id: id,
            blastEventId: blastEventId,
            localFilePath: localFilePath,
            assetType: assetType,
            syncStatus: syncStatus,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalMediaAssetQueueTableProcessedTableManager
    = ProcessedTableManager<
        _$LocalDatabase,
        $LocalMediaAssetQueueTable,
        LocalMediaAssetQueueData,
        $$LocalMediaAssetQueueTableFilterComposer,
        $$LocalMediaAssetQueueTableOrderingComposer,
        $$LocalMediaAssetQueueTableAnnotationComposer,
        $$LocalMediaAssetQueueTableCreateCompanionBuilder,
        $$LocalMediaAssetQueueTableUpdateCompanionBuilder,
        (
          LocalMediaAssetQueueData,
          BaseReferences<_$LocalDatabase, $LocalMediaAssetQueueTable,
              LocalMediaAssetQueueData>
        ),
        LocalMediaAssetQueueData,
        PrefetchHooks Function()>;
typedef $$LocalSyncActionsTableCreateCompanionBuilder
    = LocalSyncActionsCompanion Function({
  Value<int> id,
  required String type,
  required String payloadJson,
  required String clientId,
  required int sequenceNumber,
  Value<String> syncStatus,
  required DateTime createdAt,
});
typedef $$LocalSyncActionsTableUpdateCompanionBuilder
    = LocalSyncActionsCompanion Function({
  Value<int> id,
  Value<String> type,
  Value<String> payloadJson,
  Value<String> clientId,
  Value<int> sequenceNumber,
  Value<String> syncStatus,
  Value<DateTime> createdAt,
});

class $$LocalSyncActionsTableFilterComposer
    extends Composer<_$LocalDatabase, $LocalSyncActionsTable> {
  $$LocalSyncActionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get clientId => $composableBuilder(
      column: $table.clientId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sequenceNumber => $composableBuilder(
      column: $table.sequenceNumber,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$LocalSyncActionsTableOrderingComposer
    extends Composer<_$LocalDatabase, $LocalSyncActionsTable> {
  $$LocalSyncActionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get clientId => $composableBuilder(
      column: $table.clientId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sequenceNumber => $composableBuilder(
      column: $table.sequenceNumber,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalSyncActionsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $LocalSyncActionsTable> {
  $$LocalSyncActionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => column);

  GeneratedColumn<String> get clientId =>
      $composableBuilder(column: $table.clientId, builder: (column) => column);

  GeneratedColumn<int> get sequenceNumber => $composableBuilder(
      column: $table.sequenceNumber, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$LocalSyncActionsTableTableManager extends RootTableManager<
    _$LocalDatabase,
    $LocalSyncActionsTable,
    LocalSyncAction,
    $$LocalSyncActionsTableFilterComposer,
    $$LocalSyncActionsTableOrderingComposer,
    $$LocalSyncActionsTableAnnotationComposer,
    $$LocalSyncActionsTableCreateCompanionBuilder,
    $$LocalSyncActionsTableUpdateCompanionBuilder,
    (
      LocalSyncAction,
      BaseReferences<_$LocalDatabase, $LocalSyncActionsTable, LocalSyncAction>
    ),
    LocalSyncAction,
    PrefetchHooks Function()> {
  $$LocalSyncActionsTableTableManager(
      _$LocalDatabase db, $LocalSyncActionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSyncActionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSyncActionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSyncActionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<String> payloadJson = const Value.absent(),
            Value<String> clientId = const Value.absent(),
            Value<int> sequenceNumber = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              LocalSyncActionsCompanion(
            id: id,
            type: type,
            payloadJson: payloadJson,
            clientId: clientId,
            sequenceNumber: sequenceNumber,
            syncStatus: syncStatus,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String type,
            required String payloadJson,
            required String clientId,
            required int sequenceNumber,
            Value<String> syncStatus = const Value.absent(),
            required DateTime createdAt,
          }) =>
              LocalSyncActionsCompanion.insert(
            id: id,
            type: type,
            payloadJson: payloadJson,
            clientId: clientId,
            sequenceNumber: sequenceNumber,
            syncStatus: syncStatus,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalSyncActionsTableProcessedTableManager = ProcessedTableManager<
    _$LocalDatabase,
    $LocalSyncActionsTable,
    LocalSyncAction,
    $$LocalSyncActionsTableFilterComposer,
    $$LocalSyncActionsTableOrderingComposer,
    $$LocalSyncActionsTableAnnotationComposer,
    $$LocalSyncActionsTableCreateCompanionBuilder,
    $$LocalSyncActionsTableUpdateCompanionBuilder,
    (
      LocalSyncAction,
      BaseReferences<_$LocalDatabase, $LocalSyncActionsTable, LocalSyncAction>
    ),
    LocalSyncAction,
    PrefetchHooks Function()>;
typedef $$RecentBlastEventsCacheTableCreateCompanionBuilder
    = RecentBlastEventsCacheCompanion Function({
  required String id,
  required String siteId,
  required String blastDate,
  required String status,
  required DateTime lastVisited,
  Value<int> rowid,
});
typedef $$RecentBlastEventsCacheTableUpdateCompanionBuilder
    = RecentBlastEventsCacheCompanion Function({
  Value<String> id,
  Value<String> siteId,
  Value<String> blastDate,
  Value<String> status,
  Value<DateTime> lastVisited,
  Value<int> rowid,
});

class $$RecentBlastEventsCacheTableFilterComposer
    extends Composer<_$LocalDatabase, $RecentBlastEventsCacheTable> {
  $$RecentBlastEventsCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get siteId => $composableBuilder(
      column: $table.siteId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get blastDate => $composableBuilder(
      column: $table.blastDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastVisited => $composableBuilder(
      column: $table.lastVisited, builder: (column) => ColumnFilters(column));
}

class $$RecentBlastEventsCacheTableOrderingComposer
    extends Composer<_$LocalDatabase, $RecentBlastEventsCacheTable> {
  $$RecentBlastEventsCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get siteId => $composableBuilder(
      column: $table.siteId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get blastDate => $composableBuilder(
      column: $table.blastDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastVisited => $composableBuilder(
      column: $table.lastVisited, builder: (column) => ColumnOrderings(column));
}

class $$RecentBlastEventsCacheTableAnnotationComposer
    extends Composer<_$LocalDatabase, $RecentBlastEventsCacheTable> {
  $$RecentBlastEventsCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get siteId =>
      $composableBuilder(column: $table.siteId, builder: (column) => column);

  GeneratedColumn<String> get blastDate =>
      $composableBuilder(column: $table.blastDate, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get lastVisited => $composableBuilder(
      column: $table.lastVisited, builder: (column) => column);
}

class $$RecentBlastEventsCacheTableTableManager extends RootTableManager<
    _$LocalDatabase,
    $RecentBlastEventsCacheTable,
    RecentBlastEventsCacheData,
    $$RecentBlastEventsCacheTableFilterComposer,
    $$RecentBlastEventsCacheTableOrderingComposer,
    $$RecentBlastEventsCacheTableAnnotationComposer,
    $$RecentBlastEventsCacheTableCreateCompanionBuilder,
    $$RecentBlastEventsCacheTableUpdateCompanionBuilder,
    (
      RecentBlastEventsCacheData,
      BaseReferences<_$LocalDatabase, $RecentBlastEventsCacheTable,
          RecentBlastEventsCacheData>
    ),
    RecentBlastEventsCacheData,
    PrefetchHooks Function()> {
  $$RecentBlastEventsCacheTableTableManager(
      _$LocalDatabase db, $RecentBlastEventsCacheTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecentBlastEventsCacheTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$RecentBlastEventsCacheTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecentBlastEventsCacheTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> siteId = const Value.absent(),
            Value<String> blastDate = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<DateTime> lastVisited = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              RecentBlastEventsCacheCompanion(
            id: id,
            siteId: siteId,
            blastDate: blastDate,
            status: status,
            lastVisited: lastVisited,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String siteId,
            required String blastDate,
            required String status,
            required DateTime lastVisited,
            Value<int> rowid = const Value.absent(),
          }) =>
              RecentBlastEventsCacheCompanion.insert(
            id: id,
            siteId: siteId,
            blastDate: blastDate,
            status: status,
            lastVisited: lastVisited,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$RecentBlastEventsCacheTableProcessedTableManager
    = ProcessedTableManager<
        _$LocalDatabase,
        $RecentBlastEventsCacheTable,
        RecentBlastEventsCacheData,
        $$RecentBlastEventsCacheTableFilterComposer,
        $$RecentBlastEventsCacheTableOrderingComposer,
        $$RecentBlastEventsCacheTableAnnotationComposer,
        $$RecentBlastEventsCacheTableCreateCompanionBuilder,
        $$RecentBlastEventsCacheTableUpdateCompanionBuilder,
        (
          RecentBlastEventsCacheData,
          BaseReferences<_$LocalDatabase, $RecentBlastEventsCacheTable,
              RecentBlastEventsCacheData>
        ),
        RecentBlastEventsCacheData,
        PrefetchHooks Function()>;

class $LocalDatabaseManager {
  final _$LocalDatabase _db;
  $LocalDatabaseManager(this._db);
  $$LocalBlastPassportDraftsTableTableManager get localBlastPassportDrafts =>
      $$LocalBlastPassportDraftsTableTableManager(
          _db, _db.localBlastPassportDrafts);
  $$LocalMediaAssetQueueTableTableManager get localMediaAssetQueue =>
      $$LocalMediaAssetQueueTableTableManager(_db, _db.localMediaAssetQueue);
  $$LocalSyncActionsTableTableManager get localSyncActions =>
      $$LocalSyncActionsTableTableManager(_db, _db.localSyncActions);
  $$RecentBlastEventsCacheTableTableManager get recentBlastEventsCache =>
      $$RecentBlastEventsCacheTableTableManager(
          _db, _db.recentBlastEventsCache);
}
