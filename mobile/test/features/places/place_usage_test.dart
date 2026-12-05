import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/days/shooting_day.dart';
import 'package:productionflow/features/places/place_usage.dart';

import '../../fakes/fakes.dart';

ShootingDay _day(String id, String location) => ShootingDay(
  id: id,
  projectId: 'p-1',
  shootDate: DateTime(2026, 12, 8),
  callTime: '07:30',
  location: location,
  sceneCount: 0,
  updatedAt: DateTime.utc(2026, 12, 1),
);

void main() {
  const place = FakePlaceRepository.kokTobe; // label: Kok-Tobe Park, Almaty

  test('joins a place with the days planned at it (F5)', () {
    final usage = PlaceUsage(place, [
      _day('exact', 'Kok-Tobe Park, Almaty'),
      _day('elsewhere', 'Panfilov Park, Almaty'),
      _day('detail', 'Kok-Tobe Park, Almaty, upper lot'),
      _day('nowhere', ''),
    ]);

    expect(usage.place, place);
    expect(usage.days.map((d) => d.id), ['exact', 'detail']);
  });

  test('a location that only mentions the place is not at it', () {
    final usage = PlaceUsage(place, [
      _day('near', 'Cafe near Kok-Tobe Park, Almaty'),
      _day('short', 'Kok-Tobe'),
    ]);

    expect(usage.days, isEmpty);
  });

  test('no days: an empty join, not an error', () {
    expect(PlaceUsage(place, const []).days, isEmpty);
  });

  test(
    'the fake days and the fake places join, so the demo shows it',
    () async {
      final days = await FakeDayRepository().getAll('p-dead-air');

      expect(PlaceUsage(place, days).days.map((d) => d.id), ['d-1']);
    },
  );
}
