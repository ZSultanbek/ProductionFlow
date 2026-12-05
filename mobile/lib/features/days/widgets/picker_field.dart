import 'package:flutter/material.dart';

/// A field that is filled by a picker and not by typing: read-only, and a
/// tap opens whatever [onTap] shows (R24).
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    required this.validator,
    required this.onTap,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final FormFieldValidator<String> validator;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    readOnly: true,
    onTap: onTap,
    validator: validator,
    decoration: InputDecoration(labelText: label, suffixIcon: Icon(icon)),
  );
}
