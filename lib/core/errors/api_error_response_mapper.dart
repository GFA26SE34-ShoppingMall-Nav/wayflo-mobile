import 'package:wayflo_mobile/core/errors/api_error_code.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';

abstract final class ApiErrorResponseMapper {
  static AppException toException(
    Object? responseBody, {
    int? statusCode,
    String fallbackMessage = 'Máy chủ đang gặp sự cố.',
  }) {
    final errorCode = _readCode(responseBody);

    final message = _readServerMessage(responseBody);

    if (errorCode == ApiErrorCode.invalidCredentials) {
      return const InvalidCredentialsException();
    }

    if (errorCode == ApiErrorCode.rateLimited) {
      final details = _readDetails(responseBody);
      final rawRetryAfter = details?['retryAfterSeconds'];
      final retryAfterSeconds = switch (rawRetryAfter) {
        int value => value,
        num value => value.toInt(),
        String value => int.tryParse(value) ?? 0,
        _ => 0,
      };

      return RateLimitedException(
        retryAfterSeconds: retryAfterSeconds,
        reason: details?['reason']?.toString(),
        message: ApiErrorCode.rateLimited.userMessage,
      );
    }

    if (_isAuthenticationError(errorCode)) {
      return UnauthorizedException(errorCode!.userMessage);
    }

    if (errorCode != null) {
      return ServerException(errorCode.userMessage);
    }

    if (statusCode == 401) {
      return UnauthorizedException(
        message ?? 'Vui lòng đăng nhập để tiếp tục.',
      );
    }

    return ServerException(message ?? fallbackMessage);
  }

  static String? _readServerMessage(Object? responseBody) {
    final body = ApiResponseDecoder.tryDecodeMap(responseBody);
    if (body == null) return null;

    final error = body['error'];
    if (error is! Map) return null;

    final message = error['message'];
    return message is String && message.trim().isNotEmpty
        ? message.trim()
        : null;
  }

  static ApiErrorCode? _readCode(Object? responseBody) {
    final body = ApiResponseDecoder.tryDecodeMap(responseBody);
    if (body == null) return null;

    final error = body['error'];
    if (error is! Map) return null;

    return ApiErrorCode.fromValue(error['code']?.toString());
  }

  static Map<Object?, Object?>? _readDetails(Object? responseBody) {
    final body = ApiResponseDecoder.tryDecodeMap(responseBody);
    if (body == null) return null;

    final error = body['error'];
    if (error is! Map) return null;

    final details = error['details'];
    return details is Map ? details : null;
  }

  static bool _isAuthenticationError(ApiErrorCode? code) {
    return code == ApiErrorCode.unauthenticated;
  }
}
