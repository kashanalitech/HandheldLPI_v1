import 'package:flutter/material.dart';
import '../presentation/screens/camera_screen.dart';
import '../presentation/screens/facility_screen.dart';
import '../presentation/screens/login_screen.dart';
import '../presentation/screens/plates_list_screen.dart';
import '../presentation/screens/single_scan_screen.dart';

class AppRoutes {
  static Map<String, WidgetBuilder> routes = {
    LoginScreen.id: (context) => const LoginScreen(),
    FacilityScreen.id: (context) => const FacilityScreen(),
    PlatesListScreen.id: (context) => const PlatesListScreen(),
    CameraScreen.id: (context) => CameraScreen(),
    SingleScanScreen.id: (context) => const SingleScanScreen(),
  };
}