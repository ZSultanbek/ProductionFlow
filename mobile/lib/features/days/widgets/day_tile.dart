import 'package:flutter/material.dart';
import 'package:productionflow/core/dates.dart';
import 'package:productionflow/features/days/shooting_day.dart';

/// One day in the schedule. [onDelete] is null for people who may not delete.
class DayTile extends StatelessWidget {
  const DayTile({
    super.key,
    required this.day,
    required this.deleting,
    required this.onTap,
    required this.onDelete,
  });

  final ShootingDay day;

  /// This row's delete is in flight: it shows a spinner, not a button (R25).
  final bool deleting;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.event),
    title: Text(Dates.long(day.shootDate)),
    subtitle: Text(day.summary),
    onTap: onTap,
    trailing: onDelete == null
        ? null
        : deleting
        ? const SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : IconButton(
            tooltip: 'Delete this day',
            icon: const Icon(Icons.delete_outline),
            onPressed: onDelete,
          ),
  );
}
