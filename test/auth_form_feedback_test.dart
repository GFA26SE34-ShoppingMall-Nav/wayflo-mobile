import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/presentation/widgets/auth_form_feedback.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';

void main() {
  test(
    'structured failures map to the available field and account errors stay general',
    () {
      expect(
        AuthFormErrors.from(
          const ServerFailure('Email đã đăng ký', 'EMAIL_ALREADY_REGISTERED'),
          {'email'},
        ).fields,
        {'email': 'Email đã đăng ký'},
      );
      expect(
        AuthFormErrors.from(
          const ServerFailure('Sai mật khẩu', 'INVALID_CREDENTIALS'),
          {'oldPassword'},
        ).fields,
        {'oldPassword': 'Sai mật khẩu'},
      );
      expect(
        AuthFormErrors.from(
          const ServerFailure('validation', 'VALIDATION_FAILED', {
            'email': ['Email không hợp lệ'],
          }),
          {'email'},
        ).fields['email'],
        'Email không hợp lệ',
      );
      expect(
        AuthFormErrors.from(
          const ServerFailure('Chưa xác thực', 'EMAIL_NOT_VERIFIED'),
          {'email', 'password'},
        ).message,
        'Chưa xác thực',
      );
      expect(
        AuthFormErrors.from(const NetworkFailure(), {'token'}).fields,
        isEmpty,
      );
    },
  );
  testWidgets('duplicate email belongs under email input and clears on edit', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: RegisterPage(
          register:
              ({required fullName, required email, required password}) async =>
                  const ResultFailure(
                    ServerFailure(
                      'Email này đã được đăng ký.',
                      'EMAIL_ALREADY_REGISTERED',
                    ),
                  ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final fields = find.byType(TextFormField);
    for (final entry in [
      'Huy Trần',
      'huy@example.com',
      'Wayflo@123',
      'Wayflo@123',
    ].asMap().entries) {
      await t.enterText(fields.at(entry.key), entry.value);
    }
    await t.ensureVisible(find.byType(Checkbox));
    await t.tap(find.byType(Checkbox));
    await t.ensureVisible(find.widgetWithText(ElevatedButton, 'Đăng ký'));
    await t.tap(find.widgetWithText(ElevatedButton, 'Đăng ký'));
    await t.pumpAndSettle();
    expect(
      t.widget<TextFormField>(fields.at(1)).forceErrorText,
      'Email này đã được đăng ký.',
    );
    expect(find.byType(AuthFormNotice), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    await t.enterText(fields.at(1), 'other@example.com');
    await t.pump();
    expect(find.text('Email này đã được đăng ký.'), findsNothing);
  });
  testWidgets(
    'account notice has red surface without icon or shadow at compact large text',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var activated = false;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: AuthFormNotice(
                'Email chưa được xác thực.',
                actionLabel: 'Nhập mã xác thực',
                onAction: () => activated = true,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(Icon), findsNothing);
      final box =
          t
                  .widget<Container>(
                    find
                        .descendant(
                          of: find.byType(AuthFormNotice),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(box.boxShadow, isNull);
      await t.tap(find.text('Nhập mã xác thực'));
      expect(activated, isTrue);
      expect(t.takeException(), isNull);
    },
  );
}
