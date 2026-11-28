import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hlpi/core/config/api_config.dart';
import 'package:hlpi/data/database/app_database.dart';
import 'package:hlpi/data/database/shared_preference/UserPreference.dart';
import 'package:hlpi/data/models/parking_config_model.dart';
import 'package:hlpi/data/networking/api_service.dart';
import 'package:hlpi/data/repositories/ScanObjectRepository.dart';
import 'package:hlpi/data/repositories/auth_repository.dart';
import 'package:hlpi/data/repositories/parking_repository.dart';
import 'package:hlpi/presentation/controllers/FacilityController.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hlpi/data/database/dao/ScanObjectDao.dart';
import 'package:hlpi/data/models/scan_object.dart';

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
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    Get.put<AppDatabase>(MockAppDatabase());
  });

  group('Step 4 - Scan Data Upload to IZCloud Backend Tests', () {
    test('uploadScanRecord sends POST request to ApiConfig.scanUploadUrl with Bearer token & correct payload', () async {
      await UserPreference.saveString(
          UserPreference.keyToken, 'mock_upload_token_789');

      RequestOptions? capturedOptions;
      String? successLog;

      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null && message.contains('SCAN DATA UPLOADED TO IZCLOUD')) {
          successLog = message;
        }
      };

      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        capturedOptions = options;
        final responseData = {"status": "success", "id": 12345};
        return ResponseBody.fromString(
          jsonEncode(responseData),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiService = ApiService(dio: dio);

      final result = await apiService.uploadScanRecord(
        plateNumber: 'ABC1234',
        state: 'US-CA',
        lotId: 'lot_north_01',
        facilityId: 'fac_central_deck',
        latitude: 37.7749,
        longitude: -122.4194,
        timestamp: '2026-09-28T17:00:00.000Z',
      );

      // Verify endpoint called is ApiConfig.scanUploadUrl
      expect(capturedOptions, isNotNull);
      expect(capturedOptions!.path, equals(ApiConfig.scanUploadUrl));
      expect(capturedOptions!.method, equals('POST'));

      // Verify Bearer token in headers
      expect(
        capturedOptions!.headers['Authorization'],
        equals('Bearer mock_upload_token_789'),
      );
      expect(capturedOptions!.headers['Content-Type'], equals('application/json'));

      // Verify Payload fields
      final data = capturedOptions!.data as Map<String, dynamic>;
      expect(data['plateNumber'], equals('ABC1234'));
      expect(data['state'], equals('US-CA'));
      expect(data['facilityId'], equals('fac_central_deck'));
      expect(data['lotId'], equals('lot_north_01'));
      expect(data['latitude'], equals(37.7749));
      expect(data['longitude'], equals(-122.4194));
      expect(data['timestamp'], equals('2026-09-28T17:00:00.000Z'));

      // Verify required debug log
      expect(successLog, equals('--- SCAN DATA UPLOADED TO IZCLOUD: ABC1234 ---'));
      expect(result['status'], equals('success'));

      debugPrint = originalDebugPrint;
    });

    test('uploadScanRecord falls back to inexapi/scan/upload if primary URL redirects (302) or 404', () async {
      await UserPreference.saveString(
          UserPreference.keyToken, 'mock_upload_token_789');

      final List<String> requestedPaths = [];

      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        requestedPaths.add(options.path);
        if (!options.path.contains('/inexapi/')) {
          // Primary endpoint redirects to error HTML


          return ResponseBody.fromString(
            '<html><head><title>Error</title></head></html>',
            302,
            headers: {
              Headers.contentTypeHeader: ['text/html'],
            },
          );
        } else {
          // Fallback /inexapi/scan/upload succeeds
          return ResponseBody.fromString(
            jsonEncode({"status": "success", "scan_guid": "fallback_ok"}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
      });

      final apiService = ApiService(dio: dio);

      final result = await apiService.uploadScanRecord(
        plateNumber: 'FALLBACK1',
        state: 'US-NY',
        lotId: 'lot_main',
        latitude: 40.7128,
        longitude: -74.0060,
      );

      expect(requestedPaths.length, equals(2));
      expect(requestedPaths[0], equals(ApiConfig.scanUploadUrl));
      expect(requestedPaths[1], contains('/inexapi/scan/upload'));
      expect(result['status'], equals('success'));
    });

    test('FacilityController uploadScanRecord and syncSingleVehicle triggers backend upload and logs success', () async {
      await UserPreference.saveString(
          UserPreference.keyToken, 'controller_token_999');

      String? loggedSuccess;
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null && message.contains('SCAN DATA UPLOADED TO IZCLOUD')) {
          loggedSuccess = message;
        }
      };

      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        return ResponseBody.fromString(
          jsonEncode({"status": "success"}),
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
        MockScanObjectRepository(),
        apiService: apiService,
      );

      controller.selectedFacilityId.value = 'fac_lot_39';
      controller.selectedLot.value = ParkingLot(
        lot_id: 'lot_39_id',
        lot_name: 'Lot 39',
      );

      await controller.syncSingleVehicle(
        plateNumber: 'PLATE99',
        state: 'US-TX',
        vehicleImage: null,
        croppedImage: null,
        latitude: 29.7604,
        longitude: -95.3698,
      );

      expect(controller.vehiclesData.length, equals(1));
      expect(controller.vehiclesData[0].plateNumber, equals('PLATE99'));
      expect(loggedSuccess, equals('--- SCAN DATA UPLOADED TO IZCLOUD: PLATE99 ---'));

      debugPrint = originalDebugPrint;
    });
  });
}
