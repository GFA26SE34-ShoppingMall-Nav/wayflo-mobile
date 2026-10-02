  import 'package:wayflo_mobile/core/errors/api_error_code.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';

abstract final class ApiErrorResponseMapper {
  static AppException toException(
    Object? responseBody, {
    int? statusCode,
    String fallbackMessage = 'Máy chủ đang gặp sự cố.',
  }) {
    final errorCode = _readCode(responseBody);

    if (errorCode == ApiErrorCode.invalidCredentials) {
      return const InvalidCredentialsException();
    }

    if (_isAuthenticationError(errorCode)) {
      return UnauthorizedException(errorCode!.userMessage);
    }

    if (errorCode != null) {
      return ServerException(errorCode.userMessage);
    }

    if (statusCode == 401) {
      return const UnauthorizedException();
    }

    return ServerException(fallbackMessage);
  }

  static ApiErrorCode? _readCode(Object? responseBody) {
    if (responseBody is! Map) return null;

    final error = responseBody['error'];
    if (error is! Map) return null;

    return ApiErrorCode.fromValue(error['code'] as String?);
  }

  static bool _isAuthenticationError(ApiErrorCode? code) {
    return code == ApiErrorCode.unauthenticated ||
        code == ApiErrorCode.tokenInvalid ||
        code == ApiErrorCode.tokenExpired;
  }
}
