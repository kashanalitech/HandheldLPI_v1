import 'package:get/get.dart';
import 'package:hlpi/data/database/dao/parking_dao.dart';
import 'package:hlpi/data/networking/api_service.dart';
import 'package:hlpi/data/networking/plate_recognizer_service.dart';
import 'package:hlpi/data/repositories/auth_repository.dart';
import 'package:hlpi/data/database/app_database.dart';

import 'package:sqflite/sqflite.dart' as sqflite;
import '../data/database/database_migrations.dart';
import '../data/database/dao/ScanObjectDao.dart';
import '../data/database/dao/user_dao.dart';
import '../data/repositories/ScanObjectRepository.dart';
import '../data/repositories/parking_repository.dart';

import '../presentation/controllers/FacilityController.dart';
import '../presentation/controllers/auth_controller.dart';

class DependencyInjection {
  static Future<void> init() async {
    AppDatabase appDatabase;
    try {
      appDatabase = await $FloorAppDatabase
          .databaseBuilder('app_database.db')
          .addMigrations(databaseMigrations)
          .build();
    } catch (e) {
      // In development phase, if migration fails due to stale/incompatible local schema,
      // reset database file and rebuild fresh with new schema.
      final dbPath = await sqflite.getDatabasesPath();
      final path = '$dbPath/app_database.db';
      await sqflite.deleteDatabase(path);
      appDatabase = await $FloorAppDatabase
          .databaseBuilder('app_database.db')
          .build();
    }
    Get.put<AppDatabase>(appDatabase);

    // Register DAOs
    Get.put<UserDao>(appDatabase.userDao);
    Get.put<ParkingDao>(appDatabase.parkingDao);
    Get.put<ScanObjectDao>(appDatabase.scanObjectDao);

    // Register services
    Get.put<ApiService>(ApiService());
    Get.put<PlateRecognizerService>(PlateRecognizerService());

    // Register repositories
    Get.put<AuthRepository>(
        AuthRepository(Get.find<ApiService>(), Get.find<UserDao>()));

    Get.put<ParkingRepository>(
        ParkingRepository(Get.find<ApiService>(), Get.find<ParkingDao>()));

    Get.put<ScanObjectRepository>(
        ScanObjectRepository(Get.find<ScanObjectDao>()));

    // Register controllers
    Get.lazyPut<FacilityController>(
      () => FacilityController(
        Get.find<ParkingRepository>(),
        Get.find<AuthRepository>(),
        Get.find<ScanObjectRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<AuthController>(
      () => AuthController(
        Get.find<AuthRepository>(),
        Get.find<ParkingRepository>(),
        Get.find<ScanObjectRepository>(),
      ),
      fenix: true,
    );
  }
}
