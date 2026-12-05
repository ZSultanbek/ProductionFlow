import 'package:productionflow/features/places/place.dart';

/// The places found, and whether they came from the cache and not the network.
class PlaceResult {
  const PlaceResult(this.items, {this.stale = false});

  final List<Place> items;

  /// true: we are offline and this is the last saved answer (F10).
  final bool stale;
}
