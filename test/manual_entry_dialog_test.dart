import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
import 'package:hlpi/presentation/dialogs/manual_entry_dialog.dart';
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
PLATE_RECOGNIZER_TOKEN=ae1147afa178966ea6ebdf5b2f1b4366aa361a5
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

  group('FacilityController.addManualVehicle', () {
    test('Immediately updates vehiclesData without blocking for backend sync', () async {
      final controller = createController();

      expect(controller.vehiclesData.isEmpty, true);

      // Call addManualVehicle
      await controller.addManualVehicle(
        plate: 'MANUAL-999',
        state: 'US-CA',
        latitude: 37.7749,
        longitude: -122.4194,
      );

      // Verify that reactive vehiclesData has the new vehicle immediately
      expect(controller.vehiclesData.length, 1);
      final added = controller.vehiclesData.first;
      expect(added.plateNumber, 'MANUAL-999');
      expect(added.state, 'US-CA');
      expect(added.isManualEntry, true);
      expect(added.latitude, 37.7749);
      expect(added.longitude, -122.4194);

      controller.onClose();
    });
  });

  group('ManualEntryDialog UI Test', () {
    testWidgets('Clicking Save closes dialog instantly without hanging on Saving...',
        (WidgetTester tester) async {
      final controller = createController();

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                key: const Key('open_dialog_btn'),
                onPressed: () => showManualEntryDialog(ctx),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      // Open dialog
      await tester.tap(find.byKey(const Key('open_dialog_btn')));
      await tester.pumpAndSettle();

      // Verify dialog is visible
      expect(find.text('Manual Vehicle Entry'), findsOneWidget);
      expect(find.text('Save Vehicle'), findsOneWidget);

      // Enter plate number
      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);
      await tester.enterText(textFieldFinder, 'INSTANT123');
      await tester.pump();

      // Click Save Vehicle
      await tester.tap(find.text('Save Vehicle'));

      // Pump 1 frame to allow Get.back() to process
      await tester.pumpAndSettle();

      // The dialog MUST be closed immediately
      expect(find.text('Manual Vehicle Entry'), findsNothing);
      expect(find.text('Save Vehicle'), findsNothing);

      // And the controller's reactive vehiclesData must already contain the vehicle!
      expect(controller.vehiclesData.length, 1);
      expect(controller.vehiclesData.first.plateNumber, 'INSTANT123');

      controller.onClose();
    });

    testWidgets('Empty plate displays error and keeps dialog open',
        (WidgetTester tester) async {
      final controller = createController();

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                key: const Key('open_dialog_btn'),
                onPressed: () => showManualEntryDialog(ctx),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      // Open dialog
      await tester.tap(find.byKey(const Key('open_dialog_btn')));
      await tester.pumpAndSettle();

      // Click Save Vehicle with empty plate
      await tester.tap(find.text('Save Vehicle'));
      await tester.pumpAndSettle();

      // Error must be displayed and dialog stays open
      expect(find.text('Please enter a plate number'), findsOneWidget);
      expect(find.text('Manual Vehicle Entry'), findsOneWidget);

      controller.onClose();
    });
  });
}
