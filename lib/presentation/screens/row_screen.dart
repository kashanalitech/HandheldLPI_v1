import 'package:flutter/material.dart';
import 'package:hlpi/presentation/screens/spaces_screen.dart';

import '../../core/Helper.dart';
import '../../core/helper_text.dart';
import '../../data/models/app_models.dart';
import '../widgets/list_item.dart';
import '../widgets/title_bar.dart';

class RowScreen extends StatefulWidget {
  static const String id = 'RowScreen';

  const RowScreen({super.key});

  @override
  State<RowScreen> createState() => _RowScreenState();
}

class _RowScreenState extends State<RowScreen> {
  final List<RowsItemModel> items = [
    RowsItemModel(name: 'Item 1', Spaces: 'Space count:3'),
    RowsItemModel(name: 'Item 2', Spaces: 'Space count:5'),
    RowsItemModel(name: 'Item 3', Spaces: 'Space count:2'),
    RowsItemModel(name: 'Item 4', Spaces: 'Space count:6'),
    RowsItemModel(name: 'Item 5', Spaces: 'Space count:8'),
    RowsItemModel(name: 'Item 6', Spaces: 'Space count:6'),
    RowsItemModel(name: 'Item 7', Spaces: 'Space count:7'),
    RowsItemModel(name: 'Item 8', Spaces: 'Space count:9'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            children: [
              TitleBar(
                text: HelperText.Rows,
              ),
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
                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      splashColor: Colors.blue.withOpacity(0.1),
                      onTap: () {
                        Navigator.pushNamed(context, SpacesScreen.id);
                      },
                      child: ListItem(
                        name: items[index].name,
                        levels: items[index].Spaces,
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