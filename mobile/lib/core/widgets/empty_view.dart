import 'package:flutter/material.dart';

/// The empty state of a list (R21): one sentence and one action, so an empty
/// screen always says what to do next.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
    // Scrolls when it does not fit: at the largest system font the sentence
    // and the button are taller than a small phone (F6).
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    ),
  );
}
