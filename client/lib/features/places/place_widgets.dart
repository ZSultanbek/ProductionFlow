import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/places.dart';
import '../../core/theme.dart';

// The small pieces every place screen shares: an icon for what a place is,
// a result row, a map preview and the attribution OpenStreetMap asks for.

/// An icon for OpenStreetMap's word for a place. Anything unknown is a pin.
IconData placeIcon(String kind) => switch (kind) {
  'park' || 'garden' || 'forest' || 'wood' || 'nature_reserve' => Icons.park_outlined,
  'peak' || 'mountain' || 'ridge' || 'hill' || 'valley' => Icons.terrain_outlined,
  'water' || 'lake' || 'river' || 'reservoir' || 'beach' => Icons.water_outlined,
  'cafe' || 'restaurant' || 'bar' || 'pub' || 'fast_food' => Icons.local_cafe_outlined,
  'theatre' || 'cinema' || 'arts_centre' || 'studio' => Icons.theater_comedy_outlined,
  'museum' || 'gallery' || 'monument' || 'memorial' || 'attraction' => Icons.museum_outlined,
  'university' || 'college' || 'school' || 'library' => Icons.school_outlined,
  'bus_station' || 'bus_stop' || 'station' || 'tram_stop' || 'subway_entrance' => Icons.directions_transit_outlined,
  'stadium' || 'sports_centre' || 'pitch' || 'ice_rink' => Icons.stadium_outlined,
  'marketplace' || 'mall' || 'supermarket' || 'shop' => Icons.storefront_outlined,
  'hotel' || 'hostel' || 'guest_house' => Icons.hotel_outlined,
  'square' || 'pedestrian' || 'street' || 'road' || 'residential' => Icons.signpost_outlined,
  'city' || 'town' || 'village' || 'suburb' || 'district' => Icons.location_city_outlined,
  'house' || 'building' || 'apartments' || 'office' => Icons.apartment_outlined,
  _ => Icons.place_outlined,
};

/// The rounded square a place's icon sits in.
class PlaceBadge extends StatelessWidget {
  const PlaceBadge({super.key, required this.kind, this.size = 44});

  final String kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
      ),
      child: Icon(placeIcon(kind), color: scheme.onPrimaryContainer, size: size * 0.5),
    );
  }
}

/// One search result. [actionLabel] puts a button on the right, for the
/// picker ("Use"); without it the whole row is the tap target.
class PlaceTile extends StatelessWidget {
  const PlaceTile({super.key, required this.place, required this.onTap, this.actionLabel});

  final Place place;
  final VoidCallback onTap;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final details = [place.kindLabel, if (place.address.isNotEmpty) place.address].join(' · ');

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.space2),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.space3),
          child: Row(
            children: [
              PlaceBadge(kind: place.kind),
              const SizedBox(width: AppTheme.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      details,
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.space2),
              if (actionLabel != null)
                TextButton(onPressed: onTap, child: Text(actionLabel!))
              else
                Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// "© OpenStreetMap contributors": the map data's licence asks for it
/// wherever the data is shown.
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Search by Photon · map data © OpenStreetMap contributors',
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}

/// A still map around [point] with a pin on it, drawn from OpenStreetMap's
/// own tiles: no map SDK, no key. Each tile is 256 px; the ones that cover
/// the box are laid out so the point lands in the middle.
///
/// If the tiles cannot load (offline, a test), the box stays a plain surface
/// with the pin, and nothing breaks.
class PlaceMap extends StatelessWidget {
  const PlaceMap({super.key, required this.point, this.height = 200, this.zoom = 15});

  final GeoPoint point;
  final double height;
  final int zoom;

  static const double _tile = 256;
  static const double _pin = 40;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final at = tileAt(point, zoom);
            // The box's top-left corner, in pixels of the whole world map.
            final left = at.x * _tile - width / 2;
            final top = at.y * _tile - height / 2;
            final firstX = (left / _tile).floor();
            final lastX = ((left + width) / _tile).floor();
            final firstY = (top / _tile).floor();
            final lastY = ((top + height) / _tile).floor();

            return Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: scheme.surfaceContainerHigh)),
                for (var x = firstX; x <= lastX; x++)
                  for (var y = firstY; y <= lastY; y++)
                    Positioned(
                      left: x * _tile - left,
                      top: y * _tile - top,
                      width: _tile,
                      height: _tile,
                      child: Image.network(
                        'https://tile.openstreetmap.org/$zoom/$x/$y.png',
                        // OpenStreetMap's tile policy asks apps to name
                        // themselves; a browser sends its own agent.
                        headers: kIsWeb ? null : const {'User-Agent': 'ProductionFlow-client'},
                        gaplessPlayback: true,
                        errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                      ),
                    ),
                // The pin's tip on the point.
                Positioned(
                  left: width / 2 - _pin / 2,
                  top: height / 2 - _pin,
                  child: Icon(Icons.location_on, size: _pin, color: scheme.tertiary),
                ),
                Positioned(
                  right: AppTheme.space2,
                  bottom: AppTheme.space2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('© OpenStreetMap', style: Theme.of(context).textTheme.labelSmall),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
