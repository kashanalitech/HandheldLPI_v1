import 'package:flutter/material.dart';

import '../../core/Helper.dart';
import '../../theme/colors.dart';

class ListItem extends StatefulWidget {
  final String? name;
  final String? description;
  final String? levels;
  final Color? color;
  final Color? bordeCcolor;
  final TextStyle? textStyle;

  const ListItem({super.key, required this.name, this.description, this.levels, this.color, this.textStyle, this.bordeCcolor});

  @override
  State<ListItem> createState() => _ListItemState();
}

class _ListItemState extends State<ListItem> {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal:  Helper.getWidth(context) *0.01
          ,vertical: Helper.getHeight(context)  *0.01),
      padding: EdgeInsets.symmetric(horizontal:  Helper.getWidth(context)*0.015
          ,vertical: Helper.getHeight(context) * 0.02),
      decoration: BoxDecoration(
        border: Border.all(color: blue),
        borderRadius: BorderRadius.circular(15),
        color: widget.color??Colors.white,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        // crossAxisAlignment :widget.description == null || widget.levels == null ?
        crossAxisAlignment :widget.levels == null ?
        CrossAxisAlignment.center :CrossAxisAlignment.start ,
        children: [
          // Padding(padding: EdgeInsets.symmetric(vertical: Helper.getHeight(context) *0.00001),),

          Text(
            widget.name!,
            style:  widget.textStyle ?? Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.black),
          ),
          Padding(padding: EdgeInsets.symmetric(vertical: 5)),
          // if (widget.description != null)
          //   Text(
          //     widget.description!,
          //     style: Theme.of(context).textTheme.bodyMedium,
          //   ),
          if (widget.levels != null)
            Text(
              widget.levels!,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          Padding(padding: EdgeInsets.symmetric(vertical: Helper.getHeight(context) *0.009),),

        ],
      ),
    );
  }
}