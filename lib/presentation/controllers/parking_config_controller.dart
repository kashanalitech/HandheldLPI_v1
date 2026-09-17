import 'package:get/get.dart';
import '../../data/models/parking_config_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/parking_repository.dart';
import '../screens/login_screen.dart';

class ParkingConfigController extends GetxController {
  final ParkingRepository _repository;
  final AuthRepository _authRrepository;

  // Observables for parking configuration
  var facilities = <ParkingConfigModel>[].obs;
  var selectedFacility =
      ParkingConfigModel(facility_id: '', facility_name: '', facility_desc: '')
          .obs;

  var levels = <Level>[].obs;
  var selectedLevel = Level(level_id: '', level_name: '').obs;

  var areas = <Area>[].obs;
  var selectedArea = Area(area_id: '', area_name: '', level_id: '').obs;

  var rows = <RowData>[].obs;
  var selectedRowIndex = 0.obs;

  // var leftSpaces = <Space?>[].obs;
  // var rightSpaces = <Space?>[].obs;

  // // For displaying paginated spaces
  // var currentLeftSpaces = <Space?>[].obs;
  // var currentRightSpaces = <Space?>[].obs;

  // Pagination variables
  var currentLeftPage = 0.obs;
  var currentRightPage = 0.obs;
  final int itemsPerPage = 3;

  // Sorting variables
  var isAscending = true.obs;

  ParkingConfigController(this._repository, this._authRrepository);

  @override
  void onInit() {
    super.onInit();
  }

  Future<void> loadFacilities(String facilityId) async {
    try {
      final facilitiesData = await _repository.getAllFacilities();
      facilities.assignAll(facilitiesData);

      if (facilitiesData.isNotEmpty) {
        selectFacility(facilityId);
      }
    } catch (error) {
      print('Error loading facilities: $error');
    }
  }

  void selectFacility(String facilityId) {
    final facilityData =
    facilities.firstWhere((facility) => facility.facility_id == facilityId);
    selectedFacility.value = facilityData;

    // Clear selections when switching facilities
    resetSelections();

    if (facilityData.levels.isNotEmpty) {
      levels.assignAll(facilityData.levels);
      selectLevel(levels.first.level_id); // Default to the first level
    } else if (facilityData.areas.isNotEmpty) {
      areas.assignAll(facilityData.areas);
      selectArea(areas.first.area_id); // Default to the first area
    } else {
      rows.assignAll(facilityData.rows);
      if (rows.isNotEmpty) {
        selectRow(0); // Default to the first row
      }
    }
  }

  void resetSelections() {
    selectedLevel.value = Level(level_id: '', level_name: '');
    selectedArea.value = Area(area_id: '', area_name: '', level_id: '');
    selectedRowIndex.value = 0; // Reset selected row index

    levels.clear();
    areas.clear();
    rows.clear();
  }

  void selectLevel(String? levelId) {
    if (levelId == null) return;

    selectedLevel.value =
        levels.firstWhere((level) => level.level_id == levelId);
    final areasForLevel = selectedFacility.value.areas
        .where((area) => area.level_id == levelId)
        .toList();
    areas.assignAll(areasForLevel);

    // Reset selected area if the list is updated
    if (areas.isEmpty) {
      selectedArea.value = Area(area_id: '', area_name: '', level_id: '');
    } else {
      selectArea(areas.first.area_id);
    }

    // Load rows if no areas are found for the selected level
    if (areasForLevel.isEmpty) {
      loadRowsForLevel(levelId);
    }
  }

  void selectArea(String? areaId) {
    if (areaId == null) return;

    selectedArea.value = areas.firstWhere((area) => area.area_id == areaId);
    final rowsForArea = selectedFacility.value.rows
        .where((row) => row.area_id == areaId)
        .toList();
    rows.assignAll(rowsForArea);

    // Reset selected row if the list is updated
    if (rows.isEmpty) {
      selectedRowIndex.value = 0;
      // leftSpaces.clear();
      // rightSpaces.clear();
      // currentLeftSpaces.clear();
      // currentRightSpaces.clear();
    } else {
      selectRow(0);
    }
  }

  void loadRowsForLevel(String levelId) {
    final rowsForLevel = selectedFacility.value.rows
        .where((row) => row.level_id == levelId)
        .toList();
    rows.assignAll(rowsForLevel);

    if (rows.isNotEmpty) {
      selectRow(0);
    }
  }

  void selectRow(int index) {
    if (index < 0 || index >= rows.length) {
      return;
    }

    selectedRowIndex.value = index;
    final selectedRow = rows[index];

    // if (selectedRow.spaces != null) {
    //   leftSpaces.assignAll(processSpaces(selectedRow.spaces!.left_side));
    //   rightSpaces.assignAll(processSpaces(selectedRow.spaces!.right_side));
    // } else {
    //   leftSpaces.clear();
    //   rightSpaces.clear();
    // }

    // Reset pagination
    currentLeftPage.value = 0;
    currentRightPage.value = 0;
    // loadCurrentSpaces();
  }

  // List<Space> processSpaces(List<Space?>? spaces) {
  //   if (spaces == null) {
  //     return [];
  //   }
  //
  //   List<Space> processedSpaces = [];
  //   int currentId = 1;
  //
  //   for (Space? space in spaces) {
  //     if (space == null) {
  //       processedSpaces.add(Space(space_id: currentId++,is_null_item: true));
  //     } else if (space.space_id != null) {
  //       currentId = space.space_id! + 1;
  //       processedSpaces.add(space);
  //     } else {
  //       for (int i = 0; i < space.null_count!; i++) {
  //         processedSpaces.add(Space(space_id: currentId++,is_null_item: true));
  //       }
  //     }
  //   }
  //
  //   return processedSpaces;
  // }
  //
  //
  // void loadCurrentSpaces() {
  //   currentLeftSpaces.assignAll(
  //     leftSpaces
  //         .skip(currentLeftPage.value * itemsPerPage)
  //         .take(itemsPerPage)
  //         .toList(),
  //   );
  //   currentRightSpaces.assignAll(
  //     rightSpaces
  //         .skip(currentRightPage.value * itemsPerPage)
  //         .take(itemsPerPage)
  //         .toList(),
  //   );
  // }
  //
  // void loadNextItems() {
  //   if ((currentLeftPage.value + 1) * itemsPerPage < leftSpaces.length) {
  //     currentLeftPage.value++;
  //   }
  //   if ((currentRightPage.value + 1) * itemsPerPage < rightSpaces.length) {
  //     currentRightPage.value++;
  //   }
  //   loadCurrentSpaces();
  // }

  void loadPreviousItems() {
    if (currentLeftPage.value > 0) {
      currentLeftPage.value--;
    }
    if (currentRightPage.value > 0) {
      currentRightPage.value--;
    }
    // loadCurrentSpaces();
  }

  void moveToPreviousRow() {
    if (selectedRowIndex.value > 0) {
      selectRow(selectedRowIndex.value - 1);
    }
  }

  void moveToNextRow() {
    if (selectedRowIndex.value < rows.length - 1) {
      selectRow(selectedRowIndex.value + 1);
    }
  }

  void resetData() {
    selectedFacility.value = ParkingConfigModel(
        facility_id: '', facility_name: '', facility_desc: '');
    currentLeftPage.value = 0;
    currentRightPage.value = 0;
    isAscending.value = true;
    resetSelections();
    facilities.clear();
    // leftSpaces.clear();
    // rightSpaces.clear();
    // currentLeftSpaces.clear();
    // currentRightSpaces.clear();
  }

  void toggleSortOrder() {
    isAscending.value = !isAscending.value;
    sortSpaces();
    // loadCurrentSpaces(); // Reload current spaces after sorting
  }

  void sortSpaces() {
    // Sort the entire lists of spaces first
    // if (isAscending.value) {
    //   leftSpaces.sort((a, b) => a!.space_id!.compareTo(b!.space_id!));
    //   rightSpaces.sort((a, b) => a!.space_id!.compareTo(b!.space_id!));
    // } else {
    //   leftSpaces.sort((a, b) => b!.space_id!.compareTo(a!.space_id!));
    //   rightSpaces.sort((a, b) => b!.space_id!.compareTo(a!.space_id!));
    // }
    //
    // // Reset pagination after sorting
    // currentLeftPage.value = 0;
    // currentRightPage.value = 0;
    //
    // // Load current spaces based on the new sorting
    // loadCurrentSpaces();
  }
}
