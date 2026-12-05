import 'package:flutter/material.dart';
import 'package:productionflow/core/widgets/busy_button.dart';
import 'package:productionflow/core/widgets/error_view.dart';
import 'package:productionflow/core/widgets/form_error.dart';
import 'package:productionflow/core/widgets/loading_view.dart';
import 'package:productionflow/features/days/day_error_message.dart';
import 'package:productionflow/features/days/move_model.dart';
import 'package:productionflow/features/days/shooting_day.dart';
import 'package:productionflow/features/days/widgets/affected_list.dart';
import 'package:provider/provider.dart';

/// The step before a day moves: what changes, which scenes move with it and
/// who has to know. Nothing is written until the button here is pressed.
/// Pops with the moved [ShootingDay].
class MovePreviewScreen extends StatelessWidget {
  const MovePreviewScreen({super.key});

  Future<void> _confirm(BuildContext context) async {
    final navigator = Navigator.of(context);
    final moved = await context.read<MoveModel>().apply();
    if (moved == null) return; // refused or refreshed: the screen says which
    navigator.pop<ShootingDay>(moved);
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<MoveModel>();
    final preview = model.preview;
    final error = model.error;
    final applyError = model.applyError;
    return Scaffold(
      appBar: AppBar(title: const Text('Who it affects')),
      body: error != null
          ? ErrorView(
              error: error,
              onRetry: model.load,
              onBack: () => Navigator.pop(context),
            )
          : preview == null
          ? const LoadingView()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final line in model.changes)
                  Text(line, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                if (model.refreshed)
                  const FormError(
                    'The day changed after you opened this. Here is the list '
                    'as it is now: check it and confirm again.',
                  ),
                AffectedList(preview: preview),
                const SizedBox(height: 16),
                if (applyError != null) FormError(dayErrorMessage(applyError)),
                BusyButton(
                  busy: model.applying,
                  label: 'Move the day',
                  onPressed: () => _confirm(context),
                ),
              ],
            ),
    );
  }
}
