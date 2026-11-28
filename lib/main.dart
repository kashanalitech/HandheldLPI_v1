import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:hlpi/presentation/service/InactivityService.dart';
import 'package:hlpi/presentation/screens/facility_screen.dart';
import 'package:hlpi/presentation/screens/login_screen.dart';
import 'package:hlpi/router/app_routes.dart';

import 'core/config/api_config.dart';
import 'data/database/shared_preference/UserPreference.dart';
import 'data/networking/api_service.dart';
import 'di/get_it.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  debugPrint('[ApiConfig] Plate Recognizer URL: ${ApiConfig.plateRecognizerUrl}');

  // Lock orientation strictly to portrait mode
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await DependencyInjection.init();

  bool? isLoggedIn = await UserPreference.getBool(UserPreference.keyIsLoggedIn);
  String? savedBaseUrl =
      await UserPreference.getString(UserPreference.keyBaseUrl);
  if (savedBaseUrl == null ||
      savedBaseUrl.isEmpty ||
      savedBaseUrl.contains('api.izcloud.com')) {
    savedBaseUrl = ApiConfig.baseUrl.isNotEmpty &&
            !ApiConfig.baseUrl.contains('api.izcloud.com')
        ? ApiConfig.baseUrl
        // : "http://mobile.test.iz-cloud.com:40301";
        : "https://devinventory.iz-cloud.com:39443";
    await UserPreference.saveString(UserPreference.keyBaseUrl, savedBaseUrl);
  }
  ApiService.baseUrl = savedBaseUrl;

  String initialRoute = isLoggedIn == true ? FacilityScreen.id : LoginScreen.id;

  await Get.putAsync(() async => InactivityService()..startTracking());

  runApp(MyApp(initialRoute: initialRoute));
}

class MyApp extends StatefulWidget {
  final String initialRoute;

  const MyApp({required this.initialRoute});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance?.addObserver(this);  // Listen to app lifecycle changes
  }

  @override
  void dispose() {
    WidgetsBinding.instance?.removeObserver(this);  // Stop observing lifecycle
    super.dispose();
  }

  // Handle app lifecycle state changes
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // When app comes to foreground, update the remaining time
      Get.find<InactivityService>().onAppResume();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.find<InactivityService>().userInteractionDetected(),
      onPanDown: (_) => Get.find<InactivityService>().userInteractionDetected(),
      behavior: HitTestBehavior.translucent,
      child: GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Handheld LPI App',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        routes: AppRoutes.routes,
        initialRoute: widget.initialRoute,
        builder: (context, child) {
          final inactivityService = Get.find<InactivityService>();
          return Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              children: [
                child!,
                // Obx(() {
                //   final seconds = inactivityService.remainingSeconds.value;
                //   final formatted = Duration(seconds: seconds)
                //       .toString()
                //       .split('.')
                //       .first
                //       .padLeft(8, "0");
                //   return Positioned(
                //     right: 20,
                //     bottom: 20,
                //     child: Container(
                //       padding: const EdgeInsets.all(8),
                //       decoration: BoxDecoration(
                //         color: Colors.black.withOpacity(0.6),
                //         borderRadius: BorderRadius.circular(8),
                //       ),
                //       child: Text(
                //         "Inactivity Timeout: $formatted",
                //         style: const TextStyle(
                //             color: Colors.white, fontSize: 14),
                //       ),
                //     ),
                //   );
                // }),
              ],
            ),
          );
        },
      ),
    );
  }
}