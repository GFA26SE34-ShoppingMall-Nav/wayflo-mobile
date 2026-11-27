import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';

void main() {
  late List<Interceptor> saved;
  var code = 'PHONE_ALREADY_REGISTERED';
  var patches = 0;
  setUp(() {
    patches = 0;
    final dio = AppDependencies.dioClient.dio;
    saved = dio.interceptors.toList();
    dio.interceptors
      ..clear(keepImplyContentTypeInterceptor: false)
      ..add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            if (r.method == 'PATCH') {
              patches++;
              h.reject(
                DioException(
                  requestOptions: r,
                  type: DioExceptionType.badResponse,
                  response: Response(
                    requestOptions: r,
                    statusCode: 409,
                    data: {
                      'success': false,
                      'error': {
                        'code': code,
                        'message': 'Số điện thoại đã được sử dụng',
                        if (code == 'VALIDATION_FAILED')
                          'details': {
                            'phone': 'Số điện thoại không hợp lệ',
                            'fullName': 'Tên không hợp lệ',
                          },
                      },
                    },
                  ),
                ),
              );
            } else {
              h.resolve(
                Response(
                  requestOptions: r,
                  statusCode: 200,
                  data: {
                    'success': true,
                    'data': {
                      'accountId': 'test',
                      'fullName': 'Huy Trần',
                      'email': 'huy@example.com',
                      'phone': '0901234567',
                    },
                  },
                ),
              );
            }
          },
        ),
      );
  });
  tearDown(() {
    AppDependencies.dioClient.dio.interceptors
      ..clear(keepImplyContentTypeInterceptor: false)
      ..addAll(saved);
  });
  for (final errorCode in ['PHONE_ALREADY_REGISTERED', 'VALIDATION_FAILED']) {
    testWidgets('$errorCode is shown at profile fields and clears on edit', (
      t,
    ) async {
      code = errorCode;
      await t.pumpWidget(const MaterialApp(home: EditProfilePage()));
      await t.pumpAndSettle();
      await t.tap(find.text('Lưu thay đổi'));
      await t.pumpAndSettle();
      expect(patches, 1);
      final fields = find.byType(TextFormField);
      final phoneError = t.widget<TextFormField>(fields.at(2)).forceErrorText;
      expect(phoneError, isNotNull);
      expect(find.byType(AppNotificationCard), findsNothing);
      if (errorCode == 'VALIDATION_FAILED') {
        expect(
          t.widget<TextFormField>(fields.at(0)).forceErrorText,
          'Tên không hợp lệ',
        );
      }
      await t.enterText(fields.at(2), '0912345678');
      await t.pump();
      expect(t.widget<TextFormField>(fields.at(2)).forceErrorText, isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets('invalid phone validates during typing and sends no PATCH', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: EditProfilePage()));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).at(2), '0000000000000');
    await t.pump();
    expect(
      find.text('Nhập 10 chữ số, bắt đầu bằng 03, 05, 07, 08 hoặc 09.'),
      findsOneWidget,
    );
    await t.tap(find.text('Lưu thay đổi'));
    await t.pumpAndSettle();
    expect(patches, 0);
  });
}
