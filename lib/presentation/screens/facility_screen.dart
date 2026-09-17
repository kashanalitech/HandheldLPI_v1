import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hlpi/data/models/parking_config_model.dart';
import 'package:hlpi/presentation/screens/parking_config.dart';
import 'package:hlpi/presentation/widgets/list_item.dart';
import 'package:uuid/uuid.dart';
import '../../core/Helper.dart';
import '../../core/helper_text.dart';
import '../../data/repositories/ScanObjectRepository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/parking_repository.dart';
import '../controllers/FacilityController.dart';
import '../widgets/title_bar.dart';

class FacilityScreen extends StatefulWidget {
  static const String id = 'FacilityScreen';

  const FacilityScreen({super.key});

  @override
  State<FacilityScreen> createState() => _FacilityScreenState();
}

class _FacilityScreenState extends State<FacilityScreen> {
  // final FacilityController facilityController = Get.find<FacilityController>();
  final FacilityController facilityController = Get.put<FacilityController>(
      FacilityController(Get.find<ParkingRepository>(),
          Get.find<AuthRepository>(), Get.find<ScanObjectRepository>()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            children: [
              TitleBar(
                text: HelperText.Facilities,
              ),
              Expanded(
                child: Obx(() {
                  if (facilityController.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (facilityController.errorMessage.isNotEmpty) {
                    return Center(
                        child: Text(
                            'Error: ${facilityController.errorMessage.value}'));
                  } else if (facilityController.facilities.isEmpty) {
                    return const Center(child: Text('No facilities available'));
                  } else {
                    return _buildFacilityGrid(
                        facilityController.facilities, context);
                  }
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFacilityGrid(
      List<ParkingConfigModel> facilities, BuildContext context) {
    return Container(
      width: Helper.getWidth(context),
      margin: EdgeInsets.symmetric(horizontal: Helper.getWidth(context) * 0.01),
      child: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: Helper.getHeight(context) > 450
              ? 6
              : 4, // Number of columns in the grid
          // crossAxisSpacing: 0.0, // Spacing between columns
          // mainAxisSpacing: 7.0, // Spacing between rows
          childAspectRatio: 1.2, // Aspect ratio for each grid item
        ),
        itemCount: facilities.length,
        itemBuilder: (context, index) {
          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8.0),
              splashColor: Colors.blue.withOpacity(0.3),
              onTap: () {
                facilityController
                    .updateFacility(facilities[index].facility_id ?? "", () {
                  final levelNames = facilityController.getLevelsName(index);
                  facilityController.areaName =
                      facilityController.getAreasName(index);
                  facilityController.scanId = const Uuid().v4();
                  facilityController.startTimeStamp = DateTime.now().toUtc().toIso8601String();
                  Future.delayed(Duration(milliseconds: 300), () {
                    _showDialog(levelNames, facilities[index].facility_id);
                  });
                });
              }, // Ripple effect

              child: ListItem(
                name: facilities[index].facility_name,
                // description: facilities[index].facility_desc,
                levels:
                    'levels: ${facilities[index].levels.length}\nAreas: ${facilities[index].areas.length}\nRows: ${facilities[index].rows.length}',
                // isSelected: selectedIndex == index, // Add this flag
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDialog(List<String?> levels, String? id) {
    int? selectedLevelIndex = 0; // To store the index of the selected level
    facilityController.currentLevel.value = selectedLevelIndex;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: Text("Select Levels"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedLevelIndex,
                  decoration: InputDecoration(
                    labelText: "Level",
                    border: OutlineInputBorder(),
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    floatingLabelAlignment: FloatingLabelAlignment.start,
                  ),
                  items: List.generate(levels.length, (index) {
                    return DropdownMenuItem<int>(
                      value: index, // The index is passed as value
                      child: Text(
                          ' ${levels[index]}'), // Display Level 1, Level 2, etc.
                    );
                  }),
                  onChanged: (index) {
                    setState(() {
                      selectedLevelIndex =
                          index; // Store the index of the selected level
                      facilityController.currentLevel.value = index!;
                    });
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  facilityController.clearVehicleData();
                  // Then navigate to the ParkingConfig screen
                  Navigator.pushNamed(
                    context,
                    ParkingConfig.id,
                    arguments: id,
                  );
                },
                child: Text("Start Scan"),
              ),
            ],
          );
        });
      },
    );
  }

  showLoadingDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return const AlertDialog(
          content: Text('Updating Data..'),
        );
      },
    );
  }
}