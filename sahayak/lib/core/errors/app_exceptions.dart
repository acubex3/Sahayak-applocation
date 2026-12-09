class AppException implements Exception {
  const AppException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([
    super.message =
        'Could not connect. Please check your internet and try again.',
  ]);
}

class AuthException extends AppException {
  const AuthException([
    super.message = 'Session expired. Please sign in again.',
  ]) : super(statusCode: 401);
}

class NotFoundException extends AppException {
  const NotFoundException(
      [super.message = 'We could not find what you requested.'])
      : super(statusCode: 404);
}

class ValidationException extends AppException {
  const ValidationException(super.message) : super(statusCode: 400);
}

class ServerException extends AppException {
  const ServerException([
    super.message = 'Server error. Please try again shortly.',
    int? statusCode,
  ]) : super(statusCode: statusCode ?? 500);
}

/// A business-rule failure (invalid transition, wrong OTP, not allowed...).
/// The message is safe to show to the user.
class BookingException extends AppException {
  const BookingException(super.message) : super(statusCode: 409);
}
