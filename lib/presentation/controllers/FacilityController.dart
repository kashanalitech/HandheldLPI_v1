import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../../data/models/parking_config_model.dart';
import '../../../data/repositories/parking_repository.dart';
import '../../data/database/app_database.dart';
import '../../data/models/scan_object.dart';
import '../../data/networking/api_service.dart';
import '../../data/repositories/ScanObjectRepository.dart';
import '../../data/repositories/auth_repository.dart';
import '../dialogs/SyncProgressDialog.dart';
import '../screens/login_screen.dart';
import 'package:path/path.dart' as path; // Import for checking file extension

class FacilityController extends GetxController {
  final ParkingRepository parkingConfigRepository;
  final AuthRepository _authRepository;
  final ScanObjectRepository _scanObjectRepository;

  FacilityController(this.parkingConfigRepository, this._authRepository,
      this._scanObjectRepository);

  var scanId = "-1";
  var startTimeStamp = "";

  var facilities = <ParkingConfigModel>[].obs;
  var isLoading = false.obs;
  var errorMessage = ''.obs;
  final appDatabase = Get.find<AppDatabase>();

  // new work
  final selectedFacilityId = ''.obs;
  final rows = <RowData>[].obs;
  final selectedFacility = Rxn<ParkingConfigModel>();
  TextEditingController controllerLPN = TextEditingController(text: "");

  List<String> states = [
    "US-AL",
    "US-AK",
    "US-AZ",
    "US-AR",
    "US-CA",
    "US-CO",
    "US-CT",
    "US-DE",
    "US-DC",
    "US-FL",
    "US-GA",
    "US-HI",
    "US-ID",
    "US-IL",
    "US-IN",
    "US-IA",
    "US-KS",
    "US-KY",
    "US-LA",
    "US-ME",
    "US-MD",
    "US-MA",
    "US-MI",
    "US-MN",
    "US-MS",
    "US-MO",
    "US-MT",
    "US-NE",
    "US-NV",
    "US-NH",
    "US-NJ",
    "US-NM",
    "US-NY",
    "US-NC",
    "US-ND",
    "US-OH",
    "US-OK",
    "US-OR",
    "US-PA",
    "US-RI",
    "US-SC",
    "US-SD",
    "US-TN",
    "US-TX",
    "US-UT",
    "US-VT",
    "US-VA",
    "US-WA",
    "US-WV",
    "US-WI",
    "US-WY"
  ];

  String? selectedState;
  String? areaName;
  List<String> lastThreeSelectedStates = [];

  // final levelNames = facilities[index].levels.map((level) => level.level_name).toList();

  int currentRowIndex = 0; // Tracks the index of the current row
  RxInt currentLevel = 0.obs; // Current level (1 or 2, etc.)
  RxInt currentArea = 0.obs; // Current level (1 or 2, etc.)
  RxInt syncProgress = 0.obs; // Current level (1 or 2, etc.)
  String sideId = ''; // Current level (1 or 2, etc.)
  String sideName = ''; // Current level (1 or 2, etc.)
  // String id = const Uuid().v4(); // Current level (1 or 2, etc.)
  // RxBool isShowButton = false.obs; // Store the cropped image

  List<Map<String, dynamic>> rowA = [];
  List<Map<String, dynamic>> rowB = [];
  List<VehicleData> vehiclesData = [];

  // DateTime? dateTime = DateTime.now().toUtc();

  // Flag to indicate if syncing is in progress
  // Syncing control
  var isSyncing = false.obs;
  var lastSyncTime = 0.obs;
  final Duration syncCooldown = const Duration(minutes: 2); // 2 minutes

  late StreamSubscription<ConnectivityResult> connectivitySubscription;
  RxBool isOnline = true.obs; // Connectivity status

  late Timer _connectivityTimer;

  @override
  Future<void> onInit() async {
    super.onInit();
    await loadFacilities(false);
    await _loadSavedStates();

    // checkInitialConnectivity();
    checkInternetConnectivity();
    startConnectivityCheck();
  }

  @override
  void dispose() {
    // Cancel the subscription when disposing the widget
    connectivitySubscription.cancel();
    _connectivityTimer.cancel();
    super.dispose();
  }

  void startConnectivityCheck() {
    _connectivityTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      checkInternetConnectivity();
    });
  }

  // Function to check initial connectivity status
  // Future<void> checkInitialConnectivity() async {
  //   connectivitySubscription = Connectivity()
  //       .onConnectivityChanged
  //       .listen((ConnectivityResult result) {
  //     checkConnectivity(result);
  //   });
  // }

  Future<void> checkInternetConnectivity() async {
    var connectivityResult = await (Connectivity().checkConnectivity());
    checkConnectivity(connectivityResult);
  }

  // Function to handle connectivity status change
  void checkConnectivity(ConnectivityResult result) {
    isOnline.value = result != ConnectivityResult.none;
    if (isOnline.value) {
      syncOfflineData();
    }
  }

  bool isImageFile(String? filePath) {
    if (filePath == null) return false; // Prevent null errors
    final List<String> validExtensions = [
      '.jpg',
      '.jpeg',
      '.png',
      '.gif',
      '.bmp'
    ];
    return validExtensions.contains(path.extension(filePath).toLowerCase());
  }

  List<String> getValidImagePaths(List<Map<String, dynamic>> row) {
    List<String> imagePaths = [];

    for (var item in row) {
      String? imagePath = item["full-vehicle-image"]; // Extract value safely
      if (imagePath != null && isImageFile(imagePath)) {
        imagePaths.add(imagePath);
      }
    }

    return imagePaths;
  }

  int getValidImageIndex(
      List<Map<String, dynamic>> row, String selectedImage, int index) {
    if (row.isEmpty) return 0;

    // Find the index of selectedImage in the row
    int selectedIndex =
        row.indexWhere((item) => item["full-vehicle-image"] == selectedImage);

    if (selectedIndex != -1) return selectedIndex; // If found, return it

    // If not found, find the next available image
    for (int i = index; i < row.length; i++) {
      if (isImageFile(row[i]["full-vehicle-image"])) {
        return i; // Return first valid image found
      }
    }

    // If no valid image is found in the forward direction, check from the start
    for (int i = 0; i < row.length; i++) {
      if (isImageFile(row[i]["full-vehicle-image"])) {
        return i; // Return first valid image found
      }
    }

    return 0; // No valid images found
  }

  void showNoImagesDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("No Images Found"),
          content: Text("No valid images are available."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("OK"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _loadSavedStates() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? savedStatesJson = prefs.getString('lastThreeStates');

    if (savedStatesJson != null) {
      lastThreeSelectedStates = List<String>.from(jsonDecode(savedStatesJson));
      if (lastThreeSelectedStates.isNotEmpty) {
        selectedState =
            lastThreeSelectedStates.first; // Set the first one as selected
      }
    }
  }

  Future<void> saveStates() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString('lastThreeStates', jsonEncode(lastThreeSelectedStates));
  }

  void saveUpdatedRowData(
      {String? plateNumber,
      String? state,
      String? vehicleImage,
      String? vehicleCroppedImage,
      id}) {
    int index = vehiclesData.indexWhere((vehicle) => vehicle.id == id);

    if (plateNumber != null && plateNumber.isNotEmpty) {
      vehiclesData[index].plateNumber = plateNumber;
      vehiclesData[index].state = state;
    }

    if (vehicleImage != null && vehicleImage.isNotEmpty) {
      vehiclesData[index].vehicleImage = vehicleImage;
    }

    if (vehicleCroppedImage != null && vehicleCroppedImage.isNotEmpty) {
      vehiclesData[index].croppedImage = vehicleCroppedImage;
    }
  }

  void logout() {
    isLoading.value = true;
    errorMessage.value = ''; // Reset error message
    try {
      parkingConfigRepository.logoutParkingConfigs();
      _authRepository.logoutUser();
      _scanObjectRepository.logoutScanObject();
      Get.delete<FacilityController>();
      Get.offNamed(LoginScreen.id);
    } catch (error) {
      print('Error loading users: $error');
      errorMessage.value = error.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadFacilities(bool isRefresh) async {
    isLoading.value = true;
    errorMessage.value = ''; // Reset error message
    try {
      final loadedFacilities =
          await parkingConfigRepository.downloadParkingConfig(isRefresh);
      if (loadedFacilities != null && loadedFacilities.isNotEmpty) {
        facilities.assignAll(getSortedFacilities(loadedFacilities));
      }
    } catch (e) {
      if (e.toString().contains("logout")) {
        logout();
      } else {
        errorMessage.value = e.toString();
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateFacility(String id, VoidCallback onUpdate) async {
    bool isOnline = await checkNetworkStatus();
    if (!isOnline) {
      onUpdate();
      return;
    }
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final loadedFacilities =
          await parkingConfigRepository.fetchParkingConfigModel(id);
      bool isDeleted = false;
      if (loadedFacilities != null && loadedFacilities.isNotEmpty) {
        isDeleted = facilities.value.length != loadedFacilities.length;
        facilities.clear();
        facilities.assignAll(getSortedFacilities(loadedFacilities));
        if (!isDeleted) {
          onUpdate();
        }
      }
    } catch (e) {
      if (e.toString().contains("logout")) {
        logout();
      } else {
        errorMessage.value = e.toString();
      }
    } finally {
      isLoading.value = false;
    }
  }

  void selectFacility(String facilityId) {
    try {
      clearOldData();
      selectedFacilityId.value = facilityId;
      selectedFacility.value = facilities
          .firstWhere((facility) => facility.facility_id == facilityId);

      rows.assignAll(selectedFacility.value!.rows);
    } catch (e) {
      print("Error: Facility with ID $facilityId not found.");
    }
  }

  void createVehicleData({
    required String sideId,
    required id,
    String? plateNumber,
    String? vehicleImage,
    String? plateImage,
    String? state,
    LicensePlateCoordinates? licensePlateCoordinates,
    String? sideName,
    String? timeStamp,
  }) {
    // Add the new vehicle data to the list
    vehiclesData.add(
      VehicleData(
        sideId: sideId,
        id: id,
        vehicleImage: vehicleImage,
        croppedImage: plateImage,
        plateNumber: plateNumber,
        state: state,
        licensePlateCoordinates: licensePlateCoordinates,
        sideName: sideName,
        timeStamp: timeStamp,
      ),
    );
    plateNumber = '';
    controllerLPN.text = '';
  }

  // Method to add scan data with accumulated vehicle data
  void addScanData(VoidCallback onTap) async {
    if (vehiclesData.isNotEmpty) {
      ScanObject scanObject = ScanObject(
        id: const Uuid().v4(),
        scanGuid: scanId,
        startTimestamp: startTimeStamp,
        endTimestamp: DateTime.now().toUtc().toIso8601String(),
        facilityId: selectedFacility.value?.facility_id!,
        levelId: getCurrentRow()?.level_id,
        areaId: getCurrentRow()?.area_id,
        rowId: getCurrentRow()?.row_id,
        scanFinished: true,
        vehiclesData: vehiclesData,
        facilityName: selectedFacility.value?.facility_name!,
        rowName: getCurrentRow()?.row_name,
        levelName: getLevelName(),
        areaName: areaName,
      );

      // Add fields side_name, facility_name, row_name, level_name, area_name, plate_state and timestamp to

      // Check network status
      bool isOnline = await checkNetworkStatus();

      if (isOnline) {
        await _saveScanDataToServer(scanObject, onTap);
      } else {
        // Save locally
        _saveScanDataToDatabase(scanObject, onTap);
      }
    } else {
      onTap();
    }
  }

  Future<void> syncOfflineData() async {
    if (isSyncing.value) return;

    isLoading.value = true;

    try {
      bool online = await checkNetworkStatus();
      if (!online) return;

      int now = DateTime.now().millisecondsSinceEpoch;
      if (now - lastSyncTime.value < syncCooldown.inMilliseconds) {
        return;
      }

      final dao = appDatabase.scanObjectDao;
      final offlineScanObjects = await dao.getAllScanObjects();

      if (offlineScanObjects.isEmpty) {
        return;
      }

      isSyncing.value = true;
      lastSyncTime.value = now;

      print('Syncing offline data...');
      syncProgress.value = 0;

      Get.dialog(
        SyncProgressDialog(totalItems: offlineScanObjects.length),
        barrierDismissible: false,
      );

      int completed = 0;

      for (var scanObject in offlineScanObjects) {
        try {
          final apiService = ApiService();
          final scanData = await getScanData(scanObject);
          final response = await apiService.saveScanData(scanData);

          if (response.statusCode == 200 || response.statusCode == 201) {
            await dao.deleteScanObject(scanObject);
            print('Offline data synced: ${scanObject.scanGuid}');
          } else {
            print(
                'Failed to sync: ${scanObject.scanGuid}. Status: ${response.statusCode}');
            if (response.statusCode == 401) {
              logout();
              break;
            }
          }
        } catch (e) {
          print('Error syncing scan: ${scanObject.scanGuid}, Error: $e');
        }

        completed++;
        syncProgress.value =
            ((completed / offlineScanObjects.length) * 100).toInt();
      }

      syncProgress.value = 100;
      await Future.delayed(const Duration(milliseconds: 500));
      Get.back(); // Close the progress dialog
      print('All offline data synced.');
    } catch (e) {
      print('Sync error: $e');
      errorMessage.value = e.toString();
    } finally {
      isSyncing.value = false;
      isLoading.value = false;
    }
  }

  // Method to check network status
  Future<bool> checkNetworkStatus() async {
    var connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult != ConnectivityResult.none;
  }

  // Method to save data to the server
  Future<void> _saveScanDataToServer(ScanObject scanObject, VoidCallback onTap) async {
    isLoading.value = true;

    final apiService = ApiService();
    try {
      var scanData = await getScanData(scanObject);
      final response = await apiService.saveScanData(scanData);

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('Data successfully saved to the server.');
        clearVehicleData();
        onTap();
      } else {
        print('Server save failed with status code ${response.statusCode}.');
        if (response.statusCode == 401) {
          logout();
        }
      }
    } catch (e) {
      print('Error saving to server: $e');

      // _saveScanDataToDatabase(scanObject); // Fallback to saving locally
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _saveScanDataToDatabase(ScanObject scanData, VoidCallback onTap) async {
    isLoading.value = true;
    try {
      final db = await appDatabase; // Get the database instance
      await db.scanObjectDao.insertScanObject(scanData);
      print('Data Saved${scanData}');
      clearVehicleData();
      onTap();
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  clearVehicleData() {
    vehiclesData.clear();
  }

  getLevelsName(index) {
    final levelNames =
        facilities[index].levels.map((level) => level.level_name).toList();
    return levelNames;
  }

  String getAreasName(int index) {
    if (facilities[index].areas == null || facilities[index].areas.isEmpty) {
      return ""; // Return empty if there are no areas
    }

    return facilities[index].areas.map((area) => area.area_name).join(", ");
  }

  clearOldData() {
    selectedFacilityId.value = '';
    rows.value = [];
    rowA = [];
    rowB = [];
    currentRowIndex = 0;
    // currentLevel.value = 0;
    sideId = '';
  }

  // List<RowData> getFilteredRows() {
  //   if (selectedFacility.value == null) return [];
  //   return rows
  //       .where((row) =>
  //           row.level_id ==
  //           selectedFacility.value?.levels[currentLevel.value].level_id)
  //       .toList()
  //     ..sort((a, b) {
  //       if (a.start == true && b.start != true) {
  //         return -1;
  //       } else if (a.start != true && b.start == true) {
  //         return 1;
  //       } else {
  //         return 0;
  //       }
  //     });
  // }

  List<RowData> getFilteredRows() {
    if (selectedFacility.value == null) return [];

    final levelId = selectedFacility.value?.levels[currentLevel.value].level_id;
    final allRows = rows.where((r) => r.level_id == levelId).toList();

    final Map<String?, RowData> rowMap = {
      for (var row in allRows) row.row_id: row,
    };

    // Find start row
    final startRow = allRows.firstWhere((row) => row.start == true, orElse: () => RowData());

    if (startRow.row_id == null) return allRows; // fallback: no start

    List<RowData> orderedRows = [];
    RowData? current = startRow;

    // Traverse next_row_id chain
    while (current != null && current.row_id != null) {
      orderedRows.add(current);
      final nextId = current.next_row_id;
      current = rowMap[nextId];
    }

    return orderedRows;
  }

  RowData? getCurrentRow() {
    return getFilteredRows()[currentRowIndex];
  }

  bool hasNextRow() {
    return currentRowIndex < getFilteredRows().length - 1;
  }

  bool hasPreviousRow() {
    return currentRowIndex > 0;
  }

  void moveToPreviousRow() {
    if (currentRowIndex > 0) {
      currentRowIndex--; // Move to the previous row
      rowA.clear(); // Clear rowA when moving to the previous row
      rowB.clear();
    } else {
      print("No previous row available.");
    }
  }

  // bool hasNextLevel() {
  //   return currentLevel < selectedFacility.value!.levels.length - 1;
  // }

  nextRow() {
    return hasNextRow() ? getFilteredRows()[currentRowIndex + 1] : null;
  }

  // previousRow() {
  //   return hasPreviousRow() ? getFilteredRows()[currentRowIndex - 1] : null;
  // }
  previousRow() {
    if (hasPreviousRow()) {
      return getFilteredRows()[currentRowIndex - 1];
    } else {
      print("No previous row available.");
      return null;
      print("No previous row available.");
    }
  }

  getLevelName() {
    return selectedFacility.value!.levels[currentLevel.value].level_name;
  }

  void moveToNextRow() {
    currentRowIndex++; // Move to the next row
    rowA.clear(); // Clear rowA when moving to the next level
    rowB.clear();
  }

  Future<Map<String, dynamic>> getScanData(ScanObject scanObject) async {
    // Create the vehicles data list asynchronously
    List<Map<String, dynamic>> vehiclesData = [];
    for (var vehicle in scanObject.vehiclesData) {
      String? base64Image, croppedBase64Image;

      if (vehicle.vehicleImage != null && vehicle.vehicleImage!.isNotEmpty) {
        base64Image = await getBase64Image(vehicle.vehicleImage);
      }

      if (vehicle.croppedImage != null && vehicle.croppedImage!.isNotEmpty) {
        croppedBase64Image = await getBase64Image(vehicle.croppedImage);
      }

      vehiclesData.add({
        'guid':vehicle.id,
        'side_id': vehicle.sideId,
        'side_name': vehicle.sideName,
        'timestamp': vehicle.timeStamp,
        'plate_number':
            vehicle.plateNumber!.isNotEmpty ? vehicle.plateNumber : "",
        'plate_state': vehicle.state!.isNotEmpty ? vehicle.state : "",
        'vehicle_image': base64Image,
        'cropped_image': croppedBase64Image,
        'license_plate_coordinates': vehicle.licensePlateCoordinates != null
            ? {
                'width': vehicle.licensePlateCoordinates!.width,
                'height': vehicle.licensePlateCoordinates!.height,
                'x': vehicle.licensePlateCoordinates!.x,
                'y': vehicle.licensePlateCoordinates!.y,
              }
            : null,
      });
    }

    return {
      'scan_guid': scanObject.scanGuid,
      'start_timestamp': scanObject.startTimestamp,
      'end_timestamp': scanObject.endTimestamp,
      'facility_id': scanObject.facilityId,
      'level_id': scanObject.levelId,
      'area_id': scanObject.areaId,
      'row_id': scanObject.rowId,
      'scan_finished': scanObject.scanFinished,
      'vehicles_data': vehiclesData,
      'facility_name': scanObject.facilityName,
      'row_name': scanObject.rowName,
      'level_name': scanObject.levelName,
      'area_name': scanObject.areaName,
    };
  }

  // Add fields side_name, facility_name, row_name, level_name, area_name, plate_state and timestamp to

  Future<String> getBase64Image(String? image) async {
    var bytes = await File(image!).readAsBytes();
    return base64Encode(bytes); // Assign the encoded string to the variable
  }

  Iterable<ParkingConfigModel> getSortedFacilities(
      List<ParkingConfigModel> loadedFacilities) {
    return loadedFacilities
      ..sort(
          (a, b) => (a.facility_name ?? '').compareTo(b.facility_name ?? ''));
  }
}