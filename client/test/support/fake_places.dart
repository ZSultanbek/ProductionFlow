import 'package:productionflow/core/backend.dart';
import 'package:productionflow/core/places.dart';

/// A [PlaceSearch] that answers from [places], matching on the title, and
/// remembers what it was asked. Set [error] to make every search fail.
class FakePlaces implements PlaceSearch {
  final List<Place> places = [];
  final List<String> asked = [];
  ApiException? error;

  @override
  Future<List<Place>> search(String query) async {
    asked.add(query);
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return [
      for (final p in places)
        if (p.title.toLowerCase().contains(query.toLowerCase())) p,
    ];
  }
}

const Place kokTobe = Place(
  osmType: 'N',
  osmId: 1,
  kind: 'peak',
  point: GeoPoint(lat: 43.2297, lon: 76.9785),
  name: 'Kok-Tobe',
  district: 'Medeu District',
  city: 'Almaty',
  country: 'Kazakhstan',
);

const Place centralPark = Place(
  osmType: 'W',
  osmId: 6,
  kind: 'park',
  point: GeoPoint(lat: 43.2617, lon: 76.9678),
  name: 'Central Park',
  street: 'Gogol Street',
  houseNumber: '1',
  city: 'Almaty',
  country: 'Kazakhstan',
);
