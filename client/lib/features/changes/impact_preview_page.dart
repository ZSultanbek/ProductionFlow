import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend.dart';
import '../../core/dates.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

/// Who and what moving a day affects (US-07), and the one button that makes
/// the move (US-08). This is the screen the product exists for.
///
/// Nothing has changed while this screen is open. Confirming sends the preview
/// token back; the server re-checks that this list is still true, moves the
/// day, logs it and notifies the people below. If the list went stale in the
/// meantime — someone was attached to the day — it says so and offers to look
/// again, instead of notifying the wrong people.
class ImpactPreviewPage extends ConsumerStatefulWidget {
  const ImpactPreviewPage({
    super.key,
    required this.sheet,
    required this.move,
    required this.preview,
  });

  /// The day as it is now.
  final CallSheet sheet;
  final DayMove move;
  final ChangePreview preview;

  @override
  ConsumerState<ImpactPreviewPage> createState() => _ImpactPreviewPageState();
}

class _ImpactPreviewPageState extends ConsumerState<ImpactPreviewPage> {
  late ChangePreview _preview = widget.preview;
  bool _busy = false;

  /// Set when the preview no longer holds; the screen then offers to refresh.
  String? _stale;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final applied = await ref
          .read(backendProvider)
          .applyMoveDay(widget.sheet.id, widget.move, _preview.previewToken);
      if (!mounted) {
        return;
      }
      refreshAfterDayChange(ref, projectId: widget.sheet.projectId, dayId: widget.sheet.id);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (applied.notifiedCount) {
            0 => 'Day moved.',
            1 => 'Day moved. 1 person notified.',
            final n => 'Day moved. $n people notified.',
          }),
        ),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        final code = error is ApiException ? error.code : '';
        if (code == 'preview_stale' || code == 'preview_expired') {
          _stale = code == 'preview_expired'
              ? 'This preview is more than ten minutes old.'
              : 'The day or the people on it changed since you opened this.';
        } else {
          _error = describeError(error);
        }
      });
    }
  }

  /// Asks for the impact again, with the same move.
  Future<void> _lookAgain() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final fresh = await ref.read(backendProvider).previewMoveDay(
        widget.sheet.id,
        shootDate: widget.move.shootDate,
        callTime: widget.move.callTime,
        location: widget.move.location,
      );
      if (mounted) {
        setState(() {
          _preview = fresh;
          _stale = null;
          _busy = false;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = describeError(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sheet = widget.sheet;
    final preview = _preview;
    final people = preview.participants;
    final withoutApp = people.where((p) => !p.hasAccount).length;
    final stale = _stale;

    return Scaffold(
      appBar: AppBar(title: const Text('Who this affects')),
      body: PageBody(
        children: [
          Eyebrow(sheet.projectName),
          const SizedBox(height: AppTheme.space2),
          Text('Move ${formatShootDate(sheet.shootDate)}', style: theme.textTheme.headlineLarge),
          const SizedBox(height: AppTheme.space5),

          _BeforeAfter(sheet: sheet, diff: preview.diff),
          const SizedBox(height: AppTheme.space4),

          Row(
            children: [
              Expanded(child: _Stat(value: preview.scenes.length, label: 'scenes')),
              const SizedBox(width: AppTheme.space3),
              Expanded(child: _Stat(value: people.length, label: 'people')),
              const SizedBox(width: AppTheme.space3),
              Expanded(
                child: _Stat(value: preview.willNotifyCount, label: 'notified', strong: true),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space6),

          SectionHeader('Scenes', count: preview.scenes.length),
          if (preview.scenes.isEmpty)
            Text('No scenes are on this day.', style: theme.textTheme.bodyMedium),
          for (final scene in preview.scenes)
            Card(
              margin: const EdgeInsets.only(bottom: AppTheme.space2),
              child: ListTile(
                leading: Text(scene.number, style: theme.textTheme.titleLarge),
                title: Text(scene.description.isEmpty ? 'Scene ${scene.number}' : scene.description),
              ),
            ),
          const SizedBox(height: AppTheme.space5),

          SectionHeader('People', count: people.length),
          if (people.isEmpty)
            Text(
              'Nobody is attached to this day, so nobody needs to be told.',
              style: theme.textTheme.bodyMedium,
            ),
          for (final person in people) _PersonRow(person: person),
          if (withoutApp > 0) ...[
            const SizedBox(height: AppTheme.space2),
            Text(
              withoutApp == 1
                  ? '1 person has no app — they will not get a notification, so tell them yourself.'
                  : '$withoutApp people have no app — they will not get a notification, so tell them yourself.',
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppTheme.space6),

          if (stale != null) ...[
            _StaleBanner(message: stale, busy: _busy, onLookAgain: _lookAgain),
            const SizedBox(height: AppTheme.space4),
          ],
          if (_error != null) ...[
            FormError(_error!),
            const SizedBox(height: AppTheme.space4),
          ],
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _busy || stale != null ? null : _confirm,
              icon: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Icon(Icons.check_rounded),
              label: Text(switch (preview.willNotifyCount) {
                0 => 'Confirm change',
                1 => 'Confirm and notify 1 person',
                final n => 'Confirm and notify $n people',
              }),
            ),
          ),
          const SizedBox(height: AppTheme.space2),
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Not now — nothing has changed'),
          ),
          const SizedBox(height: AppTheme.space7),
        ],
      ),
    );
  }
}

/// The day now and after, side by side; what changes is marked.
class _BeforeAfter extends StatelessWidget {
  const _BeforeAfter({required this.sheet, required this.diff});

  final CallSheet sheet;
  final Map<String, FieldChange> diff;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    String show(String field, String? value) {
      if (value == null || value.isEmpty) {
        return 'not set';
      }
      return field == 'shoot_date' ? formatShootDate(value) : value;
    }

    final rows = [
      ('shoot_date', 'Date', sheet.shootDate),
      ('call_time', 'Call time', sheet.callTime),
      ('location', 'Location', sheet.location),
    ];

    return Card(
      color: scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space4),
        child: Column(
          children: [
            for (final (field, label, now) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppTheme.space2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 84, child: Text(label, style: theme.textTheme.bodySmall)),
                    Expanded(
                      child: switch (diff[field]) {
                        final change? => Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppTheme.space2,
                          children: [
                            Text(
                              show(field, change.from),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                            Icon(Icons.arrow_forward_rounded, size: 18, color: scheme.onSurfaceVariant),
                            Text(
                              show(field, change.to),
                              style: theme.textTheme.titleMedium?.copyWith(color: scheme.tertiary),
                            ),
                          ],
                        ),
                        null => Text(show(field, now), style: theme.textTheme.bodyLarge),
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.strong = false});

  final int value;
  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.space3, horizontal: AppTheme.space3),
      decoration: BoxDecoration(
        color: strong ? scheme.secondaryContainer : scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
      ),
      child: Column(
        children: [
          Text('$value', style: theme.textTheme.headlineMedium),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.person});

  final AffectedParticipant person;

  @override
  Widget build(BuildContext context) {
    final reasons = [
      if (person.onSetAllDay) 'on set all day',
      if (person.sceneNumbers.isNotEmpty)
        person.sceneNumbers.length == 1
            ? 'in scene ${person.sceneNumbers.single}'
            : 'in scenes ${person.sceneNumbers.join(', ')}',
    ];
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: PersonAvatar(person.displayName, radius: 18),
      title: Text('${person.displayName} · ${person.role}'),
      subtitle: Text(reasons.join(' and ')),
      trailing: person.hasAccount ? null : const Tag('no app'),
    );
  }
}

class _StaleBanner extends StatelessWidget {
  const _StaleBanner({required this.message, required this.busy, required this.onLookAgain});

  final String message;
  final bool busy;
  final VoidCallback onLookAgain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppTheme.space4),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$message Nothing was changed.',
            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onTertiaryContainer),
          ),
          const SizedBox(height: AppTheme.space3),
          OutlinedButton.icon(
            onPressed: busy ? null : onLookAgain,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Look again'),
          ),
        ],
      ),
    );
  }
}
