// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// **************************************************************************
// FloorGenerator
// **************************************************************************

abstract class $AppDatabaseBuilderContract {
  /// Adds migrations to the builder.
  $AppDatabaseBuilderContract addMigrations(List<Migration> migrations);

  /// Adds a database [Callback] to the builder.
  $AppDatabaseBuilderContract addCallback(Callback callback);

  /// Creates the database and initializes it.
  Future<AppDatabase> build();
}

// ignore: avoid_classes_with_only_static_members
class $FloorAppDatabase {
  /// Creates a database builder for a persistent database.
  /// Once a database is built, you should keep a reference to it and re-use it.
  static $AppDatabaseBuilderContract databaseBuilder(String name) =>
      _$AppDatabaseBuilder(name);

  /// Creates a database builder for an in memory database.
  /// Information stored in an in memory database disappears when the process is killed.
  /// Once a database is built, you should keep a reference to it and re-use it.
  static $AppDatabaseBuilderContract inMemoryDatabaseBuilder() =>
      _$AppDatabaseBuilder(null);
}

class _$AppDatabaseBuilder implements $AppDatabaseBuilderContract {
  _$AppDatabaseBuilder(this.name);

  final String? name;

  final List<Migration> _migrations = [];

  Callback? _callback;

  @override
  $AppDatabaseBuilderContract addMigrations(List<Migration> migrations) {
    _migrations.addAll(migrations);
    return this;
  }

  @override
  $AppDatabaseBuilderContract addCallback(Callback callback) {
    _callback = callback;
    return this;
  }

  @override
  Future<AppDatabase> build() async {
    final path = name != null
        ? await sqfliteDatabaseFactory.getDatabasePath(name!)
        : ':memory:';
    final database = _$AppDatabase();
    database.database = await database.open(
      path,
      _migrations,
      _callback,
    );
    return database;
  }
}

class _$AppDatabase extends AppDatabase {
  _$AppDatabase([StreamController<String>? listener]) {
    changeListener = listener ?? StreamController<String>.broadcast();
  }

  UserDao? _userDaoInstance;

  ParkingDao? _parkingDaoInstance;

  ScanObjectDao? _scanObjectDaoInstance;

  Future<sqflite.Database> open(
    String path,
    List<Migration> migrations, [
    Callback? callback,
  ]) async {
    final databaseOptions = sqflite.OpenDatabaseOptions(
      version: 2,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
        await callback?.onConfigure?.call(database);
      },
      onOpen: (database) async {
        await callback?.onOpen?.call(database);
      },
      onUpgrade: (database, startVersion, endVersion) async {
        await MigrationAdapter.runMigrations(
            database, startVersion, endVersion, migrations);

        await callback?.onUpgrade?.call(database, startVersion, endVersion);
      },
      onCreate: (database, version) async {
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `users` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `username` TEXT NOT NULL, `accessToken` TEXT NOT NULL)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `parking_config` (`facility_id` TEXT, `facility_name` TEXT, `facility_desc` TEXT, `levels` TEXT NOT NULL, `areas` TEXT NOT NULL, `rows` TEXT NOT NULL, PRIMARY KEY (`facility_id`))');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `scan_object` (`id` TEXT, `scanGuid` TEXT, `startTimestamp` TEXT, `endTimestamp` TEXT, `facilityId` TEXT, `levelId` TEXT, `areaId` TEXT, `rowId` TEXT, `scanFinished` INTEGER, `facilityName` TEXT, `rowName` TEXT, `levelName` TEXT, `areaName` TEXT, `vehiclesData` TEXT NOT NULL, PRIMARY KEY (`id`))');

        await callback?.onCreate?.call(database, version);
      },
    );
    return sqfliteDatabaseFactory.openDatabase(path, options: databaseOptions);
  }

  @override
  UserDao get userDao {
    return _userDaoInstance ??= _$UserDao(database, changeListener);
  }

  @override
  ParkingDao get parkingDao {
    return _parkingDaoInstance ??= _$ParkingDao(database, changeListener);
  }

  @override
  ScanObjectDao get scanObjectDao {
    return _scanObjectDaoInstance ??= _$ScanObjectDao(database, changeListener);
  }
}

class _$UserDao extends UserDao {
  _$UserDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _userEntityInsertionAdapter = InsertionAdapter(
            database,
            'users',
            (UserEntity item) => <String, Object?>{
                  'id': item.id,
                  'username': item.username,
                  'accessToken': item.accessToken
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<UserEntity> _userEntityInsertionAdapter;

  @override
  Future<UserEntity?> getUser() async {
    return _queryAdapter.query('SELECT * FROM users LIMIT 1',
        mapper: (Map<String, Object?> row) => UserEntity(
            id: row['id'] as int?,
            username: row['username'] as String,
            accessToken: row['accessToken'] as String));
  }

  @override
  Future<void> clearUsers() async {
    await _queryAdapter.queryNoReturn('DELETE FROM users');
  }

  @override
  Future<void> insertUser(UserEntity user) async {
    await _userEntityInsertionAdapter.insert(user, OnConflictStrategy.replace);
  }
}

class _$ParkingDao extends ParkingDao {
  _$ParkingDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _parkingConfigModelInsertionAdapter = InsertionAdapter(
            database,
            'parking_config',
            (ParkingConfigModel item) => <String, Object?>{
                  'facility_id': item.facility_id,
                  'facility_name': item.facility_name,
                  'facility_desc': item.facility_desc,
                  'levels': _levelListConverter.encode(item.levels),
                  'areas': _areaListConverter.encode(item.areas),
                  'rows': _rowListConverter.encode(item.rows)
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<ParkingConfigModel>
      _parkingConfigModelInsertionAdapter;

  @override
  Future<List<ParkingConfigModel>> getFacilities() async {
    return _queryAdapter.queryList('SELECT * FROM parking_config',
        mapper: (Map<String, Object?> row) => ParkingConfigModel(
            facility_id: row['facility_id'] as String?,
            facility_name: row['facility_name'] as String?,
            facility_desc: row['facility_desc'] as String?,
            levels: _levelListConverter.decode(row['levels'] as String),
            areas: _areaListConverter.decode(row['areas'] as String),
            rows: _rowListConverter.decode(row['rows'] as String)));
  }

  @override
  Future<ParkingConfigModel?> findParkingConfigByFacilityId(
      String facilityId) async {
    return _queryAdapter.query(
        'SELECT * FROM parking_config WHERE facility_id = ?1',
        mapper: (Map<String, Object?> row) => ParkingConfigModel(
            facility_id: row['facility_id'] as String?,
            facility_name: row['facility_name'] as String?,
            facility_desc: row['facility_desc'] as String?,
            levels: _levelListConverter.decode(row['levels'] as String),
            areas: _areaListConverter.decode(row['areas'] as String),
            rows: _rowListConverter.decode(row['rows'] as String)),
        arguments: [facilityId]);
  }

  @override
  Future<void> deleteFacilityById(String facilityId) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM parking_config WHERE facility_id = ?1',
        arguments: [facilityId]);
  }

  @override
  Future<void> deleteAllParkingConfig() async {
    await _queryAdapter.queryNoReturn('DELETE FROM parking_config');
  }

  @override
  Future<void> insertFacilities(List<ParkingConfigModel> facilities) async {
    await _parkingConfigModelInsertionAdapter.insertList(
        facilities, OnConflictStrategy.replace);
  }

  @override
  Future<void> insertFacility(ParkingConfigModel facilities) async {
    await _parkingConfigModelInsertionAdapter.insert(
        facilities, OnConflictStrategy.replace);
  }
}

class _$ScanObjectDao extends ScanObjectDao {
  _$ScanObjectDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _scanObjectInsertionAdapter = InsertionAdapter(
            database,
            'scan_object',
            (ScanObject item) => <String, Object?>{
                  'id': item.id,
                  'scanGuid': item.scanGuid,
                  'startTimestamp': item.startTimestamp,
                  'endTimestamp': item.endTimestamp,
                  'facilityId': item.facilityId,
                  'levelId': item.levelId,
                  'areaId': item.areaId,
                  'rowId': item.rowId,
                  'scanFinished': item.scanFinished == null
                      ? null
                      : (item.scanFinished! ? 1 : 0),
                  'facilityName': item.facilityName,
                  'rowName': item.rowName,
                  'levelName': item.levelName,
                  'areaName': item.areaName,
                  'vehiclesData':
                      _vehiclesDataConverter.encode(item.vehiclesData)
                }),
        _scanObjectUpdateAdapter = UpdateAdapter(
            database,
            'scan_object',
            ['id'],
            (ScanObject item) => <String, Object?>{
                  'id': item.id,
                  'scanGuid': item.scanGuid,
                  'startTimestamp': item.startTimestamp,
                  'endTimestamp': item.endTimestamp,
                  'facilityId': item.facilityId,
                  'levelId': item.levelId,
                  'areaId': item.areaId,
                  'rowId': item.rowId,
                  'scanFinished': item.scanFinished == null
                      ? null
                      : (item.scanFinished! ? 1 : 0),
                  'facilityName': item.facilityName,
                  'rowName': item.rowName,
                  'levelName': item.levelName,
                  'areaName': item.areaName,
                  'vehiclesData':
                      _vehiclesDataConverter.encode(item.vehiclesData)
                }),
        _scanObjectDeletionAdapter = DeletionAdapter(
            database,
            'scan_object',
            ['id'],
            (ScanObject item) => <String, Object?>{
                  'id': item.id,
                  'scanGuid': item.scanGuid,
                  'startTimestamp': item.startTimestamp,
                  'endTimestamp': item.endTimestamp,
                  'facilityId': item.facilityId,
                  'levelId': item.levelId,
                  'areaId': item.areaId,
                  'rowId': item.rowId,
                  'scanFinished': item.scanFinished == null
                      ? null
                      : (item.scanFinished! ? 1 : 0),
                  'facilityName': item.facilityName,
                  'rowName': item.rowName,
                  'levelName': item.levelName,
                  'areaName': item.areaName,
                  'vehiclesData':
                      _vehiclesDataConverter.encode(item.vehiclesData)
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<ScanObject> _scanObjectInsertionAdapter;

  final UpdateAdapter<ScanObject> _scanObjectUpdateAdapter;

  final DeletionAdapter<ScanObject> _scanObjectDeletionAdapter;

  @override
  Future<List<ScanObject>> getAllScanObjects() async {
    return _queryAdapter.queryList('SELECT * FROM scan_object',
        mapper: (Map<String, Object?> row) => ScanObject(
            id: row['id'] as String?,
            scanGuid: row['scanGuid'] as String?,
            startTimestamp: row['startTimestamp'] as String?,
            endTimestamp: row['endTimestamp'] as String?,
            facilityId: row['facilityId'] as String?,
            levelId: row['levelId'] as String?,
            areaId: row['areaId'] as String?,
            rowId: row['rowId'] as String?,
            scanFinished: row['scanFinished'] == null
                ? null
                : (row['scanFinished'] as int) != 0,
            facilityName: row['facilityName'] as String?,
            rowName: row['rowName'] as String?,
            levelName: row['levelName'] as String?,
            areaName: row['areaName'] as String?,
            vehiclesData:
                _vehiclesDataConverter.decode(row['vehiclesData'] as String)));
  }

  @override
  Future<ScanObject?> getScanObjectById(String scanGuid) async {
    return _queryAdapter.query('SELECT * FROM scan_object WHERE scanGuid = ?1',
        mapper: (Map<String, Object?> row) => ScanObject(
            id: row['id'] as String?,
            scanGuid: row['scanGuid'] as String?,
            startTimestamp: row['startTimestamp'] as String?,
            endTimestamp: row['endTimestamp'] as String?,
            facilityId: row['facilityId'] as String?,
            levelId: row['levelId'] as String?,
            areaId: row['areaId'] as String?,
            rowId: row['rowId'] as String?,
            scanFinished: row['scanFinished'] == null
                ? null
                : (row['scanFinished'] as int) != 0,
            facilityName: row['facilityName'] as String?,
            rowName: row['rowName'] as String?,
            levelName: row['levelName'] as String?,
            areaName: row['areaName'] as String?,
            vehiclesData:
                _vehiclesDataConverter.decode(row['vehiclesData'] as String)),
        arguments: [scanGuid]);
  }

  @override
  Future<void> deleteAllScanObjects() async {
    await _queryAdapter.queryNoReturn('DELETE FROM scan_object');
  }

  @override
  Future<void> insertScanObject(ScanObject scanObject) async {
    await _scanObjectInsertionAdapter.insert(
        scanObject, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateScanObject(ScanObject scanObject) async {
    await _scanObjectUpdateAdapter.update(scanObject, OnConflictStrategy.abort);
  }

  @override
  Future<void> deleteScanObject(ScanObject scanObject) async {
    await _scanObjectDeletionAdapter.delete(scanObject);
  }
}

// ignore_for_file: unused_element
final _levelListConverter = LevelListConverter();
final _areaListConverter = AreaListConverter();
final _rowListConverter = RowListConverter();
final _vehiclesDataConverter = VehiclesDataConverter();
