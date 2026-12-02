import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';

// One change, drawn like a commit in a git log: a dot on a line, who did
// what, a short id, and the fields that changed as "-" and "+" lines.

/// Turns a day id from a scene's diff into something a person can read.
typedef DayName = String Function(String? dayId);

/// [days] are the project's days; a scene's diff holds day ids, not dates.
DayName dayNamer(Iterable<ShootingDay> days) {
  final byId = {for (final day in days) day.id: day};
  return (dayId) {
    if (dayId == null) {
      return 'not on a day';
    }
    final day = byId[dayId];
    return day == null ? 'another day' : formatShootDate(day.shootDate);
  };
}

/// "Madina moved Mon 2 Nov", "Madina put scene 14 on Wed 4 Nov".
String describeChange(ChangeEvent event, DayName dayName) {
  final who = event.actorName ?? 'Someone';
  if (event.entityType == ChangeEvent.shootingDay) {
    final day = event.diff['shoot_date']?.from ?? event.entityLabel;
    return '$who moved ${formatShootDate(day)}';
  }

  final scene = 'scene ${event.entityLabel}';
  final move = event.diff['shooting_day_id'];
  if (move == null) {
    return '$who rewrote $scene';
  }
  if (move.from == null) {
    return '$who put $scene on ${dayName(move.to)}';
  }
  if (move.to == null) {
    return '$who took $scene off ${dayName(move.from)}';
  }
  return '$who moved $scene to ${dayName(move.to)}';
}

/// The fields in the order a call sheet lists them.
const List<(String, String)> _fields = [
  ('shoot_date', 'date'),
  ('call_time', 'call'),
  ('location', 'place'),
  ('shooting_day_id', 'day'),
  ('description', 'text'),
];

String _show(String field, String? value, DayName dayName) {
  if (field == 'shooting_day_id') {
    return dayName(value);
  }
  if (value == null || value.isEmpty) {
    return '—';
  }
  return field == 'shoot_date' ? formatShootDate(value) : value;
}

class ChangeEntry extends ConsumerWidget {
  const ChangeEntry({
    super.key,
    required this.event,
    required this.dayName,
    this.last = false,
  });

  final ChangeEvent event;
  final DayName dayName;

  /// The oldest entry shown: its line stops at the dot.
  final bool last;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = ref.watch(clockProvider)();
    final mono = theme.textTheme.bodySmall?.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Courier New', 'Courier'],
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The graph: a dot per change, joined by a line.
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 6),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.primary, width: 3),
                  ),
                ),
                if (!last) Expanded(child: Container(width: 2, color: scheme.outlineVariant)),
              ],
            ),
          ),
          const SizedBox(width: AppTheme.space3),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.space5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(describeChange(event, dayName), style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppTheme.space1),
                  Row(
                    children: [
                      Text(event.shortId, style: mono?.copyWith(color: scheme.primary)),
                      Text('  ·  ${timeAgo(event.createdAt, now)}', style: theme.textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space2),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space3,
                      vertical: AppTheme.space2,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppTheme.space2),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (field, label) in _fields)
                          if (event.diff[field] case final change?) ...[
                            Text(
                              '- $label  ${_show(field, change.from, dayName)}',
                              style: mono?.copyWith(color: AppTheme.diffRemoved(scheme)),
                            ),
                            Text(
                              '+ $label  ${_show(field, change.to, dayName)}',
                              style: mono?.copyWith(color: AppTheme.diffAdded(scheme)),
                            ),
                          ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A list of changes as one timeline, or a quiet line when there are none.
class ChangeTimeline extends StatelessWidget {
  const ChangeTimeline({super.key, required this.events, required this.dayName, required this.empty});

  final List<ChangeEvent> events;
  final DayName dayName;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (events.isEmpty) {
      return Text(
        empty,
        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < events.length; i++)
          ChangeEntry(event: events[i], dayName: dayName, last: i == events.length - 1),
      ],
    );
  }
}
