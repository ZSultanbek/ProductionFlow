import 'package:productionflow/core/api/json_field.dart';
import 'package:productionflow/features/places/geo_point.dart';

/// A place from the public catalogue (OpenStreetMap, searched with Photon):
/// somewhere a crew could shoot.
class Place {
  const Place({
    required this.osmType,
    required this.osmId,
    required this.kind,
    required this.point,
    this.name,
    this.street,
    this.houseNumber,
    this.city,
    this.country,
  });

  /// One GeoJSON feature: the fields are in `properties`, the position in
  /// `geometry`. Most of them are missing for one place or another.
  factory Place.fromJson(Map<String, dynamic> json) {
    final properties = readField<Map<String, dynamic>>(json, 'properties');
    return Place(
      osmType: readField<String>(properties, 'osm_type'),
      osmId: readField<num>(properties, 'osm_id').toInt(),
      kind: readField<String>(properties, 'osm_value'),
      name: readField<String?>(properties, 'name'),
      street: readField<String?>(properties, 'street'),
      houseNumber: readField<String?>(properties, 'housenumber'),
      city: readField<String?>(properties, 'city'),
      country: readField<String?>(properties, 'country'),
      // The nested object is parsed by its own fromJson.
      point: GeoPoint.fromJson(
        readField<Map<String, dynamic>>(json, 'geometry'),
      ),
    );
  }

  /// `N`, `W` or `R`: node, way or relation. With [osmId] it names the place.
  final String osmType;
  final int osmId;

  /// OpenStreetMap's word for what this is: `park`, `cafe`, `bus_station`.
  final String kind;
  final GeoPoint point;
  final String? name;
  final String? street;
  final String? houseNumber;
  final String? city;
  final String? country;

  String get id => '$osmType$osmId';

  /// `bus_station` reads as `bus station`.
  String get kindLabel => kind.replaceAll('_', ' ');

  String? get _streetLine {
    final street = this.street;
    if (street == null) return null;
    final number = houseNumber;
    return number == null ? street : '$street $number';
  }

  /// What to call it: its name, else its street address, else what it is.
  String get title => name ?? _streetLine ?? kindLabel;

  /// Street, city, country: whichever of them are known, without repeating
  /// the title.
  String get address => [
    if (_streetLine != null && _streetLine != title) _streetLine,
    ?city,
    ?country,
  ].join(', ');

  /// What goes into a shooting day's location, within its 200 characters.
  String get label {
    final city = this.city;
    final full = city == null || city == title ? title : '$title, $city';
    return full.length <= 200 ? full : full.substring(0, 200);
  }

  /// The place on the OpenStreetMap site, with a marker on it.
  Uri get mapUri => Uri.https('www.openstreetmap.org', '/', {
    'mlat': '${point.lat}',
    'mlon': '${point.lon}',
  }).replace(fragment: 'map=17/${point.lat}/${point.lon}');

  Place copyWith({String? name, String? city}) => Place(
    osmType: osmType,
    osmId: osmId,
    kind: kind,
    point: point,
    name: name ?? this.name,
    street: street,
    houseNumber: houseNumber,
    city: city ?? this.city,
    country: country,
  );

  /// The same shape fromJson reads, so the cache file is read back with it.
  Map<String, dynamic> toJson() => {
    'type': 'Feature',
    'properties': {
      'osm_type': osmType,
      'osm_id': osmId,
      'osm_value': kind,
      'name': name,
      'street': street,
      'housenumber': houseNumber,
      'city': city,
      'country': country,
    },
    'geometry': point.toJson(),
  };
}
