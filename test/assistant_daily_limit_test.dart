import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';

/// A Dio whose every request gets the backend's 429 with [reason].
Dio rateLimited(String reason) => Dio()
  ..interceptors.add(
    InterceptorsWrapper(
      onRequest: (r, h) => h.reject(
        DioException(
          requestOptions: r,
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: r,
            statusCode: 429,
            data: {
              'success': false,
              'message': 'used up',
              'error': {
                'code': 'RATE_LIMITED',
                'message': 'used up',
                'details': {'reason': reason, 'retryAfterSeconds': 7200},
              },
            },
          ),
        ),
      ),
    ),
  );

void main() {
  test('The daily limit says the assistant opens again at midnight', () async {
    await expectLater(
      ApiAssistantSource(rateLimited('CHAT_TOKENS_PER_DAY')).chat('xin chào'),
      throwsA(
        isA<RateLimitedException>()
            .having(
              (e) => e.message,
              'message',
              ApiAssistantSource.dailyLimitMessage,
            )
            .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 7200),
      ),
    );
  });

  test('Another 429 keeps the usual message', () async {
    await expectLater(
      ApiAssistantSource(rateLimited('SOMETHING_ELSE')).chat('xin chào'),
      throwsA(
        isA<RateLimitedException>().having(
          (e) => e.message,
          'message',
          isNot(ApiAssistantSource.dailyLimitMessage),
        ),
      ),
    );
  });
}
