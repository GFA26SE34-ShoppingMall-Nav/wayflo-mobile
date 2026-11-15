import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/network/interceptors/auth_interceptor.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/auth_remote_data_source.dart';
import 'package:wayflo_mobile/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:wayflo_mobile/features/authentication/data/session_restorer.dart';

class MemoryTokens extends TokenStorage {
  MemoryTokens({this.access = 'old-access', this.refresh = 'refresh'})
    : super(const FlutterSecureStorage());
  String? access;
  String? refresh;
  bool cleared = false;
  @override
  Future<String?> readAccessToken() async => access;
  @override
  Future<String?> readRefreshToken() async => refresh;
  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    access = accessToken;
    refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    cleared = true;
    access = null;
    refresh = null;
  }
}

void main() {
  test('Non-Visitor accounts cannot sign in or restore a session', () async {
    final tokens = MemoryTokens(access: null, refresh: null);
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            const account = {
              'email': 'staff@example.com',
              'role': 'BUILDING_STAFF',
            };
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'success': true,
                  'data': request.path == ApiConstants.login
                      ? {
                          'accessToken': 'access',
                          'refreshToken': 'refresh',
                          'account': account,
                        }
                      : account,
                },
              ),
            );
          },
        ),
      );
    addTearDown(dio.close);
    final auth = AuthRepositoryImpl(AuthRemoteDataSource(dio), tokens);
    final result = await auth.login(
      email: 'staff@example.com',
      password: 'password',
    );
    expect(result, isA<ResultFailure>());
    expect(tokens.access, isNull);
    expect(tokens.refresh, isNull);

    await tokens.saveTokens(
      accessToken: 'old-staff',
      refreshToken: 'old-refresh',
    );
    expect(await SessionRestorer(dio, tokens).restore(), isNull);
    expect(tokens.cleared, isTrue);
    expect(tokens.access, isNull);
  });

  for (final afterRefresh in [false, true]) {
    for (final missingAccount in [false, true]) {
      test('404 account=$missingAccount afterRefresh=$afterRefresh', () async {
        final tokens = MemoryTokens(access: afterRefresh ? null : 'old-access');
        final dio = Dio();
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == ApiConstants.refresh) {
                handler.resolve(
                  Response(
                    requestOptions: options,
                    data: {
                      'success': true,
                      'data': {
                        'accessToken': 'new-access',
                        'refreshToken': 'new-refresh',
                      },
                    },
                  ),
                );
                return;
              }
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.badResponse,
                  response: Response(
                    requestOptions: options,
                    statusCode: 404,
                    data: {
                      'success': false,
                      'message': missingAccount
                          ? 'Account not found'
                          : 'Not found',
                      'error': {'code': 'RESOURCE_NOT_FOUND'},
                    },
                  ),
                ),
              );
            },
          ),
        );
        final result = SessionRestorer(dio, tokens).restore();
        if (missingAccount) {
          expect(await result, isNull);
          expect(tokens.access, isNull);
          expect(tokens.refresh, isNull);
        } else {
          await expectLater(result, throwsA(isA<DioException>()));
        }
        expect(tokens.cleared, missingAccount);
        dio.close();
      });
    }
  }
  for (final scenario in [
    'valid',
    'expired',
    'revoked',
    'offline',
    'server',
    'malformed',
    'missing',
    'expired403',
    'deniedAfterRefresh',
  ]) {
    test('Restore session: $scenario', () async {
      final tokens = MemoryTokens(
        access: scenario == 'missing' ? null : 'old-access',
        refresh: scenario == 'missing' ? null : 'refresh',
      );
      final dio = Dio();
      dio.interceptors.add(AuthInterceptor(tokens, dio));
      var requests = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests++;
            final refresh = options.path == ApiConstants.refresh;
            final status = scenario == 'server'
                ? 500
                : ['expired403', 'deniedAfterRefresh'].contains(scenario)
                ? 403
                : 401;
            if (scenario == 'offline' ||
                scenario == 'server' ||
                (scenario == 'deniedAfterRefresh' && !refresh) ||
                (scenario != 'valid' &&
                    tokens.access == 'old-access' &&
                    (!refresh || scenario == 'revoked'))) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: scenario == 'offline'
                      ? DioExceptionType.connectionError
                      : DioExceptionType.badResponse,
                  response: scenario == 'offline'
                      ? null
                      : Response(requestOptions: options, statusCode: status),
                ),
              );
              return;
            }
            if (refresh) {
              expect(options.data, {'refreshToken': 'refresh'});
              expect(options.headers.containsKey('Authorization'), isFalse);
            } else {
              expect(
                options.headers['Authorization'],
                'Bearer ${tokens.access}',
              );
            }
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': refresh
                      ? {
                          'accessToken': scenario == 'malformed'
                              ? ''
                              : 'new-access',
                          'refreshToken': 'new-refresh',
                        }
                      : {
                          'accountId': '1',
                          'email': 'test@example.com',
                          'role': 'VISITOR',
                          'fullName': 'Test',
                        },
                },
              ),
            );
          },
        ),
      );
      final result = SessionRestorer(dio, tokens).restore();
      if ([
        'offline',
        'server',
        'malformed',
        'deniedAfterRefresh',
      ].contains(scenario)) {
        await expectLater(result, throwsA(isA<Exception>()));
        expect(tokens.cleared, isFalse);
        expect(
          tokens.refresh,
          scenario == 'deniedAfterRefresh' ? 'new-refresh' : 'refresh',
        );
      } else if (scenario == 'missing' || scenario == 'revoked') {
        expect(await result, isNull);
        expect(tokens.cleared, scenario == 'revoked');
        if (scenario == 'missing') expect(requests, 0);
      } else {
        expect((await result)!.email, 'test@example.com');
        expect(tokens.cleared, isFalse);
        expect(requests, ['expired', 'expired403'].contains(scenario) ? 3 : 1);
        if (['expired', 'expired403'].contains(scenario)) {
          expect(tokens.refresh, 'new-refresh');
        }
      }
      dio.close();
    });
  }
}
