import 'package:wayflo_mobile/core/errors/error_messages.dart';

sealed class Failure {
  const Failure(this.message);

  final String message;
}

final class NetworkFailure extends Failure {
  const NetworkFailure() : super(ErrorMessages.network);
}

final class ServerFailure extends Failure {
  const ServerFailure([super.message = ErrorMessages.server]);
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = ErrorMessages.unauthorized]);
}

final class InvalidCredentialsFailure extends Failure {
  const InvalidCredentialsFailure() : super(ErrorMessages.invalidCredentials);
}

final class RateLimitedFailure extends Failure {
  const RateLimitedFailure({
    required this.retryAfterSeconds,
    this.reason,
    String message = 'Bạn thao tác quá nhanh. Vui lòng thử lại sau.',
  }) : super(message);

  final int retryAfterSeconds;
  final String? reason;
}

final class CacheFailure extends Failure {
  const CacheFailure() : super(ErrorMessages.cache);
}

final class UnknownFailure extends Failure {
  const UnknownFailure() : super(ErrorMessages.unknown);
}
