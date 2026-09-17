import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class CustomTextStyle {
  static TextStyle small(BuildContext context) {
    return Theme.of(context).textTheme.headlineSmall!.copyWith(
          fontSize: 14.0,
          fontWeight: FontWeight.w500,
          color: Colors.black,
        );
  }

  static TextStyle smallWhite(BuildContext context, {Color? color}) {
    return Theme.of(context).textTheme.headlineSmall!.copyWith(
          fontSize: 14.0,
          fontWeight: FontWeight.w500,
          color: color ?? Colors.white,
        );
  }

  static TextStyle medium(BuildContext context, {Color? color}) {
    return Theme.of(context).textTheme.headlineMedium!.copyWith(
          fontSize: 25.0,
          fontWeight: FontWeight.w500,
          color: color ?? Colors.black,
        );
  }

  static TextStyle large(BuildContext context, {Color? color}) {
    return Theme.of(context).textTheme.bodyLarge!.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w500,
          color: color ?? Colors.black,
        );
  }
}