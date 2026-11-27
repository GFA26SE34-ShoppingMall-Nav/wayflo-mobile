import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/domain/entities/auth_session.dart';
import 'package:wayflo_mobile/features/authentication/domain/entities/authenticated_user.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_otp_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/otp_verification_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';

Future<void> submit(WidgetTester t, String email) async {
  await t.enterText(find.byType(TextFormField).at(0), email);
  await t.enterText(find.byType(TextFormField).at(1), 'ValidPass1');
  await t.ensureVisible(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
  await t.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
  await t.pumpAndSettle();
}

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'unverified login opens account OTP directly with normalized email scale=$scale',
      (t) async {
        t.view.physicalSize = const Size(393, 852);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: LoginPage(
              login: ({required email, required password}) async {
                expect(email, 'pending@example.com');
                return const ResultFailure(
                  UnauthorizedFailure(
                    'Old backend message',
                    'EMAIL_NOT_VERIFIED',
                  ),
                );
              },
            ),
          ),
        );
        await submit(t, ' pending@example.com ');
        expect(find.text('Nhập mã xác thực'), findsOneWidget);
        expect(find.text('Old backend message'), findsNothing);
        await t.ensureVisible(find.text('Nhập mã xác thực'));
        await t.tap(find.text('Nhập mã xác thực'));
        await t.pumpAndSettle();
        expect(find.byType(RegisterOtpPage), findsOneWidget);
        expect(find.byType(RegisterPage), findsNothing);
        expect(find.byType(OtpVerificationPage), findsNothing);
        expect(find.text('Xác thực tài khoản'), findsOneWidget);
        expect(find.text('pending@example.com'), findsOneWidget);
        expect(
          t.widget<RegisterOtpPage>(find.byType(RegisterOtpPage)).codeJustSent,
          isFalse,
        );
        await t.ensureVisible(find.byTooltip('Quay lại'));
        await t.tap(find.byTooltip('Quay lại'));
        await t.pumpAndSettle();
        expect(
          t
              .widget<TextFormField>(find.byType(TextFormField).first)
              .controller!
              .text,
          'pending@example.com',
        );
        await t.enterText(
          find.byType(TextFormField).first,
          'other@example.com',
        );
        await t.pump();
        expect(find.text('Nhập mã xác thực'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('unrelated auth failures do not offer activation', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: LoginPage(
          login: ({required email, required password}) async =>
              const ResultFailure(
                ServerFailure('Tài khoản bị khóa', 'ACCOUNT_LOCKED'),
              ),
        ),
      ),
    );
    await submit(t, 'locked@example.com');
    expect(find.text('Tài khoản bị khóa'), findsOneWidget);
    expect(find.text('Nhập mã xác thực'), findsNothing);
  });
  testWidgets(
    'OTP activation forwards the real authenticated session after explicit continue',
    (t) async {
      const session = AuthSession(
        accessToken: 'access',
        refreshToken: 'refresh',
        user: AuthenticatedUser(
          accountId: 'a',
          email: 'pending@example.com',
          fullName: 'Trần Nhật Huy',
          role: 'VISITOR',
          accountStatus: 'ACTIVE',
        ),
      );
      AuthSession? authenticated;
      await t.pumpWidget(
        MaterialApp(
          home: RegisterOtpPage(
            fullName: '',
            email: 'pending@example.com',
            codeJustSent: false,
            verify: ({required email, required token}) async {
              expect(email, 'pending@example.com');
              expect(token, '123456');
              return const Success(session);
            },
            onAuthenticated: (value) async => authenticated = value,
          ),
        ),
      );
      final fields = find.byType(TextField);
      for (var i = 0; i < 6; i++) {
        await t.enterText(fields.at(i), '${i + 1}');
      }
      await t.ensureVisible(find.text('Xác nhận'));
      await t.tap(find.text('Xác nhận'));
      await t.pumpAndSettle();
      expect(authenticated, isNull);
      await t.tap(find.text('Tiếp tục'));
      await t.pumpAndSettle();
      expect(authenticated, same(session));
      expect(authenticated!.user.fullName, 'Trần Nhật Huy');
    },
  );
  testWidgets(
    'changing email during a failed request cannot activate the wrong address',
    (t) async {
      final pending = Completer<Result<AuthSession>>();
      await t.pumpWidget(
        MaterialApp(
          home: LoginPage(
            login: ({required email, required password}) => pending.future,
          ),
        ),
      );
      await t.enterText(find.byType(TextFormField).at(0), 'first@example.com');
      await t.enterText(find.byType(TextFormField).at(1), 'ValidPass1');
      await t.ensureVisible(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
      await t.tap(find.widgetWithText(ElevatedButton, 'Đăng nhập'));
      await t.pump();
      await t.enterText(find.byType(TextFormField).first, 'second@example.com');
      pending.complete(
        const ResultFailure(
          UnauthorizedFailure('Not verified', 'EMAIL_NOT_VERIFIED'),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Nhập mã xác thực'), findsNothing);
    },
  );
}
