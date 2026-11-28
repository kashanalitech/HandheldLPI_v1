import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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

class MockParkingRepository implements ParkingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockScanObjectRepository implements ScanObjectRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockScanObjectDao implements ScanObjectDao {
  final List<ScanObject> insertedObjects = [];

  @override
  Future<void> insertScanObject(ScanObject scanObject) async {
    insertedObjects.add(scanObject);
  }

  @override
  Future<List<ScanObject>> getAllScanObjects() async => insertedObjects;

  @override
  Future<void> updateScanObject(ScanObject scanObject) async {}

  @override
  Future<void> deleteScanObject(ScanObject scanObject) async {}

  @override
  Future<void> deleteAllScanObjects() async {}

  @override
  Future<ScanObject?> getScanObjectById(String scanGuid) async => null;
}

class MockAppDatabase implements AppDatabase {
  final mockDao = MockScanObjectDao();
  @override
  ScanObjectDao get scanObjectDao => mockDao;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.testLoad(fileInput: '''
BASE_URL=https://api.izcloud.com
PLATE_RECOGNIZER_TOKEN=ae1147afa178966ea6ebdf5b2f1b4366aa361a5
PLATE_RECOGNIZER_URL=https://api.platerecognizer.com/v1/plate-reader/
''');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'token': 'test-mock-token-xyz',
      'accessToken': 'test-mock-token-xyz',
    });
    Get.reset();
  });

  group('Step 5 - VehicleData.fromApiJson Mapping', () {
    test('Correctly maps backend snake_case JSON fields into VehicleData', () {
      final json = {
        'id': 'scan-101',
        'plate_number': 'ABC1234',
        'plate_state': 'CA',
        'time_stamp': '2026-09-28T18:30:00Z',
        'lat': 37.7749,
        'long': -122.4194,
        'cropped_image_url': 'https://api.izcloud.com/images/crop_101.jpg',
      };

      final vehicle = VehicleData.fromApiJson(json);
      expect(vehicle.id, 'scan-101');
      expect(vehicle.plateNumber, 'ABC1234');
      expect(vehicle.state, 'CA');
      expect(vehicle.timeStamp, '2026-09-28T18:30:00Z');
      expect(vehicle.latitude, 37.7749);
      expect(vehicle.longitude, -122.4194);
      expect(vehicle.croppedImage, 'https://api.izcloud.com/images/crop_101.jpg');
    });

    test('Correctly maps backend camelCase JSON fields into VehicleData', () {
      final json = {
        'id': 'scan-102',
        'plateNumber': 'XYZ9876',
        'state': 'NY',
        'timestamp': '2026-09-28T19:00:00Z',
        'latitude': 40.7128,
        'longitude': -74.0060,
        'croppedImage': 'https://api.izcloud.com/images/crop_102.jpg',
      };

      final vehicle = VehicleData.fromApiJson(json);
      expect(vehicle.id, 'scan-102');
      expect(vehicle.plateNumber, 'XYZ9876');
      expect(vehicle.state, 'NY');
      expect(vehicle.timeStamp, '2026-09-28T19:00:00Z');
      expect(vehicle.latitude, 40.7128);
      expect(vehicle.longitude, -74.0060);
      expect(vehicle.croppedImage, 'https://api.izcloud.com/images/crop_102.jpg');
    });
  });

  group('Step 5 - ApiService.fetchScansForLot', () {
    test('Calls backend scan history endpoint with facilityId and Bearer token', () async {
      final dio = Dio();
      RequestOptions? capturedOptions;

      dio.httpClientAdapter = MockHttpAdapter((options) {
        capturedOptions = options;
        final responseData = [
          {
            'id': 'rec-1',
            'plate_number': 'TEXAS77',
            'state': 'TX',
            'timestamp': '2026-09-28T12:00:00Z',
            'latitude': 30.2672,
            'longitude': -97.7431,
          },
          {
            'id': 'rec-2',
            'plate_number': 'FLORIDA88',
            'state': 'FL',
            'timestamp': '2026-09-28T12:30:00Z',
            'latitude': 25.7617,
            'longitude': -80.1918,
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
      final scans = await apiService.fetchScansForLot('lot-austin-1');

      expect(scans.length, 2);
      expect(scans[0]['plate_number'], 'TEXAS77');
      expect(scans[1]['plate_number'], 'FLORIDA88');
      expect(capturedOptions?.method, 'GET');
      expect(capturedOptions?.queryParameters['facilityId'], 'lot-austin-1');
      expect(capturedOptions?.headers['Authorization'], 'Bearer test-mock-token-xyz');
    });

    test('Unwraps nested result object from backend response', () async {
      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        final responseData = {
          'result': {
            'items': [
              {
                'id': 'rec-99',
                'plateNumber': 'KANSAS1',
                'state': 'KS',
                'timestamp': '2026-09-28T14:00:00Z',
              }
            ]
          }
        };
        return ResponseBody.fromString(
          jsonEncode(responseData),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiService = ApiService(dio: dio);
      final scans = await apiService.fetchScansForLot('lot-kansas');
      expect(scans.length, 1);
      expect(scans[0]['plateNumber'], 'KANSAS1');
    });
  });

  group('Step 5 - FacilityController.fetchScansForLot & selectLot', () {
    test('fetchScansForLot populates scannedPlates list and outputs debug log', () async {
      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        final responseData = [
          {
            'id': 'lot-scan-1',
            'plate_number': 'FAST123',
            'state': 'CA',
            'time_stamp': '2026-09-28T10:00:00Z',
            'lat': 34.0522,
            'long': -118.2437,
            'cropped_image_url': 'https://api.izcloud.com/images/fast123.jpg',
          },
          {
            'id': 'lot-scan-2',
            'plate_number': 'SLOW456',
            'state': 'WA',
            'time_stamp': '2026-09-28T10:15:00Z',
            'lat': 47.6062,
            'long': -122.3321,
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
      final mockDb = MockAppDatabase();
      Get.put<AppDatabase>(mockDb);

      String? capturedLog;
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null && message.contains('FETCHED')) {
          capturedLog = message;
        }
      };

      final controller = FacilityController(
        MockParkingRepository(),
        MockAuthRepository(),
        MockScanObjectRepository(),
        apiService: apiService,
      );

      // Verify getter alias scannedPlates points to vehiclesData
      expect(controller.scannedPlates, controller.vehiclesData);

      await controller.fetchScansForLot('lot-west-2');

      // Verify plates are loaded and sorted (newest first: 10:15 then 10:00)
      expect(controller.vehiclesData.length, 2);
      expect(controller.scannedPlates.length, 2);
      expect(controller.vehiclesData[0].plateNumber, 'SLOW456');
      expect(controller.vehiclesData[0].state, 'WA');
      expect(controller.vehiclesData[1].plateNumber, 'FAST123');
      expect(controller.vehiclesData[1].croppedImage, 'https://api.izcloud.com/images/fast123.jpg');

      // Verify required debugPrint
      expect(capturedLog, contains('--- FETCHED 2 PREVIOUS SCANS FOR LOT: lot-west-2 ---'));
      debugPrint = originalDebugPrint;
    });

    test('selectLot automatically triggers fetchScansForLot for active facilityId', () async {
      final dio = Dio();
      String? queriedFacilityId;

      dio.httpClientAdapter = MockHttpAdapter((options) {
        queriedFacilityId = options.queryParameters['facilityId']?.toString();
        final responseData = [
          {
            'id': 'garage-scan-1',
            'plate_number': 'GARAGE9',
            'state': 'IL',
            'time_stamp': '2026-09-28T11:00:00Z',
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
      final mockDb = MockAppDatabase();
      Get.put<AppDatabase>(mockDb);

      final controller = FacilityController(
        MockParkingRepository(),
        MockAuthRepository(),
        MockScanObjectRepository(),
        apiService: apiService,
      );

      final testLot = ParkingLot(
        lot_id: 'garage-lot-42',
        lot_name: 'Main Garage',
      );

      await controller.selectLot(testLot);

      expect(controller.selectedLot.value?.lot_id, 'garage-lot-42');
      expect(queriedFacilityId, 'garage-lot-42');
      expect(controller.scannedPlates.length, 1);
      expect(controller.scannedPlates.first.plateNumber, 'GARAGE9');
    });
  });
}
