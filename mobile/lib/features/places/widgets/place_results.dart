import 'package:flutter/material.dart';
import 'package:productionflow/features/places/place.dart';
import 'package:productionflow/features/places/widgets/place_tile.dart';

/// F6: a list on a phone, a grid of cards from 600 px.
class PlaceResults extends StatelessWidget {
  const PlaceResults({super.key, required this.places});

  final List<Place> places;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 600) {
        return ListView(
          children: [for (final p in places) PlaceTile(place: p)],
        );
      }
      return GridView(
        padding: const EdgeInsets.all(8),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 360,
          // The card's height follows the font size, so the largest system
          // font still fits two lines of text.
          mainAxisExtent: MediaQuery.textScalerOf(context).scale(80),
        ),
        children: [
          for (final p in places)
            Card(
              child: Center(child: PlaceTile(place: p)),
            ),
        ],
      );
    },
  );
}
