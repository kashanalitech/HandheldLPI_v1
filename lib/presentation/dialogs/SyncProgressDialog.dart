import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';

import '../controllers/FacilityController.dart';

class SyncProgressDialog extends StatelessWidget {
  final int totalItems;

  SyncProgressDialog({required this.totalItems});

  final FacilityController facilityController = Get.find<FacilityController>();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Container(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Obx(() => Text(
              "Syncing... ${facilityController.syncProgress.value}%",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            )),
            SizedBox(height: 20),
            Obx(() => CircularProgressIndicator(
              value: facilityController.syncProgress.value / 100,
              strokeWidth: 6,
            )),
            SizedBox(height: 10),
            Obx(() =>
                Text("${facilityController.syncProgress.value}% completed")),
          ],
        ),
      ),
    );
  }
}
