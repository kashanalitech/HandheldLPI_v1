import 'dart:async';
import 'dart:math';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:hlpi/core/helper_text.dart';

import '../../core/Helper.dart';
import '../../theme/colors.dart';
import '../../theme/text_theme.dart';
import '../controllers/FacilityController.dart';
import 'OnlineButton.dart';
import 'filled_button.dart';

class TitleBar extends StatefulWidget {
  final String text;

  const TitleBar({
    required this.text,
    Key? key,
  }) : super(key: key);

  @override
  State<TitleBar> createState() => _TitleBarState();
}

class _TitleBarState extends State<TitleBar>
    with SingleTickerProviderStateMixin {
  bool sortByFavourite = false;

  // bool isOnline = true; // Connectivity status
  // late StreamSubscription<ConnectivityResult> connectivitySubscription;
  final FacilityController facilityController = Get.find<FacilityController>();

  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: 1),
    )..repeat(); // Start rotation animation
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Future<void> _handleTap() async {
  //   if (facilityController.isLoading.value) {
  //     return; // Prevent multiple taps
  //   }
  //
  //   await facilityController.loadFacilities(true); // Call API function
  // }
  Future<void> _handleTap() async {
    bool isOnline = await facilityController.checkNetworkStatus();
    if (!isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please check your internet connection")),
      );
      return;
    }

    if (facilityController.isLoading.value) return; // Prevent multiple taps
    // setState(() =>  facilityController.isLoading.value = true);

    await facilityController.loadFacilities(true); // Call API function

    // setState(() =>  facilityController.isLoading.value = false);
  }

  void onButtonTap() async {
    setState(() {
      sortByFavourite = !sortByFavourite;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        height: 56,
        width: Helper.getWidth(context),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            // Refresh button (left)
            Obx(() {
              return GestureDetector(
                onTap: _handleTap,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: facilityController.isLoading.value
                      ? RotationTransition(
                          turns: _controller,
                          child: Image.asset(
                            'assets/images/ic_refresh.png',
                            width: 26,
                            height: 26,
                          ),
                        )
                      : Image.asset(
                          'assets/images/ic_refresh.png',
                          width: 26,
                          height: 26,
                        ),
                ),
              );
            }),
            const SizedBox(width: 8),

            // Title (centered, flexible)
            Expanded(
              child: Text(
                widget.text,
                textAlign: TextAlign.center,
                style: CustomTextStyle.large(context),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),

            // Right action icons
            OnlineButton(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: () {
                PackageInfo.fromPlatform().then((onValue) {
                  showAboutDialog(
                      context, "HandHeld Version ${onValue.version}");
                });
              },
              child: Image.asset(
                'assets/images/ic_info.png',
                width: 22,
                height: 22,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () {
                showLogoutDialog(context);
              },
              child: Image.asset(
                'assets/images/ic_logout.png',
                width: 22,
                height: 22,
              ),
            ),
          ],
        ));
  }

  void showAboutDialog(BuildContext context, String version) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(5), // Removes rounded corners
          ),
          title: Text(
            version,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),
        );
      },
    );
  }

  void showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Logout"),
          content: const Text("Are you sure you want to logout?"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                facilityController.logout();
              },
              child: const Text("Logout"),
            ),
          ],
        );
      },
    );
  }
}
