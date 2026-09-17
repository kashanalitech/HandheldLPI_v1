import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../data/repositories/ScanObjectRepository.dart';
import '../../data/repositories/parking_repository.dart';
import '../screens/facility_screen.dart';

class AuthController extends GetxController {
  final AuthRepository authRepository;
  final ParkingRepository parkingConfigRepository;
  final ScanObjectRepository _scanObjectRepository;

  AuthController(this.authRepository, this.parkingConfigRepository,
      this._scanObjectRepository);

  final focusNode1 = FocusNode().obs;
  final focusNode2 = FocusNode().obs;
  final emailController = TextEditingController().obs;
  final passwordController = TextEditingController().obs;
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  var isLoading = false.obs;
  var errorMessage = ''.obs;

  void login() {
    isLoading.value = true;
    errorMessage.value = '';

    authRepository
        .login(emailController.value.text, passwordController.value.text)
        .then((value) {
      clearAllDataAndNavigate();
    }).onError((error, stackTrace) {
      isLoading.value = false;
      errorMessage.value = error.toString().split("error_Exception:").last;
      print("API Error: $error");
      print(error.toString());
    });
  }

  void clearAllDataAndNavigate() {
    isLoading.value = false;
    try {
      parkingConfigRepository.logoutParkingConfigs();
      _scanObjectRepository.logoutScanObject();
      Get.delete<AuthController>();
      Get.offNamed(FacilityScreen.id);
    } catch (error) {
      print('Error clearing data: $error');
      errorMessage.value = error.toString();
    }
  }
}