import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';

abstract final class ErrorMapper {
  static Failure fromException(Object error) {
    return switch (error) {
      NetworkException() => const NetworkFailure(),
      ServerException(:final message) => ServerFailure(message),
      UnauthorizedException() => const UnauthorizedFailure(),
      CacheException() => const CacheFailure(),
      _ => const UnknownFailure(),
    };
  }
}
