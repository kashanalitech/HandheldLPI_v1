import 'package:flutter/material.dart';

import '../../core/Helper.dart';
import '../../theme/text_theme.dart';

class ListWidget extends StatefulWidget {
  final String text;
  final int count;

  const ListWidget({super.key, required this.text, required this.count});

  @override
  State<ListWidget> createState() => _ListWidgetState();
}

class _ListWidgetState extends State<ListWidget> {
  int facilityIndex = 1;

  void incrementFacility() {
    setState(() {
      facilityIndex = facilityIndex < widget.count
          ? facilityIndex + 1
          : widget.count; // Max is 3
    });
  }

  void decrementFacility() {
    setState(() {
      facilityIndex = facilityIndex > 1 ? facilityIndex - 1 : 1; // Min is 1
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: Helper.getHeight(context) * 0.07,
      margin: EdgeInsets.symmetric(
          horizontal: Helper.getWidth(context) * 0.12,
          vertical: Helper.getHeight(context) * 0.01),
      // color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: decrementFacility,
            child: Icon(
              Icons.arrow_left,
              size: 30,
            ),
          ),
          Text(
            '${widget.text}$facilityIndex',
            style: CustomTextStyle.medium(context),
          ),
          GestureDetector(
            onTap: incrementFacility,
            child: Icon(
              Icons.arrow_right,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }
}
