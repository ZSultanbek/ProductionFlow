import 'package:flutter/material.dart';
import 'package:productionflow/core/dates.dart';
import 'package:productionflow/features/days/call_sheet.dart';

/// The top of a call sheet: when, where, and how many people it needs.
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.sheet});

  final CallSheet sheet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final people = sheet.peopleCount;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(sheet.projectName, style: text.labelLarge),
          Text(Dates.long(sheet.shootDate), style: text.headlineSmall),
          const SizedBox(height: 8),
          Text('Call time ${sheet.callTime}', style: text.titleMedium),
          Text(
            sheet.location.isEmpty ? 'Location not set yet' : sheet.location,
          ),
          const SizedBox(height: 8),
          Text(people == 1 ? '1 person needed' : '$people people needed'),
        ],
      ),
    );
  }
}
