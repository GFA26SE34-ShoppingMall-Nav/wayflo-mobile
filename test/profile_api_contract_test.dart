import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:wayflo_mobile/features/personalization/data/datasources/personalization_remote_data_source.dart';
import 'package:wayflo_mobile/features/personalization/data/models/user_preferences_model.dart';

void main() {
  test(
    'Profile PATCH uses phone and explicit null to clear optional fields',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            expect(r.method, 'PATCH');
            expect(r.data, {
              'fullName': 'Visitor',
              'phone': null,
              'address': null,
            });
            h.resolve(
              Response(
                requestOptions: r,
                data: {
                  'success': true,
                  'data': {
                    'accountId': '1',
                    'email': 'visitor@example.com',
                    'fullName': 'Visitor',
                  },
                },
              ),
            );
          },
        ),
      );
      final profile = await ProfileRemoteDataSource(
        dio,
      ).updateProfile(fullName: ' Visitor ', phoneNumber: '', address: ' ');
      expect(profile.fullName, 'Visitor');
      expect(profile.phoneNumber, isNull);
      dio.close();
    },
  );

  for (final valid in [true, false]) {
    test(
      'Avatar upload validates response and sends PNG multipart, valid=$valid',
      () async {
        final dio = Dio();
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (r, h) {
              expect(r.path, '/api/v1/accounts/me/avatar');
              final form = r.data as FormData;
              expect(form.files.single.key, 'file');
              expect(form.files.single.value.filename, 'google_logo.png');
              expect(
                form.files.single.value.contentType.toString(),
                'image/png',
              );
              h.resolve(
                Response(
                  requestOptions: r,
                  data: {
                    'success': true,
                    'data': valid
                        ? {'avatarUrl': 'https://example.com/avatar.png'}
                        : null,
                  },
                ),
              );
            },
          ),
        );
        final upload = ProfileRemoteDataSource(
          dio,
        ).uploadAvatar('assets/images/google_logo.png');
        if (valid) {
          expect(await upload, 'https://example.com/avatar.png');
        } else {
          await expectLater(upload, throwsA(isA<ServerException>()));
        }
        dio.close();
      },
    );
  }

  test('Avatar HTTP 500 is not reported as success', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (r, h) {
          h.reject(
            DioException(
              requestOptions: r,
              response: Response(requestOptions: r, statusCode: 500),
              type: DioExceptionType.badResponse,
            ),
          );
        },
      ),
    );
    await expectLater(
      ProfileRemoteDataSource(
        dio,
      ).uploadAvatar('assets/images/google_logo.png'),
      throwsA(
        isA<ServerException>().having(
          (e) => e.message,
          'message',
          contains('Máy chủ chưa lưu'),
        ),
      ),
    );
    dio.close();
  });

  test('Malformed update/delete responses cannot silently succeed', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (r, h) {
          h.resolve(
            Response(requestOptions: r, data: '<html>bad gateway</html>'),
          );
        },
      ),
    );
    final source = ProfileRemoteDataSource(dio);
    await expectLater(
      source.updateProfile(fullName: 'Visitor'),
      throwsA(isA<ServerException>()),
    );
    await expectLater(source.deleteAvatar(), throwsA(isA<ServerException>()));
    await expectLater(
      PersonalizationRemoteDataSource(dio).updatePreferences(
        routeMode: 'FASTEST',
        preferredCategories: [],
        personalizationEnabled: false,
        occupation: 'OFFICE_WORKER',
        visitPurpose: [],
      ),
      throwsA(isA<ServerException>()),
    );
    dio.close();
  });

  test(
    'Only explicit missing preferences become an unconfigured empty state',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            h.reject(
              DioException(
                requestOptions: r,
                response: Response(
                  requestOptions: r,
                  statusCode: 404,
                  data: {
                    'success': false,
                    'error': {
                      'code': 'RESOURCE_NOT_FOUND',
                      'message': 'Visitor preference not found',
                    },
                  },
                ),
                type: DioExceptionType.badResponse,
              ),
            );
          },
        ),
      );
      final prefs = await PersonalizationRemoteDataSource(dio).getPreferences();
      expect(prefs.isConfigured, isFalse);
      expect(prefs.occupation, isEmpty);
      expect(prefs.preferredCategories, isEmpty);
      dio.close();
    },
  );

  test('Missing occupation is not invented as office worker', () {
    expect(
      UserPreferencesModel.fromJson({'description': null}).occupation,
      isEmpty,
    );
    expect(
      UserPreferencesModel.fromJson({'description': {}}).occupation,
      isEmpty,
    );
  });
}
