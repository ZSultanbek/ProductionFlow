import 'package:flutter/material.dart';
import 'package:productionflow/core/widgets/empty_view.dart';
import 'package:productionflow/core/widgets/error_view.dart';
import 'package:productionflow/core/widgets/loading_view.dart';
import 'package:productionflow/core/widgets/stale_banner.dart';
import 'package:productionflow/features/places/places_model.dart';
import 'package:productionflow/features/places/widgets/place_results.dart';
import 'package:provider/provider.dart';

/// The public catalogue: search for somewhere to shoot.
class PlacesScreen extends StatefulWidget {
  const PlacesScreen({super.key});

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  final _search = TextEditingController(text: PlacesModel.startQuery);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // The way out of "nothing found": back to the search the tab opens with.
  void _startOver() {
    _search.text = PlacesModel.startQuery;
    context.read<PlacesModel>().search(PlacesModel.startQuery);
  }

  // R21: loading, error with Retry, empty with an action, data.
  Widget _results(PlacesModel model) {
    final error = model.error;
    if (error != null) return ErrorView(error: error, onRetry: model.retry);
    if (model.loading && model.items.isEmpty) return const LoadingView();
    if (model.items.isEmpty) {
      return EmptyView(
        message: model.query.isEmpty
            ? 'Type the name of a place or an address.'
            : 'Nothing found for "${model.query}".',
        actionLabel: 'Show ${PlacesModel.startQuery}',
        onAction: _startOver,
      );
    }
    return PlaceResults(places: model.items);
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PlacesModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Locations')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                labelText: 'Search places',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: model.onQueryChanged,
              onSubmitted: model.search,
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
            ),
          ),
          // F10: the list came from the file cache, and says so.
          if (model.stale) StaleBanner(onRetry: model.retry),
          Expanded(child: _results(model)),
        ],
      ),
    );
  }
}
