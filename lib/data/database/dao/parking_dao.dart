import 'package:floor/floor.dart';
import '../../models/parking_config_model.dart';

@dao
abstract class ParkingDao {
  @Insert(onConflict: OnConflictStrategy.replace)
  Future<void> insertFacilities(List<ParkingConfigModel> facilities);

  @Insert(onConflict: OnConflictStrategy.replace)
  Future<void> insertFacility(ParkingConfigModel facilities);

  @Query('SELECT * FROM parking_config')
  Future<List<ParkingConfigModel>> getFacilities();

  @Query('SELECT * FROM parking_config WHERE facility_id = :facilityId')
  Future<ParkingConfigModel?> findParkingConfigByFacilityId(String facilityId);

  @Query('DELETE FROM parking_config WHERE facility_id = :facilityId')
  Future<void> deleteFacilityById(String facilityId);

  @Query('DELETE FROM parking_config')
  Future<void> deleteAllParkingConfig();
}