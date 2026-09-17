import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/Helper.dart';
import '../../theme/colors.dart';
import '../controllers/parking_config_controller.dart';

class NewParkingConfigDataScreen extends StatefulWidget {
  const NewParkingConfigDataScreen({super.key});

  @override
  State<NewParkingConfigDataScreen> createState() =>
      _NewParkingConfigDataScreenState();
}

class _NewParkingConfigDataScreenState
    extends State<NewParkingConfigDataScreen> {
  final ParkingConfigController controller =
      Get.find<ParkingConfigController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: blue,
      body: Container(
        padding: const EdgeInsets.all(15),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildHeaderRow(),
              _buildSpaceLists(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpaceLists() {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.symmetric(horizontal: 100),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildLeftSpaces(),
          _buildControlColumn(),
          _buildRightSpaces(),
        ],
      ),
    );
  }

  Widget _buildLeftSpaces() {
    return Container();
      // Obx(() {
      // if (controller.currentLeftSpaces.isEmpty) {
      //   return Center(child: Text("No spaces available on the left"));
      // }
      // return Flexible(
      //   child: ListView.builder(
      //     shrinkWrap: true,
      //     itemCount: controller.currentLeftSpaces.length,
      //     itemBuilder: (context, index) {
      //       final space = controller.currentLeftSpaces[index];
      //       return _buildContainer(space);
      //     },
      //   ),
      // );
    // }
    // );
  }

  Widget _buildRightSpaces() {
    return Container();
    //   Obx(() {
    //   if (controller.currentRightSpaces.isEmpty) {
    //     return Center(child: Text("No spaces available on the right"));
    //   }
    //   return Flexible(
    //     child: ListView.builder(
    //       shrinkWrap: true,
    //       itemCount: controller.currentRightSpaces.length,
    //       itemBuilder: (context, index) {
    //         final space = controller.currentRightSpaces[index];
    //         return _buildContainer(space);
    //       },
    //     ),
    //   );
    // });
  }

  Widget _buildControlColumn() {
    return Column(
      children: [
        IconButton(
          icon: Icon(
            Icons.arrow_upward,
            size: Helper.getHeight(context) * 0.03,
          ),
          onPressed: () {
            controller.loadPreviousItems(); // Load next row
          },
        ),
        Padding(
          padding:
              EdgeInsets.symmetric(vertical: Helper.getHeight(context) * 0.24),
          child: TextButton(
            onPressed: () {
              // Implement the OK action if needed
            },
            child: const Text('OK'),
          ),
        ),
        IconButton(
          icon: Icon(
            Icons.arrow_downward,
            size: Helper.getHeight(context) * 0.03,
          ),
          onPressed: () {
            // controller.loadNextItems(); // Load previous row
          },
        ),
      ],
    );
  }

  Widget _buildHeaderRow() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          const Text("Row", style: TextStyle(fontSize: 24)),
          const SizedBox(width: 20),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_left),
            onPressed: () {
              controller.moveToPreviousRow();
            },
          ),
          Padding(
            padding: EdgeInsets.symmetric(
                horizontal: Helper.getHeight(context) * 0.05),
            child: Obx(() {
              if (controller.rows.isEmpty)
                return Text(""); // Check if rows are empty
              var selectedRow =
                  controller.rows[controller.selectedRowIndex.value];
              return Text(
                  selectedRow.row_name ?? ""); // Display selected row name
            }),
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_right),
            onPressed: () {
              controller.moveToNextRow();
            },
          ),
          const Spacer(),
          GestureDetector(onTap: () {
            controller.toggleSortOrder(); // Toggle sorting order
          }, child: Obx(() {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.arrow_drop_up,
                  color: controller.isAscending.value
                      ? Colors.black
                      : Colors.black26,
                  size: 25,
                ),
                Icon(
                  Icons.arrow_drop_down,
                  color: controller.isAscending.value
                      ? Colors.black26
                      : Colors.black,
                  size: 25,
                ),
              ],
            );
          })),
        ],
      ),
    );
  }

  // Widget _buildContainer(Space? space) {
  //   return space!.is_null_item==true
  //       ? Container(
  //           height: 120,
  //           margin: const EdgeInsets.symmetric(vertical: 10),
  //       decoration: BoxDecoration(
  //         border: Border.all(color: blue),
  //         color: Colors.white,
  //         borderRadius: BorderRadius.circular(5),
  //       ),
  //           child: Placeholder(
  //             strokeWidth: 1,
  //             color: blue,
  //           ))
  //       : Container(
  //           height: 120,
  //           margin: const EdgeInsets.symmetric(vertical: 10),
  //           decoration: BoxDecoration(
  //             border: Border.all(color: blue),
  //             color: Colors.white,
  //             borderRadius: BorderRadius.circular(11),
  //           ),
  //           child: Center(
  //               child: Column(
  //             mainAxisAlignment: MainAxisAlignment.center,
  //             children: [
  //               Text("ID: ${space?.space_id}",
  //                   style: const TextStyle(fontSize: 16)),
  //               Text(space?.status ?? "", style: const TextStyle(fontSize: 12)),
  //             ],
  //           )),
  //         );
  // }
}
