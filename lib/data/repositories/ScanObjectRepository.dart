import '../database/dao/ScanObjectDao.dart';
import '../models/scan_object.dart';

class ScanObjectRepository {
  final ScanObjectDao _scanDao;

  ScanObjectRepository(this._scanDao);


  Future<void> saveScanObject(ScanObject scanObject) async {
    await _scanDao.insertScanObject(scanObject);
  }

  Future<List<ScanObject>> getAllScanObjects() async {
    return await _scanDao.getAllScanObjects();
  }

  void logoutScanObject() async {
    // Preserve local scans across logout so they reload automatically after re-login
  }

  Future<void> clearAllScanObjects() async {
    return await _scanDao.deleteAllScanObjects();
  }
}