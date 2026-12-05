import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/dates.dart';

void main() {
  test('iso pads the month and the day', () {
    expect(Dates.iso(DateTime(2026, 3, 4)), '2026-03-04');
  });

  test('long names the weekday and the month', () {
    expect(Dates.long(DateTime(2026, 10, 4)), 'Sun, 4 Oct 2026');
  });

  test('time is 24-hour and padded', () {
    expect(Dates.time(7, 5), '07:05');
    expect(Dates.time(23, 59), '23:59');
  });
}
