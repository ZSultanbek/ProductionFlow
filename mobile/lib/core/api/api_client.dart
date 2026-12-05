import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/storage/secure_store.dart';

/// The only class that talks HTTP (R5). Every failure leaves it as an
/// [ApiException]; repositories and screens never see http types.
class ApiClient {
  ApiClient(
    this._client, {
    required this.host,
    this.store,
    this.cleartext = false,
    this.onUnauthorized,
  });

  final http.Client _client;
  final String host;

  /// Where the token is read from. null for a public API: nothing of ours
  /// is ever sent there.
  final SecureStore? store;

  /// http:// instead of https://. Only for a server on the developer's own
  /// machine; main.dart allows it in debug builds alone.
  final bool cleartext;

  /// Called when the server rejects the stored token (F3): the app signs out.
  final void Function()? onUnauthorized;

  static const timeout = Duration(seconds: 10);

  Future<Object?> get(String path, [Map<String, String>? query]) =>
      _send('GET', path, query: query);

  /// [expect] is 201 for a create; pass 200 for a POST that only answers.
  Future<Object?> post(String path, Object body, {int expect = 201}) =>
      _send('POST', path, body: body, expect: [expect]);

  Future<Object?> delete(String path) =>
      _send('DELETE', path, expect: const [200, 204]);

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    List<int> expect = const [200],
  }) async {
    final uri = cleartext
        ? Uri.http(host, path, query)
        : Uri.https(host, path, query);
    final request = http.Request(method, uri);
    // Photon's public server answers 403 to the default "Dart/3.x (dart:io)"
    // agent, so every request says which app is asking.
    request.headers['User-Agent'] = 'ProductionFlow-mobile';
    // R9: the token is added here and nowhere else.
    final token = await store?.readToken();
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final watch = Stopwatch()..start();
    final http.Response response;
    try {
      // One timeout around headers AND body.
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on SocketException {
      throw const NoConnectionException();
    } on TimeoutException {
      throw const NoConnectionException();
    } on http.ClientException {
      throw const NoConnectionException();
    }
    // R11: debug only, and never the headers (the token is in them).
    if (kDebugMode) {
      log(
        '$method $path ${response.statusCode} ${watch.elapsedMilliseconds}ms',
        name: 'api',
      );
    }
    _check(response, hadToken: token != null);
    if (!expect.contains(response.statusCode)) {
      throw BadResponseException(
        '$method $path: expected $expect, got ${response.statusCode}',
      );
    }
    return _decode(response);
  }

  void _check(http.Response response, {required bool hadToken}) {
    final code = response.statusCode;
    if (code >= 200 && code < 300) return;
    // A wrong password at login is a 401 too, but then no token was sent:
    // only a rejected token ends the session.
    if (code == 401 && hadToken) onUnauthorized?.call();
    throw switch (code) {
      401 => const UnauthorizedException(),
      404 => NotFoundException('${response.request?.url.path}'),
      >= 500 => ServerException(code),
      _ => _clientError(response),
    };
  }

  /// The API answers errors as {"error": {"code", "message", "fields"}}.
  ClientErrorException _clientError(http.Response response) {
    final status = response.statusCode;
    final fallback = 'Request rejected ($status)';
    try {
      final json = jsonDecode(response.body);
      final error = json is Map ? json['error'] : null;
      if (error is! Map) return ClientErrorException(status, fallback);
      final code = error['code'];
      final message = error['message'];
      final fields = error['fields'];
      return ClientErrorException(
        status,
        // "call_time: must be HH:MM" says more than "some fields are invalid".
        fields is Map && fields.isNotEmpty
            ? [for (final f in fields.entries) '${f.key}: ${f.value}']
                  .join('. ')
            : message is String
            ? message
            : fallback,
        code: code is String ? code : null,
      );
    } on FormatException {
      return ClientErrorException(status, fallback); // the body is not JSON
    }
  }

  Object? _decode(http.Response response) {
    if (response.body.isEmpty) return null; // 204 No Content
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const BadResponseException('body is not JSON');
    }
  }
}
