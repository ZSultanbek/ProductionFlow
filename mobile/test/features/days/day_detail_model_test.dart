import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/days/day_detail_model.dart';

import '../../fakes/fakes.dart';

void main() {
  test('load fills the call sheet', () async {
    final model = DayDetailModel(FakeDayRepository(), 'd-1');

    await model.load();

    expect(model.sheet?.scenes, hasLength(2));
    expect(model.sheet?.peopleCount, 2);
    expect(model.error, isNull);
  });

  test('a day that is gone is a NotFoundException', () async {
    final model = DayDetailModel(FakeDayRepository(), 'd-404');

    await model.load();

    expect(model.error, isA<NotFoundException>());
    expect(model.sheet, isNull);
  });

  test('closing the screen during the request does not throw', () async {
    final model = DayDetailModel(
      FakeDayRepository(delay: const Duration(milliseconds: 1)),
      'd-1',
    );

    final loading = model.load();
    model.dispose(); // the screen was popped
    await loading; // would throw "used after being disposed" without the guard

    expect(model.sheet, isNotNull);
  });
}
