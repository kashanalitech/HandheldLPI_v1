import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../../data/models/parking_config_model.dart';
import '../../../data/repositories/parking_repository.dart';
import '../../data/database/app_database.dart';
import '../../data/models/scan_object.dart';
import '../../data/networking/api_service.dart';
import '../../data/repositories/ScanObjectRepository.dart';
import '../../data/repositories/auth_repository.dart';
import '../screens/login_screen.dart';
import '../dialogs/SyncProgressDialog.dart';
import 'package:path/path.dart' as path; // Import for checking file extension
import '../../core/config/api_config.dart';
import '../../data/database/shared_preference/UserPreference.dart';
import '../../data/database/shared_preference/scan_local_storage.dart';

class FacilityController extends GetxController {
  final ParkingRepository parkingConfigRepository;
  final AuthRepository _authRepository;
  final ScanObjectRepository _scanObjectRepository;
  final ApiService apiService;

  FacilityController(
    this.parkingConfigRepository,
    this._authRepository,
    this._scanObjectRepository, {
    ApiService? apiService,
  }) : apiService = apiService ?? ApiService();

  String? _lastUploadedKey;
  int _lastUploadedTime = 0;
  int _onlinePostCounter = 0;

  var scanId = "-1";
  var startTimeStamp = "";

  var facilities = <ParkingConfigModel>[].obs;
  var isLoading = false.obs;
  var errorMessage = ''.obs;
  final appDatabase = Get.find<AppDatabase>();

  var vehiclesData = <VehicleData>[].obs;
  RxList<VehicleData> get scannedPlates => vehiclesData;

  /// In-memory cache for lot scans, keyed by lot_id or facility_id.
  /// Used for instant (0ms delay) rendering when opening a lot.
  final Map<String, List<VehicleData>> _lotVehiclesMemoryCache = {};

  /// Observable indicating if silent background sync is currently active for a lot
  final isSyncingLot = false.obs;

  // Lot-based selection
  final selectedFacilityId = ''.obs;
  final selectedFacility = Rxn<ParkingConfigModel>();
  final lots = <ParkingLot>[].obs;
  final selectedLot = Rxn<ParkingLot>();

  List<ParkingLot> get allLots {
    final List<ParkingLot> result = [];
    for (var f in facilities) {
      if (f.lots.isNotEmpty) {
        result.addAll(f.lots);
      } else if (f.facility_id != null && f.facility_id!.isNotEmpty) {
        result.add(
          ParkingLot(
            lot_id: f.facility_id,
            lot_name: f.facility_name ?? 'Lot',
          ),
        );
      }
    }
    return result;
  }

  TextEditingController controllerLPN = TextEditingController(text: "");

  List<String> states = [
    "US-AL", "US-AK", "US-AZ", "US-AR", "US-CA", "US-CO", "US-CT", "US-DE",
    "US-DC", "US-FL", "US-GA", "US-HI", "US-ID", "US-IL", "US-IN", "US-IA",
    "US-KS", "US-KY", "US-LA", "US-ME", "US-MD", "US-MA", "US-MI", "US-MN",
    "US-MS", "US-MO", "US-MT", "US-NE", "US-NV", "US-NH", "US-NJ", "US-NM",
    "US-NY", "US-NC", "US-ND", "US-OH", "US-OK", "US-OR", "US-PA", "US-RI",
    "US-SC", "US-SD", "US-TN", "US-TX", "US-UT", "US-VT", "US-VA", "US-WA",
    "US-WV", "US-WI", "US-WY"
  ];

  String? selectedState;
  List<String> lastThreeSelectedStates = [];

  RxInt syncProgress = 0.obs;
  final currentPosition = Rxn<Position>();

  // Syncing control
  var isSyncing = false.obs;
  var lastSyncTime = 0.obs;
  final Duration syncCooldown = const Duration(minutes: 2);

  // Edit scan session state
  final editingVehicleGuid = RxnString(null);
  bool get isEditMode => editingVehicleGuid.value != null;

  StreamSubscription<ConnectivityResult>? connectivitySubscription;
  RxBool isOnline = true.obs;

  Timer? _connectivityTimer;

  @override
  Future<void> onInit() async {
    super.onInit();
    await loadFacilities(false);
    await _loadSavedStates();
    unawaited(_warmLotPlatesMemoryCache());

    connectivitySubscription =
        Connectivity().onConnectivityChanged.listen(checkConnectivity);
    checkInternetConnectivity();
    startConnectivityCheck();
  }

  @override
  void onClose() {
    connectivitySubscription?.cancel();
    _connectivityTimer?.cancel();
    super.onClose();
  }

  @override
  void dispose() {
    connectivitySubscription?.cancel();
    _connectivityTimer?.cancel();
    super.dispose();
  }

  void startConnectivityCheck() {
    _connectivityTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      checkInternetConnectivity();
    });
  }

  Future<void> checkInternetConnectivity() async {
    var connectivityResult = await (Connectivity().checkConnectivity());
    checkConnectivity(connectivityResult);
  }

  void checkConnectivity(ConnectivityResult result) {
    isOnline.value = result != ConnectivityResult.none;
    if (isOnline.value) {
      syncOfflineData();
    }
  }

  bool isImageFile(String? filePath) {
    if (filePath == null) return false;
    final List<String> validExtensions = [
      '.jpg', '.jpeg', '.png', '.gif', '.bmp'
    ];
    return validExtensions.contains(path.extension(filePath).toLowerCase());
  }

  Future<void> _loadSavedStates() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? savedStatesJson = prefs.getString('lastThreeStates');

    if (savedStatesJson != null) {
      lastThreeSelectedStates = List<String>.from(jsonDecode(savedStatesJson));
      if (lastThreeSelectedStates.isNotEmpty) {
        selectedState = lastThreeSelectedStates.first;
      }
    }
  }

  Future<void> saveStates() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString('lastThreeStates', jsonEncode(lastThreeSelectedStates));
  }

  void saveUpdatedVehicleData(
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
    _syncMemoryCacheForCurrentLot();
  }

  void createVehicleData({
    required String plateImage,
    required String plateNumber,
    required String vehicleImage,
    required String? state,
    required LicensePlateCoordinates? licensePlateCoordinates,
    required String timeStamp,
    required String id,
  }) {
    vehiclesData.add(VehicleData(
      id: id,
      vehicleImage: vehicleImage,
      croppedImage: plateImage,
      plateNumber: plateNumber,
      state: state,
      timeStamp: timeStamp,
      licensePlateCoordinates: licensePlateCoordinates,
      latitude: currentPosition.value?.latitude,
      longitude: currentPosition.value?.longitude,
    ));
    _syncMemoryCacheForCurrentLot();
  }

  Future<void> updateVehicleRecord({
    required VehicleData existingRecord,
    required String newPlateNumber,
    required String newState,
  }) async {
    final oldPlate = existingRecord.plateNumber ?? '';
    debugPrint('--- VEHICLE UPDATED: $oldPlate -> $newPlateNumber, State: $newState ---');
    print('--- VEHICLE UPDATED: $oldPlate -> $newPlateNumber, State: $newState ---');

    if (existingRecord.id == null || existingRecord.id!.isEmpty) {
      existingRecord.id = const Uuid().v4();
    }

    // 1. Update existing record fields
    existingRecord.plateNumber = newPlateNumber;
    existingRecord.state = newState;

    // 2. Trigger reactive update in RxList (modifies existing item in place, never duplicates)
    final index = vehiclesData.indexWhere((v) =>
        (v.id != null && v.id == existingRecord.id) ||
        (v.timeStamp != null && v.timeStamp == existingRecord.timeStamp) ||
        identical(v, existingRecord));
    if (index != -1) {
      vehiclesData[index] = existingRecord;
    }
    vehiclesData.refresh();
    _syncMemoryCacheForCurrentLot();

    // 3. Persist update in SQLite database
    try {
      final allScans = await appDatabase.scanObjectDao.getAllScanObjects();
      for (final scan in allScans) {
        bool updated = false;
        for (final v in scan.vehiclesData) {
          if ((v.id != null && existingRecord.id != null && v.id == existingRecord.id) ||
              (v.timeStamp != null && v.timeStamp == existingRecord.timeStamp)) {
            v.plateNumber = newPlateNumber;
            v.state = newState;
            updated = true;
          }
        }
        if (updated) {
          await appDatabase.scanObjectDao.updateScanObject(scan);
          debugPrint('Updated vehicle record in database: $newPlateNumber');
          break;
        }
      }
    } catch (e) {
      debugPrint('Error updating vehicle in database: $e');
    }
  }

  Future<void> updateScannedVehicleLocally({
    required String guid,
    required String plateNumber,
    required String state,
    required String? vehicleImage,
    String? croppedImage,
    required double? latitude,
    required double? longitude,
  }) async {
    print('--- VEHICLE RECORD UPDATED: $plateNumber ---');
    debugPrint('--- VEHICLE RECORD UPDATED: $plateNumber ---');

    final index = vehiclesData.indexWhere((v) => v.id == guid);
    if (index == -1) {
      debugPrint('updateScannedVehicleLocally: vehicle with guid $guid not found');
      return;
    }

    final existing = vehiclesData[index];
    final updatedVehicle = VehicleData(
      id: existing.id ?? const Uuid().v4(),
      vehicleImage: (vehicleImage != null && vehicleImage.isNotEmpty)
          ? vehicleImage
          : existing.vehicleImage,
      croppedImage: (croppedImage != null && croppedImage.isNotEmpty)
          ? croppedImage
          : (vehicleImage ?? existing.croppedImage),
      plateNumber: plateNumber,
      state: state,
      timeStamp: existing.timeStamp ?? DateTime.now().toIso8601String(),
      latitude: latitude ?? existing.latitude,
      longitude: longitude ?? existing.longitude,
      licensePlateCoordinates: existing.licensePlateCoordinates,
    );

    // Replace existing item in scannedList (vehiclesData)
    vehiclesData[index] = updatedVehicle;
    vehiclesData.refresh();
    _syncMemoryCacheForCurrentLot();

    // Persist to local SQLite database
    try {
      final allScans = await appDatabase.scanObjectDao.getAllScanObjects();
      for (final scan in allScans) {
        bool updated = false;
        for (int i = 0; i < scan.vehiclesData.length; i++) {
          final v = scan.vehiclesData[i];
          if ((v.id != null && existing.id != null && v.id == existing.id) ||
              (v.timeStamp != null && v.timeStamp == existing.timeStamp)) {
            scan.vehiclesData[i] = updatedVehicle;
            updated = true;
            break;
          }
        }
        if (updated) {
          await appDatabase.scanObjectDao.updateScanObject(scan);
          debugPrint('Updated vehicle record in database: $plateNumber');
          break;
        }
      }
    } catch (e) {
      debugPrint('Error updating vehicle in database: $e');
    }

    // Persist to local storage associated with facilityId and user
    try {
      final effectiveLotId = (selectedLot.value?.lot_id != null &&
              selectedLot.value!.lot_id!.isNotEmpty)
          ? selectedLot.value!.lot_id!
          : selectedFacilityId.value;
      final currentUser =
          await UserPreference.getString(UserPreference.keyUsername) ?? '';
      if (effectiveLotId.isNotEmpty) {
        await ScanLocalStorage.saveVehicle(
          facilityId: effectiveLotId,
          user: currentUser,
          vehicle: updatedVehicle,
        );
      }
    } catch (e) {
      debugPrint('Error updating vehicle in local storage: $e');
    }
  }


  Future<void> deleteVehicleRecord(VehicleData vehicle) async {
    final plate = vehicle.plateNumber ?? 'UNKNOWN';

    // Log to console as specified
    debugPrint('--- VEHICLE DELETED: ${vehicle.plateNumber} ---');
    print('--- VEHICLE DELETED: ${vehicle.plateNumber} ---');

    // 1. Remove from controller state
    vehiclesData.removeWhere((v) =>
        (v.id != null && v.id == vehicle.id) || identical(v, vehicle));
    vehiclesData.refresh();
    _syncMemoryCacheForCurrentLot();

    // 2. Persist deletion in SQLite database
    try {
      final allScans = await appDatabase.scanObjectDao.getAllScanObjects();
      for (final scan in allScans) {
        final originalCount = scan.vehiclesData.length;
        scan.vehiclesData.removeWhere((v) =>
            (v.id != null && vehicle.id != null && v.id == vehicle.id) ||
            (v.plateNumber == vehicle.plateNumber && v.timeStamp == vehicle.timeStamp));

        if (scan.vehiclesData.length < originalCount) {
          if (scan.vehiclesData.isEmpty) {
            await appDatabase.scanObjectDao.deleteScanObject(scan);
          } else {
            await appDatabase.scanObjectDao.updateScanObject(scan);
          }
          debugPrint('Deleted vehicle record from database: $plate');
          break;
        }
      }
    } catch (e) {
      debugPrint('Error deleting vehicle from database: $e');
    }

    // 3. Remove from local persistent storage
    try {
      final effectiveLotId = (selectedLot.value?.lot_id != null &&
              selectedLot.value!.lot_id!.isNotEmpty)
          ? selectedLot.value!.lot_id!
          : selectedFacilityId.value;
      final currentUser =
          await UserPreference.getString(UserPreference.keyUsername) ?? '';
      if (effectiveLotId.isNotEmpty) {
        await ScanLocalStorage.deleteVehicle(
          facilityId: effectiveLotId,
          user: currentUser,
          vehicle: vehicle,
        );
      }
    } catch (e) {
      debugPrint('Error deleting vehicle from local storage: $e');
    }
  }

  Future<void> deletePlateLocally(String vehicleGuid) async {
    // TODO: Call Delete API once client provides endpoint
    debugPrint('--- VEHICLE DELETED LOCALLY: GUID $vehicleGuid ---');

    final index = vehiclesData.indexWhere((v) => v.id != null && v.id == vehicleGuid);
    if (index == -1) return;

    final vehicle = vehiclesData[index];
    vehiclesData.removeAt(index);
    vehiclesData.refresh();
    _syncMemoryCacheForCurrentLot();

    try {
      final allScans = await appDatabase.scanObjectDao.getAllScanObjects();
      for (final scan in allScans) {
        final originalCount = scan.vehiclesData.length;
        scan.vehiclesData.removeWhere((v) => v.id != null && v.id == vehicleGuid);

        if (scan.vehiclesData.length < originalCount) {
          if (scan.vehiclesData.isEmpty) {
            await appDatabase.scanObjectDao.deleteScanObject(scan);
          } else {
            await appDatabase.scanObjectDao.updateScanObject(scan);
          }
          debugPrint('Deleted vehicle record from database: GUID $vehicleGuid');
          break;
        }
      }
    } catch (e) {
      debugPrint('Error deleting vehicle from database: $e');
    }

    try {
      final effectiveLotId = (selectedLot.value?.lot_id != null && selectedLot.value!.lot_id!.isNotEmpty)
          ? selectedLot.value!.lot_id!
          : selectedFacilityId.value;
      final currentUser = await UserPreference.getString(UserPreference.keyUsername) ?? '';
      if (effectiveLotId.isNotEmpty) {
        await ScanLocalStorage.deleteVehicle(
          facilityId: effectiveLotId,
          user: currentUser,
          vehicle: vehicle,
        );
      }
    } catch (e) {
      debugPrint('Error deleting vehicle from local storage: $e');
    }
  }

  Future<void> editPlateLocally({
    required String vehicleGuid,
    required String updatedPlate,
    required String updatedState,
  }) async {
    // TODO: Call Edit API when provided by client
    debugPrint('--- VEHICLE EDITED LOCALLY: GUID $vehicleGuid -> $updatedPlate, $updatedState ---');

    final index = vehiclesData.indexWhere((v) => v.id != null && v.id == vehicleGuid);
    if (index == -1) return;

    vehiclesData[index].plateNumber = updatedPlate;
    vehiclesData[index].state = updatedState;
    vehiclesData.refresh();
    _syncMemoryCacheForCurrentLot();

    try {
      final allScans = await appDatabase.scanObjectDao.getAllScanObjects();
      for (final scan in allScans) {
        bool updated = false;
        for (final v in scan.vehiclesData) {
          if (v.id != null && v.id == vehicleGuid) {
            v.plateNumber = updatedPlate;
            v.state = updatedState;
            updated = true;
          }
        }
        if (updated) {
          await appDatabase.scanObjectDao.updateScanObject(scan);
          debugPrint('Updated vehicle record in database: GUID $vehicleGuid');
          break;
        }
      }
    } catch (e) {
      debugPrint('Error updating vehicle in database: $e');
    }

    try {
      final effectiveLotId = (selectedLot.value?.lot_id != null && selectedLot.value!.lot_id!.isNotEmpty)
          ? selectedLot.value!.lot_id!
          : selectedFacilityId.value;
      final currentUser = await UserPreference.getString(UserPreference.keyUsername) ?? '';
      if (effectiveLotId.isNotEmpty) {
        await ScanLocalStorage.saveVehicle(
          facilityId: effectiveLotId,
          user: currentUser,
          vehicle: vehiclesData[index],
        );
      }
    } catch (e) {
      debugPrint('Error updating vehicle in local storage: $e');
    }
  }

  void logout() {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      parkingConfigRepository.logoutParkingConfigs();
      _authRepository.logoutUser();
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
    errorMessage.value = '';
    try {
      final loadedFacilities =
          await parkingConfigRepository.downloadParkingConfig(isRefresh);
      if (loadedFacilities.isNotEmpty) {
        facilities.assignAll(getSortedFacilities(loadedFacilities));
        lots.assignAll(allLots);
        debugPrint('--- REAL FACILITIES & LOTS LOADED: ${lots.length} lots ---');
      } else {
        facilities.clear();
        lots.clear();
        debugPrint('--- REAL FACILITIES & LOTS LOADED: 0 lots ---');
      }
    } catch (e) {
      debugPrint('❌ Error loading facilities from API: $e');
      final errorMsg = e.toString().replaceFirst('Exception: ', '');
      if (facilities.isEmpty && lots.isEmpty) {
        errorMessage.value = errorMsg;
      } else {
        Get.snackbar(
          'Sync Notice',
          'Could not refresh lots from server: $errorMsg',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.black87,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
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
      if (loadedFacilities.isNotEmpty) {
        isDeleted = facilities.length != loadedFacilities.length;
        facilities.clear();
        facilities.assignAll(getSortedFacilities(loadedFacilities));
        if (!isDeleted) {
          onUpdate();
        }
      } else {
        onUpdate();
      }
    } catch (e) {
      // Proceed with local facility data without kicking user to login
      onUpdate();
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

      if (selectedFacility.value!.lots.isNotEmpty) {
        lots.assignAll(selectedFacility.value!.lots);
      } else {
        lots.assignAll([
          ParkingLot(
            lot_id: selectedFacility.value!.facility_id,
            lot_name: selectedFacility.value!.facility_name ?? 'Lot',
          ),
        ]);
      }
    } catch (e) {
      debugPrint("Error: Facility with ID $facilityId not found.");
    }
  }

  /// Syncs current vehiclesData into in-memory cache for fast instant reopening
  void _syncMemoryCacheForCurrentLot() {
    final activeId = (selectedLot.value?.lot_id != null &&
            selectedLot.value!.lot_id!.isNotEmpty)
        ? selectedLot.value!.lot_id!
        : selectedFacilityId.value;
    if (activeId.isNotEmpty) {
      _lotVehiclesMemoryCache[activeId] = List<VehicleData>.from(vehiclesData);
    }
  }

  /// Merges two vehicle data lists, deduplicating by ID or plate+timestamp,
  /// preserving local image crops if available, and sorting newest first.
  List<VehicleData> _mergeAndSortVehicles(
    List<VehicleData> primary,
    List<VehicleData> secondary,
  ) {
    final Map<String, VehicleData> mergedMap = {};
    for (final v in primary) {
      final key = (v.id != null && v.id!.isNotEmpty)
          ? v.id!
          : '${v.plateNumber}_${v.timeStamp}';
      mergedMap[key] = v;
    }
    for (final v in secondary) {
      final key = (v.id != null && v.id!.isNotEmpty)
          ? v.id!
          : '${v.plateNumber}_${v.timeStamp}';
      if (!mergedMap.containsKey(key)) {
        mergedMap[key] = v;
      } else {
        final existing = mergedMap[key]!;
        if ((existing.croppedImage == null ||
                existing.croppedImage!.isEmpty) &&
            (v.croppedImage != null && v.croppedImage!.isNotEmpty)) {
          existing.croppedImage = v.croppedImage;
        }
        if ((existing.vehicleImage == null ||
                existing.vehicleImage!.isEmpty) &&
            (v.vehicleImage != null && v.vehicleImage!.isNotEmpty)) {
          existing.vehicleImage = v.vehicleImage;
        }
      }
    }

    final mergedList = mergedMap.values.toList();
    mergedList.sort((a, b) {
      final timeA = a.timeStamp ?? '';
      final timeB = b.timeStamp ?? '';
      return timeB.compareTo(timeA);
    });
    return mergedList;
  }

  /// Pre-warms in-memory cache for all lots from local database on app start
  Future<void> _warmLotPlatesMemoryCache() async {
    try {
      final allScanObjects =
          await appDatabase.scanObjectDao.getAllScanObjects();
      for (final scan in allScanObjects) {
        final lotId = scan.lotId;
        final facilityId = scan.facilityId;
        final lotKey = (lotId != null && lotId.isNotEmpty)
            ? lotId
            : ((facilityId != null && facilityId.isNotEmpty) ? facilityId : null);
        if (lotKey != null && lotKey.isNotEmpty) {
          final existing = _lotVehiclesMemoryCache[lotKey] ?? [];
          _lotVehiclesMemoryCache[lotKey] =
              _mergeAndSortVehicles(existing, scan.vehiclesData);
        }
      }
    } catch (e) {
      debugPrint('[FacilityController] Error warming lot plates cache: $e');
    }
  }

  /// Fast cache-first loader that retrieves local SQLite and persistent storage scans
  /// without hitting any network or waiting on API endpoints.
  Future<List<VehicleData>> loadLocalPlatesForLot(String lotId) async {
    if (lotId.isEmpty) return [];
    try {
      final currentUser =
          await UserPreference.getString(UserPreference.keyUsername) ?? '';

      // 1. Retrieve scans from Floor SQLite database
      final allScanObjects =
          await appDatabase.scanObjectDao.getAllScanObjects();
      final lotScans = allScanObjects
          .where((s) => s.lotId == lotId || s.facilityId == lotId)
          .toList();
      final List<VehicleData> localScans = [];
      for (var scan in lotScans) {
        localScans.addAll(scan.vehiclesData);
      }

      // 2. Retrieve scans from local persistent storage (shared preferences)
      final localStorageScans = await ScanLocalStorage.getVehicles(
        facilityId: lotId,
        user: currentUser,
      );

      final merged = _mergeAndSortVehicles(localStorageScans, localScans);
      if (merged.isNotEmpty) {
        _lotVehiclesMemoryCache[lotId] = merged;
        final currentActiveLotId =
            (selectedLot.value?.lot_id != null &&
                    selectedLot.value!.lot_id!.isNotEmpty)
                ? selectedLot.value!.lot_id!
                : selectedFacilityId.value;
        if (currentActiveLotId == lotId) {
          // ACTIVE SESSION ONLY: Do not populate the UI list with old plates from SQLite.
          // vehiclesData.assignAll(merged);
          // isLoading.value = false;
        }
      }
      return merged;
    } catch (e) {
      debugPrint('Error loading local plates for lot $lotId: $e');
      return [];
    }
  }

  /// Sets the selected lot and corresponding facility synchronously,
  /// immediately populates cached vehicle data from in-memory/local cache (0ms delay),
  /// and initiates background loading only if no cache exists.
  void selectLotSync(ParkingLot lot) {
    selectedLot.value = lot;
    String matchedFacilityId = '';
    // Find and set the corresponding facility
    for (var facility in facilities) {
      if (facility.facility_id == lot.lot_id ||
          facility.lots.any((l) => l.lot_id == lot.lot_id)) {
        matchedFacilityId = facility.facility_id ?? '';
        selectedFacility.value = facility;
        break;
      }
    }
    selectedFacilityId.value = matchedFacilityId.isNotEmpty
        ? matchedFacilityId
        : (lot.lot_id ?? '');

    final targetId = (lot.lot_id != null && lot.lot_id!.isNotEmpty)
        ? lot.lot_id!
        : selectedFacilityId.value;

    final cached = _lotVehiclesMemoryCache[targetId];
    if (cached != null && cached.isNotEmpty) {
      vehiclesData.assignAll(cached);
      isLoading.value = false;
    } else {
      vehiclesData.clear();
      isLoading.value = true;
      unawaited(loadLocalPlatesForLot(targetId));
    }
    errorMessage.value = '';
  }

  /// Synchronously selects a lot by its ID (and optional facility ID).
  void selectLotByIdSync(String lotId, [String? facilityId]) {
    if (facilityId != null && facilityId.isNotEmpty) {
      selectedFacilityId.value = facilityId;
    }
    final matchedLot = lots.firstWhereOrNull((l) => l.lot_id == lotId) ??
        allLots.firstWhereOrNull((l) => l.lot_id == lotId);
    if (matchedLot != null) {
      selectLotSync(matchedLot);
    } else {
      selectedLot.value = ParkingLot(lot_id: lotId, lot_name: lotId);
      if (facilityId == null || facilityId.isEmpty) {
        selectedFacilityId.value = lotId;
      }
      final cached = _lotVehiclesMemoryCache[lotId];
      if (cached != null && cached.isNotEmpty) {
        vehiclesData.assignAll(cached);
        isLoading.value = false;
      } else {
        vehiclesData.clear();
        isLoading.value = true;
        unawaited(loadLocalPlatesForLot(lotId));
      }
      errorMessage.value = '';
    }
  }

  Future<void> selectLot(ParkingLot lot) async {
    selectLotSync(lot);
    final activeId = (lot.lot_id != null && lot.lot_id!.isNotEmpty)
        ? lot.lot_id!
        : selectedFacilityId.value;

    // Cache-first: if vehiclesData is still empty, load local cache first
    if (vehiclesData.isEmpty) {
      await loadLocalPlatesForLot(activeId);
    }
    await fetchScansForLot(activeId, lotName: lot.lot_name);
  }

  /// Fetches scans for a lot using cache-first approach.
  /// If cached data exists in memory or SQLite, it is rendered instantly (0ms delay)
  /// and network fetch executes silently in the background without full-screen skeletons.
  Future<void> fetchScansForLot(String facilityId, {bool isRefresh = false, String? lotName}) async {
    if (facilityId.isEmpty) return;

    // Yield event loop to prevent "setState() during build" when called from initState
    await Future.delayed(Duration.zero);

    // ACTIVE SESSION ONLY: Ensure we start completely empty, ignoring memory cache and SQLite.
    if (!isRefresh) {
      vehiclesData.clear();
      _lotVehiclesMemoryCache.remove(facilityId);
    }

    isLoading.value = false;
    errorMessage.value = '';

    // Remote Network Sync - silent background refresh unless manual pull-to-refresh
    if (isRefresh) {
      await _syncScansFromRemote(facilityId, lotName: lotName);
    } else {
      unawaited(_syncScansFromRemote(facilityId, lotName: lotName));
    }
  }

  /// Performs silent background synchronization with the remote API
  Future<void> _syncScansFromRemote(String facilityId, {String? lotName}) async {
    if (isSyncingLot.value) {
      debugPrint('⏩ [_syncScansFromRemote] Already syncing for lot $facilityId, skipping duplicate call.');
      return;
    }
    isSyncingLot.value = true;
    try {
      final currentUser =
          await UserPreference.getString(UserPreference.keyUsername) ?? '';
      final rawScans = await apiService.fetchScansForLot(facilityId, lotName: lotName);
      
      final List<VehicleData> remoteScans = rawScans
          .map((json) => VehicleData.fromApiJson(json))
          .where((v) => v.plateNumber != null && v.plateNumber!.isNotEmpty)
          .toList();

      if (rawScans.isEmpty) {
        debugPrint('--- FETCHED 0 PREVIOUS SCANS FOR LOT: $facilityId (Endpoint may be missing or returning HTML) ---');
      } else {
        debugPrint('--- FETCHED ${remoteScans.length} PREVIOUS SCANS FOR LOT: $facilityId ---');
      }

      // Also merge with locally persisted scans in SQLite for this lot so offline/cached scans are preserved
      final allScanObjects =
          await appDatabase.scanObjectDao.getAllScanObjects();
      final lotScans = allScanObjects
          .where((s) => s.lotId == facilityId || s.facilityId == facilityId)
          .toList();
      final List<VehicleData> localScans = [];
      for (var scan in lotScans) {
        localScans.addAll(scan.vehiclesData);
      }

      // Also retrieve from local persistent storage (associated with user & facilityId)
      final localStorageScans = await ScanLocalStorage.getVehicles(
        facilityId: facilityId,
        user: currentUser,
      );

      final currentCached = _lotVehiclesMemoryCache[facilityId] ?? [];
      final activeLotId = (selectedLot.value?.lot_id != null &&
              selectedLot.value!.lot_id!.isNotEmpty)
          ? selectedLot.value!.lot_id!
          : selectedFacilityId.value;
      final currentVehicles = (activeLotId.isEmpty || activeLotId == facilityId)
          ? vehiclesData.toList()
          : <VehicleData>[];

      final mergedList = _mergeAndSortVehicles(
        remoteScans,
        [...currentVehicles, ...currentCached, ...localScans, ...localStorageScans],
      );

      // Update in-memory cache
      _lotVehiclesMemoryCache[facilityId] = mergedList;

      // Update UI seamlessly if this lot is currently active
      if (activeLotId.isEmpty || activeLotId == facilityId) {
        // ACTIVE SESSION ONLY: Do not populate the UI list with old plates from API/SQLite.
        // vehiclesData.assignAll(mergedList);
      }
      debugPrint('--- LOADED ${mergedList.length} PLATES FOR LOT: $facilityId ---');
    } catch (e) {
      debugPrint('❌ [FacilityController] Background sync error for lot $facilityId: $e');
      if (vehiclesData.isEmpty) {
        // ACTIVE SESSION ONLY: Do not fallback to loading SQLite data into UI
        // await loadLocalPlatesForLot(facilityId);
      }
    } finally {
      isSyncingLot.value = false;
      isLoading.value = false;
    }
  }

  Future<void> loadVehiclesForLot(String? lotId) async {
    if (lotId == null || lotId.isEmpty) return;
    await loadLocalPlatesForLot(lotId);
  }


  /// Strictly enforces location permissions and GPS status.
  /// Returns true if everything is valid, otherwise shows a blocking dialog and returns false.
  Future<bool> enforceLocationGuard() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    LocationPermission permission = await Geolocator.checkPermission();

    if (!serviceEnabled || permission == LocationPermission.deniedForever || permission == LocationPermission.denied) {
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (!serviceEnabled || permission == LocationPermission.deniedForever) {
        // Prevent duplicate dialogs if already shown
        if (Get.isDialogOpen ?? false) return false;

        await Get.dialog(
          AlertDialog(
            backgroundColor: const Color(0xFF222222),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: const Text(
              "Location Service Required",
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            content: const Text(
              "Vehicle location tracking is mandatory. Please turn ON your device location settings to scan or enter plates.",
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Get.back(); // close dialog
                  Get.offAllNamed('FacilityScreen'); // home view
                },
                child: const Text("Cancel", style: TextStyle(color: Colors.white70)),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!serviceEnabled) {
                    await Geolocator.openLocationSettings();
                  } else {
                    await Geolocator.openAppSettings();
                  }
                  Get.back(); // close dialog so they can go to settings
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB), // blue
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text("Turn On Location"),
              ),
            ],
          ),
          barrierDismissible: false,
        );
        return false;
      }
    }
    return true;
  }

  /// Checks and requests location permissions, then fetches current GPS location.
  Future<Position?> fetchCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint('Location services are disabled.');
      return null;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        debugPrint('Location permissions are denied.');
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      debugPrint(
          'Location permissions are permanently denied, cannot request permissions.');
      return null;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 2),
        ),
      );
      currentPosition.value = position;
      debugPrint(
          'GPS Location: Lat: ${position.latitude}, Lng: ${position.longitude}');
      return position;
    } catch (e) {
      debugPrint('Fast GPS fetch error or timeout (trying last known): $e');
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          currentPosition.value = lastKnown;
          debugPrint(
              'GPS Fallback Last Known: Lat: ${lastKnown.latitude}, Lng: ${lastKnown.longitude}');
          return lastKnown;
        }
      } catch (_) {}
      return null;
    }
  }

  /// Uploads a single vehicle scan record directly to IZCloud backend
  Future<bool> uploadScanRecord({
    required String plateNumber,
    required String state,
    String? vehicleImage,
    String? croppedImage,
    required double? latitude,
    required double? longitude,
    String? timestamp,
    bool force = false,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final uploadKey = '$plateNumber-$state';
    if (!force && _lastUploadedKey == uploadKey && (now - _lastUploadedTime < 5000)) {
      debugPrint('ℹ️ [FacilityController] Scan $plateNumber already uploaded recently, skipping duplicate upload.');
      return true;
    }

    final effectiveLotId = (selectedLot.value?.lot_id != null &&
            selectedLot.value!.lot_id!.isNotEmpty)
        ? selectedLot.value!.lot_id!
        : (selectedFacilityId.value.isNotEmpty
            ? selectedFacilityId.value
            : 'default_lot');
    final effectiveFacilityId = selectedFacilityId.value.isNotEmpty
        ? selectedFacilityId.value
        : effectiveLotId;

    try {
      await apiService.uploadScanRecord(
        plateNumber: plateNumber,
        state: state,
        lotId: effectiveLotId,
        lotName: selectedLot.value?.lot_name,
        facilityId: effectiveFacilityId,
        latitude: latitude,
        longitude: longitude,
        timestamp: timestamp ?? DateTime.now().toUtc().toIso8601String(),
        imagePath: croppedImage ?? vehicleImage,
        vehicleImagePath: vehicleImage,
      );

      _onlinePostCounter++;
      print('$_onlinePostCounter- Plate: $plateNumber, Time: ${timestamp ?? DateTime.now().toUtc().toIso8601String()}');

      _lastUploadedKey = uploadKey;
      _lastUploadedTime = now;

      // Quick success Toast/Snackbar to user
      try {
        // await Fluttertoast.showToast(
        //   msg: "Scan Uploaded",
        //   toastLength: Toast.LENGTH_SHORT,
        //   gravity: ToastGravity.BOTTOM,
        //   backgroundColor:  Colors.transparent,
        //   textColor: Colors.white,
        //   fontSize: 14.0,
        // ).catchError((_) => null);
      } catch (_) {}

      try {
        final overlayContext = Get.overlayContext;
        if (overlayContext != null && Overlay.maybeOf(overlayContext) != null) {
          // Get.rawSnackbar(
          //   title: 'Success',
          //   message: 'Scan Uploaded',
          //   snackPosition: SnackPosition.TOP,
          //   backgroundColor: const Color(0xFF10B981),
          //   duration: const Duration(seconds: 2),
          //   margin: const EdgeInsets.all(12),
          //   borderRadius: 8,
          //   icon: const Icon(Icons.cloud_done_rounded, color: Colors.white),
          // );
        }
      } catch (_) {}

      return true;

    } catch (e) {
      debugPrint('⚠️ [FacilityController] Backend upload failed (saved locally): $e');
      return false;
    }
  }

  /// Adds a manual vehicle entry immediately to local reactive state (UI updates instantly),
  /// saves to local SQLite and storage, and triggers remote API sync asynchronously (non-blocking).
  Future<void> addManualVehicle({
    required String plate,
    required String state,
    double? latitude,
    double? longitude,
  }) async {
    final cleanPlate = plate.trim().toUpperCase();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final lat = latitude ?? currentPosition.value?.latitude;
    final lng = longitude ?? currentPosition.value?.longitude;

    debugPrint('--- ADD MANUAL VEHICLE: $cleanPlate, State: $state, Location: [$lat, $lng] ---');

    final newVehicle = VehicleData(
      id: const Uuid().v4(),
      vehicleImage: null,
      croppedImage: null,
      plateNumber: cleanPlate,
      state: state,
      timeStamp: nowIso,
      latitude: lat,
      longitude: lng,
    );

    // 1. Immediately insert at index 0 so GetX reactive UI updates instantly without blocking
    vehiclesData.insert(0, newVehicle);
    vehiclesData.refresh();
    _syncMemoryCacheForCurrentLot();

    // 2. Trigger local persistence & remote sync asynchronously (non-blocking)
    unawaited(_persistAndSyncManualVehicleAsync(
      newVehicle: newVehicle,
      cleanPlate: cleanPlate,
      state: state,
      nowIso: nowIso,
      lat: lat,
      lng: lng,
    ));
  }

  Future<void> _persistAndSyncManualVehicleAsync({
    required VehicleData newVehicle,
    required String cleanPlate,
    required String state,
    required String nowIso,
    double? lat,
    double? lng,
  }) async {
    // If location is missing, attempt a fast GPS fallback
    if (lat == null || lng == null) {
      try {
        final pos = currentPosition.value ?? await Geolocator.getLastKnownPosition();
        if (pos != null) {
          lat = pos.latitude;
          lng = pos.longitude;
        }
      } catch (e) {
        debugPrint('Location lookup failed in background: $e');
      }
    }

    final effectiveLotId = (selectedLot.value?.lot_id != null &&
            selectedLot.value!.lot_id!.isNotEmpty)
        ? selectedLot.value!.lot_id!
        : (selectedFacilityId.value.isNotEmpty
            ? selectedFacilityId.value
            : 'default_lot');
    final effectiveFacilityId = selectedFacilityId.value.isNotEmpty
        ? selectedFacilityId.value
        : effectiveLotId;

    // Persist to local SQLite database
    try {
      final currentScanObject = ScanObject(
        id: const Uuid().v4(),
        scanGuid: scanId.isNotEmpty && scanId != "-1" ? scanId : const Uuid().v4(),
        startTimestamp: startTimeStamp.isNotEmpty ? startTimeStamp : nowIso,
        endTimestamp: nowIso,
        facilityId: effectiveFacilityId,
        lotId: effectiveLotId,
        lotName: selectedLot.value?.lot_name ?? '',
        scanFinished: false,
        facilityName: selectedFacility.value?.facility_name ?? '',
        vehiclesData: [newVehicle],
      );
      await appDatabase.scanObjectDao.insertScanObject(currentScanObject);
      debugPrint('Saved manual vehicle to local database: $cleanPlate');
      if (!isOnline.value) {
        print('Offline: $cleanPlate at $nowIso');
      }
    } catch (e) {
      debugPrint('Error saving manual vehicle to database: $e');
    }

    // Persist to local storage associated with facilityId and user
    try {
      final currentUser =
          await UserPreference.getString(UserPreference.keyUsername) ?? '';
      await ScanLocalStorage.saveVehicle(
        facilityId: effectiveLotId,
        user: currentUser,
        vehicle: newVehicle,
      );
      if (effectiveFacilityId != effectiveLotId) {
        await ScanLocalStorage.saveVehicle(
          facilityId: effectiveFacilityId,
          user: currentUser,
          vehicle: newVehicle,
        );
      }
    } catch (e) {
      debugPrint('Error saving manual vehicle to local storage: $e');
    }

    // Trigger remote API sync asynchronously (non-blocking)
    try {
      await uploadScanRecord(
        plateNumber: cleanPlate,
        state: state,
        vehicleImage: null,
        croppedImage: null,
        latitude: lat,
        longitude: lng,
        timestamp: nowIso,
      );
    } catch (e) {
      debugPrint('⚠️ Error in background manual vehicle upload: $e');
    }
  }

  Future<void> syncSingleVehicle({
    required String plateNumber,
    required String state,
    required String? vehicleImage,
    String? croppedImage,
    required double? latitude,
    required double? longitude,
    String? timestamp,
  }) async {
    final lat = latitude?.toStringAsFixed(6) ?? 'N/A';
    final lng = longitude?.toStringAsFixed(6) ?? 'N/A';
    final nowIso = timestamp ?? DateTime.now().toUtc().toIso8601String();
    
    debugPrint('--- IMMEDIATE SYNC TRIGGERED ---');
    debugPrint('Plate: $plateNumber, State: $state, Location: [$lat, $lng], Image: ${vehicleImage ?? "null"}, Cropped: ${croppedImage ?? "null"}');

    final newVehicle = VehicleData(
      id: const Uuid().v4(),
      vehicleImage: vehicleImage,
      croppedImage: croppedImage ?? vehicleImage,
      plateNumber: plateNumber,
      state: state,
      timeStamp: nowIso,
      latitude: latitude,
      longitude: longitude,
    );

    // Insert at the beginning of the list so newest appears first
    vehiclesData.insert(0, newVehicle);
    _syncMemoryCacheForCurrentLot();

    // Resolve effective lot and facility IDs
    final effectiveLotId = (selectedLot.value?.lot_id != null &&
            selectedLot.value!.lot_id!.isNotEmpty)
        ? selectedLot.value!.lot_id!
        : (selectedFacilityId.value.isNotEmpty
            ? selectedFacilityId.value
            : 'default_lot');
    final effectiveFacilityId = selectedFacilityId.value.isNotEmpty
        ? selectedFacilityId.value
        : effectiveLotId;

    // Persist to local SQLite database
    try {
      final currentScanObject = ScanObject(
        id: const Uuid().v4(),
        scanGuid: scanId.isNotEmpty && scanId != "-1" ? scanId : const Uuid().v4(),
        startTimestamp: startTimeStamp.isNotEmpty ? startTimeStamp : nowIso,
        endTimestamp: nowIso,
        facilityId: effectiveFacilityId,
        lotId: effectiveLotId,
        lotName: selectedLot.value?.lot_name ?? '',
        scanFinished: false,
        facilityName: selectedFacility.value?.facility_name ?? '',
        vehiclesData: [newVehicle],
      );
      await appDatabase.scanObjectDao.insertScanObject(currentScanObject);
      debugPrint('Saved vehicle to local database: $plateNumber');
      if (!isOnline.value) {
        print('Offline: $plateNumber at $nowIso');
      }
    } catch (e) {
      debugPrint('Error saving vehicle to database: $e');
    }

    // Persist to local storage associated with facilityId and user
    try {
      final currentUser =
          await UserPreference.getString(UserPreference.keyUsername) ?? '';
      await ScanLocalStorage.saveVehicle(
        facilityId: effectiveLotId,
        user: currentUser,
        vehicle: newVehicle,
      );
      if (effectiveFacilityId != effectiveLotId) {
        await ScanLocalStorage.saveVehicle(
          facilityId: effectiveFacilityId,
          user: currentUser,
          vehicle: newVehicle,
        );
      }
    } catch (e) {
      debugPrint('Error saving vehicle to local storage: $e');
    }

    // Upload scan record to IZCloud backend asynchronously (non-blocking)
    unawaited(uploadScanRecord(
      plateNumber: plateNumber,
      state: state,
      vehicleImage: vehicleImage,
      croppedImage: croppedImage,
      latitude: latitude,
      longitude: longitude,
      timestamp: nowIso,
    ));
  }


  Future<void> syncOfflineData() async {
    if (isSyncing.value) return;

    isLoading.value = true;
    bool dialogShown = false;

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
      dialogShown = true;

      int uploadedCount = 0;

      for (var scanObject in offlineScanObjects) {
        try {
          final apiService = ApiService();
          final scanData = await getScanData(scanObject);
          final response = await apiService.saveScanData(scanData);

          if (response.statusCode == 200 || response.statusCode == 201) {
            await dao.deleteScanObject(scanObject);
            print('Offline data synced: ${scanObject.scanGuid}');
            for (var vehicle in scanObject.vehiclesData) {
              print('Queued Plate Posted: ${vehicle.plateNumber} at ${vehicle.timeStamp}');
            }
            
            uploadedCount++;
            syncProgress.value =
                ((uploadedCount / offlineScanObjects.length) * 100).toInt();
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
      }

      if (uploadedCount == offlineScanObjects.length) {
        syncProgress.value = 100;
      }
      
      await Future.delayed(const Duration(milliseconds: 500));
      print('Offline sync process completed.');
    } catch (e) {
      print('Sync error: $e');
      errorMessage.value = e.toString();
    } finally {
      if (dialogShown) {
        if (Get.isDialogOpen ?? false) {
          Get.back();
        } else {
          // Fallback if Get.isDialogOpen is null or false but we know we showed it, 
          // though Get.isDialogOpen should be reliable.
          Get.back();
        }
      }
      isSyncing.value = false;
      isLoading.value = false;
    }
  }

  Future<bool> checkNetworkStatus() async {
    var connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult != ConnectivityResult.none;
  }

  Future<void> _saveScanDataToServer(
      ScanObject scanObject, VoidCallback onTap) async {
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
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _saveScanDataToDatabase(
      ScanObject scanData, VoidCallback onTap) async {
    isLoading.value = true;
    try {
      final db = await appDatabase;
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
    // Legacy support (now effectively a no-op as we handle single vehicles)
  }

  clearOldData() {
    selectedFacilityId.value = '';
    selectedFacility.value = null;
    selectedLot.value = null;
  }

  Future<Map<String, dynamic>> getScanData(ScanObject scanObject) async {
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
        'guid': vehicle.id,
        'timestamp': vehicle.timeStamp,
        'plate_number':
            vehicle.plateNumber!.isNotEmpty ? vehicle.plateNumber : "",
        'plate_state': vehicle.state!.isNotEmpty ? vehicle.state : "",
        'latitude': vehicle.latitude,
        'longitude': vehicle.longitude,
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
      'lot_id': scanObject.lotId,
      'lot_name': scanObject.lotName,
      'scan_finished': scanObject.scanFinished,
      'vehicles_data': vehiclesData,
      'facility_name': scanObject.facilityName,
    };
  }

  Future<String> getBase64Image(String? image) async {
    var bytes = await File(image!).readAsBytes();
    return base64Encode(bytes);
  }

  Iterable<ParkingConfigModel> getSortedFacilities(
      List<ParkingConfigModel> loadedFacilities) {
    return loadedFacilities
      ..sort(
          (a, b) => (a.facility_name ?? '').compareTo(b.facility_name ?? ''));
  }
}
