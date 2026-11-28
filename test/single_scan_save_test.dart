import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hlpi/data/database/app_database.dart';
import 'package:hlpi/data/database/dao/ScanObjectDao.dart';
import 'package:hlpi/data/database/shared_preference/UserPreference.dart';
import 'package:hlpi/data/models/parking_config_model.dart';
import 'package:hlpi/data/models/scan_object.dart';
import 'package:hlpi/data/networking/api_service.dart';
import 'package:hlpi/data/repositories/ScanObjectRepository.dart';
import 'package:hlpi/data/repositories/auth_repository.dart';
import 'package:hlpi/data/repositories/parking_repository.dart';
import 'package:hlpi/presentation/controllers/FacilityController.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockHttpAdapter implements HttpClientAdapter {
  ResponseBody Function(RequestOptions options) handler;
  MockHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class MockScanObjectDao implements ScanObjectDao {
  final List<ScanObject> _db = [];

  @override
  Future<void> insertScanObject(ScanObject scanObject) async {
    _db.removeWhere((s) => s.id == scanObject.id);
    _db.add(scanObject);
  }

  @override
  Future<List<ScanObject>> getAllScanObjects() async => List.from(_db);

  @override
  Future<void> updateScanObject(ScanObject scanObject) async {
    final index = _db.indexWhere((s) => s.id == scanObject.id);
    if (index >= 0) {
      _db[index] = scanObject;
    }
  }

  @override
  Future<void> deleteScanObject(ScanObject scanObject) async {
    _db.removeWhere((s) => s.id == scanObject.id);
  }

  @override
  Future<void> deleteAllScanObjects() async {
    _db.clear();
  }

  @override
  Future<ScanObject?> getScanObjectById(String scanGuid) async => null;
}

class MockAppDatabase implements AppDatabase {
  final MockScanObjectDao mockDao;
  MockAppDatabase(this.mockDao);

  @override
  ScanObjectDao get scanObjectDao => mockDao;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockParkingRepo implements ParkingRepository {
  @override
  Future<List<ParkingConfigModel>> downloadParkingConfig(bool isRefresh) async => [];

  @override
  Future<void> logoutParkingConfigs() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockAuthRepo implements AuthRepository {
  @override
  void logoutUser() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockScanRepo implements ScanObjectRepository {
  final ScanObjectDao _dao;
  MockScanRepo(this._dao);

  @override
  Future<void> saveScanObject(ScanObject scanObject) async =>
      _dao.insertScanObject(scanObject);
  @override
  Future<List<ScanObject>> getAllScanObjects() async =>
      _dao.getAllScanObjects();
  @override
  void logoutScanObject() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockScanObjectDao sharedDao;
  late MockAppDatabase sharedDb;

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (MethodCall methodCall) async {
        return 'wifi';
      },
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
      (MethodCall methodCall) async {
        return null;
      },
    );

    dotenv.testLoad(fileInput: '''
BASE_URL=https://api.izcloud.com
PLATE_RECOGNIZER_TOKEN=test-token
PLATE_RECOGNIZER_URL=https://api.platerecognizer.com/v1/plate-reader/
''');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      UserPreference.keyToken: 'test-token',
      UserPreference.keyUsername: 'patrol_officer',
      UserPreference.keyIsLoggedIn: true,
    });
    Get.reset();
    sharedDao = MockScanObjectDao();
    sharedDb = MockAppDatabase(sharedDao);
    Get.put<AppDatabase>(sharedDb);
  });

  tearDown(() {
    try {
      if (Get.isRegistered<FacilityController>()) {
        Get.find<FacilityController>().onClose();
      }
    } catch (_) {}
    Get.reset();
  });

  FacilityController createController() {
    final dio = Dio();
    dio.httpClientAdapter = MockHttpAdapter((options) {
      return ResponseBody.fromString(
        jsonEncode({'status': 'success'}),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final apiService = ApiService(dio: dio);
    final controller = FacilityController(
      MockParkingRepo(),
      MockAuthRepo(),
      MockScanRepo(sharedDao),
      apiService: apiService,
    );
    Get.put<FacilityController>(controller);
    return controller;
  }

  group('SingleScanScreen - Instant Save Vehicle & Optimistic Update', () {
    test('syncSingleVehicle immediately updates vehiclesData without blocking', () async {
      final controller = createController();

      expect(controller.vehiclesData.isEmpty, true);

      // Trigger syncSingleVehicle
      await controller.syncSingleVehicle(
        plateNumber: 'INSTANT-888',
        state: 'US-TX',
        vehicleImage: null,
        croppedImage: null,
        latitude: 29.7604,
        longitude: -95.3698,
      );

      // Verify that reactive vehiclesData has the new vehicle immediately
      expect(controller.vehiclesData.length, 1);
      final added = controller.vehiclesData.first;
      expect(added.plateNumber, 'INSTANT-888');
      expect(added.state, 'US-TX');
      expect(added.latitude, 29.7604);
      expect(added.longitude, -95.3698);

      controller.onClose();
    });

    test('updateScannedVehicleLocally immediately updates item in vehiclesData without blocking', () async {
      final controller = createController();

      controller.vehiclesData.add(VehicleData(
        id: 'test-guid',
        plateNumber: 'ORIGINAL-1',
        state: 'US-CA',
        timeStamp: '2026-09-28T12:00:00Z',
      ));

      expect(controller.vehiclesData.length, 1);
      expect(controller.vehiclesData.first.plateNumber, 'ORIGINAL-1');

      // Update scanned vehicle by guid
      await controller.updateScannedVehicleLocally(
        guid: 'test-guid',
        plateNumber: 'EDITED-2',
        state: 'US-NY',
        vehicleImage: null,
        croppedImage: null,
        latitude: 40.7128,
        longitude: -74.0060,
      );

      // Verify optimistic update took effect immediately
      expect(controller.vehiclesData.length, 1);
      expect(controller.vehiclesData.first.plateNumber, 'EDITED-2');
      expect(controller.vehiclesData.first.state, 'US-NY');

      controller.onClose();
    });
  });
}
