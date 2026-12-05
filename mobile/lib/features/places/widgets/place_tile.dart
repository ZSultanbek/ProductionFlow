import 'package:flutter/material.dart';
import 'package:productionflow/core/app/routes.dart';
import 'package:productionflow/features/places/place.dart';

/// One place in the results; a tap opens it.
class PlaceTile extends StatelessWidget {
  const PlaceTile({super.key, required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.place_outlined),
    title: Text(place.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      [
        place.kindLabel,
        if (place.address.isNotEmpty) place.address,
      ].join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    onTap: () => Navigator.pushNamed(context, Routes.place, arguments: place),
  );
}
