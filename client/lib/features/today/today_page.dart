import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../app_shell/app_shell.dart';

/// The first screen after opening the app (US-05): where do I need to be, and
/// when. Today's shooting days across every project I am in — or, if today is
/// free, the next day that is not. Never an empty screen while something is
/// still ahead.
class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Today'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(todayProvider),
          ),
          const AccountButton(),
          const SizedBox(width: AppTheme.space2),
        ],
      ),
      body: AsyncView<Today>(
        value: today,
        onRetry: () => ref.invalidate(todayProvider),
        builder: (data) {
          final date = data.date;
          if (date == null) {
            return MessageState(
              icon: Icons.event_available_outlined,
              title: 'Nothing scheduled',
              body:
                  'None of your projects has a shooting day coming up. When a '
                  'producer adds one, it shows here.',
              action: OutlinedButton(
                onPressed: () => context.go(Routes.projects),
                child: const Text('Open projects'),
              ),
            );
          }
          return PageBody(
            onRefresh: () async {
              try {
                // Completes when the reload does, which is what tells the
                // pull-to-refresh spinner to go away.
                ref.invalidate(todayProvider);
                await ref.read(todayProvider.future);
              } on Object {
                // Nothing to do here: the failed state is shown by AsyncView.
              }
            },
            children: [
              _DateHeader(date: date, isToday: data.isToday),
              const SizedBox(height: AppTheme.space5),
              const _NewsBanner(),
              for (final day in data.days) ...[
                _AgendaCard(day: day),
                const SizedBox(height: AppTheme.space4),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.date, required this.isToday});

  final String date;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(isToday ? 'Shooting today' : 'Nothing today · next shooting day'),
        const SizedBox(height: AppTheme.space2),
        Text(formatShootDate(date), style: theme.textTheme.headlineLarge),
      ],
    );
  }
}

/// "2 changes to your schedule" when the Inbox has unread news — the one
/// thing worth interrupting the Today screen for.
class _NewsBanner extends ConsumerWidget {
  const _NewsBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(inboxProvider).value?.unreadCount ?? 0;
    if (unread == 0) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.space4),
      child: Material(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          onTap: () => context.go(Routes.notifications),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.space4),
            child: Row(
              children: [
                Icon(Icons.event_repeat_rounded, color: scheme.onTertiaryContainer),
                const SizedBox(width: AppTheme.space3),
                Expanded(
                  child: Text(
                    unread == 1 ? '1 change to your schedule' : '$unread changes to your schedule',
                    style: theme.textTheme.titleSmall?.copyWith(color: scheme.onTertiaryContainer),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: scheme.onTertiaryContainer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One shooting day, as it concerns me: the call time first and largest,
/// because it is the one thing nobody can afford to get wrong.
class _AgendaCard extends StatelessWidget {
  const _AgendaCard({required this.day});

  final AgendaDay day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(Routes.day(day.projectId, day.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The call time on its own band, readable at arm's length.
            Container(
              color: scheme.surfaceContainer,
              padding: const EdgeInsets.fromLTRB(
                AppTheme.space5,
                AppTheme.space4,
                AppTheme.space4,
                AppTheme.space4,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(day.projectName, style: theme.textTheme.titleSmall),
                        const SizedBox(height: AppTheme.space2),
                        Text('Call time', style: theme.textTheme.bodySmall),
                        // The accent, used once per card: the call time.
                        Text(
                          day.callTime,
                          style: theme.textTheme.displayMedium?.copyWith(color: scheme.tertiary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppTheme.space5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.place_outlined, size: 20, color: scheme.onSurfaceVariant),
                      const SizedBox(width: AppTheme.space2),
                      Expanded(
                        child: Text(
                          day.location.isEmpty ? 'Location not set yet' : day.location,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  if (day.iAmOnSetAllDay) ...[
                    const SizedBox(height: AppTheme.space3),
                    Row(
                      children: [
                        Icon(Icons.badge_outlined, size: 20, color: scheme.onSurfaceVariant),
                        const SizedBox(width: AppTheme.space2),
                        Text('You are on set all day', style: theme.textTheme.titleSmall),
                      ],
                    ),
                  ],
                  if (day.myScenes.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.space4),
                    Text('Your scenes', style: theme.textTheme.bodySmall),
                    const SizedBox(height: AppTheme.space2),
                    for (final scene in day.myScenes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppTheme.space2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              constraints: const BoxConstraints(minWidth: 44),
                              margin: const EdgeInsets.only(right: AppTheme.space3),
                              padding: const EdgeInsets.symmetric(horizontal: AppTheme.space2, vertical: 2),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(AppTheme.space2),
                              ),
                              child: Text(
                                scene.number,
                                style: theme.textTheme.titleSmall,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                scene.description,
                                style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (!day.iAmOnSetAllDay && day.myScenes.isEmpty) ...[
                    const SizedBox(height: AppTheme.space3),
                    Text(
                      'You are not in any scene on this day.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
