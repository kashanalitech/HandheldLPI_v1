import '../database/dao/parking_dao.dart';
import '../models/parking_config_model.dart';
import '../networking/api_service.dart';

class ParkingRepository {
  final ApiService _apiService;
  final ParkingDao _parkingDao;

  ParkingRepository(this._apiService, this._parkingDao);

  Future<List<ParkingConfigModel>> downloadParkingConfig(bool isRefresh) async {
    // 1. Check local data from SQLite
    var localData = await _parkingDao.getFacilities();

    // Clean up any legacy dummy / sample data from local storage
    if (localData.any(_isDummyFacility)) {
      await _parkingDao.deleteAllParkingConfig();
      localData = [];
    }

    // Ensure any previously cached facilities with empty lots are mapped to have primary lot
    if (localData.any((f) => f.lots.isEmpty)) {
      localData = localData.map((f) {
        if (f.lots.isEmpty && f.facility_id != null && f.facility_id!.isNotEmpty) {
          return ParkingConfigModel(
            facility_id: f.facility_id,
            facility_name: f.facility_name,
            facility_desc: f.facility_desc,
            lots: [
              ParkingLot(
                lot_id: f.facility_id,
                lot_name: f.facility_name ?? 'Lot',
              ),
            ],
          );
        }
        return f;
      }).toList();
      await _parkingDao.insertFacilities(localData);
    }

    // If we have valid real local data and this is not a pull-to-refresh, return local data
    if (localData.isNotEmpty && !isRefresh) {
      return localData;
    }

    // 2. Fetch real data from the API
    try {
      final parkingConfigData = await _apiService.fetchParkingConfig();
      if (parkingConfigData.isNotEmpty) {
        await _parkingDao.deleteAllParkingConfig();
        await _parkingDao.insertFacilities(parkingConfigData);
      }
      final updatedData = await _parkingDao.getFacilities();
      return updatedData.isNotEmpty ? updatedData : parkingConfigData;
    } catch (e) {
      // 3. Fallback to local data only if real non-dummy data exists
      localData = await _parkingDao.getFacilities();
      final validLocal = localData.where((f) => !_isDummyFacility(f)).toList();
      if (validLocal.isNotEmpty) {
        return validLocal;
      }
      // Re-throw so caller/controller knows the API failed
      rethrow;
    }
  }

  bool _isDummyFacility(ParkingConfigModel facility) {
    final id = facility.facility_id ?? '';
    return id.startsWith('FAC-') || id.startsWith('dummy_');
  }

  Future<List<ParkingConfigModel>> fetchParkingConfigModel(String id) async {
    try {
      final parkingConfigDataList =
          await _apiService.fetchParkingConfigModel(id);
      if (parkingConfigDataList.isEmpty) {
        await _parkingDao.deleteFacilityById(id);
      } else {
        await _parkingDao.insertFacilities(parkingConfigDataList);
      }
      return await _parkingDao.getFacilities();
    } catch (e) {
      throw Exception('Failed to get data: $e');
    }
  }

  Future<ParkingConfigModel?> loadParkingConfigData(String id) async {
    try {
      final parkingConfigData =
          await _parkingDao.findParkingConfigByFacilityId(id);
      return parkingConfigData;
    } catch (e) {
      throw Exception('Failed to get data: $e');
    }
  }

  Future<List<ParkingLot>> getLotsForFacility(String facilityId) async {
    final parkingConfigData =
        await _parkingDao.findParkingConfigByFacilityId(facilityId);
    return parkingConfigData?.lots ?? [];
  }

  Future<List<ParkingConfigModel>> getAllFacilities() async {
    try {
      return await _parkingDao.getFacilities();
    } catch (e) {
      throw Exception('Failed to get data: $e');
    }
  }

  Future<void> logoutParkingConfigs() async {
    await _parkingDao.deleteAllParkingConfig();
  }
}
