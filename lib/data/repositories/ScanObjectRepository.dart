import '../database/dao/ScanObjectDao.dart';

class ScanObjectRepository {
  final ScanObjectDao _scanDao;

  ScanObjectRepository(this._scanDao);


  void logoutScanObject() async {
    return await _scanDao.deleteAllScanObjects();
  }
}