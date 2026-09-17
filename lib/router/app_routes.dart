import 'package:flutter/material.dart';
import '../presentation/screens/camera_screen.dart';
import '../presentation/screens/area_screen.dart';
import '../presentation/screens/facility_screen.dart';
import '../presentation/screens/levels_screen.dart';
import '../presentation/screens/login_screen.dart';
import '../presentation/screens/new_parking_config.dart';
import '../presentation/screens/parking_config.dart';
import '../presentation/screens/parking_config_screen.dart';
import '../presentation/screens/row_screen.dart';
import '../presentation/screens/spaces_screen.dart';

class AppRoutes {
  static Map<String, WidgetBuilder> routes = {
    LoginScreen.id: (context) => LoginScreen(),
    AreaScreen.id: (context) => const AreaScreen(),
    FacilityScreen.id: (context) => const FacilityScreen(),
    LevelsScreen.id: (context) => const LevelsScreen(),
    RowScreen.id: (context) => const RowScreen(),
    SpacesScreen.id: (context) => const SpacesScreen(),
    CameraScreen.id: (context) => CameraScreen(),
    NewParkingConfig.id: (context) => NewParkingConfig(
        facilityId: ModalRoute.of(context)?.settings.arguments as String),
    ParkingConfigScreen.id: (context) => ParkingConfigScreen(
        facilityId: ModalRoute.of(context)?.settings.arguments as String),
    ParkingConfig.id: (context) => ParkingConfig(
        facilityId: ModalRoute.of(context)?.settings.arguments as String),
  };
}