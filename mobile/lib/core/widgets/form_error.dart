import 'package:flutter/material.dart';

/// Why the server refused a form, in the error colour above its button.
/// (What is wrong with one field is shown beside that field by its validator.)
class FormError extends StatelessWidget {
  const FormError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
