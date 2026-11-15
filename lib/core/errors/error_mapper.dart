import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';

abstract final class ErrorMapper {
  static Failure fromException(Object error) {
    return switch (error) {
      NetworkException() => const NetworkFailure(),
      ServerException(:final message, :final code, :final details) =>
        ServerFailure(message, code, details),
      UnauthorizedException(:final message, :final code, :final details) =>
        UnauthorizedFailure(message, code, details),
      InvalidCredentialsException(:final code, :final details) =>
        InvalidCredentialsFailure(code, details),
      RateLimitedException(
        :final code,
        :final details,
        :final retryAfterSeconds,
        :final reason,
        :final message,
      ) =>
        RateLimitedFailure(
          code: code,
          details: details,
          retryAfterSeconds: retryAfterSeconds,
          reason: reason,
          message: message,
        ),
      CacheException() => const CacheFailure(),
      _ => const UnknownFailure(),
    };
  }
}
