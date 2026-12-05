import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/places/place.dart';
import 'package:productionflow/features/places/place_cache.dart';
import 'package:productionflow/features/places/place_repository.dart';
import 'package:productionflow/features/places/place_result.dart';

/// Photon (photon.komoot.io): a public search over OpenStreetMap. No key,
/// no account; [_api] is an ApiClient without a token store.
class HttpPlaceRepository implements PlaceRepository {
  HttpPlaceRepository(this._api, this._cache);

  final ApiClient _api;
  final PlaceCache _cache;

  @override
  Future<PlaceResult> search(String query) async {
    try {
      final json = await _api.get('/api/', {
        'q': query,
        'limit': '30',
        'lang': 'en',
      });
      final places = parseOrThrow('places', () {
        final body = json as Map<String, dynamic>;
        return [
          for (final e in body['features'] as List<dynamic>)
            Place.fromJson(e as Map<String, dynamic>),
        ];
      });
      await _cache.write(query, places);
      return PlaceResult(places);
    } on NoConnectionException {
      // F10: offline, the last saved answer is better than nothing. The
      // screen says it is stale. Without one, the caller shows "offline".
      final cached = await _cache.read(query);
      if (cached == null) rethrow;
      return PlaceResult(cached, stale: true);
    }
  }
}
