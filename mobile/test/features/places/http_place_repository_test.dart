import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/places/http_place_repository.dart';
import 'package:productionflow/features/places/place_cache.dart';

const _body =
    '{"type":"FeatureCollection","features":[{"type":"Feature",'
    '"properties":{"osm_type":"W","osm_id":1296886349,"osm_value":"park",'
    '"name":"Kok-Tobe Park","city":"Almaty"},'
    '"geometry":{"type":"Point","coordinates":[76.9752069,43.2335845]}}]}';

void main() {
  late Directory dir;
  late PlaceCache cache;
  var online = true;
  late Uri asked;

  HttpPlaceRepository repo() => HttpPlaceRepository(
    ApiClient(
      MockClient((request) async {
        asked = request.url;
        if (!online) throw const SocketException('no route to host');
        return http.Response(_body, 200);
      }),
      host: 'photon.example',
    ),
    cache,
  );

  setUp(() async {
    online = true;
    dir = await Directory.systemTemp.createTemp('place_repo_test');
    cache = PlaceCache(() async => dir);
  });

  tearDown(() => dir.delete(recursive: true));

  test('search sends the query to the API and parses the features', () async {
    final result = await repo().search('kok-tobe');

    expect(asked.path, '/api/');
    expect(asked.queryParameters['q'], 'kok-tobe');
    expect(result.items.single.title, 'Kok-Tobe Park');
    expect(result.stale, isFalse);
  });

  test('no token is ever sent to the public catalogue', () async {
    http.Request? sent;
    final repository = HttpPlaceRepository(
      ApiClient(
        MockClient((request) async {
          sent = request;
          return http.Response(_body, 200);
        }),
        host: 'photon.example',
      ),
      cache,
    );

    await repository.search('kok-tobe');

    expect(sent?.headers.containsKey('Authorization'), isFalse);
  });

  test('offline: the saved answer to the same search, marked stale', () async {
    await repo().search('kok-tobe');
    online = false;

    final result = await repo().search('kok-tobe');

    expect(result.stale, isTrue);
    expect(result.items.single.title, 'Kok-Tobe Park');
  });

  test('offline with nothing saved for this search: NoConnection', () async {
    await repo().search('kok-tobe');
    online = false;

    expect(repo().search('medeu'), throwsA(isA<NoConnectionException>()));
  });

  test('a body without features is a BadResponseException', () {
    final repository = HttpPlaceRepository(
      ApiClient(
        MockClient((_) async => http.Response('{"message":"hello"}', 200)),
        host: 'photon.example',
      ),
      cache,
    );

    expect(repository.search('kok-tobe'), throwsA(isA<BadResponseException>()));
  });
}
