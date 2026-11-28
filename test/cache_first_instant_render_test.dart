import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hlpi/data/database/app_database.dart';
import 'package:hlpi/data/database/dao/ScanObjectDao.dart';
import 'package:hlpi/data/models/parking_config_model.dart';
import 'package:hlpi/data/models/scan_object.dart';
import 'package:hlpi/data/networking/api_service.dart';
import 'package:hlpi/data/repositories/ScanObjectRepository.dart';
import 'package:hlpi/data/repositories/auth_repository.dart';
import 'package:hlpi/data/repositories/parking_repository.dart';
import 'package:hlpi/presentation/controllers/FacilityController.dart';
import 'package:hlpi/presentation/screens/plates_list_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockHttpAdapter implements HttpClientAdapter {
  FutureOr<ResponseBody> Function(RequestOptions options) handler;

  MockHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return await handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class MockParkingRepository implements ParkingRepository {
  List<ParkingConfigModel> configModels = [];

  @override
  Future<List<ParkingConfigModel>> downloadParkingConfig(bool isRefresh) async =>
      configModels;

  @override
  Future<List<ParkingConfigModel>> fetchParkingConfigModel(String id) async =>
      configModels;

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
PLATE_RECOGNIZER_TOKEN=test-token
PLATE_RECOGNIZER_URL=https://api.platerecognizer.com/v1/plate-reader/
''');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'token': 'test-token',
      'accessToken': 'test-token',
      'username': 'patrol_user',
    });
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  group('Instant Loading & Cache-First Rendering', () {
    test('selectLotSync immediately renders cached plates with 0ms delay without setting isLoading=true',
        () async {
      final dio = Dio();
      final apiService = ApiService(dio: dio);
      final mockDb = MockAppDatabase();
      Get.put<AppDatabase>(mockDb);

      final controller = FacilityController(
        MockParkingRepository(),
        MockAuthRepository(),
        MockScanObjectRepository(),
        apiService: apiService,
      );

      final testLot = ParkingLot(lot_id: 'lot-cache-1', lot_name: 'Cached Lot');
      controller.facilities.assignAll([
        ParkingConfigModel(
          facility_id: 'fac-cache-1',
          facility_name: 'Facility Cache',
          facility_desc: 'Facility Cache Desc',
          lots: [testLot],
        ),
      ]);
      controller.lots.assignAll([testLot]);

      // Seed vehicle scan into local SQLite DAO
      await mockDb.scanObjectDao.insertScanObject(
        ScanObject(
          id: '1',
          scanGuid: 'guid-101',
          startTimestamp: '2026-09-28T10:00:00Z',
          endTimestamp: '2026-09-28T10:05:00Z',
          facilityId: 'fac-cache-1',
          facilityName: 'Facility Cache',
          lotId: 'lot-cache-1',
          lotName: 'Cached Lot',
          scanFinished: false,
          vehiclesData: [
            VehicleData(
              plateNumber: 'CACHE-888',
              state: 'US-TX',
              timeStamp: '2026-09-28T10:02:00Z',
            ),
          ],
        ),
      );

      // Pre-warm local cache
      await controller.loadLocalPlatesForLot('lot-cache-1');

      // Now call selectLotSync
      controller.selectLotSync(testLot);

      // Assert instant 0ms render: cached data is immediately present and isLoading is false
      expect(controller.vehiclesData.isNotEmpty, true);
      expect(controller.vehiclesData.first.plateNumber, 'CACHE-888');
      expect(controller.isLoading.value, false);
    });

    testWidgets(
        'PlatesListScreen instantly renders cached plates and bypasses shimmer skeleton',
        (WidgetTester tester) async {
      final dio = Dio();
      final completer = Completer<ResponseBody>();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        return completer.future; // network request stays pending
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
      Get.put<FacilityController>(controller);

      final testLot = ParkingLot(lot_id: 'lot-instant-render', lot_name: 'Instant Lot');
      controller.selectedLot.value = testLot;
      controller.selectedFacilityId.value = 'fac-instant-render';

      // Seed local cached plates
      final cachedVehicle = VehicleData(
        plateNumber: 'INSTANT-001',
        state: 'US-FL',
        timeStamp: '2026-09-28T10:30:00Z',
      );
      controller.vehiclesData.assignAll([cachedVehicle]);
      controller.isLoading.value = false;

      // Pump PlatesListScreen widget
      await tester.pumpWidget(
        const GetMaterialApp(
          home: PlatesListScreen(
            lotId: 'lot-instant-render',
            facilityId: 'fac-instant-render',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      // Cached plate must be immediately visible on screen!
      expect(find.text('INSTANT-001'), findsWidgets);
      expect(find.text('1 plate'), findsOneWidget);

      // Skeletons / empty state should NOT be shown
      expect(find.text('NO PLATES FOUND'), findsNothing);

      // Complete remote network sync silently
      completer.complete(ResponseBody.fromString(
        jsonEncode([
          {
            'id': 'remote-scan-2',
            'plate_number': 'REMOTE-777',
            'state': 'US-GA',
            'time_stamp': '2026-09-28T11:00:00Z',
          }
        ]),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ));

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Fresh plate from background sync is now rendered smoothly alongside existing plate
      expect(find.text('REMOTE-777'), findsWidgets);
      expect(find.text('INSTANT-001'), findsWidgets);
      expect(find.text('2 plates'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });

    test('Silent background sync updates vehiclesData without re-triggering full-screen skeleton',
        () async {
      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        return ResponseBody.fromString(
          jsonEncode([
            {
              'id': 'bg-scan-1',
              'plate_number': 'SILENT-99',
              'state': 'US-OH',
              'time_stamp': '2026-09-28T12:00:00Z',
            }
          ]),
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

      final testLot = ParkingLot(lot_id: 'lot-silent-sync', lot_name: 'Silent Sync Lot');
      controller.selectedLot.value = testLot;
      controller.selectedFacilityId.value = 'lot-silent-sync';

      // Start with initial cached plate
      controller.vehiclesData.assignAll([
        VehicleData(
          plateNumber: 'INITIAL-1',
          state: 'US-OH',
          timeStamp: '2026-09-28T09:00:00Z',
        ),
      ]);
      controller.isLoading.value = false;

      // Track if isLoading ever flipped to true during background sync
      bool wasLoadingTrue = false;
      controller.isLoading.listen((val) {
        if (val == true) wasLoadingTrue = true;
      });

      await controller.fetchScansForLot('lot-silent-sync');

      // isLoading should NEVER have turned true when cached data existed!
      expect(wasLoadingTrue, false);
      expect(controller.isLoading.value, false);

      // vehiclesData now has both the fresh remote plate and the initial plate
      expect(controller.vehiclesData.any((v) => v.plateNumber == 'SILENT-99'), true);
      expect(controller.vehiclesData.any((v) => v.plateNumber == 'INITIAL-1'), true);
    });
  });
}
