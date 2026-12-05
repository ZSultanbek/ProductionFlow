import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/places/place_cache.dart';

import '../../fakes/fakes.dart';

void main() {
  late Directory dir;
  late PlaceCache cache;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('place_cache_test');
    cache = PlaceCache(() async => dir);
  });

  tearDown(() => dir.delete(recursive: true));

  test('what was written for a search is read back for it', () async {
    await cache.write('Almaty', FakePlaceRepository.all);

    final read = await cache.read('almaty'); // the case does not matter

    expect(read?.map((p) => p.id), FakePlaceRepository.all.map((p) => p.id));
  });

  test('another search has its own file', () async {
    await cache.write('Almaty', FakePlaceRepository.all);

    expect(await cache.read('Astana'), isNull);
  });

  test('a broken file is the same as no cache', () async {
    await cache.write('Almaty', FakePlaceRepository.all);
    final file = dir.listSync().single as File;
    await file.writeAsString('{"not": "a list"');

    expect(await cache.read('Almaty'), isNull);
  });

  test('a search that cannot be a file name is skipped, not thrown', () async {
    final endless = 'x' * 400; // longer than a file name may be

    await cache.write(endless, FakePlaceRepository.all);

    expect(await cache.read(endless), isNull);
  });
}
