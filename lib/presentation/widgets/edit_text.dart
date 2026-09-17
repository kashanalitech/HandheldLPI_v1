
import 'package:flutter/material.dart';

import '../../core/Helper.dart';
import '../../theme/colors.dart';


class EditText extends StatelessWidget {
  final TextEditingController controller;
  final String? hintText;
  final String? labelText;
  final TextInputAction? underline;
  final TextInputType keyboardType;
  final bool obscureText;
  final IconData? prefixIcon;
  final IconData? sufixIcon;
  final FormFieldValidator<String>? validator;
  final Function(String)? onChanged;
  final int maxLines;
  final bool enabled;
  final FocusNode focusNode;

  const EditText({
    super.key,
    required this.controller,
    this.hintText,
    this.labelText,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.prefixIcon,
    this.validator,
    this.onChanged,
    this.maxLines = 1,
    this.enabled = true,
    required this.focusNode,
    this.sufixIcon, this.underline,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction: underline,
      maxLines: maxLines,
      enabled: enabled,
      decoration: InputDecoration(
        hintText: hintText,
        labelText: labelText,
        suffixIcon: sufixIcon != null ? Padding(
          padding:  EdgeInsets.only(bottom: Helper.getHeight(context)*0.06,left: Helper.getWidth(context)*0.03),
          child: Icon(sufixIcon,color: red,size: 10,),
        ) : null,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon,color: blue,) : null,
        border:  OutlineInputBorder(),
      ),
      validator: validator,
      onChanged: onChanged,
    );
  }
}
