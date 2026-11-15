import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';

void main() {
  group('ApiResponseDecoder', () {
    test('keeps a map response', () {
      final result = ApiResponseDecoder.tryDecodeMap({
        'success': true,
        'data': <Object?>[],
      });

      expect(result?['success'], isTrue);
      expect(result?['data'], isA<List<Object?>>());
    });

    test('decodes a JSON string response', () {
      final result = ApiResponseDecoder.tryDecodeMap(
        '{"success":false,"error":{"code":"RATE_LIMITED"}}',
      );

      expect(result?['success'], isFalse);
      expect((result?['error'] as Map)['code'], 'RATE_LIMITED');
    });

    test('returns null for a non-JSON response', () {
      expect(ApiResponseDecoder.tryDecodeMap('not-json'), isNull);
    });
  });

  group('ApiErrorResponseMapper', () {
    test('maps an error code from a JSON string body', () {
      final exception = ApiErrorResponseMapper.toException(
        '{"success":false,"error":{"code":"EMAIL_ALREADY_REGISTERED"}}',
      );

      expect(exception, isA<ServerException>());
      expect(exception.message, 'Email này đã được đăng ký.');
    });

    test('maps SERVER_ERROR without using the operation fallback', () {
      final exception = ApiErrorResponseMapper.toException({
        'success': false,
        'error': {'code': 'SERVER_ERROR'},
      }, fallbackMessage: 'Đăng ký tài khoản không thành công.');

      expect(exception, isA<ServerException>());
      expect(
        exception.message,
        'Máy chủ đang gặp sự cố. Vui lòng thử lại sau.',
      );
    });

    test('uses the localized message for a known OTP error code', () {
      final exception = ApiErrorResponseMapper.toException({
        'success': false,
        'error': {'code': 'TOKEN_INVALID', 'message': 'Invalid token'},
      });

      expect(exception, isA<ServerException>());
      expect(
        exception.message,
        'Mã xác thực không đúng hoặc không còn hiệu lực.',
      );
    });

    test('keeps the server message when the error code is unknown', () {
      final exception = ApiErrorResponseMapper.toException({
        'success': false,
        'error': {
          'code': 'NEW_BACKEND_ERROR',
          'message': 'Chi tiết lỗi mới từ máy chủ',
        },
      });

      expect(exception, isA<ServerException>());
      expect(exception.message, 'Chi tiết lỗi mới từ máy chủ');
    });
  });
}
