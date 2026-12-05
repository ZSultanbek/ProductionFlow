import 'package:flutter/material.dart';

/// A TextFormField that closes the keyboard on a tap outside it (R24).
class FormTextField extends StatelessWidget {
  const FormTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.validator,
    this.action = TextInputAction.next,
    this.keyboardType,
    this.obscure = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;
  final TextInputAction action;
  final TextInputType? keyboardType;
  final bool obscure;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    validator: validator,
    textInputAction: action,
    keyboardType: keyboardType,
    obscureText: obscure,
    onFieldSubmitted: onSubmitted,
    onTapOutside: (_) => FocusScope.of(context).unfocus(),
  );
}
