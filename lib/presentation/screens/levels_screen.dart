import 'package:flutter/material.dart';

import '../../core/Helper.dart';
import '../../core/helper_text.dart';
import '../../data/models/app_models.dart';
import '../widgets/list_item.dart';
import '../widgets/title_bar.dart';
import 'area_screen.dart';

class LevelsScreen extends StatefulWidget {
  static const String id = 'LevelsScreen';

  const LevelsScreen({super.key});

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {

  final List<LevelItemModel> items = [
    LevelItemModel(name: 'Item 1', levels: 'Area count: 3'),
    LevelItemModel(name: 'Item 2', levels: 'Area count: 5'),
    LevelItemModel(name: 'Item 3', levels: 'Area count: 2'),
    LevelItemModel(name: 'Item 4', levels: 'Area count: 6'),
    LevelItemModel(name: 'Item 5', levels: 'Area count: 8'),
    LevelItemModel(name: 'Item 6', levels: 'Area count: 6'),
    LevelItemModel(name: 'Item 7', levels: 'Area count: 7'),
    LevelItemModel(name: 'Item 8', levels: 'Area count: 9'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            children: [
              TitleBar(
                text: HelperText.Levels,
              ),
              Container(
                height: Helper.getHeight(context) * 0.74,
                width: Helper.getWidth(context),
                margin: EdgeInsets.symmetric(horizontal:  Helper.getWidth(context) *0.01),
                child: GridView.builder(
                  gridDelegate:  SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6, // Number of columns in the grid
                    crossAxisSpacing: 0.0, // Spacing between columns
                    mainAxisSpacing: 7.0, // Spacing between rows
                    childAspectRatio: 2 / 1.2, // Aspect ratio for each grid item
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      splashColor: Colors.blue.withOpacity(0.1),
                      onTap: () {
                        Navigator.pushNamed(context, AreaScreen.id);
                      },
                      child: ListItem(
                        name: items[index].name,
                        levels: items[index].levels,
                      ),
                    );
                  },
                ),
              ),

            ],
          ),
        ),
      ),

    );
  }
}
