/// Every way a request can fail. Sealed: a `switch` over it must name every
/// subclass, so adding one breaks the build until every screen handles it.
sealed class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// SocketException or TimeoutException: the request never got an answer.
final class NoConnectionException extends ApiException {
  const NoConnectionException() : super('No connection');
}

/// 401: no token, a bad token, or a wrong password at login.
final class UnauthorizedException extends ApiException {
  const UnauthorizedException() : super('Unauthorized');
}

/// 404: the thing is gone, or it was never ours to see.
final class NotFoundException extends ApiException {
  const NotFoundException(super.message);
}

/// Any other 4xx. [message] is the server's own sentence when it sent one;
/// [code] is its machine-readable name for the problem (`day_not_empty`).
final class ClientErrorException extends ApiException {
  const ClientErrorException(this.statusCode, super.message, {this.code});
  final int statusCode;
  final String? code;
}

final class ServerException extends ApiException {
  const ServerException(this.statusCode) : super('Server error');
  final int statusCode;
}

/// The answer arrived but broke the contract: not JSON, a wrong type, a
/// status we did not expect.
final class BadResponseException extends ApiException {
  const BadResponseException(super.message);
}
