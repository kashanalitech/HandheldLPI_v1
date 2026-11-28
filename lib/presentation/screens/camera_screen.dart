import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hlpi/theme/colors.dart';
import 'package:uuid/uuid.dart';
import '../../core/utils/image_crop_util.dart';
import '../../data/models/scan_object.dart';
import '../controllers/FacilityController.dart';

class CameraScreen extends StatefulWidget {
  static const String id = 'CameraScreen';
  final String? rowId;
  final String? currentRow;
  final int? index;
  final bool? isEdit;
  final List<Map<String, dynamic>>? rowList;

  const CameraScreen(
      {super.key,
      this.rowId,
      this.currentRow,
      this.index,
      this.isEdit = false,
      this.rowList});

  @override
  CameraScreenState createState() => CameraScreenState();
}

class CameraScreenState extends State<CameraScreen> {
  final FacilityController facilityController = Get.find<FacilityController>();

  CameraController? _cameraController;
  List<CameraDescription>? cameras;
  String licensePlate = "";
  XFile? capturedImage; // Store the captured image
  XFile? myCapturedImage; // Store the captured image
  File? croppedImageFile; // Store the cropped image
  bool isFrameShow = true; // Store the cropped image
  bool isShowButton = false; // Store the cropped image
  String displayText = ''; // Store the cropped image

  late LicensePlateCoordinates licensePlateCoordinates;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    _initializeCamera();
  }

  void _resetCamera() {
    setState(() {
      capturedImage = null;
    });
  }

  Future<void> _initializeCamera() async {
    try {
      cameras = await availableCameras();
      _cameraController =
          CameraController(cameras![0], ResolutionPreset.medium);
      await _cameraController!.initialize();
      setState(() {});
    } catch (e) {
      print("Error initializing camera: $e");
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  void _captureAndDetectLicensePlate() async {
    if (!_cameraController!.value.isInitialized) return;

    try {
      final image = await _cameraController!.takePicture();
      setState(() {
        capturedImage = image; // Store the captured image
        myCapturedImage = image; // Store the captured image
      });

      // Crop the image to the area within the red container
      croppedImageFile = await _cropImage(image);
      print(licensePlate);
    } catch (e) {
      if (kDebugMode) {
        print(e);
      }
    }
  }

  Future<File?> _cropImage(XFile image) async {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final responsiveContainerWidth = screenWidth * 0.75;
    final responsiveContainerHeight = responsiveContainerWidth * 0.45;
    final relWidth = (0.75).clamp(0.0, 1.0);
    final relHeight =
        (responsiveContainerHeight / screenHeight).clamp(0.0, 1.0);
    final relX = ((1.0 - relWidth) / 2).clamp(0.0, 1.0);
    final relY = ((1.0 - relHeight) / 2).clamp(0.0, 1.0);

    return await ImageCropUtil.cropImageByRelativeRect(
      imageFile: File(image.path),
      relativeRect: Rect.fromLTWH(relX, relY, relWidth, relHeight),
      previewSize: Size(screenWidth, screenHeight),
    );
  }

  void checkDisplayText() {
    if (widget.isEdit == true) {
      if (facilityController.controllerLPN.text.isNotEmpty) {
        displayText = facilityController.controllerLPN.text;
      } else {
        displayText =
            (widget.rowList?[widget.index!]["vehicle-data-plate"]?.toString() ??
                "");
      }
    } else {
      displayText = facilityController.controllerLPN.text;
    }
  }

  String showText() {
    if (widget.isEdit == true) {
      if (facilityController.controllerLPN.text.isNotEmpty) {
        // setState(() {
        //   isFrameShow = false;
        // });
        return '${facilityController.controllerLPN.text} ${facilityController.selectedState}';
      }
      if (widget.rowList?[widget.index!]["vehicle-data-plate"]?.toString() ==
          '') {
        return 'Add Manually';
      }
      // setState(() {
      //   isFrameShow = false;
      //
      // });
      return '${(widget.rowList?[widget.index!]["vehicle-data-plate"]?.toString() ?? "")} ${facilityController.selectedState}';
    } else {
      if (displayText.isEmpty) {
        return "Add Manually";
      } else {
        // setState(() {
        //   isFrameShow = false;
        //
        // });
        return "$displayText ${facilityController.selectedState}";
      }
      // return   displayText.isEmpty ? "Add Manually" : "$displayText ${facilityController.selectedState}";
    }
  }

  @override
  Widget build(BuildContext context) {
    // Fetch screen dimensions
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // Portrait bounding frame sizing (matches standard plate aspect ratio ~2.2:1)
    final responsiveContainerWidth = screenWidth * 0.75;
    final responsiveContainerHeight = responsiveContainerWidth * 0.45;
    final responsiveContainerBottomMargin =
        (screenHeight - responsiveContainerHeight) / 2;

    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        capturedImage == null
            ? Positioned.fill(
                child: CameraPreview(
                _cameraController!,
              ))
            : Image.file(File(myCapturedImage!.path),
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity),
        if (isFrameShow &&
            capturedImage == null &&
            showText() == 'Add Manually')
          Positioned(
            bottom: responsiveContainerBottomMargin,
            left: (screenWidth - responsiveContainerWidth) / 2,
            width: responsiveContainerWidth,
            height: responsiveContainerHeight,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red, width: 3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Text(
                  'PLATE HERE',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ),
        if (isFrameShow &&
            capturedImage == null &&
            showText() == 'Add Manually')
          Positioned(
            bottom: responsiveContainerBottomMargin + responsiveContainerHeight - 16,
            left: (screenWidth + responsiveContainerWidth) / 2 - 20,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  isFrameShow = false;
                });
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.black87,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  color: Colors.red,
                  size: 20,
                ),
              ),
            ),
          ),
        Positioned(
          bottom: MediaQuery.of(context).padding.bottom + 16,
          left: 16,
          right: 16,
          child: Row(
            children: [
              Expanded(
                flex: (capturedImage != null || isShowButton) ? 3 : 1,
                child: ElevatedButton(
                  onPressed: () async {
                    bool? result = await _showDialog(widget.currentRow ?? '');
                    if (result == true) {
                      setState(() {
                        isShowButton = true;
                      });
                    } else {
                      setState(() {
                        isShowButton = false;
                      });
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    showText(),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: showText() == 'Add Manually' ? blue : Colors.red,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: (capturedImage != null || isShowButton) ? 2 : 1,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: capturedImage == null
                      ? _captureAndDetectLicensePlate
                      : _resetCamera,
                  child: Text(
                    capturedImage == null ? "Capture" : "Retake",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: blue,
                    ),
                  ),
                ),
              ),
              if (capturedImage != null || isShowButton) ...[
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () {
                      String id = const Uuid().v4();

                      bool isImage = capturedImage != null;
                      // Get the license plate and format it
                      String licensePlate = facilityController
                          .controllerLPN.text
                          .trim()
                          .toUpperCase();
                      if (!isFrameShow && licensePlate.isEmpty) {
                        Get.snackbar(
                          backgroundColor: Colors.white,
                          'Missing Information',
                          'Please add LP No and State',
                        );
                        return;
                      }
                      // Ensure a valid license plate or image is provided
                      if (licensePlate.isEmpty && !isImage) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  "Please enter a license plate or capture an image.")),
                        );
                        return;
                      }
                      if (widget.isEdit == true) {
                        try {
                          setState(() {
                            if (licensePlate != '' &&
                                myCapturedImage?.path == null) {
                              widget.rowList![widget.index!]
                                  ["vehicle-data-plate"] = licensePlate;
                              widget.rowList![widget.index!]["state"] =
                                  facilityController.selectedState;
                            } else if (myCapturedImage?.path != null &&
                                licensePlate == '') {
                              widget.rowList![widget.index!]
                                      ["full-vehicle-image"] =
                                  myCapturedImage?.path;
                              widget.rowList![widget.index!]
                                      ["vehicle-data-cropImage"] =
                                  isFrameShow
                                      ? croppedImageFile?.path
                                      : '';
                              widget.rowList![widget.index!]["isFrame"] =
                                  isFrameShow;
                            } else {
                              widget.rowList![widget.index!]
                                  ["vehicle-data-plate"] = licensePlate;
                              widget.rowList![widget.index!]["state"] =
                                  facilityController.selectedState;
                              widget.rowList![widget.index!]
                                      ["full-vehicle-image"] =
                                  myCapturedImage?.path;
                              widget.rowList![widget.index!]
                                      ["vehicle-data-cropImage"] =
                                  isFrameShow
                                      ? croppedImageFile?.path
                                      : '';
                              widget.rowList![widget.index!]["isFrame"] =
                                  isFrameShow;
                            }
                          });
                          if (myCapturedImage?.path != null &&
                              licensePlate == '') {
                            facilityController.saveUpdatedVehicleData(
                                vehicleImage: myCapturedImage?.path,
                                vehicleCroppedImage:
                                    croppedImageFile?.path,
                                id: widget.rowId);
                          } else if (licensePlate != '' &&
                              myCapturedImage?.path == null) {
                            facilityController.saveUpdatedVehicleData(
                                plateNumber: licensePlate,
                                state: facilityController.selectedState,
                                id: widget.rowId);
                          } else {
                            facilityController.saveUpdatedVehicleData(
                                vehicleImage: myCapturedImage?.path,
                                plateNumber: licensePlate,
                                state: facilityController.selectedState,
                                vehicleCroppedImage:
                                    croppedImageFile?.path,
                                id: widget.rowId);
                          }

                          Navigator.pop(context);
                          setState(() {});
                        } catch (e, stackTrace) {
                          debugPrint(
                              "Error: $e\nStackTrace: $stackTrace");
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    "Something went wrong. Please try again.")),
                          );
                        }
                      } else {
                        try {
                          // Create vehicle data record
                          facilityController.createVehicleData(
                            plateImage: isImage && isFrameShow
                                ? croppedImageFile?.path ?? ''
                                : '',
                            plateNumber: licensePlate,
                            vehicleImage: isImage
                                ? myCapturedImage?.path ?? ''
                                : '',
                            state: licensePlate.isNotEmpty
                                ? facilityController.selectedState
                                : "",
                            licensePlateCoordinates:
                                isImage && isFrameShow
                                    ? licensePlateCoordinates
                                    : null,
                            timeStamp:
                                DateTime.now().toUtc().toIso8601String(),
                            id: id,
                          );

                          Navigator.pop(context);
                        } catch (e, stackTrace) {
                          debugPrint(
                              "Error: $e\nStackTrace: $stackTrace");

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    "Something went wrong. Please try again.")),
                          );
                        }
                      }
                      isShowButton = false;
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      "Done",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 10,
          right: 16,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.black45,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: () {
                showLogoutDialog(context);
              },
              icon: const Icon(
                Icons.close,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Future<bool?> _showDialog(String row) {
    String? errorText; // Error message variable
    String? stateErrorText; // Error message variable

    // Initialize controller with existing text if needed
    if (widget.isEdit!) {
      // if (widget.rowList![widget.index!]["vehicle-data-plate"] == null ||
      //     widget.rowList![widget.index!]["vehicle-data-plate"] == '') {
      //   facilityController.controllerLPN.text = '';
      // }
      facilityController.controllerLPN.text =
          widget.rowList![widget.index!]["vehicle-data-plate"];
      facilityController.selectedState =
          widget.rowList![widget.index!]["state"].toString().isNotEmpty
              ? widget.rowList![widget.index!]["state"]
              : facilityController.selectedState;
    } else {
      facilityController.controllerLPN.text;
    }
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              scrollable: true,
              title: Text("Edit Box"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // License Plate Input
                  TextFormField(
                    controller: facilityController.controllerLPN,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9/]')),
                      LengthLimitingTextInputFormatter(12),
                      // Limit input to 10 characters

                      // Allow only uppercase letters, digits, and "/"
                    ],
                    keyboardType: TextInputType.text,
                    // Use a text keyboard
                    textCapitalization: TextCapitalization.characters,
                    // Force uppercase input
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

                        errorText = null; // Clear error when user types
                      });
                      // setState(() {
                      //   facilityController.controllerLPN.text =
                      //       value.toUpperCase(); // Convert to uppercase
                      //   facilityController.controllerLPN.selection =
                      //       TextSelection.collapsed(
                      //           offset:
                      //           value.length); // Maintain cursor position
                      //   errorText = null; // Clear error when user types
                      //
                      // });
                    },
                    decoration: InputDecoration(
                      labelText: "Enter License Plate",
                      border: OutlineInputBorder(),
                      errorText: errorText, // Show error if validation fails
                    ),
                  ),
                  SizedBox(height: 16),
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
                              stateErrorText =
                                  null; // Clear error when state is selected
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  if (stateErrorText !=
                      null) // Show validation message below dropdown
                    Padding(
                      padding: EdgeInsets.only(top: 5, left: 5),
                      child: Text(
                        stateErrorText!,
                        style: TextStyle(color: Colors.red, fontSize: 12),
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
                              stateErrorText =
                                  null; // Clear error when user selects a state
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
                  onPressed: () {
                    facilityController.controllerLPN.text = '';
                    Navigator.pop(context, false);
                  },
                  child: Text("Cancel"),
                ),
                TextButton(
                  onPressed: () {
                    bool hasError = false;

                    if (facilityController.controllerLPN.text.isEmpty) {
                      setState(() {
                        errorText = "Please enter a license plate number.";
                      });
                      hasError = true;
                    }

                    if (facilityController.selectedState == null ||
                        facilityController.selectedState!.isEmpty) {
                      setState(() {
                        stateErrorText = "Please select a state.";
                      });
                      hasError = true;
                    }

                    if (!hasError) {
                      showSaveButton();
                      Navigator.pop(context, true); // Close dialog and save
                      checkDisplayText();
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

  void showLogoutDialog(
    BuildContext context,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Warning"),
          content: const Text("Are you sure you want to quit scan?"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: const Text("No"),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
                Navigator.of(context).pop(); // Close the dialog
              },
              child: const Text("Yes"),
            ),
          ],
        );
      },
    );
  }

  void showSaveButton() {}
}
