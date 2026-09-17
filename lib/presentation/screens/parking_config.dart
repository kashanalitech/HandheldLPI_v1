import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/Helper.dart';
import '../../data/models/parking_config_model.dart';
import '../../theme/colors.dart';
import '../controllers/FacilityController.dart';
import '../widgets/OnlineButton.dart';
import 'camera_screen.dart';
import 'package:flutter/services.dart'; // Import for TextInputFormatter

class ParkingConfig extends StatefulWidget {
  static const String id = 'ParkingConfig';
  final String facilityId;

  const ParkingConfig({super.key, required this.facilityId});

  @override
  State<ParkingConfig> createState() => _ParkingConfigState();
}

class _ParkingConfigState extends State<ParkingConfig> {
  final FacilityController facilityController = Get.find<FacilityController>();

  @override
  void initState() {
    facilityController.selectFacility(widget.facilityId);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Obx(() {
        var filteredRows = facilityController.getFilteredRows();

        if (facilityController.isLoading.value) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [CircularProgressIndicator(), Text("Data syncing..")],
            ),
          );
        } else if (filteredRows.isEmpty) {
          return const Center(child: Text("No rows available."));
        } else if (facilityController.facilities.isEmpty) {
          return const Center(child: Text("No facilities available."));
        }

        final currentRow = facilityController.getCurrentRow();

        final bool hasNextRow = facilityController.hasNextRow();

        final nextRow = facilityController.nextRow();
        final previousRow = facilityController.previousRow();
        final selectedFacility = facilityController.selectedFacility.value;
        return Padding(
          padding: const EdgeInsets.fromLTRB(50, 50, 50, 20),
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                        child:
                            _buildButton("${selectedFacility!.facility_name}")),
                    buildPadding(),
                    Expanded(
                        child: _buildButton("${facilityController.getLevelName()}")),
                    buildPadding(),
                    const OnlineButton(),
                    buildPadding(),
                    buildCurrentButton(currentRow!),
                    buildPadding(),
                    GestureDetector(
                      onTap: () {
                        facilityController
                            .addScanData(() => {Navigator.pop(context)});
                      },
                      child: _buildButton("STOP", color: Colors.blue),
                    ),
                  ],
                ),
              ),
              SizedBox(height: screenHeight * 0.05),

              Expanded(
                child:
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Row B
                    if (currentRow.left_side == null)
                      Flexible(flex: 1,child: gapBox())
                    else
                      Flexible(
                        flex: 1,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _buildButton("${currentRow.left_side!.side_name}"),
                            SizedBox(height: 5),
                            _buildVehicleBoxes(facilityController.rowB, "Row B", currentRow, () {
                              setState(() {}); // This will trigger a UI rebuild.
                            }),
                            buildScanButton(() {
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CameraScreen(
                                        currentRow: "Row B", row: currentRow),
                                  ));
                              facilityController.controllerLPN.clear();
                            }),
                          ],
                        ),
                      ),

                    gapBox(width: 5),

                    Flexible(
                      flex: 3,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [

                          if (previousRow != null)
                            Flexible(flex: 1,child: buildPreviousButton(previousRow))
                          else
                            Flexible(flex:1,child: gapBox(width: 40)),

                          buildIcon(currentRow),

                          if (nextRow != null)
                            Flexible(flex:1,child: buildNextActionButton(hasNextRow, nextRow, selectedFacility, currentRow))
                          else
                            Flexible(flex:1,child: gapBox(width: 40))
                        ],
                      ),
                    ),

                    gapBox(width: 5),

                    // Row A
                    if (currentRow.right_side == null)
                      Flexible(flex: 1,child: gapBox())
                    else
                      Flexible(
                        flex: 1,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _buildButton("${currentRow.right_side!.side_name}"),
                            _buildVehicleBoxes(facilityController.rowA, "Row A", currentRow, () {
                              setState(() {}); // This will trigger a UI rebuild.
                            }),
                            buildScanButton(() {
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CameraScreen(
                                        currentRow: "Row A", row: currentRow),
                                  ));
                              facilityController.controllerLPN.clear();
                            }),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Padding buildPadding() =>
      Padding(padding: EdgeInsets.symmetric(horizontal: 10));

  Container gapBox({double? width}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: width ?? 75, vertical: 10),
    );
  }

  // void showDialogScan(String rowName, RowData row) {
  //   showDialog(
  //     context: context,
  //     builder: (BuildContext context) {
  //       return AlertDialog(
  //         backgroundColor: Colors.white,
  //         title: const Center(child: Text("Edit Box")),
  //         actions: [
  //           GestureDetector(
  //               onTap: () {
  //                 setState(() {
  //                   // addBox(rowName, row);
  //                   Navigator.pop(context);
  //                   _showDialog(rowName, row);
  //                 });
  //               },
  //               child: _buildButton("Manually add Licence Plate No")),
  //           const SizedBox(
  //             height: 20,
  //           ),
  //           GestureDetector(
  //             onTap: () {
  //               Get.off(CameraScreen(currentRow: rowName, row: row));
  //               // final result = await Navigator.pushNamed(
  //               //   context,
  //               //   CameraScreen.id,
  //               // ) as Map<String, dynamic>?;
  //               // if (result != null) {
  //               //   final XFile? imageFileFull =
  //               //   result['croppedImagePath'] as XFile?;
  //               //   final File? imageFile =
  //               //   result['croppedImageFile'] as File?;
  //               //   //
  //               //   // var licensePlate = result['licensePlate'] as String?;
  //               //   var licensePlateCoordinates =
  //               //   result['licensePlateCoordinates']
  //               //   as LicensePlateCoordinates;
  //               //
  //               //   if (imageFile != null) {
  //               //     setState(() {
  //               //       var croppedImagePath = imageFile.path;
  //               //       var fullImagePath = imageFileFull!.path;
  //               //       // update this
  //               //       if (rowName == "Row A") {
  //               //         // facilityController.rowA.add(croppedImagePath,true);
  //               //         facilityController.rowA.add({
  //               //           "full-vehicle-data": fullImagePath,
  //               //           "vehicle-data": croppedImagePath,
  //               //           "isImage": true,
  //               //           "state": facilityController.selectedState
  //               //         });
  //               //         facilityController.sideId =
  //               //         row.right_side!.side_id!;
  //               //         facilityController.sideName =
  //               //         row.right_side!.side_name!;
  //               //       } else {
  //               //         // facilityController.rowB.add(croppedImagePath,true);
  //               //         facilityController.rowB.add({
  //               //           "full-vehicle-data": fullImagePath,
  //               //           "vehicle-data": croppedImagePath,
  //               //           "isImage": true,
  //               //           "state": facilityController.selectedState
  //               //         });
  //               //         facilityController.sideId =
  //               //         row.left_side!.side_id!;
  //               //         facilityController.sideName =
  //               //         row.left_side!.side_name!;
  //               //       }
  //               //       // facilityController.plateNum = controller.text;
  //               //       facilityController.createVehicleData(
  //               //         sideId: facilityController.sideId,
  //               //         plateImage: '',
  //               //         plateNumber: '',
  //               //         sideName: facilityController.sideName,
  //               //         vehicleImage: croppedImagePath,
  //               //         licensePlateCoordinates: licensePlateCoordinates,
  //               //         // facilityName: facilityController
  //               //         //     .selectedFacility.value?.facility_name!,
  //               //         // rowName: facilityController.getCurrentRow()?.row_name,
  //               //         // areaName: facilityController.areaName,
  //               //         // levelName: facilityController.getLevelName(),
  //               //         timeStamp:
  //               //         DateTime.now().toUtc().toIso8601String(),
  //               //       );
  //               //       Navigator.pop(context);
  //               //
  //               //       // _licensePlateNoController.text =
  //               //       //   licensePlate ?? '';
  //               //     });
  //               //   }
  //               // }
  //             },
  //             child: _buildButton("Open Camera"),
  //           ),
  //         ],
  //       );
  //     },
  //   );
  // }

  Widget buildNextActionButton(
    bool hasNextRow,
    RowData? nextRow,
    ParkingConfigModel selectedFacility,
    RowData currentRow,
  ) {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            facilityController.addScanData(() => {
                  setState(() {
                    facilityController.moveToNextRow();
                  })
                });
          },
          child: _buildButton("${nextRow?.row_name}",color:Colors.blue),
        ),
        SizedBox(
          height: 3,
        ),
        const Text(
          'Next Row',
          style: TextStyle(
              color: Colors.black,
              fontSize: 10,
              fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget buildCurrentButton(
    RowData? nextRow,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildButton("${nextRow?.row_name}",
            width: 35, color: Colors.green.shade200),
        SizedBox(
          height: 3,
        ),
        const Text(
          'Current Row',
          style: TextStyle(
              color: Colors.black, fontSize: 10, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget buildPreviousButton(RowData previousRow) {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            facilityController.addScanData(() => {
                  setState(() {
                    facilityController.moveToPreviousRow();
                  })
                });
          },
          child: _buildButton("${previousRow.row_name}", color: Colors.blue),
        ),
        SizedBox(
          height: 3,
        ),
        const Text(
          'Previous Row',
          style: TextStyle(
              color: Colors.black, fontSize: 10, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget buildIcon(RowData currentRow) {
    var icon = Icons.arrow_back;
    String text = 'Finish';
    if (currentRow.next_row_direction == 'turn_u_right') {
      icon = Icons.u_turn_right_outlined;
    } else if (currentRow.next_row_direction == 'turn_u_left') {
      icon = Icons.u_turn_left;
    } else if (currentRow.next_row_direction == 'turn_right') {
      icon = Icons.turn_right;
    } else if (currentRow.next_row_direction == 'turn_left') {
      icon = Icons.turn_left;
    } else if (currentRow.next_row_direction == 'forward') {
      icon = Icons.forward;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (currentRow.next_row_direction.toString() != 'null')
            Icon(
              icon,
              size: 30,
              color: currentRow.next_row_direction.toString() == 'null'
                  ? Colors.transparent
                  : Colors.black,
            ),
          Padding(
            padding: EdgeInsets.only(
                top: currentRow.next_row_direction.toString() == 'null'
                    ? 20
                    : 0.0),
            child: Text(
              currentRow.next_row_direction.toString() == 'null'
                  ? text
                  : currentRow.next_row_direction.toString(),
              style: TextStyle(
                  color: Colors.black,
                  fontSize: 10,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButton(String text, {Color? color, double? width}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: width ?? 20, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: darkGrey),
        color: color ?? lightGrey,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildVehicleBoxes(List<Map<String, dynamic>> row, String rowName, RowData? currentRow, VoidCallback onUpdate) {
    final ScrollController _scrollController = ScrollController();
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 20),
        width: Helper.getWidth(context) * 0.2,
        child: Scrollbar(
          thumbVisibility: true, // Ensures the scrollbar thumb is visible.
          controller: _scrollController,
          child: Padding(
            padding: const EdgeInsets.only(right: 8.0),
            // Add spacing on the right
            child: ListView.builder(
              padding: EdgeInsets.zero,
              controller: _scrollController,
              physics: AlwaysScrollableScrollPhysics(),
              scrollDirection: Axis.vertical,
              shrinkWrap: true,
              itemCount: row.length,
              itemBuilder: (context, index) {
                final reversedIndex = row.length - 1 - index;

                return Column(
                  children: [
                    if (row[reversedIndex]["isImage"])
                      _buildImageContainer(
                          row, reversedIndex, rowName, currentRow, onUpdate)
                    else if (!row[reversedIndex]["isImage"] &&
                        row[reversedIndex]["vehicle-data-plate"] != '')
                      _buildPlateContainer(
                          row, rowName, currentRow, reversedIndex,
                          onUpdate: onUpdate)
                    else
                      const Text('NO'),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageContainer(
    List<Map<String, dynamic>> row,
    int index,
    String rowName,
    RowData? currentRow,
    VoidCallback onUpdate,
  ) {
    bool isFrame = row[index]["isFrame"] ?? false;
    String imagePath = isFrame
        ? row[index]["vehicle-data-cropImage"]
        : row[index]["full-vehicle-image"];

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black),
      ),
      margin: const EdgeInsets.only(bottom: 6.0),
      padding: const EdgeInsets.symmetric(horizontal: 6.0),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6.0),
            child: InkWell(
              onTap: () => _showActionDialog(
                  context, row, rowName, currentRow, index,
                  isImage: true, onUpdate: onUpdate),
              // onLongPress: () => _showActionDialog(context, row, index,
              //     isImage: true, onUpdate: onUpdate),
              child: SizedBox(
                width: 150,
                height: 50,
                child: Image.file(
                  File(imagePath),
                  fit: BoxFit.fill,
                ),
              ),
            ),
          ),
          if (row[index]["vehicle-data-plate"] != '')
            _buildPlateContainer(row, rowName, currentRow, index,
                isBorder: false, onUpdate: onUpdate),
        ],
      ),
    );
  }

  Widget _buildPlateContainer(
    List<Map<String, dynamic>> row,
    String rowName,
    RowData? currentRow,
    int index, {
    bool? isBorder = true,
    required VoidCallback onUpdate,
  }) {
    return GestureDetector(
      onTap: () => _showActionDialog(context, row, rowName, currentRow, index,
          isImage: false, onUpdate: onUpdate),
      // onLongPress: () => _showActionDialog(context, row, index,
      //     isImage: false, onUpdate: onUpdate),
      child: Container(
        decoration: BoxDecoration(
          border:
              Border.all(color: isBorder! ? Colors.black : Colors.transparent),
          borderRadius: BorderRadius.circular(4),
        ),
        // margin: const EdgeInsets.symmetric(vertical: 6.0),
        padding: EdgeInsets.all(isBorder ? 6.0 : 0),
        margin: EdgeInsets.only(bottom: isBorder ? 6.0 : 0),
        child: Container(
          width: 150,
          height: 50,
          margin: EdgeInsets.only(bottom: isBorder ? 0 : 6.0),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black),
            color: Colors.orange,
            borderRadius: BorderRadius.circular(4),
          ),
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${row[index]["vehicle-data-plate"]}',
                  style: const TextStyle(color: Colors.black, fontSize: 10),
                ),
                const SizedBox(width: 10),
                Text(
                  row[index]["state"],
                  style: const TextStyle(color: Colors.black, fontSize: 10),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showActionDialog(
    BuildContext context,
    List<Map<String, dynamic>> row,
    String rowName,
    RowData? currentRow,
    int index, {
    required bool isImage,
    required VoidCallback onUpdate,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Action'),
        content: const Text('What would you like to do?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Call edit dialog
              if (isImage) {
                String imagePath = row[index]["isFrame"]
                    ? row[index]["vehicle-data-cropImage"]
                    : row[index]["full-vehicle-image"];
                _showImageDialog(context, row, imagePath, index, rowName,
                    currentRow, row[index]["id"]);
              } else {
                _showEditDialog(row, index, row[index]["id"]);
              }
            },
            child: const Text('Edit'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              showDeleteDialog(context, row, index, row[index]["id"],
                  onUpdate: onUpdate);
              // _deleteItem(row,index,row[index]["id"]);
              // onUpdate(); // Trigger UI update from the parent.
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _deleteItem(List<Map<String, dynamic>> row, int index, id) {
    row.removeAt(index);
    facilityController.vehiclesData.removeWhere((vehicle) => vehicle.id == id);
  }

  void _showImageDialog(
      BuildContext context,
      List<Map<String, dynamic>> row,
      String selectedImage,
      int imageIndex,
      String rowName,
      RowData? currentRow,
      id) {
    // List<String> imagePaths = facilityController.getValidImagePaths(row);
    facilityController.controllerLPN.clear();
    if (row.isEmpty) {
      facilityController.showNoImagesDialog(context);
      return;
    }

    int validIndex =
        facilityController.getValidImageIndex(row, selectedImage, imageIndex);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            void showNextImage() {
              int nextIndex = validIndex + 1;
              while (nextIndex < row.length &&
                  !facilityController
                      .isImageFile(row[nextIndex]["full-vehicle-image"])) {
                nextIndex++; // Skip invalid images
              }
              if (nextIndex < row.length) {
                setState(() {
                  validIndex = nextIndex;
                });
              }
            }

            void showPreviousImage() {
              int prevIndex = validIndex - 1;
              while (prevIndex >= 0 &&
                  !facilityController
                      .isImageFile(row[prevIndex]["full-vehicle-image"])) {
                prevIndex--; // Skip invalid images
              }
              if (prevIndex >= 0) {
                setState(() {
                  validIndex = prevIndex;
                });
              }
            }

            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                // crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: EdgeInsets.all(10),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child:
                              Icon(Icons.close, size: 30, color: Colors.red)),
                    ),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: InkWell(
                            onTap: showPreviousImage,
                            child: Icon(Icons.arrow_back,
                                size: 30,
                                color:
                                    validIndex > 0 ? Colors.red : Colors.grey),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            // padding: EdgeInsets.sy(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Image.file(
                              File(row[validIndex]["full-vehicle-image"]),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: InkWell(
                            onTap: showNextImage,
                            child: Icon(Icons.arrow_forward,
                                size: 30,
                                color: validIndex < row.length - 1
                                    ? Colors.red
                                    : Colors.grey),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: GestureDetector(
                      onTap: () async {
                        Navigator.pop(context); // Close the popup
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CameraScreen(
                              currentRow: rowName,
                              rowList: row,
                              index: validIndex,
                              isEdit: true,
                              row: currentRow,
                              rowId: id,
                            ),
                          ),
                        );
                      },
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          width: 150,
                          padding:
                              EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                          decoration: BoxDecoration(
                            border: Border.all(color: darkGrey),
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Recapture Image',
                            style: TextStyle(
                                fontSize: 16,
                                color: Colors.black,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Stack(
                  //   children: [
                  //     // Image Display
                  //     Center(
                  //       child: Container(
                  //         width: 480,
                  //         height: 215,
                  //         decoration: BoxDecoration(
                  //           color: Colors.grey[300],
                  //           borderRadius: BorderRadius.circular(8),
                  //         ),
                  //         child: Image.file(
                  //           File(row[validIndex]["full-vehicle-image"]),
                  //           fit: BoxFit.cover,
                  //         ),
                  //       ),
                  //     ),
                  //     Positioned(
                  //       bottom: 4,
                  //       right: MediaQuery.of(context).size.width * 0.01,
                  //       child: Center(
                  //         child: GestureDetector(
                  //           onTap: () async {
                  //             Navigator.pop(context); // Close the popup
                  //             Navigator.push(
                  //               context,
                  //               MaterialPageRoute(
                  //                 builder: (context) => CameraScreen(
                  //                   currentRow: rowName,
                  //                   rowList: row,
                  //                   index: validIndex,
                  //                   isEdit: true,
                  //                   row: currentRow,
                  //                 ),
                  //               ),
                  //             );
                  //           },
                  //           child: Container(
                  //             padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  //             decoration: BoxDecoration(
                  //               border: Border.all(color: darkGrey),
                  //               color: Colors.green,
                  //               borderRadius: BorderRadius.circular(5),
                  //             ),
                  //             alignment: Alignment.center,
                  //             child: Text(
                  //               'Recapture Image',
                  //               style: TextStyle(
                  //                   fontSize: 12,
                  //                   color: Colors.black,
                  //                   fontWeight: FontWeight.bold),
                  //             ),
                  //           ),
                  //         ),
                  //       ),
                  //     ),
                  //     Positioned(
                  //       left: 5,
                  //       top: MediaQuery.of(context).size.height * 0.35,
                  //       child: InkWell(
                  //         onTap: showPreviousImage,
                  //         child: Icon(Icons.arrow_back,
                  //             size: 25,
                  //             color: validIndex > 0 ? Colors.red : Colors.grey),
                  //       ),
                  //     ),
                  //
                  //     // Next Image Button
                  //     Positioned(
                  //       right: 5,
                  //       top: MediaQuery.of(context).size.height * 0.35,
                  //       child: InkWell(
                  //         onTap: showNextImage,
                  //         child: Icon(Icons.arrow_forward,
                  //             size: 25,
                  //             color: validIndex < row.length - 1
                  //                 ? Colors.red
                  //                 : Colors.grey),
                  //       ),
                  //     ),
                  //
                  //     // Close Button
                  //     Positioned(
                  //       top: -5,
                  //       right: -5,
                  //       child: IconButton(
                  //         icon: Icon(Icons.close, size: 25, color: Colors.red),
                  //         onPressed: () => Navigator.pop(context),
                  //       ),
                  //     ),
                  //   ],
                  // ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void showDeleteDialog(
    BuildContext context,
    List<Map<String, dynamic>> row,
    int index,
    id, {
    required VoidCallback onUpdate,
  }) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Warning"),
          content: const Text("Are you sure you want to delete scan?"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: const Text("No"),
            ),
            TextButton(
              onPressed: () {
                _deleteItem(row, index, row[index]["id"]);
                onUpdate(); // Trigger UI update from the parent.
                Navigator.of(context).pop(); // Close the dialog
              },
              child: const Text("Yes"),
            ),
          ],
        );
      },
    );
  }

  void _showEditDialog(List<Map<String, dynamic>> row, int index, id) {
    // Initialize the controller with the existing license plate data
    facilityController.controllerLPN.clear();
    facilityController.controllerLPN.text = row[index]["vehicle-data-plate"];
    facilityController.selectedState = row[index]["state"];

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              scrollable: true,
              title: const Text("Edit License Plate"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // License Plate Input
                  TextFormField(
                    controller: facilityController.controllerLPN,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9/]')),
                      LengthLimitingTextInputFormatter(12),
                    ],
                    keyboardType: TextInputType.text,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (value) {
                      final cursorPosition =
                          facilityController.controllerLPN.selection.baseOffset;

                      setState(() {
                        facilityController.controllerLPN.text =
                            value.toUpperCase();
                        // Preserve the cursor position
                        facilityController.controllerLPN.selection =
                            TextSelection.collapsed(
                                offset: cursorPosition >
                                        facilityController
                                            .controllerLPN.text.length
                                    ? facilityController
                                        .controllerLPN.text.length
                                    : cursorPosition);
                      });
                    },
                    decoration: InputDecoration(
                      labelText: "Enter License Plate",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Dropdown Button for State Selection
                  Container(
                    width: 300,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey, width: 1.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        hint: Text("Select State"),
                        value: facilityController.selectedState,
                        isExpanded: true,
                        items: facilityController.states.map((String state) {
                          return DropdownMenuItem<String>(
                            value: state,
                            child: Text(state, style: TextStyle(fontSize: 15)),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          // if (newValue != null) {
                          //   setState(() {
                          //     facilityController.selectedState = newValue;
                          //   });
                          // }
                          if (newValue != null) {
                            setState(() {
                              facilityController.selectedState = newValue;
                              facilityController.lastThreeSelectedStates
                                  .remove(newValue);
                              facilityController.lastThreeSelectedStates
                                  .insert(0, newValue);
                              if (facilityController
                                      .lastThreeSelectedStates.length >
                                  3) {
                                facilityController.lastThreeSelectedStates
                                    .removeLast();
                              }
                              facilityController.saveStates();
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  SizedBox(height: 10),
                  if (facilityController
                      .lastThreeSelectedStates.isNotEmpty) ...[
                    Wrap(
                      spacing: 8.0,
                      children: facilityController.lastThreeSelectedStates
                          .map((state) {
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              facilityController.selectedState = state;
                              facilityController.saveStates();
                            });
                          },
                          child: Chip(
                            label: Text(state),
                            backgroundColor:
                                facilityController.selectedState == state
                                    ? Colors.blue.shade200
                                    : Colors.grey.shade200,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text("Cancel"),
                ),
                TextButton(
                  onPressed: () {
                    String licensePlate = facilityController.controllerLPN.text
                        .trim()
                        .toUpperCase();

                    if (licensePlate.isNotEmpty) {
                      setState(() {
                        // Update the row data
                        row[index]["vehicle-data-plate"] = licensePlate;
                        row[index]["state"] = facilityController.selectedState;
                      });
                      print(row);
                      // Optionally, save the updated data to your controller or backend
                      facilityController.saveUpdatedRowData(
                          plateNumber: licensePlate,
                          state: facilityController.selectedState!,
                          id: id);
                      // facilityController.vehiclesData[index].plateNumber = licensePlate;
                      // facilityController.vehiclesData[index].state;
                      // facilityController.createVehicleData(
                      //   sideId: facilityController.sideId,
                      //   sideName: facilityController.sideName,
                      //   plateImage: '',
                      //   plateNumber: facilityController.plateNum,
                      //   vehicleImage: '',
                      //   state: facilityController.selectedState,
                      //   licensePlateCoordinates: LicensePlateCoordinates(
                      //       x: null, y: null, width: null, height: null),
                      //   timeStamp: DateTime.now().toUtc().toIso8601String(),
                      // );
                      facilityController.controllerLPN.clear();
                      Navigator.pop(context);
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

  Widget buildScanButton(VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(top: 5.0),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 100,
          height: 45,
          decoration: BoxDecoration(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            "SCAN",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
