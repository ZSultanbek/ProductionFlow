import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/places/place.dart';
import 'package:productionflow/features/places/place_repository.dart';

/// R17: the catalogue search. No BuildContext here.
class PlacesModel extends ChangeNotifier {
  PlacesModel(this._repo, {this.debounce = const Duration(milliseconds: 400)});

  /// What the tab shows before anything is typed.
  static const startQuery = 'Almaty';

  final PlaceRepository _repo;
  final Duration debounce;

  String query = '';
  bool loading = false;
  ApiException? error;
  List<Place> items = const [];

  /// The items came from the offline cache.
  bool stale = false;

  Timer? _timer;

  // Each search gets a number; the answer to an older one is ignored, or a
  // slow "ko" would overwrite the results of "kok-tobe".
  int _generation = 0;

  /// F4: search as you type. The request waits until the typing pauses, so
  /// "kok-tobe" is one request to the API and not eight.
  void onQueryChanged(String text) {
    _timer?.cancel();
    _timer = Timer(debounce, () => search(text));
  }

  /// Searches now: the keyboard's Search key, Retry, the first load.
  Future<void> search(String text) async {
    _timer?.cancel();
    final generation = ++_generation;
    query = text.trim();
    error = null;
    if (query.isEmpty) {
      // The API answers 400 to an empty search; the screen shows a hint.
      items = const [];
      stale = false;
      loading = false;
      notifyListeners();
      return;
    }
    loading = true;
    notifyListeners();
    try {
      final result = await _repo.search(query);
      if (generation != _generation) return;
      items = result.items;
      stale = result.stale;
    } on ApiException catch (e) {
      if (generation != _generation) return;
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> retry() => search(query);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
