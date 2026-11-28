import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hlpi/data/models/parking_config_model.dart';
import 'package:hlpi/data/repositories/parking_repository.dart';
import 'package:hlpi/data/repositories/auth_repository.dart';
import 'package:hlpi/data/repositories/ScanObjectRepository.dart';
import 'package:hlpi/data/database/app_database.dart';
import 'package:hlpi/presentation/controllers/FacilityController.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockParkingRepository implements ParkingRepository {
  List<ParkingConfigModel> mockFacilities = [];
  bool shouldThrow = false;

  @override
  Future<List<ParkingConfigModel>> downloadParkingConfig(bool isRefresh) async {
    if (shouldThrow) {
      throw Exception('Connection failed');
    }
    return mockFacilities;
  }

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

class MockAppDatabase implements AppDatabase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    Get.put<AppDatabase>(MockAppDatabase());
  });

  group('Step 3 - Facilities Response Parsing & Display Tests', () {
    test('parses JSON response and maps active parking lots into FacilityController state', () async {
      final jsonResponse = [
        {
          "facility_id": "b18d73de-1bf8-4e0c-a65d-31403b192bc9_20251028060113459",
          "facility_name": "Lot 39",
          "facility_desc": "Lot 39",
          "levels": [
            {"level_id": "27922cb", "level_name": "Level 1"}
          ],
          "rows": []
        },
        {
          "facility_id": "fac_visitor_deck",
          "facility_name": "Visitor Deck",
          "facility_desc": "Central parking",
          "lots": [
            {"lot_id": "lot_v1", "lot_name": "Visitor Deck North"},
            {"lot_id": "lot_v2", "lot_name": "Visitor Deck South"}
          ]
        }
      ];

      final parsed = jsonResponse.map((j) => ParkingConfigModel.fromJson(j)).toList();
      expect(parsed.length, equals(2));
      // First facility has no nested lots, top-level facility mapped as primary lot
      expect(parsed[0].lots.length, equals(1));
      expect(parsed[0].lots[0].lot_id, equals("b18d73de-1bf8-4e0c-a65d-31403b192bc9_20251028060113459"));
      expect(parsed[0].lots[0].lot_name, equals("Lot 39"));

      // Second facility has 2 nested lots
      expect(parsed[1].lots.length, equals(2));
      expect(parsed[1].lots[0].lot_name, equals("Visitor Deck North"));
      expect(parsed[1].lots[1].lot_name, equals("Visitor Deck South"));

      final mockRepo = MockParkingRepository();
      mockRepo.mockFacilities = parsed;

      String? loggedMessage;
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null && message.contains('REAL FACILITIES & LOTS LOADED')) {
          loggedMessage = message;
        }
      };

      final controller = FacilityController(
        mockRepo,
        MockAuthRepository(),
        MockScanObjectRepository(),
      );

      await controller.loadFacilities(false);

      expect(controller.facilities.length, equals(2));
      // 1 from Lot 39 + 2 from Visitor Deck = 3 total lots
      expect(controller.lots.length, equals(3));
      expect(controller.allLots.length, equals(3));
      expect(controller.errorMessage.isEmpty, isTrue);

      expect(
        loggedMessage,
        equals('--- REAL FACILITIES & LOTS LOADED: 3 lots ---'),
      );

      debugPrint = originalDebugPrint;
    });

    test('handles empty facilities list with fallback state and logs 0 lots', () async {
      final mockRepo = MockParkingRepository();
      mockRepo.mockFacilities = [];

      String? loggedMessage;
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null && message.contains('REAL FACILITIES & LOTS LOADED')) {
          loggedMessage = message;
        }
      };

      final controller = FacilityController(
        mockRepo,
        MockAuthRepository(),
        MockScanObjectRepository(),
      );

      await controller.loadFacilities(false);

      expect(controller.facilities.isEmpty, isTrue);
      expect(controller.lots.isEmpty, isTrue);
      expect(controller.errorMessage.isEmpty, isTrue);
      expect(
        loggedMessage,
        equals('--- REAL FACILITIES & LOTS LOADED: 0 lots ---'),
      );

      debugPrint = originalDebugPrint;
    });

    test('handles error state properly when download fails', () async {
      final mockRepo = MockParkingRepository();
      mockRepo.shouldThrow = true;

      final controller = FacilityController(
        mockRepo,
        MockAuthRepository(),
        MockScanObjectRepository(),
      );

      await controller.loadFacilities(false);

      expect(controller.facilities.isEmpty, isTrue);
      expect(controller.lots.isEmpty, isTrue);
      expect(controller.errorMessage.isNotEmpty, isTrue);
      expect(controller.errorMessage.value, contains('Connection failed'));
    });
  });
}
