import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/utils/input_validation.dart';
import 'package:wayflo_mobile/core/widgets/password_requirements.dart';
import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/reset_password_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/visitor_password_change_page.dart';

void main() {
  test('shared password normalization, boundaries and checks agree', () {
    for (final raw in ['ValidPass1', '  ValidPass1  ', '\tValidPass1\n']) {
      expect(PasswordValidation(raw).valid, isTrue);
      expect(PasswordValidation(raw).error(), isNull);
      expect(confirmPasswordError(' ValidPass1 ', raw), isNull);
    }
    for (final raw in [
      '',
      '   ',
      'Va lidPass1',
      'Valid\tPass1',
      'Valid\nPass1',
      'short',
      'lowercase1',
      'UPPERCASE1',
      'NoNumbers',
      'Aa1${'a' * 253}',
    ]) {
      expect(PasswordValidation(raw).valid, isFalse, reason: raw);
      expect(PasswordValidation(raw).error(), isNotNull);
    }
    expect(PasswordValidation('Aa1${'a' * 252}').valid, isTrue);
    expect(
      confirmPasswordError('   ', 'ValidPass1'),
      'Vui lòng nhập lại mật khẩu',
    );
    expect(
      confirmPasswordError('Valid Pass1', 'ValidPass1'),
      'Mật khẩu không được chứa khoảng trắng',
    );
    expect(isValidEmail(' user@example.com '), isTrue);
    for (final email in [
      ' ',
      'a@',
      'a@b',
      'a b@example.com',
      'a@example.123',
    ]) {
      expect(isValidEmail(email), isFalse);
    }
    expect(normalizeName('  Trần   Nhật\tHuy  '), 'Trần Nhật Huy');
  });

  testWidgets(
    'free text trims on blur, preserving words, line breaks and editing',
    (t) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TrimmedInput(
                  child: TextField(controller: controller, maxLines: 3),
                ),
                TextButton(
                  onPressed: () =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  child: const Text('Xong'),
                ),
              ],
            ),
          ),
        ),
      );
      await t.enterText(
        find.byType(TextField),
        '  Nội dung có nghĩa\ndòng thứ hai  ',
      );
      expect(controller.text, '  Nội dung có nghĩa\ndòng thứ hai  ');
      await t.tap(find.text('Xong'));
      await t.pumpAndSettle();
      expect(controller.text, 'Nội dung có nghĩa\ndòng thứ hai');
      await t.enterText(find.byType(TextField), '   ');
      await t.tap(find.text('Xong'));
      await t.pumpAndSettle();
      expect(controller.text, '');
    },
  );

  testWidgets(
    'controllerless fields also trim without breaking keyboard edits',
    (t) async {
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: TrimmedInput(child: TextField())),
        ),
      );
      await t.enterText(find.byType(TextField), '  tìm quán cà phê  ');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      expect(
        t.widget<EditableText>(find.byType(EditableText)).controller.text,
        'tìm quán cà phê',
      );
    },
  );

  testWidgets('quick refocus preserves user text', (t) async {
    final controller = TextEditingController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TrimmedInput(
            child: TextField(controller: controller, focusNode: focus),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await t.pump();
    focus.unfocus();
    focus.requestFocus();
    await t.pump();
    t.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '  tiếng Việt  ',
        selection: TextSelection.collapsed(offset: 14),
        composing: TextRange(start: 2, end: 12),
      ),
    );
    await t.pump();
    expect(controller.text, '  tiếng Việt  ');
  });

  for (final config in [
    (const Size(393, 852), 1.0),
    (const Size(320, 640), 2.0),
  ]) {
    testWidgets(
      'all creation flows share rules at ${config.$1} text ${config.$2}',
      (t) async {
        t.view.physicalSize = config.$1;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        for (final page in <Widget>[
          const RegisterPage(),
          const ResetPasswordPage(email: 'a@example.com', otpCode: '123456'),
          const VisitorPasswordChangePage(),
        ]) {
          await t.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(config.$2)),
                child: child!,
              ),
              home: page,
            ),
          );
          await t.pumpAndSettle();
          expect(find.byType(PasswordRequirements), findsOneWidget);
          expect(find.text('Mật khẩu an toàn'), findsOneWidget);
          expect(find.text('Không có khoảng trắng ở giữa'), findsOneWidget);
          expect(t.takeException(), isNull);
        }
      },
    );
  }

  testWidgets(
    'reset rejects internal spaces and permits trimmed matching passwords',
    (t) async {
      await t.pumpWidget(
        const MaterialApp(
          home: ResetPasswordPage(email: 'a@example.com', otpCode: '123456'),
        ),
      );
      final fields = find.byType(TextFormField);
      await t.enterText(fields.first, 'Valid Pass1');
      await t.enterText(fields.last, 'Valid Pass1');
      await t.pumpAndSettle();
      expect(
        t.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );
      expect(find.text('Mật khẩu không được chứa khoảng trắng'), findsWidgets);
      await t.enterText(fields.first, ' ValidPass1 ');
      await t.enterText(fields.last, '  ValidPass1  ');
      await t.pumpAndSettle();
      expect(
        t.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNotNull,
      );
      expect(find.text('Mật khẩu nhập lại không khớp.'), findsNothing);
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      expect(
        t.widget<TextFormField>(fields.last).controller!.text,
        'ValidPass1',
      );
    },
  );
}
