import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';

abstract final class ErrorMapper {
  static Failure fromException(Object error) {
    return switch (error) {
      NetworkException() => const NetworkFailure(),
      ServerException(:final message) => ServerFailure(message),
      UnauthorizedException(:final message) => UnauthorizedFailure(message),
      InvalidCredentialsException() => const InvalidCredentialsFailure(),
      RateLimitedException(
        :final retryAfterSeconds,
        :final reason,
        :final message,
      ) =>
        RateLimitedFailure(
          retryAfterSeconds: retryAfterSeconds,
          reason: reason,
          message: message,
        ),
      CacheException() => const CacheFailure(),
      _ => const UnknownFailure(),
    };
  }
}
