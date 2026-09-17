import 'package:floor/floor.dart';

import '../../models/scan_object.dart';

@dao
abstract class ScanObjectDao {
  // Insert a new ScanObject
  @insert
  Future<void> insertScanObject(ScanObject scanObject);

  // Update an existing ScanObject
  @update
  Future<void> updateScanObject(ScanObject scanObject);

  // Delete a ScanObject
  @delete
  Future<void> deleteScanObject(ScanObject scanObject);

  // Retrieve all ScanObjects
  @Query('SELECT * FROM scan_object')
  Future<List<ScanObject>> getAllScanObjects();

  // Retrieve a specific ScanObject by scanGuid
  @Query('SELECT * FROM scan_object WHERE scanGuid = :scanGuid')
  Future<ScanObject?> getScanObjectById(String scanGuid);

  // Delete all ScanObjects
  @Query('DELETE FROM scan_object')
  Future<void> deleteAllScanObjects();
}