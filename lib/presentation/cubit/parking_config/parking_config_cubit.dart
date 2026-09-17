import 'package:bloc/bloc.dart';
import 'package:hlpi/presentation/cubit/parking_config/parking_config_state.dart';
import '../../../data/repositories/parking_repository.dart';

class ParkingConfigCubit extends Cubit<ParkingConfigState> {
  final ParkingRepository parkingConfigRepository;

  ParkingConfigCubit(this.parkingConfigRepository)
      : super(ParkingConfigInitial());

  Future<void> loadInitialData(String facilityId, {String? levelId, String? areaId, String? rowId}) async {
    try {

      final parkingConfigData = await parkingConfigRepository.loadParkingConfigData(facilityId);

      if (parkingConfigData != null) {
        // Check if levels exist
        final levels = parkingConfigData.levels;

        if (levels.isNotEmpty) {
          // Use provided levelId or load the first level as initial
          final selectedLevel = levelId != null
              ? levels.firstWhere((level) => level.level_id == levelId, orElse: () => levels.first)
              : levels.first;

          // Check if areas exist for the selected level
          final areas = await parkingConfigRepository.getAreasForLevel(facilityId, selectedLevel.level_id ?? "-1");

          if (areas != null && areas.isNotEmpty) {
            // Use provided areaId or load the first area as initial
            final selectedArea = areaId != null
                ? areas.firstWhere((area) => area.area_id == areaId, orElse: () => areas.first)
                : areas.first;

            // Get rows based on the selected level and area
            final rows = await parkingConfigRepository.getRowsForLevelAndArea(
                facilityId, selectedLevel.level_id, selectedArea.area_id);

            if (rows != null && rows.isNotEmpty) {
              // Use provided rowId or load the first row as initial
              final selectedRow = rowId != null
                  ? rows.firstWhere((row) => row.row_id == rowId, orElse: () => rows.first)
                  : rows.first;

              emit(ParkingConfigLoaded(parkingConfigData, selectedLevel, selectedArea, selectedRow, areas, rows));
            } else {
              emit(ParkingConfigError("No rows found for the selected level and area"));
            }
          } else {
            // If no areas exist, get rows only for the level
            final rows = await parkingConfigRepository.getRowsForLevelAndArea(facilityId, selectedLevel.level_id, null);

            if (rows != null && rows.isNotEmpty) {
              final selectedRow = rowId != null
                  ? rows.firstWhere((row) => row.row_id == rowId, orElse: () => rows.first)
                  : rows.first;

              emit(ParkingConfigLoaded(parkingConfigData, selectedLevel, null, selectedRow, [], rows));
            } else {
              emit(ParkingConfigError("No rows found for the selected level"));
            }
          }
        } else {
          // If no levels exist, check if areas exist
          final areas = parkingConfigData.areas;

          if (areas != null && areas.isNotEmpty) {
            // Use provided areaId or load the first area as initial
            final selectedArea = areaId != null
                ? areas.firstWhere((area) => area.area_id == areaId, orElse: () => areas.first)
                : areas.first;

            // Get rows for the selected area
            final rows = await parkingConfigRepository.getRowsForLevelAndArea(facilityId, null, selectedArea.area_id);

            if (rows != null && rows.isNotEmpty) {
              final selectedRow = rowId != null
                  ? rows.firstWhere((row) => row.row_id == rowId, orElse: () => rows.first)
                  : rows.first;

              emit(ParkingConfigLoaded(parkingConfigData, null, selectedArea, selectedRow, areas, rows));
            } else {
              emit(ParkingConfigError("No rows found for the selected area"));
            }
          } else {
            // If no levels and no areas, get all rows directly
            final rows = await parkingConfigRepository.getAllRows(facilityId);

            if (rows != null && rows.isNotEmpty) {
              final selectedRow = rowId != null
                  ? rows.firstWhere((row) => row.row_id == rowId, orElse: () => rows.first)
                  : rows.first;

              emit(ParkingConfigLoaded(parkingConfigData, null, null, selectedRow, [], rows));
            } else {
              emit(ParkingConfigError("No rows found in the facility"));
            }
          }
        }
      } else {
        emit(ParkingConfigError("Failed to load parking config data"));
      }
    } catch (e) {
      emit(ParkingConfigError(e.toString()));
    }
  }


}
