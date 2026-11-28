import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:hlpi/presentation/screens/facility_screen.dart';
import 'package:hlpi/presentation/screens/plates_list_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:async';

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
    });
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  group('Instant Navigation & Synchronous State Preparation', () {
    test('selectLotSync synchronously sets lot, facility, clears data, and activates isLoading', () {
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

      final testFacility = ParkingConfigModel(
        facility_id: 'fac-99',
        facility_name: 'Airport Terminal',
        facility_desc: 'Terminal Parking Area',
        lots: [
          ParkingLot(lot_id: 'lot-terminal-1', lot_name: 'Terminal 1 Parking'),
        ],
      );
      controller.facilities.assignAll([testFacility]);
      controller.lots.assignAll(testFacility.lots);

      // Populate some fake existing scans
      controller.vehiclesData.assignAll([
        VehicleData(
          plateNumber: 'OLD123',
          state: 'US-CA',
          timeStamp: '2026-09-28T10:00:00Z',
        ),
      ]);
      controller.isLoading.value = false;

      // Execute synchronous selection
      controller.selectLotSync(testFacility.lots.first);

      // Verify immediate synchronous updates
      expect(controller.selectedLot.value?.lot_id, 'lot-terminal-1');
      expect(controller.selectedFacilityId.value, 'fac-99');
      expect(controller.vehiclesData.isEmpty, true);
      expect(controller.isLoading.value, true);
    });

    test('selectLotByIdSync synchronously handles direct ID selection with fallback', () {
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

      controller.selectLotByIdSync('lot-xyz-404', 'fac-global-1');

      expect(controller.selectedLot.value?.lot_id, 'lot-xyz-404');
      expect(controller.selectedFacilityId.value, 'fac-global-1');
      expect(controller.vehiclesData.isEmpty, true);
      expect(controller.isLoading.value, true);
    });
  });

  group('PlatesListScreen UI States: Shimmer, Empty, and Scanned Data', () {
    testWidgets('While isLoading is TRUE: renders Shimmer skeleton effect without waiting',
        (WidgetTester tester) async {
      final dio = Dio();
      final completer = Completer<ResponseBody>();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        return completer.future;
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

      controller.selectedLot.value =
          ParkingLot(lot_id: 'lot-test-1', lot_name: 'Test Shimmer Lot');
      controller.selectedFacilityId.value = 'fac-test-1';
      controller.isLoading.value = true;
      controller.vehiclesData.clear();

      await tester.pumpWidget(
        const GetMaterialApp(
          home: PlatesListScreen(
            lotId: 'lot-test-1',
            facilityId: 'fac-test-1',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      // Should find ListView for shimmer loading skeleton cards
      expect(find.byType(ListView), findsWidgets);
      // Empty state text should NOT be present while loading
      expect(find.text('NO PLATES FOUND'), findsNothing);

      // Complete the mock request so Dio timer cancels
      completer.complete(ResponseBody.fromString('[]', 200));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Clean up widget tree and controller timers
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });

    testWidgets('While isLoading is FALSE & list is EMPTY: renders "NO PLATES FOUND" empty state',
        (WidgetTester tester) async {
      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        return ResponseBody.fromString(
          '[]',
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
      Get.put<FacilityController>(controller);

      controller.selectedLot.value =
          ParkingLot(lot_id: 'lot-test-empty', lot_name: 'Empty Lot');
      controller.selectedFacilityId.value = 'fac-test-empty';

      await tester.pumpWidget(
        const GetMaterialApp(
          home: PlatesListScreen(
            lotId: 'lot-test-empty',
            facilityId: 'fac-test-empty',
          ),
        ),
      );
      // Pump frames to let async fetch complete and update UI
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('NO PLATES FOUND'), findsOneWidget);

      // Clean up widget tree and controller timers
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });

    testWidgets('While isLoading is FALSE & list HAS DATA: renders scanned vehicle cards',
        (WidgetTester tester) async {
      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        final responseData = [
          {
            'id': 'scan-1',
            'plate_number': 'CALIF999',
            'state': 'US-CA',
            'timestamp': '2026-09-28T14:30:00Z',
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
      Get.put<FacilityController>(controller);

      controller.selectedLot.value =
          ParkingLot(lot_id: 'lot-test-data', lot_name: 'Busy Lot');
      controller.selectedFacilityId.value = 'fac-test-data';

      await tester.pumpWidget(
        const GetMaterialApp(
          home: PlatesListScreen(
            lotId: 'lot-test-data',
            facilityId: 'fac-test-data',
          ),
        ),
      );
      // Pump frames to allow async fetchScansForLot to complete
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('CALIF999'), findsWidgets);
      expect(find.text('NO PLATES FOUND'), findsNothing);

      // Clean up widget tree and controller timers
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });
  });

  group('FacilityScreen Instant Navigation on Lot Tap', () {
    testWidgets('Tapping lot card instantly selects lot and initiates loading without waiting',
        (WidgetTester tester) async {
      final dio = Dio();
      dio.httpClientAdapter = MockHttpAdapter((options) {
        return ResponseBody.fromString(
          '[]',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final testLot = ParkingLot(lot_id: 'lot-instant-1', lot_name: 'Instant Lot');
      final testFacility = ParkingConfigModel(
        facility_id: 'fac-instant-1',
        facility_name: 'Instant Facility',
        facility_desc: 'Instant Facility Desc',
        lots: [testLot],
      );

      final mockParkingRepo = MockParkingRepository();
      mockParkingRepo.configModels = [testFacility];

      final apiService = ApiService(dio: dio);
      final mockDb = MockAppDatabase();
      Get.put<AppDatabase>(mockDb);
      Get.put<ParkingRepository>(mockParkingRepo);
      Get.put<AuthRepository>(MockAuthRepository());
      Get.put<ScanObjectRepository>(MockScanObjectRepository());

      final controller = FacilityController(
        mockParkingRepo,
        MockAuthRepository(),
        MockScanObjectRepository(),
        apiService: apiService,
      );
      controller.facilities.assignAll([testFacility]);
      controller.lots.assignAll([testLot]);
      controller.isLoading.value = false;
      Get.put<FacilityController>(controller, permanent: true);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: FacilityScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Instant Lot'), findsOneWidget);

      // Tap on the lot card
      await tester.tap(find.text('Instant Lot'));

      // Navigation & selection happens immediately without waiting for API
      expect(controller.selectedLot.value?.lot_id, 'lot-instant-1');
      expect(controller.selectedFacilityId.value, 'fac-instant-1');
      expect(controller.scanId, isNot('-1'));
      expect(controller.isLoading.value, true);

      // Allow async fetchScansForLot to complete its dio call
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Clean up
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });
  });
}
