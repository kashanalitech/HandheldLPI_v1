import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:hlpi/presentation/screens/camera_screen.dart';

import '../../core/Helper.dart';
import '../../core/helper_text.dart';
import '../../data/models/app_models.dart';
import '../../theme/colors.dart';
import '../../theme/text_theme.dart';
import '../widgets/edit_text.dart';
import '../widgets/filled_button.dart';
import '../widgets/list_item.dart';

class SpacesScreen extends StatefulWidget {
  static const String id = 'SpacesScreen';

  const SpacesScreen({super.key});

  @override
  State<SpacesScreen> createState() => _SpacesScreenState();
}

class _SpacesScreenState extends State<SpacesScreen> {
  // String? _Dropdownvalue2 = 'No Vehicle';
  // String? selectedOption;

  List<String> options = [
    'No Vehicle',
    'Camera',
    'Lisence Plate No:',
    'Blocked',
    'Disabled',
  ];
  List<SpaceItemModel> items = List.generate(
    100,
    (index) => SpaceItemModel(name: 'Item${index + 1}'),
  );
  bool sortByFavourite = false;

  int currentItemIndex = 0;

  void onButtonTap() async {
    setState(() {
      items = items.reversed.toList();
      sortByFavourite = !sortByFavourite;
    });
  }

  void openNextItemDialog() {
    if (currentItemIndex < items.length - 1) {
      setState(() {
        currentItemIndex += 1;
      });
      buildShowDialog(context, items[currentItemIndex].name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: Column(
              children: [
                Container(
                    height: Helper.getHeight(context) * 0.13,
                    width: Helper.getWidth(context),
                    alignment: Alignment.center,
                    // color: Colors.pink,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Spacer(),
                        Padding(
                          padding: EdgeInsets.only(
                            left: Helper.getWidth(context) * 0.05,
                          ),
                          child: Text(
                            HelperText.Space,
                            style: CustomTextStyle.large(context),
                          ),
                        ),
                        Spacer(),
                        Container(
                          // color: Colors.pink,
                          height: Helper.getHeight(context) * 0.1,
                          width: Helper.getWidth(context) * 0.05,
                          child: GestureDetector(
                            onTap: () {
                              onButtonTap();
                            },
                            child: reArrangeWidget(context),
                          ),
                        )
                      ],
                    )),
                Container(
                  height: Helper.getHeight(context) * 0.74,
                  width: Helper.getWidth(context),
                  margin: EdgeInsets.symmetric(
                      horizontal: Helper.getWidth(context) * 0.01),
                  child: GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 6, // Number of columns in the grid
                      crossAxisSpacing: 0.0, // Spacing between columns
                      mainAxisSpacing: 7.0, // Spacing between rows
                      childAspectRatio:
                          2 / 1.2, // Aspect ratio for each grid item
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            currentItemIndex = index;
                          });
                          buildShowDialog(context, items[index].name);
                        },
                        child: ListItem(
                          color: index <= currentItemIndex
                              ? lightBlue
                              : Colors.white,
                          bordeCcolor: index <= currentItemIndex ? blue : blue,
                          textStyle: TextStyle(
                              color: index <= currentItemIndex
                                  ? Colors.white
                                  : Colors.black,
                              fontSize: 15),
                          name: items[index].name,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Column reArrangeWidget(BuildContext context) {
    return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
      Container(
        color: Colors.grey.shade300,
        child: Icon(
          Icons.arrow_drop_up_outlined,
          color: sortByFavourite ? Colors.black26: Colors.black,
          size: 25,
        ),
      ),
      Container(
        color: Colors.grey.shade300,
        child: Icon(
          Icons.arrow_drop_down_outlined,
          color: sortByFavourite ? Colors.black : Colors.black26,
          size: 25,
        ),
      ),
    ]);
  }

  Future<dynamic> buildShowDialog(BuildContext context, String text) {
    String? selectedOption; // Maintain the state for the selected option.
    final TextEditingController _lisencePLateNoController =
        TextEditingController();
    final FocusNode _focusNode1 = FocusNode();
    String? croppedImagePath; // Variable to store the path of the cropped image
    String? licensePlate; // Variable to store the license plate number

    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            double keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
            double dialogHeight = keyboardHeight > 0
                ? Helper.getHeight(context) * 0.3 // Height when keyboard is open
                : Helper.getHeight(context) * 0.4; //
            return AlertDialog(backgroundColor: Colors.white,scrollable: true, actions: [
              Container(
                height:dialogHeight,
                width: Helper.getWidth(context) * 0.4,
                padding: EdgeInsets.symmetric(
                    vertical: Helper.getHeight(context) * 0.02,
                    horizontal: Helper.getWidth(context) * 0.02),
                margin: EdgeInsets.only(
                  top: Helper.getHeight(context) * 0.06,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: blue),

                  // color: Colors.pink,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding:
                            EdgeInsets.only(top: Helper.getHeight(context) * 0.0),
                        child: Center(
                            child: Text(
                          text,
                          style: CustomTextStyle.medium(context),
                        )),
                      ),
                      DropdownButton<String>(
                        value: selectedOption,
                        // Initial value
                        hint: Text('Select an option'),
                        // Placeholder when no option is selected
                        icon: Icon(Icons.arrow_drop_down),
                        // Arrow icon on the dropdown
                        isExpanded: true,
                        // Expand dropdown to full width
                        items: options.map((String option) {
                          return DropdownMenuItem<String>(
                            value: option,
                            child: Text(option),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            selectedOption = newValue; // Update selected value
                          });
                        },
                      ),
                      if (selectedOption == 'Lisence Plate No:')
                        Container(
                          height: Helper.getHeight(context) * 0.11,
                          child: EditText(
                            prefixIcon: Icons.no_crash,
                            labelText: 'Lisence Plate No',
                            controller: _lisencePLateNoController,
                            focusNode: _focusNode1,
                          ),
                        ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (croppedImagePath !=
                              null) // Check if croppedImagePath is not null
                            Container(
                              height: Helper.getHeight(context) * 0.11,
                              // Adjust height as needed
                              width: Helper.getWidth(context) * 0.5,
                              // Adjust width as needed
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      showDialog(
                                          context: context,
                                          builder: (BuildContext context) {
                                            return Container(
                                              color: Colors.white,
                                              height:
                                                  Helper.getHeight(context) * 0.5,
                                              // Adjust height as needed
                                              width:
                                                  Helper.getWidth(context) * 0.5,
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
                            ),
                          if (selectedOption == 'Camera' &&
                              croppedImagePath == null)
                            Container(
                              height: Helper.getHeight(context) * 0.1,
                              width: Helper.getWidth(context) * 0.5,
                              margin: EdgeInsets.symmetric(
                                vertical: Helper.getHeight(context) * 0.01,
                              ),
                              child: CustomFilledButton(
                                onPressed: () async {
                                  final result = await Navigator.pushNamed(
                                    context,
                                    CameraScreen.id,
                                  ) as Map<String,
                                      dynamic>?; // Expecting a Map result
                                  if (result != null) {
                                    final XFile? imageFile =
                                        result['croppedImagePath'] as XFile?;
                                    // licensePlate = result['licensePlate'] as String?;

                                    if (imageFile != null) {
                                      croppedImagePath = imageFile.path;
                                      print(
                                          'image name is : ${croppedImagePath.toString()}');
                                      setState(() {
                                        // _lisencePLateNoController.text = licensePlate ?? '';
                                      });
                                    }
                                  }
                                },
                                text: 'Open Camera',
                                textStyle: Theme.of(context).textTheme.headlineSmall!.copyWith(
                                    fontSize: 18.0,
                                    fontWeight: FontWeight.w500,
                                    color:Colors.white
                                ),
                              ),
                            ),
                          Container(
                            height: Helper.getHeight(context) * 0.1,
                            width: Helper.getWidth(context) * 0.5,
                            margin: EdgeInsets.symmetric(
                              vertical: Helper.getHeight(context) * 0.01,
                            ),
                            child: CustomFilledButton(
                              onPressed: () {
                                Navigator.pop(context);
                                openNextItemDialog(); // Automatically open the next item dialog

                                // Add your action for Camera selection here
                              },
                              text: 'Saved',
                              textStyle: Theme.of(context).textTheme.headlineSmall!.copyWith(
                                  fontSize: 18.0,
                                  fontWeight: FontWeight.w500,
                                  color:Colors.white
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ]);
          },
        );
      },
    );
  }

}
