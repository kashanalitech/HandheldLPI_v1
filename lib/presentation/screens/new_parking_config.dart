import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import '../../theme/colors.dart';
import '../controllers/parking_config_controller.dart';
import '../widgets/custom_slider.dart';
import 'new_parking_config_data.dart';

class NewParkingConfig extends StatefulWidget {
  static const String id = 'NewParkingConfig';
  final String facilityId;

  const NewParkingConfig({super.key, required this.facilityId});

  @override
  State<NewParkingConfig> createState() => _NewParkingConfigState();
}

class _NewParkingConfigState extends State<NewParkingConfig> {
  @override
  void initState() {
    Get.find<ParkingConfigController>().loadFacilities(widget.facilityId);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        Get.find<ParkingConfigController>().resetData();
        Get.back();
      },
      child: Scaffold(
        body: Container(
          color: blue,
          child: const Row(
            children: [
              Expanded(flex: 2, child: CustomSlider()),
              Expanded(flex: 8, child: NewParkingConfigDataScreen()),
            ],
          ),
        ),
      ),
    );
  }
}
