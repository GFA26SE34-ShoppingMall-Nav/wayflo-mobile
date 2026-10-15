import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/auth_remote_data_source.dart';
import 'package:wayflo_mobile/features/authentication/data/models/auth_session_model.dart';
import 'package:wayflo_mobile/features/profile/data/models/user_account_model.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_password_change_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_activation_page.dart';
import 'staff_ui_test.dart' show FakeStaff;

const staff = UserAccount(
  id: 'staff',
  email: 'staff@example.com',
  fullName: 'Staff',
  role: 'BUILDING_STAFF',
);

Future<void> fill(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'Temp@123');
  await tester.enterText(find.byType(TextFormField).at(1), 'NewPass@123');
  await tester.enterText(find.byType(TextFormField).at(2), 'NewPass@123');
  await tester.ensureVisible(find.text('Đổi mật khẩu và tiếp tục'));
}

void main() {
  testWidgets('each Staff password-change eye controls only its own input', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: StaffPasswordChangePage()));
    await tester.pumpAndSettle();
    List<bool> hidden() => tester
        .widgetList<TextField>(find.byType(TextField))
        .map((field) => field.obscureText)
        .toList();
    expect(hidden(), [true, true, true]);
    for (var index = 0; index < 3; index++) {
      final eye = find.descendant(
        of: find.byType(TextFormField).at(index),
        matching: find.byType(IconButton),
      );
      await tester.ensureVisible(eye);
      await tester.pumpAndSettle();
      await tester.tap(eye);
      await tester.pump();
      expect(hidden(), List.generate(3, (other) => other != index));
      await tester.tap(eye);
      await tester.pump();
      expect(hidden(), [true, true, true]);
    }
  });

  testWidgets(
    'Staff activation password and confirmation have independent eyes',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: StaffActivationPage()));
      await tester.pumpAndSettle();
      List<bool> hidden() => tester
          .widgetList<TextField>(find.byType(TextField))
          .skip(2)
          .map((field) => field.obscureText)
          .toList();
      expect(hidden(), [true, true]);
      for (var index = 0; index < 2; index++) {
        final eye = find.descendant(
          of: find.byType(TextFormField).at(index + 2),
          matching: find.byType(IconButton),
        );
        await tester.ensureVisible(eye);
        await tester.pumpAndSettle();
        await tester.tap(eye);
        await tester.pump();
        expect(hidden(), List.generate(2, (other) => other != index));
        await tester.tap(eye);
        await tester.pump();
        expect(hidden(), [true, true]);
      }
    },
  );

  test('auth/profile flags are parsed and survive copy and serialization', () {
    for (final topLevel in [true, false]) {
      final user = AuthSessionModel.fromJson({
        'accessToken': 'access',
        'refreshToken': 'refresh',
        if (topLevel) 'mustChangePassword': true,
        'account': {
          'role': 'BUILDING_STAFF',
          if (!topLevel) 'mustChangePassword': true,
        },
      }).toEntity().user;
      expect(user.mustChangePassword, isTrue);
    }
    final profile = UserAccountModel.fromJson({
      'role': 'BUILDING_STAFF',
      'mustChangePassword': true,
    });
    expect(profile.copyWith(fullName: 'New').mustChangePassword, isTrue);
    expect(profile.toJson()['mustChangePassword'], isTrue);
    expect(
      UserAccountModel.fromJson({'role': 'VISITOR'}).mustChangePassword,
      isFalse,
    );
  });

  test('password API sends all fields without altering passwords', () async {
    final dio = Dio();
    RequestOptions? asked;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          asked = o;
          h.resolve(
            Response(
              requestOptions: o,
              statusCode: 200,
              data: {'success': true, 'data': null},
            ),
          );
        },
      ),
    );
    await AuthRemoteDataSource(dio).changePassword(
      oldPassword: ' Temp@123 ',
      newPassword: ' NewPass@123 ',
      confirmPassword: ' NewPass@123 ',
    );
    expect(asked!.method, 'POST');
    expect(asked!.path, '/api/v1/accounts/me/change-password');
    expect(asked!.data, {
      'oldPassword': ' Temp@123 ',
      'newPassword': ' NewPass@123 ',
      'confirmPassword': ' NewPass@123 ',
    });
  });

  testWidgets('Staff gate blocks workspace before business API requests', (
    tester,
  ) async {
    final source = FakeStaff();
    source.user = source.user.copyWith(mustChangePassword: true);
    await tester.pumpWidget(MaterialApp(home: StaffHomePage(source: source)));
    await tester.pumpAndSettle();
    expect(find.byType(StaffPasswordChangePage), findsOneWidget);
    expect(find.text('Tổng quan'), findsNothing);
    expect(find.text('Bản đồ'), findsNothing);
  });

  testWidgets(
    'validation prevents API call and Back cannot bypass password page',
    (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => StaffPasswordChangePage(
                    changePassword:
                        ({
                          required oldPassword,
                          required newPassword,
                          required confirmPassword,
                        }) async {
                          calls++;
                        },
                    readProfile: () async => staff,
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đổi mật khẩu và tiếp tục'));
      await tester.pumpAndSettle();
      expect(calls, 0);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(StaffPasswordChangePage), findsOneWidget);
    },
  );

  testWidgets('failed POST retains input and can retry successfully', (
    tester,
  ) async {
    var calls = 0, completed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StaffPasswordChangePage(
          changePassword:
              ({
                required oldPassword,
                required newPassword,
                required confirmPassword,
              }) async {
                calls++;
                if (calls == 1) throw const NetworkException();
              },
          readProfile: () async => staff,
          onComplete: () => completed++,
        ),
      ),
    );
    await fill(tester);
    await tester.tap(find.text('Đổi mật khẩu và tiếp tục'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(0))
          .controller!
          .text,
      'Temp@123',
    );
    expect(completed, 0);
    await tester.tap(find.text('Đổi mật khẩu và tiếp tục'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(completed, 1);
  });

  testWidgets('profile failure after password update retries GET only', (
    tester,
  ) async {
    var posts = 0, gets = 0, completed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StaffPasswordChangePage(
          changePassword:
              ({
                required oldPassword,
                required newPassword,
                required confirmPassword,
              }) async {
                posts++;
              },
          readProfile: () async {
            gets++;
            if (gets == 1) throw const NetworkException();
            return staff;
          },
          onComplete: () => completed++,
        ),
      ),
    );
    await fill(tester);
    await tester.tap(find.text('Đổi mật khẩu và tiếp tục'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
    expect(completed, 0);
    await tester.tap(find.text('Thử xác nhận lại'));
    await tester.pumpAndSettle();
    expect(posts, 1);
    expect(gets, 2);
    expect(completed, 1);
  });
}
