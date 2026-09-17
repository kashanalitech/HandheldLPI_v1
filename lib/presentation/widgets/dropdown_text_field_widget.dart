import 'package:flutter/material.dart';

class DropdownTextFieldWidget extends StatefulWidget {
  final String hint;
  final List<DropdownMenuItem<String>> items;
  final ValueSetter<String> onChanged;
  final String? selectedItem;

  const DropdownTextFieldWidget({
    Key? key,
    required this.hint,
    required this.items,
    required this.onChanged,
    this.selectedItem,
  }) : super(key: key);

  @override
  _DropdownTextFieldWidgetState createState() =>
      _DropdownTextFieldWidgetState();
}

class _DropdownTextFieldWidgetState extends State<DropdownTextFieldWidget> {
  String? _currentSelectedValue;

  @override
  void initState() {
    super.initState();
    _currentSelectedValue = widget.selectedItem;
  }

  @override
  void didUpdateWidget(covariant DropdownTextFieldWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedItem != oldWidget.selectedItem) {
      setState(() {
        _currentSelectedValue = widget.selectedItem;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(8.0),
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 5.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: Colors.grey),
      ),
      child: DropdownButton<String>(
        isExpanded: true,
        value: _currentSelectedValue,
        hint: Text(
          widget.hint,
          style: const TextStyle(
            color: Colors.black54,
            fontSize: 16,
          ),
        ),
        icon: const Icon(Icons.arrow_drop_down),
        iconSize: 24,
        underline: const SizedBox(),
        onChanged: (String? newValue) {
          setState(() {
            _currentSelectedValue = newValue;
          });
          if (newValue != null) {
            widget.onChanged(newValue);
          }
        },
        items: widget.items,
      ),
    );
  }
}
