import 'package:productionflow/core/api/json_field.dart';

/// Where a place is. Parsed from the `geometry` of a GeoJSON feature.
class GeoPoint {
  const GeoPoint({required this.lat, required this.lon});

  // GeoJSON writes [longitude, latitude], in that order.
  factory GeoPoint.fromJson(Map<String, dynamic> json) =>
      switch (readField<List<dynamic>>(json, 'coordinates')) {
        [final num lon, final num lat, ...] => GeoPoint(
          lat: lat.toDouble(),
          lon: lon.toDouble(),
        ),
        _ => throw const FormatException('"coordinates" is not [lon, lat]'),
      };

  final double lat;
  final double lon;

  Map<String, dynamic> toJson() => {
    'type': 'Point',
    'coordinates': [lon, lat],
  };
}
