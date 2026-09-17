import '../database/dao/parking_dao.dart';
import '../models/parking_config_model.dart';
import '../networking/api_service.dart';

class ParkingRepository {
  final ApiService _apiService;
  final ParkingDao _parkingDao;

  ParkingRepository(this._apiService, this._parkingDao);

  Future<List<ParkingConfigModel>> downloadParkingConfig(bool isRefresh) async {
    try {
      var parkingConfigData = await _parkingDao.getFacilities();
      if (parkingConfigData.isNotEmpty && !isRefresh) {
        return parkingConfigData;
      }

      parkingConfigData = await _apiService.fetchParkingConfig();
      if (parkingConfigData != null) {
        await _parkingDao.deleteAllParkingConfig();
        await _parkingDao.insertFacilities(parkingConfigData);
      }
      parkingConfigData = await _parkingDao.getFacilities();
      return parkingConfigData;
    } catch (e) {
      throw Exception('Failed to get data: $e');
    }
  }

  Future<List<ParkingConfigModel>> fetchParkingConfigModel(String id) async {
    try {
      var parkingConfigData;

      var parkingConfigDataList = await _apiService.fetchParkingConfigModel(id);
      if (parkingConfigDataList != null) {
        if (parkingConfigDataList.isEmpty) {
          await _parkingDao.deleteFacilityById(id);
        } else {
          await _parkingDao.insertFacilities(parkingConfigDataList);
        }
      }
      parkingConfigData = await _parkingDao.getFacilities();
      return parkingConfigData;
    } catch (e) {
      throw Exception('Failed to get data: $e');
    }
  }

  Future<ParkingConfigModel?> loadParkingConfigData(String id) async {
    try {
      var parkingConfigData =
          await _parkingDao.findParkingConfigByFacilityId(id);
      return parkingConfigData;
    } catch (e) {
      throw Exception('Failed to get data: $e');
    }
  }

  Future<List<Area>?> getAreasForLevel(
      String facilityId, String levelId) async {
    var parkingConfigData =
        await _parkingDao.findParkingConfigByFacilityId(facilityId);
    return parkingConfigData?.areas
        .where((area) => area.level_id == levelId)
        .toList();
  }

  Future<List<RowData>?> getRowsForLevelAndArea(
      String facilityId, String? levelId, String? areaId) async {
    var parkingConfigData =
        await _parkingDao.findParkingConfigByFacilityId(facilityId);

    if (levelId != null && areaId != null) {
      return parkingConfigData?.rows
          .where((row) => row.level_id == levelId && row.area_id == areaId)
          .toList();
    } else if (levelId != null) {
      return parkingConfigData?.rows
          .where((row) => row.level_id == levelId)
          .toList();
    } else if (areaId != null) {
      return parkingConfigData?.rows
          .where((row) => row.area_id == areaId)
          .toList();
    }

    return [];
  }

  Future<List<RowData>?> getAllRows(String facilityId) async {
    var parkingConfigData =
        await _parkingDao.findParkingConfigByFacilityId(facilityId);
    return parkingConfigData?.rows;
  }

  Future<List<ParkingConfigModel>> getAllFacilities() async {
    try {
      return _parkingDao.getFacilities();
      // return getDummyModels();
    } catch (e) {
      throw Exception('Failed to get data: $e');
    }
  }

  // getDummyModels() {
  //   final List<ParkingConfigModel> dummyParkingConfigs = [
  //     ParkingConfigModel(
  //       facility_id: "1234",
  //       facility_name: "T1",
  //       facility_desc: "T1 parking lot",
  //       levels: [
  //         Level(level_id: "L1", level_name: "Level 1"),
  //         Level(level_id: "L2", level_name: "Level 2"),
  //       ],
  //       areas: [
  //         Area(area_id: "A1", area_name: "Area A", level_id: "L1"),
  //         Area(area_id: "B1", area_name: "Area B", level_id: "L2"),
  //       ],
  //       rows: [
  //         RowData(
  //           row_id: "R1",
  //           row_name: "AB",
  //           level_id: "L1",
  //           area_id: "A1",
  //           start: true,
  //           next_row_direction: "turn_u_right",
  //           next_row_id: "R2",
  //           left_side: Side(side_name: "A", side_id: "RA1"),
  //           right_side: Side(side_name: "B", side_id: "RB1"),
  //         ),
  //         RowData(
  //           row_id: "R2",
  //           row_name: "BC",
  //           level_id: "L1",
  //           area_id: "A1",
  //           finish: true,
  //           left_side: Side(side_name: "C", side_id: "RC1"),
  //           right_side: Side(side_name: "B", side_id: "RB2"),
  //         ),
  //         RowData(
  //           row_id: "R3",
  //           row_name: "CD",
  //           level_id: "L2",
  //           area_id: "A2",
  //           start: true,
  //           next_row_direction: "turn_u_right",
  //           next_row_id: "R4",
  //           left_side: Side(side_name: "C", side_id: "RC2"),
  //           right_side: Side(side_name: "D", side_id: "RD1"),
  //         ),
  //         RowData(
  //           row_id: "R4",
  //           row_name: "DE",
  //           level_id: "L2",
  //           area_id: "A2",
  //           finish: true,
  //           left_side: Side(side_name: "D", side_id: "RD2"),
  //           right_side: Side(side_name: "E", side_id: "RE1"),
  //         ),
  //       ],
  //     ),
  //     ParkingConfigModel(
  //       facility_id: "5678",
  //       facility_name: "T5",
  //       facility_desc: "T5 long term parking lot",
  //       levels: [
  //         Level(level_id: "L1", level_name: "Level 1"),
  //         Level(level_id: "L2", level_name: "Level 2"),
  //       ],
  //       rows: [
  //         RowData(
  //           row_id: "R1",
  //           row_name: "AB",
  //           level_id: "L1",
  //           start: true,
  //           next_row_direction: "turn_right",
  //           next_row_id: "R2",
  //           left_side: Side(side_name: "A", side_id: "RA1"),
  //           right_side: Side(side_name: "B", side_id: "RB1"),
  //         ),
  //         RowData(
  //           row_id: "R2",
  //           row_name: "CD",
  //           level_id: "L1",
  //           finish: true,
  //           left_side: Side(side_name: "C", side_id: "RC1"),
  //           right_side: Side(side_name: "D", side_id: "RD1"),
  //         ),
  //         RowData(
  //           row_id: "R3",
  //           row_name: "AB",
  //           level_id: "L2",
  //           start: true,
  //           next_row_direction: "forward",
  //           next_row_id: "R4",
  //           left_side: Side(side_name: "A", side_id: "RA1"),
  //           right_side: Side(side_name: "B", side_id: "RB1"),
  //         ),
  //         RowData(
  //           row_id: "R4",
  //           row_name: "CD",
  //           level_id: "L2",
  //           finish: true,
  //           left_side: Side(side_name: "C", side_id: "RC1"),
  //           right_side: Side(side_name: "D", side_id: "RD1"),
  //         ),
  //       ],
  //     ),
  //     ParkingConfigModel(
  //       facility_id: "9000",
  //       facility_name: "T6",
  //       facility_desc: "T6 long term parking lot",
  //       levels: [
  //         Level(level_id: "L1", level_name: "Level 1"),
  //       ],
  //       rows: [
  //         RowData(
  //           row_id: "R1",
  //           row_name: "AB",
  //           level_id: "L1",
  //           start: true,
  //           next_row_direction: "turn_u_right",
  //           next_row_id: "R2",
  //           left_side: Side(side_name: "A", side_id: "RA1"),
  //           right_side: Side(side_name: "B", side_id: "RB1"),
  //         ),
  //         RowData(
  //           row_id: "R2",
  //           row_name: "CD",
  //           level_id: "L1",
  //           finish: true,
  //           left_side: Side(side_name: "C", side_id: "RC1"),
  //           right_side: Side(side_name: "B", side_id: "RB2"),
  //         ),
  //       ],
  //     ),
  //   ];
  //
  //   return dummyParkingConfigs;
  // }

  void logoutParkingConfigs() async {
    return await _parkingDao.deleteAllParkingConfig();
  }
}
