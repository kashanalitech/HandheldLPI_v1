import 'package:floor/floor.dart';

/// Migration from version 1 to 2 (placeholder for schema integrity)
final migration1to2 = Migration(1, 2, (database) async {
  // No-op or historical transition
});

/// Migration from version 2 to 3:
/// Drops old row/level/area tables and recreates parking_config and scan_object with Lot schema.
final migration2to3 = Migration(2, 3, (database) async {
  await database.execute('DROP TABLE IF EXISTS parking_config');
  await database.execute('DROP TABLE IF EXISTS scan_object');
  await database.execute(
      'CREATE TABLE IF NOT EXISTS `parking_config` (`facility_id` TEXT, `facility_name` TEXT, `facility_desc` TEXT, `lots` TEXT NOT NULL, PRIMARY KEY (`facility_id`))');
  await database.execute(
      'CREATE TABLE IF NOT EXISTS `scan_object` (`id` TEXT, `scanGuid` TEXT, `startTimestamp` TEXT, `endTimestamp` TEXT, `facilityId` TEXT, `lotId` TEXT, `lotName` TEXT, `scanFinished` INTEGER, `facilityName` TEXT, `vehiclesData` TEXT NOT NULL, PRIMARY KEY (`id`))');
});

/// Direct migration from version 1 to 3
final migration1to3 = Migration(1, 3, (database) async {
  await database.execute('DROP TABLE IF EXISTS parking_config');
  await database.execute('DROP TABLE IF EXISTS scan_object');
  await database.execute(
      'CREATE TABLE IF NOT EXISTS `parking_config` (`facility_id` TEXT, `facility_name` TEXT, `facility_desc` TEXT, `lots` TEXT NOT NULL, PRIMARY KEY (`facility_id`))');
  await database.execute(
      'CREATE TABLE IF NOT EXISTS `scan_object` (`id` TEXT, `scanGuid` TEXT, `startTimestamp` TEXT, `endTimestamp` TEXT, `facilityId` TEXT, `lotId` TEXT, `lotName` TEXT, `scanFinished` INTEGER, `facilityName` TEXT, `vehiclesData` TEXT NOT NULL, PRIMARY KEY (`id`))');
});

final List<Migration> databaseMigrations = [
  migration1to2,
  migration2to3,
  migration1to3,
];
