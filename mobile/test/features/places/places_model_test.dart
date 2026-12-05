import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/places/places_model.dart';

import '../../fakes/fakes.dart';

const _debounce = Duration(milliseconds: 20);
Future<void> _pause() => Future<void>.delayed(_debounce * 3);

void main() {
  late FakePlaceRepository repo;
  late PlacesModel model;

  setUp(() {
    repo = FakePlaceRepository();
    model = PlacesModel(repo, debounce: _debounce);
  });

  tearDown(() => model.dispose());

  test('search fills the list', () async {
    await model.search('park');

    expect(model.items.map((p) => p.title), ['Kok-Tobe Park', 'Panfilov Park']);
    expect(model.loading, isFalse);
    expect(model.stale, isFalse);
  });

  test(
    'F4: typing quickly is one request, sent when the typing pauses',
    () async {
      model.onQueryChanged('k');
      model.onQueryChanged('ko');
      model.onQueryChanged('kok');
      expect(repo.searches, isEmpty); // nothing yet: still typing

      await _pause();

      expect(repo.searches, ['kok']);
      expect(model.items.single.title, 'Kok-Tobe Park');
    },
  );

  test('an empty search asks nothing and shows nothing', () async {
    await model.search('park');

    await model.search('   ');

    expect(repo.searches, ['park']);
    expect(model.items, isEmpty);
    expect(model.query, '');
  });

  test(
    'the answer to an older search does not overwrite a newer one',
    () async {
      final slow = PlacesModel(
        FakePlaceRepository(delay: _debounce),
        debounce: _debounce,
      );
      addTearDown(slow.dispose);

      final first = slow.search('medeu');
      final second = slow.search('sayran');
      await Future.wait([first, second]);

      expect(slow.query, 'sayran');
      expect(slow.items.single.title, 'Sayran bus station');
    },
  );

  test(
    'offline with nothing cached: the error is kept for the screen',
    () async {
      repo.error = const NoConnectionException();

      await model.search('park');

      expect(model.error, isA<NoConnectionException>());
      expect(model.loading, isFalse);
    },
  );

  test('answers from the cache are marked stale; Retry clears it', () async {
    repo.stale = true;
    await model.search('park');
    expect(model.stale, isTrue);

    repo.stale = false; // back online
    await model.retry();

    expect(model.stale, isFalse);
    expect(repo.searches, ['park', 'park']);
  });
}
