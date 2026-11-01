import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/auth_remote_data_source.dart';
import 'package:wayflo_mobile/features/authentication/data/models/auth_session_model.dart';
import 'package:wayflo_mobile/features/profile/data/models/user_account_model.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_password_change_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_activation_page.dart';
import 'staff_ui_test.dart' show FakeStaff;

Future<void> _authenticate({
  required String email,
  required String password,
}) async {
  expect(email, 'staff@example.com');
  expect(password, 'NewPass@123');
}

Widget _workspace(BuildContext context) =>
    const Scaffold(body: Text('Staff workspace'));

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
  await tester.pumpAndSettle();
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
                    email: staff.email,
                    authenticate: _authenticate,
                    homeBuilder: _workspace,
                    changePassword:
                        ({
                          required oldPassword,
                          required newPassword,
                          required confirmPassword,
                        }) async {
                          calls++;
                        },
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
          email: staff.email,
          authenticate: _authenticate,
          homeBuilder: _workspace,
          changePassword:
              ({
                required oldPassword,
                required newPassword,
                required confirmPassword,
              }) async {
                calls++;
                if (calls == 1) throw const NetworkException();
              },
          clearSession: () async {
            completed++;
          },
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

  testWidgets(
    'session cleanup failure retries session establishment only, never password POST',
    (tester) async {
      var posts = 0, deletions = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StaffPasswordChangePage(
            email: staff.email,
            authenticate: _authenticate,
            homeBuilder: _workspace,
            changePassword:
                ({
                  required oldPassword,
                  required newPassword,
                  required confirmPassword,
                }) async {
                  posts++;
                },
            clearSession: () async {
              deletions++;
              if (deletions == 1) throw StateError('storage unavailable');
            },
          ),
        ),
      );
      await fill(tester);
      await tester.tap(find.text('Đổi mật khẩu và tiếp tục'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNothing);
      expect(find.byType(LoginPage), findsNothing);
      await tester.tap(find.text('Thử tiếp tục'));
      await tester.pumpAndSettle();
      expect(posts, 1);
      expect(deletions, 2);
      expect(find.text('Staff workspace'), findsOneWidget);
    },
  );

  testWidgets(
    'successful change deletes both tokens and replaces stack with staff workspace',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'access_token': 'old-access',
        'refresh_token': 'old-refresh',
      });
      final storage = TokenStorage(const FlutterSecureStorage());
      var posts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => StaffPasswordChangePage(
                    email: staff.email,
                    authenticate: _authenticate,
                    homeBuilder: _workspace,
                    changePassword:
                        ({
                          required oldPassword,
                          required newPassword,
                          required confirmPassword,
                        }) async {
                          posts++;
                        },
                    clearSession: storage.clear,
                  ),
                ),
              ),
              child: const Text('Old workspace'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Old workspace'));
      await tester.pumpAndSettle();
      await fill(tester);
      await tester.tap(find.text('Đổi mật khẩu và tiếp tục'));
      await tester.pumpAndSettle();
      expect(posts, 1);
      expect(await storage.readAccessToken(), isNull);
      expect(await storage.readRefreshToken(), isNull);
      expect(find.text('Staff workspace'), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(StaffHomePage), findsNothing);
      expect(find.byType(StaffPasswordChangePage), findsNothing);
      expect(
        Navigator.of(tester.element(find.text('Staff workspace'))).canPop(),
        isFalse,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Old workspace'), findsNothing);
    },
  );

  testWidgets('auto-login failure retries login only using the new password', (
    tester,
  ) async {
    var posts = 0, logins = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StaffPasswordChangePage(
          email: staff.email,
          homeBuilder: _workspace,
          clearSession: () async {},
          changePassword:
              ({
                required oldPassword,
                required newPassword,
                required confirmPassword,
              }) async {
                posts++;
              },
          authenticate: ({required email, required password}) async {
            logins++;
            expect(email, staff.email);
            expect(password, 'NewPass@123');
            if (logins == 1) throw const NetworkException();
          },
        ),
      ),
    );
    await fill(tester);
    await tester.tap(find.text('Đổi mật khẩu và tiếp tục'));
    await tester.pumpAndSettle();
    expect(posts, 1);
    expect(logins, 1);
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('Staff workspace'), findsNothing);
    expect(find.byType(LoginPage), findsNothing);
    await tester.tap(find.text('Thử tiếp tục'));
    await tester.pumpAndSettle();
    expect(posts, 1);
    expect(logins, 2);
    expect(find.text('Staff workspace'), findsOneWidget);
  });

  testWidgets(
    'double submission sends one POST and clears only after success',
    (tester) async {
      final pending = Completer<void>();
      var posts = 0, deletions = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StaffPasswordChangePage(
            email: staff.email,
            authenticate: _authenticate,
            homeBuilder: _workspace,
            changePassword:
                ({
                  required oldPassword,
                  required newPassword,
                  required confirmPassword,
                }) {
                  posts++;
                  return pending.future;
                },
            clearSession: () async {
              deletions++;
            },
          ),
        ),
      );
      await fill(tester);
      await tester.tap(find.text('Đổi mật khẩu và tiếp tục'));
      await tester.tap(find.text('Đổi mật khẩu và tiếp tục'));
      await tester.pump();
      expect(posts, 1);
      expect(deletions, 0);
      pending.complete();
      await tester.pumpAndSettle();
      expect(deletions, 1);
      expect(find.text('Staff workspace'), findsOneWidget);
    },
  );
}
