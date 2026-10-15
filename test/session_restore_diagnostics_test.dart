import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/authentication/data/session_restore_diagnostics.dart';

void main() {
  test('Diagnostics logs only safe status, code, endpoint and host', () {
    final request = RequestOptions(
      path: '/api/v1/accounts/me',
      baseUrl: 'http://username:private-password@192.168.1.29:8080',
      headers: {'Authorization': 'Bearer private-access-token'},
      data: {'refreshToken': 'private-refresh-token'},
    );
    final error = DioException(
      requestOptions: request,
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: request,
        statusCode: 404,
        data: {
          'error': {'code': 'RESOURCE_NOT_FOUND'},
          'data': {'accessToken': 'private-response-token'},
        },
      ),
    );
    final message = SessionRestoreDiagnostics.metadata(error);
    expect(message, contains('http=404'));
    expect(message, contains('code=RESOURCE_NOT_FOUND'));
    expect(message, contains('server=192.168.1.29:8080'));
    expect(message, isNot(contains('private')));
    expect(message, isNot(contains('username')));
    expect(SessionRestoreDiagnostics.describe(error), contains('HTTP 404'));
  });
  test('Network failures are distinguished from invalid response data', () {
    final error = DioException(
      requestOptions: RequestOptions(path: '/test'),
      type: DioExceptionType.connectionError,
    );
    expect(SessionRestoreDiagnostics.describe(error), contains('kết nối'));
    expect(
      SessionRestoreDiagnostics.describe(
        const FormatException('private payload'),
      ),
      contains('định dạng'),
    );
    expect(
      SessionRestoreDiagnostics.metadata(
        const FormatException('private payload'),
      ),
      isNot(contains('private')),
    );
  });
}
