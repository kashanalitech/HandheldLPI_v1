import 'package:flutter/material.dart';
import 'dart:ui';

extension ColorExtension on Color {
  String toHex() {
    return '#' + this.value.toRadixString(16).padLeft(8, '0').substring(2);
  }
}
final Color greyy =Color(0xff535353);
final Color blue =Color(0xff0B7A9A);
final Color lightBlue =Color(0xffA6C9D5);
final Color newWhite =Color(0xffc1c1c1);
final Color darkGrey =Color(0xff535353);
final Color lightGrey =Color(0xffbebebe);
final Color background = Colors.white;
final Color black = Colors.black;
final Color white = Colors.white;
final Color red = Colors.red;
// final Color textPrimaryColor = Color.fromRGBO(33,33,33,1);
// final Color dividerColor = Color.fromRGBO(189,189,189,1);
// final Color textIconColorGray = Color.fromRGBO(190, 190, 190, 1);
// final Color greenColor = Color.fromRGBO(76,175,80,1);
