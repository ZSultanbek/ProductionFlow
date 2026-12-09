import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend.dart';
import '../../core/places.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'place_widgets.dart';

/// Search-as-you-type over OpenStreetMap: a field, then the results. Used by
/// the Places tab and by the location picker in the day forms.
///
/// The request waits until the typing pauses, so "kok-tobe" is one request
/// and not eight, and an answer to an older query never replaces a newer one.
class PlaceSearchView extends ConsumerStatefulWidget {
  const PlaceSearchView({
    super.key,
    required this.onPick,
    this.initialQuery = '',
    this.autofocus = false,
    this.actionLabel,
  });

  final ValueChanged<Place> onPick;
  final String initialQuery;
  final bool autofocus;

  /// A button on each result ("Use"), for picking rather than browsing.
  final String? actionLabel;

  /// How long typing must pause before a search goes out.
  static const Duration debounce = Duration(milliseconds: 400);

  /// Shown before anything is typed: tapping one searches for it.
  static const List<String> suggestions = ['Kok-Tobe', 'Medeu', 'Park', 'Studio', 'Arbat'];

  @override
  ConsumerState<PlaceSearchView> createState() => _PlaceSearchViewState();
}

class _PlaceSearchViewState extends ConsumerState<PlaceSearchView> {
  late final TextEditingController _field = TextEditingController(text: widget.initialQuery);
  Timer? _timer;

  // Each search gets a number; the answer to an older one is dropped.
  int _generation = 0;
  String _query = '';
  bool _loading = false;
  Object? _error;
  List<Place> _results = const [];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.trim().isNotEmpty) {
      _search(widget.initialQuery);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _field.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _timer?.cancel();
    _timer = Timer(PlaceSearchView.debounce, () => _search(text));
    // The clear button follows the text straight away.
    setState(() {});
  }

  void _useSuggestion(String text) {
    _field.text = text;
    _search(text);
  }

  Future<void> _search(String text) async {
    _timer?.cancel();
    final generation = ++_generation;
    final query = text.trim();
    setState(() {
      _query = query;
      _error = null;
      _loading = query.isNotEmpty;
      if (query.isEmpty) {
        _results = const [];
      }
    });
    if (query.isEmpty) {
      return;
    }
    try {
      final results = await ref.read(placeSearchProvider).search(query);
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _results = results;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _clear() {
    _field.clear();
    _search('');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _field,
          autofocus: widget.autofocus,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'A place, an address, a street…',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _loading
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : _field.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _clear,
                  ),
            filled: true,
            fillColor: scheme.surfaceContainer,
          ),
          onChanged: _onChanged,
          onSubmitted: _search,
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
        ),
        const SizedBox(height: AppTheme.space4),
        Expanded(child: _body(context)),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    final error = _error;
    if (error != null) {
      return _Message(
        icon: error is ApiException && error.code == ApiException.networkCode
            ? Icons.cloud_off_rounded
            : Icons.error_outline_rounded,
        text: describeError(error),
        action: OutlinedButton(onPressed: () => _search(_query), child: const Text('Try again')),
      );
    }

    if (_query.isEmpty) {
      return ListView(
        children: [
          Text('Try', style: theme.textTheme.bodySmall),
          const SizedBox(height: AppTheme.space2),
          Wrap(
            spacing: AppTheme.space2,
            runSpacing: AppTheme.space2,
            children: [
              for (final s in PlaceSearchView.suggestions)
                ActionChip(
                  avatar: const Icon(Icons.north_east_rounded, size: 16),
                  label: Text(s),
                  onPressed: () => _useSuggestion(s),
                ),
            ],
          ),
          const SizedBox(height: AppTheme.space5),
          Text(
            'Search covers all of OpenStreetMap; results near Almaty come first.',
            style: muted,
          ),
        ],
      );
    }

    if (_loading && _results.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_results.isEmpty) {
      return _Message(
        icon: Icons.search_off_rounded,
        text: 'Nothing found for "$_query". Try a shorter name, or the street.',
      );
    }

    return ListView(
      children: [
        for (final place in _results)
          PlaceTile(
            place: place,
            actionLabel: widget.actionLabel,
            onTap: () => widget.onPick(place),
          ),
        const SizedBox(height: AppTheme.space3),
        const OsmAttribution(),
        const SizedBox(height: AppTheme.space5),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      children: [
        const SizedBox(height: AppTheme.space5),
        Icon(icon, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(height: AppTheme.space3),
        Text(
          text,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        if (action != null) ...[
          const SizedBox(height: AppTheme.space4),
          Align(alignment: Alignment.centerLeft, child: action),
        ],
      ],
    );
  }
}

/// Opens the search in a sheet and comes back with the place picked, or null.
/// [initialQuery] is usually what is already in the Location field.
Future<Place?> pickPlace(BuildContext context, {String initialQuery = ''}) {
  return showModalBottomSheet<Place>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.9,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppTheme.space5,
          0,
          AppTheme.space5,
          MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Find a location', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppTheme.space4),
            Expanded(
              child: PlaceSearchView(
                initialQuery: initialQuery,
                autofocus: initialQuery.isEmpty,
                actionLabel: 'Use',
                onPick: (place) => Navigator.of(context).pop(place),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
