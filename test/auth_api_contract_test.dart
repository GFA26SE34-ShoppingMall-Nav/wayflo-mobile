import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/auth_remote_data_source.dart';

void main() {
  test(
    'Visitor auth requests match BE fields and trim surrounding input whitespace',
    () async {
      final dio = Dio();
      final requests = <RequestOptions>[];
      const password = ' PassWord123! ';
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            final Object? data;
            if (options.path == ApiConstants.registerVisitor) {
              data = {
                'accountId': 'visitor',
                'email': 'visitor@example.com',
                'accountStatus': 'PENDING_VERIFICATION',
                'message': 'Check email',
              };
            } else if ([
              ApiConstants.login,
              ApiConstants.verifyEmail,
            ].contains(options.path)) {
              data = {
                'accessToken': 'access',
                'refreshToken': 'refresh',
                'account': {
                  'accountId': 'visitor',
                  'email': 'visitor@example.com',
                  'role': 'VISITOR',
                  'accountStatus': 'ACTIVE',
                },
              };
            } else {
              data = null;
            }
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'success': true, 'data': data},
              ),
            );
          },
        ),
      );
      final api = AuthRemoteDataSource(dio);
      final login = await api.login(
        email: ' visitor@example.com ',
        password: password,
      );
      expect(login.toEntity().user.role, 'VISITOR');
      expect(requests.last.data, {
        'email': 'visitor@example.com',
        'password': password.trim(),
      });
      await api.registerVisitor(
        email: ' visitor@example.com ',
        password: password,
        fullName: ' Visitor ',
      );
      expect(requests.last.data, {
        'email': 'visitor@example.com',
        'password': password.trim(),
        'fullName': 'Visitor',
      });
      await api.verifyEmail(email: 'visitor@example.com', token: ' 123456 ');
      expect(requests.last.data, {
        'email': 'visitor@example.com',
        'token': '123456',
      });
      await api.resendVerification(email: 'visitor@example.com');
      await api.forgotPassword(email: 'visitor@example.com');
      await api.verifyResetOtp(email: 'visitor@example.com', token: '654321');
      await api.resetPassword(
        email: 'visitor@example.com',
        token: '654321',
        newPassword: password,
      );
      expect(requests.last.data, {
        'email': 'visitor@example.com',
        'token': '654321',
        'newPassword': password.trim(),
      });
      await api.logout(refreshToken: 'refresh');
      expect(requests.last.data, {'refreshToken': 'refresh'});
      expect(requests.map((r) => r.path), [
        ApiConstants.login,
        ApiConstants.registerVisitor,
        ApiConstants.verifyEmail,
        ApiConstants.resendVerification,
        ApiConstants.forgotPassword,
        ApiConstants.verifyResetOtp,
        ApiConstants.resetPassword,
        ApiConstants.logout,
      ]);
      dio.close();
    },
  );

  test(
    'Invalid OTP remains an OTP error rather than wrong login credentials',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 401,
                  data: {
                    'success': false,
                    'error': {'code': 'TOKEN_INVALID'},
                  },
                ),
                type: DioExceptionType.badResponse,
              ),
            );
          },
        ),
      );
      await expectLater(
        AuthRemoteDataSource(
          dio,
        ).verifyResetOtp(email: 'visitor@example.com', token: '000000'),
        throwsA(
          isA<ServerException>().having(
            (e) => e.message,
            'message',
            contains('Mã xác thực'),
          ),
        ),
      );
      dio.close();
    },
  );
}
