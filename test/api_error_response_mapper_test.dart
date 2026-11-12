import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/auth_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/api_error_code.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/error_mapper.dart';

void main() {
  test('login preserves TOKEN_EXPIRED returned with HTTP 401', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.badResponse,
              response: Response(
                requestOptions: options,
                statusCode: 401,
                data: {
                  'error': {'code': 'TOKEN_EXPIRED'},
                },
              ),
            ),
          );
        },
      ),
    );
    await expectLater(
      AuthRemoteDataSource(dio).login(email: 'a@b.com', password: 'password'),
      throwsA(
        isA<ServerException>().having((e) => e.code, 'code', 'TOKEN_EXPIRED'),
      ),
    );
  });

  test('fallback handles unknown codes and malformed server bodies', () {
    final unknown = ApiErrorResponseMapper.toException(
      {
        'error': {'code': 'NEW_CODE', 'message': 'Internal database exception'},
      },
      statusCode: 401,
      fallbackMessage: 'Vui lòng thử lại.',
    );
    expect(unknown.code, 'NEW_CODE');
    expect(unknown.message, 'Vui lòng thử lại.');
    expect(
      ApiErrorResponseMapper.toException('<html>', statusCode: 403).message,
      ApiErrorCode.forbidden.userMessage,
    );
  });

  test('all 22 codes survive mapping regardless of HTTP status', () {
    expect(ApiErrorCode.values, hasLength(22));
    for (final code in ApiErrorCode.values) {
      final error = ApiErrorResponseMapper.toException({
        'error': {
          'code': code.value,
          'message': 'Backend message',
          'details': {'email': 'Invalid email', 'retryAfterSeconds': 30},
        },
      }, statusCode: 401);
      final failure = ErrorMapper.fromException(error);
      expect(failure.code, code.value);
      expect(failure.details?['email'], 'Invalid email');
      expect(failure.message, code.userMessage);
    }
  });
}
