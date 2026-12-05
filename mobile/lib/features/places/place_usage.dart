import 'package:productionflow/features/days/shooting_day.dart';
import 'package:productionflow/features/places/place.dart';

/// F5: a place from the catalogue joined with the collection: the shooting
/// days planned there.
class PlaceUsage {
  PlaceUsage(this.place, Iterable<ShootingDay> days)
    : days = [
        for (final day in days)
          if (isAt(day, place)) day,
      ];

  final Place place;

  /// The days planned at [place], in the order they were given.
  final List<ShootingDay> days;

  /// A day is at a place when its location starts with the place's label.
  /// "Plan a shooting day here" writes the label, and the producer may add
  /// to it ("…, upper lot") without losing the link.
  // ponytail: joined by text, because a day's location is a free string in
  // the API. A place id on the day would be exact; it needs a new column.
  static bool isAt(ShootingDay day, Place place) =>
      day.location.startsWith(place.label);
}
