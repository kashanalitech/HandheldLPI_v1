import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hlpi/presentation/controllers/auth_controller.dart';
import '../../core/Helper.dart';
import '../../core/helper_text.dart';
import '../../data/database/shared_preference/UserPreference.dart';
import '../../data/networking/api_service.dart';
import '../../data/repositories/ScanObjectRepository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/parking_repository.dart';
import '../../theme/colors.dart';
import '../../theme/text_theme.dart';
import '../widgets/edit_text.dart';
import '../widgets/filled_button.dart';

class LoginScreen extends StatefulWidget {
  static const String id = 'LoginScreen';

  LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // final AuthController authController = Get.find<AuthController>();
  final AuthController authController = Get.put<AuthController>(AuthController(
      Get.find<AuthRepository>(),
      Get.find<ParkingRepository>(),
      Get.find<ScanObjectRepository>()));

  @override
  void initState() {
    super.initState();
    checkBaseUrlConfiguration();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  // height: Helper.getHeight(context) * 0.13,
                  width: Helper.getWidth(context),
                  alignment: Alignment.center,
                  child: Text(
                    HelperText.HandheldLPI,
                    style: CustomTextStyle.large(context),
                  ),
                ),
                Container(
                  width: Helper.getWidth(context) * 0.7,
                  margin: EdgeInsets.symmetric(
                    horizontal: Helper.getWidth(context) * 0.01,
                    vertical: Helper.getHeight(context) * 0.02,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: Helper.getWidth(context) * 0.03,
                    vertical: Helper.getHeight(context) * 0.04,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: blue),
                    borderRadius: BorderRadius.circular(15),
                    color: Colors.white,
                  ),
                  child: Obx(() {
                    return Form(
                      key: authController.formKey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            HelperText.Login,
                            style: CustomTextStyle.large(context),
                          ),
                          SizedBox(
                            height: 10,
                          ),
                          emailUsernameWidget(context, authController),
                          SizedBox(
                            height: 5,
                          ),
                          passwordWidget(context, authController),
                          SizedBox(
                            height: 10,
                          ),
                          loginButtonWidget(authController),
                          SizedBox(
                            height: 10,
                          ),
                          Obx(() {
                            if (authController.isLoading.value) {
                              return const Center(child: CircularProgressIndicator());
                            } else if (authController.errorMessage.isNotEmpty) {
                              return Text(
                                authController.errorMessage.value,
                                style: TextStyle(color: Colors.red),
                              );
                            }
                            return SizedBox
                                .shrink(); // Return an empty widget if no error
                          }),
                        ],
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showBaseUrlDialog() {
    TextEditingController urlController =
        TextEditingController(text: "${ApiService.baseUrl}");

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              scrollable: true,
              title: Text("Configure Base URL"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Enter the base URL for API requests:"),
                  SizedBox(height: 10),
                  TextFormField(
                    controller: urlController,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      label: Text("http://xxxxx.com:xxxx"),
                      errorText: errorText, // Dynamically update error text
                    ),
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    onChanged: (value) {
                      setState(() {
                        errorText = null; // Reset error on change
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    String url = urlController.text.trim();
                    if (!_isValidUrl(url)) {
                      setState(() {
                        errorText =
                            "Enter a valid HTTP URL"; // Now it updates correctly
                      });
                    } else {
                      await UserPreference.saveString(UserPreference.keyBaseUrl, url);
                      ApiService.baseUrl = url;
                      Navigator.pop(context);
                      // await UserPreference.saveString('baseUrl', url);
                    }
                  },
                  child: Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // bool _isValidUrl(String url) {
  //   return Uri.tryParse(url)?.hasScheme == true && url.startsWith("https://");
  // }
  bool _isValidUrl(String url) {
    return Uri.tryParse(url)?.isAbsolute == true && url.startsWith("");
  }

  Widget loginButtonWidget(AuthController authController) {
    return Stack(
      children: [
        Align(
          alignment: Alignment.center,
          child: CustomFilledButton(
            text: 'Login',
            onPressed: () {
              if (ApiService.baseUrl.isEmpty) {
                _showBaseUrlDialog();
                return;
              }
              if (authController.formKey.currentState?.validate() ?? false) {
                authController.login();
              }
            },
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: InkWell(
            onTap: () {
              _showBaseUrlDialog();
            },
            child: Text("Configure Base Url",
                style: TextStyle(fontSize: 12, color: blue)),
          ),
        )
      ],
    );
  }

  Widget passwordWidget(BuildContext context, AuthController authController) {
    return SizedBox(
      height: 80,
      child: EditText(
        obscureText: true,
        controller: authController.passwordController.value,
        labelText: 'Password',
        focusNode: authController.focusNode2.value,
        prefixIcon: Icons.password,
        validator: (String? value) {
          if (value == null || value.isEmpty) {
            return 'Please enter your Password';
          }
          if (value.length < 8) {
            return 'Password must be at least 8 characters';
          }
          return null;
        },
      ),
    );
  }

  Widget emailUsernameWidget(
      BuildContext context, AuthController authController) {
    return SizedBox(
      height: 80,
      child: EditText(
        controller: authController.emailController.value,
        labelText: 'Email/Username',
        focusNode: authController.focusNode1.value,
        prefixIcon: Icons.email,
        validator: (String? value) {
          if (value == null || value.isEmpty) {
            return 'Please enter your email/username';
          }
          if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value) &&
              !RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
            return 'Please enter a valid email or username';
          }
          return null;
        },
      ),
    );
  }

  void checkBaseUrlConfiguration() {
    Future.delayed(Duration.zero, () {
      if (ApiService.baseUrl.isEmpty) _showBaseUrlDialog();
    });
  }
}