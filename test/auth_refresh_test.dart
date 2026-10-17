import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/network/interceptors/auth_interceptor.dart';
import 'package:wayflo_mobile/features/authentication/data/session_restorer.dart';
import 'session_restorer_test.dart' show MemoryTokens;

void main() {
  test('Avatar multipart stream can be retried after token rotation', () async {
    final tokens = MemoryTokens();
    final dio = Dio();
    final original = FormData.fromMap({
      'file': MultipartFile.fromBytes([1, 2, 3], filename: 'avatar.png'),
    });
    var uploadCalls = 0;
    dio.interceptors.add(AuthInterceptor(tokens, dio));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (r, h) async {
          if (r.path == ApiConstants.refresh) {
            h.resolve(
              Response(
                requestOptions: r,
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
          uploadCalls++;
          final data = r.data as FormData;
          expect(data.isFinalized, isFalse);
          await data.finalize().drain<void>();
          if (uploadCalls == 1) {
            h.reject(
              DioException(
                requestOptions: r,
                response: Response(requestOptions: r, statusCode: 401),
                type: DioExceptionType.badResponse,
              ),
              true,
            );
          } else {
            expect(identical(data, original), isFalse);
            h.resolve(Response(requestOptions: r, statusCode: 200));
          }
        },
      ),
    );
    expect(
      (await dio.post(ApiConstants.accountAvatar, data: original)).statusCode,
      200,
    );
    expect(uploadCalls, 2);
    dio.close();
  });
  test(
    'Concurrent expired requests rotate the refresh pair only once',
    () async {
      final tokens = MemoryTokens();
      final dio = Dio();
      final refreshGate = Completer<void>();
      var refreshCalls = 0;
      var expiredCalls = 0;
      dio.interceptors.add(AuthInterceptor(tokens, dio));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            if (options.path == ApiConstants.refresh) {
              refreshCalls++;
              await refreshGate.future;
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'success': true,
                    'data': {
                      'accessToken': 'new-access',
                      'refreshToken': 'new-refresh',
                    },
                  },
                ),
              );
            } else if (options.headers['Authorization'] ==
                'Bearer old-access') {
              expiredCalls++;
              if (expiredCalls == 3) refreshGate.complete();
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 401),
                  type: DioExceptionType.badResponse,
                ),
                true,
              );
            } else {
              expect(options.headers['Authorization'], 'Bearer new-access');
              handler.resolve(
                Response(requestOptions: options, statusCode: 200),
              );
            }
          },
        ),
      );
      await Future.wait([
        dio.get('/profile'),
        dio.get('/favorites'),
        dio.get('/pois'),
      ]);
      expect(refreshCalls, 1);
      expect(tokens.refresh, 'new-refresh');
      dio.close();
    },
  );

  test('Startup does not submit a revoked refresh token twice', () async {
    final tokens = MemoryTokens();
    final dio = Dio();
    var refreshCalls = 0;
    dio.interceptors.add(AuthInterceptor(tokens, dio));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path == ApiConstants.refresh) refreshCalls++;
          handler.reject(
            DioException(
              requestOptions: options,
              response: Response(requestOptions: options, statusCode: 401),
              type: DioExceptionType.badResponse,
            ),
            true,
          );
        },
      ),
    );
    expect(await SessionRestorer(dio, tokens).restore(), isNull);
    expect(refreshCalls, 1);
    expect(tokens.cleared, isTrue);
    dio.close();
  });

  for (final access in ['access', null]) {
    test(
      'Inactive account invalidates saved session, access=$access',
      () async {
        final tokens = MemoryTokens(access: access);
        final dio = Dio();
        dio.interceptors.add(AuthInterceptor(tokens, dio));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(
                    requestOptions: options,
                    statusCode: 403,
                    data: {
                      'success': false,
                      'error': {'code': 'ACCOUNT_NOT_ACTIVE'},
                    },
                  ),
                  type: DioExceptionType.badResponse,
                ),
                true,
              );
            },
          ),
        );
        expect(await SessionRestorer(dio, tokens).restore(), isNull);
        expect(tokens.cleared, isTrue);
        dio.close();
      },
    );
  }

  test('Logout during refresh does not resurrect saved tokens', () async {
    final tokens = MemoryTokens();
    final dio = Dio();
    dio.interceptors.add(AuthInterceptor(tokens, dio));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.path == ApiConstants.refresh) {
            await tokens.clear();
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
          } else {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(requestOptions: options, statusCode: 401),
                type: DioExceptionType.badResponse,
              ),
              true,
            );
          }
        },
      ),
    );
    await expectLater(dio.get('/profile'), throwsA(isA<DioException>()));
    expect(tokens.refresh, isNull);
    expect(tokens.access, isNull);
    dio.close();
  });
}
