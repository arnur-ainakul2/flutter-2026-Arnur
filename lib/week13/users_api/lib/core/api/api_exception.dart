/// The sealed hierarchy: every failure the app can show has a name.
/// `sealed` lets the compiler check that a `switch` covers all of them.
sealed class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// No network / timeout.
final class NoConnectionException extends ApiException {
  const NoConnectionException() : super('No connection');
}

/// HTTP 404.
final class NotFoundException extends ApiException {
  const NotFoundException([super.message = 'Not found']);
}

/// HTTP 401.
final class UnauthorizedException extends ApiException {
  const UnauthorizedException() : super('Unauthorized');
}

/// HTTP 5xx (and any other non-2xx we do not name).
final class ServerException extends ApiException {
  const ServerException(this.statusCode) : super('Server error');
  final int statusCode;
}

/// The server answered 200, but the data broke the contract.
final class BadResponseException extends ApiException {
  const BadResponseException(super.message);
}
