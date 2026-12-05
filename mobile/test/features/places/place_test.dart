import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/places/place.dart';

// One feature exactly as photon.komoot.io sent it.
const _json = <String, dynamic>{
  'type': 'Feature',
  'properties': {
    'osm_type': 'W',
    'osm_id': 1296886349,
    'osm_key': 'leisure',
    'osm_value': 'park',
    'type': 'other',
    'name': 'Kok-Tobe Park',
    'city': 'Almaty',
    'country': 'Kazakhstan',
    'countrycode': 'KZ',
    'extent': [76.970016, 43.2422845, 76.9818445, 43.22485],
  },
  'geometry': {
    'type': 'Point',
    'coordinates': [76.9752069, 43.2335845],
  },
};

Map<String, dynamic> _with(Map<String, dynamic> properties) => {
  ..._json,
  'properties': {
    'osm_type': 'N',
    'osm_id': 7,
    'osm_value': 'bus_station',
    ...properties,
  },
};

void main() {
  test('fromJson reads the nested properties and the [lon, lat] point', () {
    final place = Place.fromJson(_json);

    expect(place.id, 'W1296886349');
    expect(place.title, 'Kok-Tobe Park');
    expect(place.point.lat, 43.2335845);
    expect(place.point.lon, 76.9752069);
    expect(place.street, isNull);
  });

  test('address and label use what is known', () {
    final place = Place.fromJson(_json);

    expect(place.address, 'Almaty, Kazakhstan');
    expect(place.label, 'Kok-Tobe Park, Almaty');
  });

  test('without a name the title is the street address', () {
    final place = Place.fromJson(
      _with({'street': 'Tole Bi', 'housenumber': '294', 'city': 'Almaty'}),
    );

    expect(place.title, 'Tole Bi 294');
    expect(place.address, 'Almaty');
    expect(place.label, 'Tole Bi 294, Almaty');
  });

  test('with nothing but a kind, the kind is the title', () {
    final place = Place.fromJson(_with({}));

    expect(place.title, 'bus station');
    expect(place.address, '');
    expect(place.label, 'bus station');
  });

  test('mapUri points at the place on openstreetmap.org', () {
    final uri = Place.fromJson(_json).mapUri;

    expect(uri.host, 'www.openstreetmap.org');
    expect(uri.queryParameters['mlat'], '43.2335845');
    expect(uri.fragment, 'map=17/43.2335845/76.9752069');
  });

  test('toJson and fromJson round-trip (the cache relies on it)', () {
    final place = Place.fromJson(_json);

    expect(Place.fromJson(place.toJson()).toJson(), place.toJson());
  });

  test('broken coordinates are a BadResponseException naming the field', () {
    final broken = {
      ..._json,
      'geometry': {
        'type': 'Point',
        'coordinates': ['76.9', '43.2'],
      },
    };

    expect(
      () => parseOrThrow('places', () => Place.fromJson(broken)),
      throwsA(
        isA<BadResponseException>().having(
          (e) => e.message,
          'message',
          allOf(contains('places'), contains('"coordinates"')),
        ),
      ),
    );
  });
}
