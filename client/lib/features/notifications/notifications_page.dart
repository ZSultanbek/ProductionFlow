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

/// Changes that affect me (US-09): a day I am on moved. The same notices a
/// phone gets as push notifications, kept here so none is lost.
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  Future<void> _readAll(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(backendProvider).markAllNotificationsRead();
      ref.invalidate(inboxProvider);
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(describeError(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inbox = ref.watch(inboxProvider);
    final unread = inbox.value?.unreadCount ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inbox'),
        actions: [
          if (unread > 0)
            TextButton(onPressed: () => _readAll(context, ref), child: const Text('Mark all read')),
          const AccountButton(),
          const SizedBox(width: AppTheme.space2),
        ],
      ),
      body: AsyncView<Inbox>(
        value: inbox,
        onRetry: () => ref.invalidate(inboxProvider),
        builder: (data) {
          if (data.items.isEmpty) {
            return const MessageState(
              icon: Icons.notifications_none_rounded,
              title: 'All quiet',
              body:
                  'When a producer moves a day you are on, you will hear about it '
                  'here — and on your phone, if notifications are on.',
            );
          }
          return PageBody(
            onRefresh: () async {
              try {
                ref.invalidate(inboxProvider);
                await ref.read(inboxProvider.future);
              } on Object {
                // Shown by AsyncView.
              }
            },
            children: [
              for (final item in data.items) ...[
                _NotificationCard(item: item),
                const SizedBox(height: AppTheme.space3),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// "Dead Air · Mon 2 Nov moved", the same words as the push notification.
String notificationTitle(AppNotification n) {
  final day = n.event.diff['shoot_date']?.from ?? n.event.entityLabel;
  return '${n.projectName} · ${formatShootDate(day)} moved';
}

/// "Date Mon 2 Nov → Wed 4 Nov · Call 07:30 → 08:00".
String notificationBody(AppNotification n) {
  String show(String field, String? value) {
    if (value == null || value.isEmpty) {
      return '—';
    }
    return field == 'shoot_date' ? formatShootDate(value) : value;
  }

  return [
    for (final (field, label) in const [('shoot_date', 'Date'), ('call_time', 'Call'), ('location', 'Place')])
      if (n.event.diff[field] case final change?)
        '$label ${show(field, change.from)} → ${show(field, change.to)}',
  ].join(' · ');
}

class _NotificationCard extends ConsumerWidget {
  const _NotificationCard({required this.item});

  final AppNotification item;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    if (!item.read) {
      try {
        await ref.read(backendProvider).markNotificationRead(item.id);
        ref.invalidate(inboxProvider);
      } on Object {
        // Opening the day matters more than the dot going away.
      }
    }
    if (context.mounted && item.event.entityType == ChangeEvent.shootingDay) {
      context.go(Routes.day(item.projectId, item.event.entityId));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = ref.watch(clockProvider)();

    return Card(
      clipBehavior: Clip.antiAlias,
      color: item.read ? null : scheme.surfaceContainerHigh,
      child: InkWell(
        onTap: () => _open(context, ref),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.space4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.event_repeat_rounded,
                color: item.read ? scheme.onSurfaceVariant : scheme.tertiary,
              ),
              const SizedBox(width: AppTheme.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(notificationTitle(item), style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppTheme.space1),
                    Text(notificationBody(item), style: theme.textTheme.bodyMedium),
                    const SizedBox(height: AppTheme.space2),
                    Text(
                      '${item.event.actorName ?? 'Someone'} · ${timeAgo(item.createdAt, now)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (!item.read) const Tag('new', strong: true),
            ],
          ),
        ),
      ),
    );
  }
}
