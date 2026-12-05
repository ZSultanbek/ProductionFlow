import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:productionflow/core/api/api_exception.dart';

/// R15: a fromJson that fails is the server breaking the contract.
/// Repositories wrap parsing in this, so the screen gets a
/// [BadResponseException] naming the resource and the field, not a crash.
T parseOrThrow<T>(String resource, T Function() parse) {
  try {
    return parse();
  } on FormatException catch (e) {
    throw _bad(resource, e.message);
  } on TypeError catch (e) {
    throw _bad(resource, '$e');
  } on ArgumentError catch (e) {
    throw _bad(resource, '${e.message}');
  }
}

BadResponseException _bad(String resource, String detail) {
  // F10: the user reads a generic sentence; the field goes to the log, in
  // debug only (R11).
  if (kDebugMode) log('$resource: $detail', name: 'api');
  return BadResponseException('$resource: $detail');
}
