import 'package:get/get.dart';
import 'package:hlpi/data/database/dao/parking_dao.dart';
import 'package:hlpi/data/networking/api_service.dart';
import 'package:hlpi/data/repositories/auth_repository.dart';
import 'package:hlpi/data/database/app_database.dart';
import 'package:hlpi/presentation/controllers/parking_config_controller.dart'; // Changed to GetX Controller

import '../data/database/dao/ScanObjectDao.dart';
import '../data/database/dao/user_dao.dart';
import '../data/repositories/ScanObjectRepository.dart';
import '../data/repositories/parking_repository.dart';
import '../presentation/controllers/FacilityController.dart';
import '../presentation/controllers/auth_controller.dart';

class DependencyInjection {
  static Future<void> init() async {
    final appDatabase =
    await $FloorAppDatabase.databaseBuilder('app_database.db').build();
    Get.put<AppDatabase>(appDatabase);

    // Register DAOs
    Get.put<UserDao>(appDatabase.userDao);
    Get.put<ParkingDao>(appDatabase.parkingDao);
    Get.put<ScanObjectDao>(appDatabase.scanObjectDao);

    // Register services
    Get.put<ApiService>(ApiService());

    // Register repositories
    Get.put<AuthRepository>(
        AuthRepository(Get.find<ApiService>(), Get.find<UserDao>()));

    Get.put<ParkingRepository>(
        ParkingRepository(Get.find<ApiService>(), Get.find<ParkingDao>()));

    Get.put<ScanObjectRepository>(
        ScanObjectRepository(Get.find<ScanObjectDao>()));

    // Register controllers
    // Get.put<AuthController>(AuthController(Get.find<AuthRepository>()));

    // Get.put<FacilityController>(FacilityController(
    //     Get.find<ParkingRepository>(),
    //     Get.find<AuthRepository>(),
    //     Get.find<ScanObjectRepository>()));

    Get.put<ParkingConfigController>(ParkingConfigController(
        Get.find<ParkingRepository>(), Get.find<AuthRepository>()));
  }
}
