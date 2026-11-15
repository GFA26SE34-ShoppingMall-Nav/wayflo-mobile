import 'package:wayflo_mobile/core/errors/api_error_code.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';

abstract final class ApiErrorResponseMapper {
  static AppException toException(
    Object? responseBody, {
    int? statusCode,
    String fallbackMessage = 'Máy chủ đang gặp sự cố.',
  }) {
    final body = ApiResponseDecoder.tryDecodeMap(responseBody);
    final error = body?['error'];
    final rawCode = error is Map
        ? error['code']?.toString().trim().toUpperCase()
        : null;
    final errorCode = _readCode(responseBody);

    final details = _readDetails(responseBody);

    if (errorCode == ApiErrorCode.invalidCredentials) {
      return InvalidCredentialsException(
        errorCode!.userMessage,
        errorCode.value,
        details,
      );
    }

    if (errorCode == ApiErrorCode.rateLimited) {
      final rawRetryAfter = details?['retryAfterSeconds'];
      final retryAfterSeconds = switch (rawRetryAfter) {
        int value => value,
        num value => value.toInt(),
        String value => int.tryParse(value) ?? 0,
        _ => 0,
      };

      return RateLimitedException(
        code: errorCode!.value,
        details: details,
        retryAfterSeconds: retryAfterSeconds,
        reason: details?['reason']?.toString(),
        message: ApiErrorCode.rateLimited.userMessage,
      );
    }

    if (_isAuthenticationError(errorCode)) {
      return UnauthorizedException(
        errorCode!.userMessage,
        errorCode.value,
        details,
      );
    }

    if (errorCode != null) {
      final detailMessage = errorCode == ApiErrorCode.businessRuleViolation
          ? switch (details?['code']) {
              'BLOCK_ALREADY_EXISTS' =>
                'Chỗ này đã được chặn trong khoảng giờ đó.',
              'BLOCK_OVER' => 'Chặn lối này đã hết giờ hoặc đã được gỡ.',
              _ => null,
            }
          : null;
      return ServerException(
        detailMessage ?? errorCode.userMessage,
        errorCode.value,
        details,
      );
    }

    if (rawCode != null && rawCode.isNotEmpty) {
      return ServerException(fallbackMessage, rawCode, details);
    }
    if (statusCode == 401) {
      return UnauthorizedException(
        ApiErrorCode.unauthenticated.userMessage,
        ApiErrorCode.unauthenticated.value,
        details,
      );
    }

    final fallbackCode = switch (statusCode) {
      400 => ApiErrorCode.validationFailed,
      403 => ApiErrorCode.forbidden,
      404 => ApiErrorCode.resourceNotFound,
      429 => ApiErrorCode.rateLimited,
      _ => null,
    };
    return ServerException(
      fallbackCode?.userMessage ?? fallbackMessage,
      fallbackCode?.value,
      details,
    );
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
