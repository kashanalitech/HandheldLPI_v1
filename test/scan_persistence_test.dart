import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hlpi/data/database/app_database.dart';
import 'package:hlpi/data/database/dao/ScanObjectDao.dart';
import 'package:hlpi/data/database/shared_preference/UserPreference.dart';
import 'package:hlpi/data/database/shared_preference/scan_local_storage.dart';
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

class MockParkingRepository implements ParkingRepository {
  @override
  Future<void> logoutParkingConfigs() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockAuthRepository implements AuthRepository {
  @override
  void logoutUser() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockScanObjectRepository implements ScanObjectRepository {
  final ScanObjectDao _dao;
  MockScanObjectRepository(this._dao);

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
  Future<ScanObject?> getScanObjectById(String scanGuid) async {
    try {
      return _db.firstWhere((s) => s.scanGuid == scanGuid);
    } catch (_) {
      return null;
    }
  }
}

class MockAppDatabase implements AppDatabase {
  final MockScanObjectDao mockDao;
  MockAppDatabase(this.mockDao);

  @override
  ScanObjectDao get scanObjectDao => mockDao;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockScanObjectDao sharedDao;
  late MockAppDatabase sharedDb;

  setUpAll(() {
    dotenv.testLoad(fileInput: '''
BASE_URL=https://api.izcloud.com
PLATE_RECOGNIZER_TOKEN=ae1147afa178966ea6ebdf5b2f1b4366aa361a5
PLATE_RECOGNIZER_URL=https://api.platerecognizer.com/v1/plate-reader/
''');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      UserPreference.keyToken: 'test-token',
      UserPreference.keyUsername: 'officer_mike@izcloud.com',
      UserPreference.keyIsLoggedIn: true,
    });
    Get.reset();
    sharedDao = MockScanObjectDao();
    sharedDb = MockAppDatabase(sharedDao);
    Get.put<AppDatabase>(sharedDb);
  });

  group('Scan Persistence Across Re-login and Logout', () {
    test('Scanned and manual plates persist locally and reload after logout/re-login',
        () async {
      final dio = Dio();
      // Simulate backend that accepts uploads but returns 404 for GET history
      dio.httpClientAdapter = MockHttpAdapter((options) {
        if (options.method == 'POST') {
          return ResponseBody.fromString(
            jsonEncode({'status': 'success'}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        } else {
          return ResponseBody.fromString(
            'Not Found',
            404,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
      });

      final apiService = ApiService(dio: dio);

      // Session 1: User is logged in and selects Lot 'lot-downtown-1'
      final controller1 = FacilityController(
        MockParkingRepository(),
        MockAuthRepository(),
        MockScanObjectRepository(sharedDao),
        apiService: apiService,
      );

      final testLot = ParkingLot(
        lot_id: 'lot-downtown-1',
        lot_name: 'Downtown Lot A',
      );

      await controller1.selectLot(testLot);
      expect(controller1.scannedPlates.length, 0);

      // Add a vehicle via scanning / manual entry
      await controller1.syncSingleVehicle(
        plateNumber: 'ABC1234',
        state: 'US-CA',
        vehicleImage: null,
        croppedImage: null,
        latitude: 34.05,
        longitude: -118.25,
      );

      // Add a second vehicle
      await controller1.syncSingleVehicle(
        plateNumber: 'XYZ7890',
        state: 'US-NY',
        vehicleImage: null,
        croppedImage: null,
        latitude: 40.71,
        longitude: -74.00,
      );

      expect(controller1.scannedPlates.length, 2);
      expect(controller1.scannedPlates[0].plateNumber, 'XYZ7890');
      expect(controller1.scannedPlates[1].plateNumber, 'ABC1234');

      // User logs out
      controller1.logout();

      // Verify that database was NOT wiped out upon logout
      final scansInDb = await sharedDao.getAllScanObjects();
      expect(scansInDb.isNotEmpty, true,
          reason: 'Database should preserve scans across logout');

      // Session 2: User re-logs in and opens Lot screen again
      final controller2 = FacilityController(
        MockParkingRepository(),
        MockAuthRepository(),
        MockScanObjectRepository(sharedDao),
        apiService: apiService,
      );

      final loggedMessages = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) {
          loggedMessages.add(message);
        }
      };

      // User selects 'lot-downtown-1' on re-login
      await controller2.selectLot(testLot);

      // Verify plates are reloaded and populate scannedPlates automatically
      expect(controller2.scannedPlates.length, 2);
      expect(controller2.scannedPlates[0].plateNumber, 'XYZ7890');
      expect(controller2.scannedPlates[1].plateNumber, 'ABC1234');

      // Verify required debugPrint log format
      final loadedLog = loggedMessages.firstWhere(
        (m) => m.contains('--- LOADED 2 PLATES FOR LOT: lot-downtown-1 ---'),
        orElse: () => '',
      );
      expect(loadedLog, isNotEmpty,
          reason:
              'Must output debugPrint: --- LOADED \${plates.length} PLATES FOR LOT: \$facilityId ---');

      debugPrint = originalDebugPrint;
    });

    test('Loads plates from backend GET if endpoint exists, and logs loaded count',
        () async {
      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        final responseData = [
          {
            'id': 'api-scan-1',
            'plate_number': 'REMOTE1',
            'state': 'TX',
            'timestamp': '2026-09-28T20:00:00Z',
          }
        ];
        return ResponseBody.fromString(
          jsonEncode(responseData),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiService = ApiService(dio: dio);
      final controller = FacilityController(
        MockParkingRepository(),
        MockAuthRepository(),
        MockScanObjectRepository(sharedDao),
        apiService: apiService,
      );

      final loggedMessages = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) {
          loggedMessages.add(message);
        }
      };

      await controller.fetchScansForLot('lot-cloud-9');

      expect(controller.scannedPlates.length, 1);
      expect(controller.scannedPlates.first.plateNumber, 'REMOTE1');

      final loadedLog = loggedMessages.firstWhere(
        (m) => m.contains('--- LOADED 1 PLATES FOR LOT: lot-cloud-9 ---'),
        orElse: () => '',
      );
      expect(loadedLog, isNotEmpty);

      debugPrint = originalDebugPrint;
    });
  });
}
