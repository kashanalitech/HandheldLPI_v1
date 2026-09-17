import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../theme/colors.dart';
import '../../core/Helper.dart';
import '../controllers/parking_config_controller.dart';
import 'dropdown_text_field_widget.dart';

class CustomSlider extends StatefulWidget {
  const CustomSlider({super.key});

  @override
  State<CustomSlider> createState() => _CustomSliderState();
}

class _CustomSliderState extends State<CustomSlider> {
  final ParkingConfigController controller = Get.find<ParkingConfigController>();

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: blue,
      padding: const EdgeInsets.fromLTRB(20, 50, 20, 0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Obx(() {
            return DropdownTextFieldWidget(
              hint: 'Facility',
              items: controller.facilities.map((facility) {
                return DropdownMenuItem<String>(
                  value: facility.facility_id,
                  child: Text(facility.facility_name!),
                );
              }).toList(),
              onChanged: (val) {
                controller.selectFacility(val);
              },
              selectedItem: controller.selectedFacility.value?.facility_id,
            );
          }),

          Obx(() {
            if (controller.levels.isNotEmpty) {
              return DropdownTextFieldWidget(
                hint: 'Level',
                items: controller.levels.map((level) {
                  return DropdownMenuItem<String>(
                    value: level.level_id,
                    child: Text(level.level_name!),
                  );
                }).toList(),
                onChanged: (val) {
                  controller.selectLevel(val);
                },
                selectedItem: controller.selectedLevel.value?.level_id,
              );
            } else {
              return Container();
            }
          }),

          Obx(() {
            if (controller.areas.isNotEmpty) {
              return DropdownTextFieldWidget(
                hint: 'Area',
                items: controller.areas.map((area) {
                  return DropdownMenuItem<String>(
                    value: area.area_id,
                    child: Text(area.area_name!),
                  );
                }).toList(),
                onChanged: (val) {
                  controller.selectArea(val);
                },
                selectedItem: controller.selectedArea.value?.area_id,
              );
            } else {
              return Container();
            }
          }),

          const Spacer(),

          // Stop Button
          GestureDetector(
            onTap: () {
              // Add your stop action logic here
              print("Stop button pressed");
            },
            child: Container(
              height: 50,
              alignment: Alignment.center,
              margin: EdgeInsets.symmetric(
                horizontal: Helper.getWidth(context) * 0.01,
                vertical: Helper.getHeight(context) * 0.01,
              ),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black),
                borderRadius: BorderRadius.circular(5),
                color: Colors.white,
              ),
              child: const Text(
                'Stop',
                style: TextStyle(color: Colors.black),
              ),
            ),
          ),

          Padding(
            padding: EdgeInsets.symmetric(
              vertical: Helper.getHeight(context) * 0.02,
            ),
          ),
        ],
      ),
    );
  }
}
