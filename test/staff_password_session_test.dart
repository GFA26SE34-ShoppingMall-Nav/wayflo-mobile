import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/auth_remote_data_source.dart';
import 'package:wayflo_mobile/features/staff/data/staff_password_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final kind in [
    'valid',
    'mandatory',
    'visitor',
    'other-account',
    'missing-token',
  ]) {
    test('fresh staff session: $kind', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final tokens = TokenStorage(const FlutterSecureStorage());
      final dio = Dio();
      RequestOptions? request;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            request = r;
            h.resolve(
              Response(
                requestOptions: r,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': {
                    'accessToken': kind == 'missing-token' ? '' : 'new-access',
                    'refreshToken': 'new-refresh',
                    'mustChangePassword': kind == 'mandatory',
                    'account': {
                      'accountId': 'staff',
                      'email': kind == 'other-account'
                          ? 'other@example.com'
                          : 'staff@example.com',
                      'role': kind == 'visitor' ? 'VISITOR' : 'BUILDING_STAFF',
                    },
                  },
                },
              ),
            );
          },
        ),
      );
      final session = StaffPasswordSession(AuthRemoteDataSource(dio), tokens);
      if (kind == 'valid') {
        await session.authenticate(
          email: 'staff@example.com',
          password: 'new-password',
        );
        expect(await tokens.readAccessToken(), 'new-access');
        expect(await tokens.readRefreshToken(), 'new-refresh');
      } else {
        await expectLater(
          session.authenticate(
            email: 'staff@example.com',
            password: 'new-password',
          ),
          throwsA(isA<ServerException>()),
        );
        expect(await tokens.readAccessToken(), isNull);
        expect(await tokens.readRefreshToken(), isNull);
      }
      expect(request!.path, '/api/v1/auth/login');
      expect(request!.data, {
        'email': 'staff@example.com',
        'password': 'new-password',
      });
    });
  }
}
