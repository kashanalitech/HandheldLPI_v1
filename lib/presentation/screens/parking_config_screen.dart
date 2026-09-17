import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hlpi/core/ImageConstant.dart';
import '../../core/Helper.dart';
import '../../core/helper_text.dart';
import '../../theme/colors.dart';
import '../../theme/text_theme.dart';
import '../cubit/parking_config/parking_config_cubit.dart';
import '../cubit/parking_config/parking_config_state.dart';
import '../widgets/filled_button.dart';
import '../widgets/title_bar.dart';
import 'camera_screen.dart';

class ParkingConfigScreen extends StatefulWidget {
  static const String id = 'ParkingConfigScreen';
  final String facilityId;

  const ParkingConfigScreen({Key? key, required this.facilityId})
      : super(key: key);

  @override
  State<ParkingConfigScreen> createState() => _ParkingConfigScreenState();
}

class _ParkingConfigScreenState extends State<ParkingConfigScreen> {
  int facilityIndex = 1;

  @override
  void initState() {
    super.initState();
    // Load parking config data for the selected facility when the screen is initialized
    context.read<ParkingConfigCubit>().loadInitialData(widget.facilityId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      showInitialDialog(context);
    });
  }

  void incrementFacility() {
    setState(() {
      facilityIndex = facilityIndex < 7 ? facilityIndex + 1 : 7; // Max is 7
    });
  }

  void decrementFacility() {
    setState(() {
      facilityIndex = facilityIndex > 1 ? facilityIndex - 1 : 1; // Min is 1
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: BlocBuilder<ParkingConfigCubit, ParkingConfigState>(
            builder: (context, state) {
              if (state is ParkingConfigLoading) {
                return const Center(child: CircularProgressIndicator());
                // } else if (state is ParkingConfigLoaded) {
              }
              else if
              (state is ParkingConfigLoaded) {
                final parkingConfig = state.facilityConfig;
                return Column(
                  children: [
                    TitleBar(text: parkingConfig.facility_name ?? ""),

                    if (parkingConfig.levels.isNotEmpty)
                      DropdownButton<String>(
                        value: state.initialLevel?.level_name,
                        hint: Text('Select Level'),
                        items: parkingConfig.levels.map((level) {
                          return DropdownMenuItem<String>(
                            value: level.level_name,
                            child: Text(level.level_name ?? "No level"),
                          );
                        }).toList(),
                        onChanged: (value) {
                          final selectedLevel = parkingConfig.levels.firstWhere(
                            (level) => level.level_name == value,
                          );

                          // Call loadInitialData with the selected level's ID
                          context.read<ParkingConfigCubit>().loadInitialData(
                                widget.facilityId,
                                // The ID of the facility you are working with
                                levelId: selectedLevel.level_id,
                              );
                        },
                      ),


                    if (state.areas.isNotEmpty)
                      DropdownButton<String>(
                        value: state.initialArea?.area_name,
                        hint: Text('Select Area'),
                        items: state.areas.map((area) {
                          return DropdownMenuItem<String>(
                            value: area.area_name,
                            child: Text(area.area_name ?? "No Areas"),
                          );
                        }).toList(),
                        onChanged: (value) {
                          final selectedArea = state.areas.firstWhere(
                            (area) => area.area_name == value,
                          );

                          // Call loadInitialData with the selected level and area ID
                          context.read<ParkingConfigCubit>().loadInitialData(
                                widget.facilityId,
                                // The ID of the facility you are working with
                                levelId: state.initialLevel?.level_id,
                                areaId: selectedArea.area_id,
                              );
                        },
                      ),


                    if (state.rows.isNotEmpty)
                      DropdownButton<String>(
                        value: state.initialRow.row_name,
                        hint: Text('Select Row'),
                        items: state.rows.map((row) {
                          return DropdownMenuItem<String>(
                            value: row.row_name,
                            child: Text(row.row_name ?? "No Rows"),
                          );
                        }).toList(),
                        onChanged: (value) {
                          final selectedRow = state.rows.firstWhere(
                            (row) => row.row_name == value,
                          );

                          // Call loadInitialData with the selected level, area, and row ID
                          context.read<ParkingConfigCubit>().loadInitialData(
                                widget.facilityId,
                                // The ID of the facility you are working with
                                levelId: state.initialLevel?.level_id,
                                areaId: state.initialArea?.area_id,
                                rowId: selectedRow.row_id,
                              );
                        },
                      ),

                    Container(
                      height: Helper.getHeight(context) * 0.09,
                      margin: EdgeInsets.symmetric(
                          horizontal: Helper.getWidth(context) * 0.12,
                          vertical: Helper.getHeight(context) * 0.01),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: decrementFacility,
                            child: Icon(Icons.arrow_left, size: 30),
                          ),
                          Text(
                            '${HelperText.Space}$facilityIndex',
                            style: CustomTextStyle.medium(context),
                          ),
                          GestureDetector(
                            onTap: incrementFacility,
                            child: Icon(Icons.arrow_right, size: 30),
                          ),
                        ],
                      ),
                    ),

                    GestureDetector(
                      onTap: () {
                        buildShowDialog(context, facilityIndex.toString());
                      },
                      child: Container(
                        height: Helper.getHeight(context) * 0.2,
                        width: Helper.getWidth(context) * 0.2,
                        alignment: Alignment.center,
                        margin: EdgeInsets.symmetric(
                            horizontal: Helper.getWidth(context) * 0.01,
                            vertical: Helper.getHeight(context) * 0.01),
                        padding: EdgeInsets.symmetric(
                            horizontal: Helper.getWidth(context) * 0.01,
                            vertical: Helper.getHeight(context) * 0.01),
                        decoration: BoxDecoration(
                          border: Border.all(color: blue),
                          borderRadius: BorderRadius.circular(5),
                          color: Colors.white,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Space$facilityIndex'),
                            Text('ABC/USA'),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }
              else if (state is ParkingConfigError) {
                return Center(child: Text(state.error));
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
      floatingActionButton: Container(
        height: 80,
        width: 80,
        margin: const EdgeInsets.all(20),
        child: FloatingActionButton(
          elevation: 10,
          backgroundColor: Colors.white,
          onPressed: () {},
          child: SizedBox(
            child: Center(
              child: Text('Stop', style: CustomTextStyle.small(context)),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> showInitialDialog(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          contentPadding: EdgeInsets.all(20),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Click this to start scan',
                style: CustomTextStyle.medium(context),
              ),
              SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).pop();
                },
                child: SizedBox(
                    height: Helper.getHeight(context) * 0.1,
                    child: Image.asset(ImageConstant.imgStart)),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<dynamic> buildShowDialog(BuildContext context, String text) {
    String? selectedOption;
    final TextEditingController _licensePlateNoController =
        TextEditingController();
    final FocusNode _focusNode1 = FocusNode();
    String? croppedImagePath;
    String? licensePlate;

    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            bool keyboardIsOpened =
                MediaQuery.of(context).viewInsets.bottom != 0.0;

            return AlertDialog(
              backgroundColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(
                  horizontal: Helper.getWidth(context) * 0.02,
                  vertical: Helper.getHeight(context) * 0.04),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Space${text}',
                      style: CustomTextStyle.medium(context),
                    ),
                    DropdownButton<String>(
                      value: selectedOption,
                      hint: Text('Select an option'),
                      icon: Icon(Icons.arrow_drop_down),
                      isExpanded: true,
                      items: [
                        'License Plate No:',
                        'Camera',
                        'No Vehicle',
                        'Blocked',
                        'Disabled',
                      ].map((String option) {
                        return DropdownMenuItem<String>(
                          value: option,
                          child: Text(option),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          selectedOption = newValue;
                          if (newValue == 'License Plate No:') {
                            _focusNode1.requestFocus();
                          }
                        });
                      },
                    ),
                    if (selectedOption == 'License Plate No:')
                      Container(
                        height: Helper.getHeight(context) * 0.15,
                        padding: EdgeInsets.only(
                            top: Helper.getHeight(context) * 0.0),
                        child: TextField(
                          controller: _licensePlateNoController,
                          focusNode: _focusNode1,
                          decoration: InputDecoration(
                            labelText: 'License Plate No',
                            prefixIcon: Icon(Icons.no_crash),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    if (selectedOption == 'Camera' && !keyboardIsOpened)
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (croppedImagePath != null &&
                              selectedOption ==
                                  'Camera')
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    showDialog(
                                        context: context,
                                        builder: (BuildContext context) {
                                          return Container(
                                            color: Colors.white,
                                            // height: Helper.getHeight(
                                            //         context) *
                                            //     0.5,
                                            // // Adjust height as needed
                                            // width: Helper.getWidth(
                                            //         context) *
                                            //     0.5,
                                            // Adjust width as needed
                                            child: Image.file(
                                              File(croppedImagePath!),
                                              fit: BoxFit.fitWidth,
                                            ),
                                          );
                                        });
                                  },
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                        left: Helper.getWidth(context) * 0.02),
                                    child: Text(
                                      'Image${croppedImagePath.toString().split('CAP').last}',
                                      style: CustomTextStyle.small(context),
                                    ),
                                  ),
                                ),
                                Spacer(),
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      croppedImagePath =
                                          null; // Remove the image path
                                    });
                                  },
                                  child: Icon(
                                    CupertinoIcons.multiply,
                                    color: Colors.black,
                                    size: Helper.getHeight(context) * 0.05,
                                  ),
                                ),
                              ],
                            ),
                          if (croppedImagePath == null)
                            SizedBox(
                              width: double.infinity, // Full-width button
                              child: CustomFilledButton(
                                onPressed: () async {
                                  final result = await Navigator.pushNamed(
                                    context,
                                    CameraScreen.id,
                                  ) as Map<String, dynamic>?;
                                  if (result != null) {
                                    final XFile? imageFile =
                                        result['croppedImagePath'] as XFile?;
                                    licensePlate =
                                        result['licensePlate'] as String?;

                                    if (imageFile != null) {
                                      setState(() {
                                        croppedImagePath = imageFile.path;
                                        _licensePlateNoController.text =
                                            licensePlate ?? '';
                                      });
                                    }
                                  }
                                },
                                text: 'Open Camera',
                                textStyle: CustomTextStyle.smallWhite(context),
                              ),
                            ),
                        ],
                      ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                          vertical: Helper.getHeight(context) * 0.04),
                      child: CustomFilledButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        text: 'Save',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
