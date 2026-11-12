import 'package:wayflo_mobile/core/errors/error_messages.dart';

sealed class Failure {
  const Failure(this.message, [this.code, this.details]);

  final String message;
  final String? code;
  final Map<Object?, Object?>? details;
}

final class NetworkFailure extends Failure {
  const NetworkFailure() : super(ErrorMessages.network);
}

final class ServerFailure extends Failure {
  const ServerFailure([
    super.message = ErrorMessages.server,
    super.code,
    super.details,
  ]);
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = ErrorMessages.unauthorized,
    super.code,
    super.details,
  ]);
}

final class InvalidCredentialsFailure extends Failure {
  const InvalidCredentialsFailure([
    String? code,
    Map<Object?, Object?>? details,
  ]) : super(ErrorMessages.invalidCredentials, code, details);
}

final class RateLimitedFailure extends Failure {
  const RateLimitedFailure({
    required this.retryAfterSeconds,
    this.reason,
    String? code,
    Map<Object?, Object?>? details,
    String message = 'Bạn thao tác quá nhanh. Vui lòng thử lại sau.',
  }) : super(message, code, details);

  final int retryAfterSeconds;
  final String? reason;
}

final class CacheFailure extends Failure {
  const CacheFailure() : super(ErrorMessages.cache);
}

final class UnknownFailure extends Failure {
  const UnknownFailure() : super(ErrorMessages.unknown);
}
