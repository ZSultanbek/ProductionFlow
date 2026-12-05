import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/places/geo_point.dart';
import 'package:productionflow/features/places/place.dart';
import 'package:productionflow/features/places/place_repository.dart';
import 'package:productionflow/features/places/place_result.dart';

/// No network, always the same answers (R7): six places in Almaty, matched
/// by name or city. [error] fails every call; [stale] marks the answers as
/// coming from the cache.
class FakePlaceRepository implements PlaceRepository {
  FakePlaceRepository({
    this.error,
    this.stale = false,
    this.delay = Duration.zero,
  });

  ApiException? error;
  bool stale;
  final Duration delay;

  /// Every search that was sent: typing "kok" quickly must send one (F4).
  final List<String> searches = [];

  static const kokTobe = Place(
    osmType: 'W',
    osmId: 1296886349,
    kind: 'park',
    name: 'Kok-Tobe Park',
    city: 'Almaty',
    country: 'Kazakhstan',
    point: GeoPoint(lat: 43.2335845, lon: 76.9752069),
  );

  static const all = [
    kokTobe,
    Place(
      osmType: 'W',
      osmId: 25436861,
      kind: 'park',
      name: 'Panfilov Park',
      city: 'Almaty',
      country: 'Kazakhstan',
      point: GeoPoint(lat: 43.2587, lon: 76.9534),
    ),
    Place(
      osmType: 'N',
      osmId: 300100,
      kind: 'bus_station',
      name: 'Sayran bus station',
      street: 'Tole Bi',
      houseNumber: '294',
      city: 'Almaty',
      country: 'Kazakhstan',
      point: GeoPoint(lat: 43.2433, lon: 76.8578),
    ),
    Place(
      osmType: 'N',
      osmId: 300200,
      kind: 'cafe',
      street: 'Abay Avenue',
      houseNumber: '10',
      city: 'Almaty',
      country: 'Kazakhstan',
      point: GeoPoint(lat: 43.2409, lon: 76.9455),
    ),
    Place(
      osmType: 'W',
      osmId: 300300,
      kind: 'ice_rink',
      name: 'Medeu',
      city: 'Almaty',
      country: 'Kazakhstan',
      point: GeoPoint(lat: 43.1576, lon: 77.0589),
    ),
    Place(
      osmType: 'R',
      osmId: 300400,
      kind: 'city',
      name: 'Almaty',
      country: 'Kazakhstan',
      point: GeoPoint(lat: 43.2364, lon: 76.9457),
    ),
  ];

  @override
  Future<PlaceResult> search(String query) async {
    searches.add(query);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final failure = error;
    if (failure != null) throw failure;
    final q = query.toLowerCase();
    return PlaceResult([
      for (final p in all)
        if ('${p.title} ${p.city}'.toLowerCase().contains(q)) p,
    ], stale: stale);
  }
}
