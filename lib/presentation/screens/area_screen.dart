import 'package:flutter/material.dart';
import 'package:hlpi/presentation/screens/row_screen.dart';
import '../../core/Helper.dart';
import '../../core/helper_text.dart';
import '../../data/models/app_models.dart';
import '../widgets/list_item.dart';
import '../widgets/title_bar.dart';

class AreaScreen extends StatefulWidget {
  static const String id = 'AreaScreen';

  const AreaScreen({super.key});

  @override
  State<AreaScreen> createState() => _AreaScreenState();
}

class _AreaScreenState extends State<AreaScreen> {

  final List<AreaItemModel> items = [
    AreaItemModel(name: 'Item 1', Area: 'Rows count: 3'),
    AreaItemModel(name: 'Item 2', Area: 'Rows count: 5'),
    AreaItemModel(name: 'Item 3', Area: 'Rows count: 2'),
    AreaItemModel(name: 'Item 4', Area: 'Rows count: 6'),
    AreaItemModel(name: 'Item 5', Area: 'Rows count: 8'),
    AreaItemModel(name: 'Item 6', Area: 'Rows count: 6'),
    AreaItemModel(name: 'Item 7', Area: 'Rows count: 7'),
    AreaItemModel(name: 'Item 8', Area: 'Rows count: 9'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            children: [
              TitleBar(
                text: HelperText.Area,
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
                        Navigator.pushNamed(context, RowScreen.id);
                      },
                      child: ListItem(
                        name: items[index].name,
                        levels: items[index].Area,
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