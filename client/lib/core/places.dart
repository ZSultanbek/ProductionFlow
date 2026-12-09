import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'backend.dart';
import 'providers.dart';

// Searching for somewhere to shoot: the public OpenStreetMap catalogue,
// through Photon (photon.komoot.io). No key, no account, nothing of ours.
// The same search mobile/ uses; see mobile/lib/features/places.
//
// This talks to Photon directly, not through our API: the server has no
// business proxying a public map search, and the app works the same either way.

/// Where a place is: latitude and longitude in degrees.
class GeoPoint {
  const GeoPoint({required this.lat, required this.lon});

  final double lat;
  final double lon;
}

/// A place from OpenStreetMap: a park, a studio, a street, a whole town.
/// Almost every field can be missing, so each is nullable but [kind] and
/// [point].
class Place {
  const Place({
    required this.osmType,
    required this.osmId,
    required this.kind,
    required this.point,
    this.name,
    this.street,
    this.houseNumber,
    this.district,
    this.city,
    this.country,
  });

  /// One GeoJSON feature from Photon: the fields sit in `properties`, the
  /// position in `geometry`, and GeoJSON writes [longitude, latitude].
  factory Place.fromJson(Map<String, dynamic> json) {
    final properties = json['properties'] as Map<String, dynamic>;
    final coordinates = (json['geometry'] as Map<String, dynamic>)['coordinates'] as List<dynamic>;
    return Place(
      osmType: properties['osm_type'] as String? ?? '',
      osmId: (properties['osm_id'] as num?)?.toInt() ?? 0,
      kind: properties['osm_value'] as String? ?? 'place',
      point: GeoPoint(
        lat: (coordinates[1] as num).toDouble(),
        lon: (coordinates[0] as num).toDouble(),
      ),
      name: properties['name'] as String?,
      street: properties['street'] as String?,
      houseNumber: properties['housenumber'] as String?,
      district: properties['district'] as String?,
      city: properties['city'] as String?,
      country: properties['country'] as String?,
    );
  }

  /// `N`, `W` or `R` (node, way, relation); with [osmId] it names the place.
  final String osmType;
  final int osmId;

  /// OpenStreetMap's word for what it is: `park`, `cafe`, `bus_station`.
  final String kind;
  final GeoPoint point;
  final String? name;
  final String? street;
  final String? houseNumber;
  final String? district;
  final String? city;
  final String? country;

  String get id => '$osmType$osmId';

  /// `bus_station` reads as "Bus station".
  String get kindLabel {
    final words = kind.replaceAll('_', ' ');
    return words.isEmpty ? 'Place' : words[0].toUpperCase() + words.substring(1);
  }

  String? get _streetLine {
    final street = this.street;
    if (street == null) {
      return null;
    }
    final number = houseNumber;
    return number == null ? street : '$street $number';
  }

  /// What to call it: its name, else its street address, else what it is.
  String get title => name ?? _streetLine ?? kindLabel;

  /// Street, district, city, country — whichever are known, without
  /// repeating the title.
  String get address => [
    if (_streetLine != null && _streetLine != title) _streetLine!,
    ?district,
    if (city != null && city != title) city!,
    ?country,
  ].join(', ');

  /// What goes into a shooting day's location, within its 200 characters:
  /// "Kok-Tobe, Almaty".
  String get label {
    final city = this.city;
    final full = city == null || city == title ? title : '$title, $city';
    return full.length <= 200 ? full : full.substring(0, 200);
  }

  /// The place on openstreetmap.org, with a marker on it.
  Uri get mapUri => Uri.https('www.openstreetmap.org', '/', {
    'mlat': '${point.lat}',
    'mlon': '${point.lon}',
  }).replace(fragment: 'map=17/${point.lat}/${point.lon}');
}

/// The search, behind an interface so tests and the offline mock mode can
/// answer without the network.
abstract class PlaceSearch {
  /// Places matching [query], best match first. Throws [ApiException].
  Future<List<Place>> search(String query);
}

/// The real search, against photon.komoot.io.
class PhotonPlaces implements PlaceSearch {
  PhotonPlaces({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://photon.komoot.io',
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 15),
              // Photon refuses Dart's default "Dart/3.x (dart:io)" agent
              // (mobile/ found out the hard way). A browser sends its own
              // and does not let a page change it, so only on Android.
              headers: kIsWeb ? null : {'User-Agent': 'ProductionFlow-client'},
            ),
          );

  final Dio _dio;

  /// Results lean towards Almaty, where the crews are, without excluding
  /// anywhere else.
  static const GeoPoint _almaty = GeoPoint(lat: 43.2389, lon: 76.8897);

  @override
  Future<List<Place>> search(String query) async {
    try {
      final response = await _dio.get<dynamic>('/api/', queryParameters: {
        'q': query,
        'limit': 20,
        'lang': 'en',
        'lat': _almaty.lat,
        'lon': _almaty.lon,
      });
      final body = response.data is String
          ? jsonDecode(response.data as String) as Map<String, dynamic>
          : response.data as Map<String, dynamic>;
      return [
        for (final feature in body['features'] as List<dynamic>)
          Place.fromJson(feature as Map<String, dynamic>),
      ];
    } on DioException catch (error) {
      if (error.response == null) {
        throw const ApiException.network();
      }
      throw const ApiException(
        code: 'places_unavailable',
        message: 'The map search is not answering right now. Try again in a moment.',
      );
    } on Object {
      throw const ApiException(
        code: 'places_unavailable',
        message: 'The map search sent something unexpected. Try again in a moment.',
      );
    }
  }
}

/// For `--dart-define=USE_MOCK=true`: a handful of real Almaty locations from
/// a fixture, filtered by the query. No network at all.
class MockPlaces implements PlaceSearch {
  List<Place>? _all;

  @override
  Future<List<Place>> search(String query) async {
    final all = _all ??= [
      for (final f in (jsonDecode(await rootBundle.loadString('lib/core/mock/fixtures/places.json'))
              as Map<String, dynamic>)['features']
          as List<dynamic>)
        Place.fromJson(f as Map<String, dynamic>),
    ];
    final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return [
      for (final place in all)
        if (words.every(
          (w) => '${place.title} ${place.address} ${place.kindLabel}'.toLowerCase().contains(w),
        ))
          place,
    ];
  }
}

final placeSearchProvider = Provider<PlaceSearch>((ref) {
  return useMock ? MockPlaces() : PhotonPlaces();
});

/// The map tile at zoom [zoom] that holds [point], as fractional tile
/// coordinates: the integer part names the tile, the rest is where in it.
/// The standard Web Mercator formula every slippy map uses.
({double x, double y}) tileAt(GeoPoint point, int zoom) {
  final n = math.pow(2, zoom).toDouble();
  final latRad = point.lat * math.pi / 180;
  final x = (point.lon + 180) / 360 * n;
  final y = (1 - math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi) / 2 * n;
  return (x: x, y: y);
}
