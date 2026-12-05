import 'package:productionflow/features/places/place_result.dart';

abstract interface class PlaceRepository {
  /// Places matching [query], best match first. Offline, the last saved
  /// answer to the same search comes back marked stale.
  Future<PlaceResult> search(String query);
}
