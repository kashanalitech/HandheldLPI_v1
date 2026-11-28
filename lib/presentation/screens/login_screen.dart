import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hlpi/presentation/controllers/auth_controller.dart';
import '../../core/ImageConstant.dart';
import '../../core/helper_text.dart';
import '../../data/database/shared_preference/UserPreference.dart';
import '../../data/networking/api_service.dart';
import '../../data/repositories/ScanObjectRepository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/parking_repository.dart';
import '../../theme/colors.dart';
import 'facility_screen.dart';

class LoginScreen extends StatefulWidget {
  static const String id = 'LoginScreen';

  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthController authController = Get.isRegistered<AuthController>()
      ? Get.find<AuthController>()
      : Get.put<AuthController>(
          AuthController(
            Get.find<AuthRepository>(),
            Get.find<ParkingRepository>(),
            Get.find<ScanObjectRepository>(),
          ),
          permanent: true,
        );

  bool _isPasswordVisible = false;
  bool _rememberTerminal = true;

  @override
  void initState() {
    super.initState();
    // Strictly lock orientation to portrait
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    if (ApiService.baseUrl.isEmpty || ApiService.baseUrl.contains('api.izcloud.com')) {
      ApiService.baseUrl = "https://devinventory.iz-cloud.com:39443";
      // ApiService.baseUrl = "http://mobile.test.iz-cloud.com:40301";
      // ApiService.baseUrl = "https://sia.iz-cloud.com:39443";
      UserPreference.saveString(UserPreference.keyBaseUrl, ApiService.baseUrl);
    }
    checkBaseUrlConfiguration();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = screenWidth > 520 ? 460.0 : screenWidth * 0.92;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Hero Branding Header
                _buildHeroHeader(),
                const SizedBox(height: 24),

                // Main Login Card
                Container(
                  width: cardWidth,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: blue.withOpacity(0.08),
                        blurRadius: 32,
                        offset: const Offset(0, 12),
                      ),
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Obx(() {
                    return Form(
                      key: authController.formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Card Header & Subtitle
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: blue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.shield_rounded,
                                  color: blue,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "Operator Sign In",
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0F172A),
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "Authenticate terminal session",
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.blueGrey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Username / Email Field
                          _buildEmailUsernameField(),
                          const SizedBox(height: 16),

                          // Password Field with Visibility Toggle
                          _buildPasswordField(),
                          // const SizedBox(height: 12),

                          // Session Options (Remember & Security)
                          // _buildSessionOptionsRow(),
                          const SizedBox(height: 25),

                          // Primary Action Button
                          _buildPrimaryLoginButton(),

                          // Quick Demo Bypass Button (for fast testing & offline field demo)
                          // const SizedBox(height: 12),
                          // _buildQuickDemoButton(),

                          // Dynamic Error Message Banner
                          if (authController.errorMessage.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _buildErrorMessageBanner(
                              authController.errorMessage.value,
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 20),

                // Server Endpoint Configuration Bar
                _buildServerEndpointCard(cardWidth),

                const SizedBox(height: 24),

                // Terminal Telemetry Footer
                // _buildTerminalFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Top Hero Section with App Emblem, Title & Live Status Indicator
  Widget _buildHeroHeader() {
    return Column(
      children: [
        // Glowing App Icon Container
        // Container(
        //   width: 84,
        //   height: 84,
        //   padding: const EdgeInsets.all(16),
        //   decoration: BoxDecoration(
        //     color: Colors.white,
        //     shape: BoxShape.circle,
        //     border: Border.all(
        //       color: blue.withOpacity(0.25),
        //       width: 2,
        //     ),
        //     boxShadow: [
        //       BoxShadow(
        //         color: blue.withOpacity(0.18),
        //         blurRadius: 20,
        //         offset: const Offset(0, 8),
        //       ),
        //     ],
        //   ),
        //   child: Image.asset(
        //     ImageConstant.imgLogo,
        //     fit: BoxFit.contain,
        //     errorBuilder: (context, error, stackTrace) => Icon(
        //       Icons.directions_car_filled,
        //       size: 40,
        //       color: blue,
        //     ),
        //   ),
        // ),
        // const SizedBox(height: 14),

        // Brand Title
        Text(
          HelperText.HandheldLPI,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 4),

        // Subtitle
        Text(
          "License Plate Inventory & Patrol Terminal",
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.blueGrey.shade600,
            letterSpacing: 0.1,
          ),
        ),
        // const SizedBox(height: 12),

        // Live Gateway / Status Indicator Pill
        // Container(
        //   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        //   decoration: BoxDecoration(
        //     color: const Color(0xFFECFDF5),
        //     borderRadius: BorderRadius.circular(20),
        //     border: Border.all(
        //       color: const Color(0xFFA7F3D0),
        //       width: 1,
        //     ),
        //   ),
        //   child: Row(
        //     mainAxisSize: MainAxisSize.min,
        //     children: [
        //       Container(
        //         width: 8,
        //         height: 8,
        //         decoration: const BoxDecoration(
        //           color: Color(0xFF10B981),
        //           shape: BoxShape.circle,
        //         ),
        //       ),
        //       const SizedBox(width: 7),
        //       const Text(
        //         "SYSTEM ACTIVE • SECURE TERMINAL",
        //         style: TextStyle(
        //           fontSize: 11,
        //           fontWeight: FontWeight.w700,
        //           color: Color(0xFF065F46),
        //           letterSpacing: 0.6,
        //         ),
        //       ),
        //     ],
        //   ),
        // ),
      ],
    );
  }

  /// Email / Username Input Field
  Widget _buildEmailUsernameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Username / Email",
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: authController.emailController.value,
          focusNode: authController.focusNode1.value,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Color(0xFF0F172A),
          ),
          decoration: InputDecoration(
            hintText: "Enter email or badge username",
            hintStyle: TextStyle(
              fontSize: 14,
              color: Colors.blueGrey.shade300,
            ),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            prefixIcon: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(
                Icons.person_outline_rounded,
                color: blue,
                size: 20,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 44),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: blue, width: 1.8),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFEF4444)),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.8),
            ),
          ),
          validator: (String? value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter your email or username';
            }
            return null;
          },
        ),
      ],
    );
  }

  /// Password Input Field with Show/Hide Eye Toggle
  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Password",
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: authController.passwordController.value,
          focusNode: authController.focusNode2.value,
          obscureText: !_isPasswordVisible,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _handleLoginSubmission(),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Color(0xFF0F172A),
          ),
          decoration: InputDecoration(
            hintText: "Enter your account password",
            hintStyle: TextStyle(
              fontSize: 14,
              color: Colors.blueGrey.shade300,
            ),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            prefixIcon: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(
                Icons.lock_outline_rounded,
                color: blue,
                size: 20,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 44),
            suffixIcon: IconButton(
              icon: Icon(
                _isPasswordVisible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: Colors.blueGrey.shade400,
                size: 20,
              ),
              onPressed: () {
                setState(() {
                  _isPasswordVisible = !_isPasswordVisible;
                });
              },
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: blue, width: 1.8),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFEF4444)),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.8),
            ),
          ),
          validator: (String? value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter your password';
            }
            // if (value.length < 6) {
            //   return 'Password must be at least 6 characters';
            // }
            return null;
          },
        ),
      ],
    );
  }

  /// Session Remember & Hardware Info Row
  // Widget _buildSessionOptionsRow() {
  //   return Row(
  //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //     children: [
  //       InkWell(
  //         borderRadius: BorderRadius.circular(8),
  //         onTap: () {
  //           setState(() {
  //             _rememberTerminal = !_rememberTerminal;
  //           });
  //         },
  //         child: Padding(
  //           padding: const EdgeInsets.symmetric(vertical: 4),
  //           child: Row(
  //             children: [
  //               SizedBox(
  //                 width: 20,
  //                 height: 20,
  //                 child: Checkbox(
  //                   value: _rememberTerminal,
  //                   activeColor: blue,
  //                   shape: RoundedRectangleBorder(
  //                     borderRadius: BorderRadius.circular(4),
  //                   ),
  //                   onChanged: (val) {
  //                     setState(() {
  //                       _rememberTerminal = val ?? true;
  //                     });
  //                   },
  //                 ),
  //               ),
  //               const SizedBox(width: 8),
  //               const Text(
  //                 "Remember Terminal",
  //                 style: TextStyle(
  //                   fontSize: 12,
  //                   fontWeight: FontWeight.w500,
  //                   color: Color(0xFF475569),
  //                 ),
  //               ),
  //             ],
  //           ),
  //         ),
  //       ),
  //       InkWell(
  //         borderRadius: BorderRadius.circular(6),
  //         onTap: _showBaseUrlDialog,
  //         child: Padding(
  //           padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
  //           child: Row(
  //             children: [
  //               Icon(Icons.tune_rounded, size: 14, color: blue),
  //               const SizedBox(width: 4),
  //               Text(
  //                 "Gateway",
  //                 style: TextStyle(
  //                   fontSize: 12,
  //                   fontWeight: FontWeight.w600,
  //                   color: blue,
  //                 ),
  //               ),
  //             ],
  //           ),
  //         ),
  //       ),
  //     ],
  //   );
  // }

  /// Primary Sign In CTA Button with Loading State
  Widget _buildPrimaryLoginButton() {
    return Obx(() {
      final isLoading = authController.isLoading.value;

      return Container(
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            colors: isLoading
                ? [blue.withOpacity(0.6), blue.withOpacity(0.6)]
                : [blue, const Color(0xFF085B73)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: blue.withOpacity(0.32),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: isLoading ? null : _handleLoginSubmission,
            child: Center(
              child: isLoading
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.2,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          "Authenticating...",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(
                          Icons.login_rounded,
                          size: 19,
                          color: Colors.white,
                        ),
                        SizedBox(width: 8),
                        Text(
                          "Sign In to Terminal",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      );
    });
  }

  /// Quick Demo / Development Bypass Button
  Widget _buildQuickDemoButton() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFCBD5E1),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            // Direct navigation without requiring credentials during development
            Get.offNamed(FacilityScreen.id);
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.flash_on_rounded,
                size: 16,
                color: Colors.blueGrey.shade700,
              ),
              const SizedBox(width: 6),
              Text(
                "Quick Field Demo (Skip Sign In)",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.blueGrey.shade800,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: Colors.blueGrey.shade600,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Handles authenticated login submission
  void _handleLoginSubmission() {
    if (ApiService.baseUrl.trim().isEmpty) {
      _showBaseUrlDialog();
      return;
    }

    if (authController.formKey.currentState?.validate() ?? false) {
      authController.login();
    }
  }

  /// Modern Error Message Banner
  Widget _buildErrorMessageBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFECACA),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFFB91C1C),
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Server Endpoint Status & Configuration Card
  Widget _buildServerEndpointCard(double width) {
    final baseUrl = ApiService.baseUrl.trim();
    final isConfigured = baseUrl.isNotEmpty;

    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isConfigured
                  ? blue.withOpacity(0.1)
                  : const Color(0xFFFEF3C7),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.dns_rounded,
              size: 18,
              color: isConfigured ? blue : const Color(0xFFD97706),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "SERVER GATEWAY URL",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isConfigured ? baseUrl : "BaseUrl Not Set (Tap to configure)",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isConfigured
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFB45309),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: _showBaseUrlDialog,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: blue.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: blue.withOpacity(0.25),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 13, color: blue),
                  const SizedBox(width: 4),
                  Text(
                    "Config",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: blue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Terminal Telemetry Footer
  // Widget _buildTerminalFooter() {
  //   return Column(
  //     children: [
  //       Row(
  //         mainAxisAlignment: MainAxisAlignment.center,
  //         children: [
  //           Icon(
  //             Icons.lock_outline_rounded,
  //             size: 13,
  //             color: Colors.blueGrey.shade400,
  //           ),
  //           const SizedBox(width: 6),
  //           Text(
  //             "256-Bit SSL Encrypted Patrol Session",
  //             style: TextStyle(
  //               fontSize: 12,
  //               fontWeight: FontWeight.w500,
  //               color: Colors.blueGrey.shade500,
  //             ),
  //           ),
  //         ],
  //       ),
  //       const SizedBox(height: 4),
  //       Text(
  //         "Handheld LPI Mobile Terminal • Build v1.1.7",
  //         style: TextStyle(
  //           fontSize: 11,
  //           fontWeight: FontWeight.w400,
  //           color: Colors.blueGrey.shade400,
  //         ),
  //       ),
  //     ],
  //   );
  // }

  /// Modern Server Endpoint Configuration Dialog
  void _showBaseUrlDialog() async {
    String initialUrl = ApiService.baseUrl;
    if (initialUrl.isEmpty || initialUrl.contains('api.izcloud.com')) {
      // initialUrl = "https://sia.iz-cloud.com:39443";
      // initialUrl = "http://mobile.test.iz-cloud.com:40301";
      initialUrl = "https://devinventory.iz-cloud.com:39443";
    }
    final TextEditingController urlController =
        TextEditingController(text: initialUrl);
    final String currentTenant =
        await UserPreference.getString(UserPreference.keyTenantId) ?? "14";
    final TextEditingController tenantController =
        TextEditingController(text: currentTenant.isEmpty ? "14" : currentTenant);

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 16,
              child: Container(
                padding: const EdgeInsets.all(22),
                constraints: const BoxConstraints(maxWidth: 420),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SingleChildScrollView(
                  child: Column(
                     mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Dialog Header
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: blue.withOpacity(0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.settings_ethernet_rounded,
                              color: blue,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Configure Gateway",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  "LPI Server Base URL",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Instruction
                      const Text(
                        "Enter the HTTP / HTTPS server address and port for OCR vehicle inventory queries:",
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF475569),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Quick Preset Chips
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          // ActionChip(
                          //   label: const Text("Mobile Test (:40301)", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                          //   avatar: const Icon(Icons.cloud_done_rounded, size: 14),
                          //   backgroundColor: const Color(0xFFF1F5F9),
                          //   onPressed: () {
                          //     setState(() {
                          //       // urlController.text = "https://sia.iz-cloud.com:39443";
                          //       urlController.text = "http://mobile.test.iz-cloud.com:40301";
                          //       errorText = null;
                          //     });
                          //   },
                          // ),
                          // ActionChip(
                          //   label: const Text("SIA Cloud (:39443)", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                          //   avatar: const Icon(Icons.lock_outline_rounded, size: 14),
                          //   backgroundColor: const Color(0xFFF1F5F9),
                          //   onPressed: () {
                          //     setState(() {
                          //       urlController.text = "http://mobile.test.iz-cloud.com:40301";
                          //       errorText = null;
                          //     });
                          //   },
                          // ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Base URL Text Field
                      TextFormField(
                        controller: urlController,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F172A),
                        ),
                        decoration: InputDecoration(
                          labelText: "Server Base URL",
                          hintText: "http://192.168.1.100:8080",
                          errorText: errorText,
                          prefixIcon: Icon(
                            Icons.link_rounded,
                            color: blue,
                            size: 18,
                          ),
                          suffixIcon: urlController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 16),
                                  onPressed: () {
                                    setState(() {
                                      urlController.clear();
                                      errorText = null;
                                    });
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: blue, width: 1.8),
                          ),
                        ),
                        onChanged: (value) {
                          if (errorText != null) {
                            setState(() {
                              errorText = null;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      // Tenant ID Text Field
                      TextFormField(
                        controller: tenantController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F172A),
                        ),
                        decoration: InputDecoration(
                          labelText: "Tenant ID (Default: 14)",
                          hintText: "14",
                          prefixIcon: Icon(
                            Icons.business_rounded,
                            color: blue,
                            size: 18,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: blue, width: 1.8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () {
                                Navigator.pop(dialogContext);
                              },
                              child: const Text(
                                "Cancel",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: blue,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                elevation: 2,
                              ),
                              onPressed: () async {
                                String url = urlController.text.trim();
                                if (!_isValidUrl(url)) {
                                  setState(() {
                                    errorText = "Enter a valid URL (e.g. http://...)";
                                  });
                                } else {
                                  while (url.endsWith('/')) {
                                    url = url.substring(0, url.length - 1);
                                  }
                                  await UserPreference.saveString(
                                    UserPreference.keyBaseUrl,
                                    url,
                                  );
                                  ApiService.baseUrl = url;

                                  final tenantVal = tenantController.text.trim();
                                  await UserPreference.saveString(
                                    UserPreference.keyTenantId,
                                    tenantVal.isEmpty ? "14" : tenantVal,
                                  );

                                  if (mounted) {
                                    this.setState(() {});
                                  }
                                  if (dialogContext.mounted) {
                                    Navigator.pop(dialogContext);
                                  }
                                }
                              },
                              child: const Text(
                                "Save BaseUrl",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  bool _isValidUrl(String url) {
    if (url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    return uri != null && (uri.hasScheme || url.startsWith("http"));
  }

  void checkBaseUrlConfiguration() {
    Future.delayed(Duration.zero, () {
      if (ApiService.baseUrl.isEmpty) {
        _showBaseUrlDialog();
      }
    });
  }
}