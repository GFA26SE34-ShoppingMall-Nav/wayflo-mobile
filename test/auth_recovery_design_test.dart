import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_otp_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/otp_verification_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/forgot_password_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/reset_password_page.dart';

void main() {
  const backgrounds = {
    'register-otp': 'app-soft-blue-portrait.png',
    'reset-otp': 'app-soft-blue-portrait.png',
    'forgot-password': 'app-soft-blue-portrait.png',
    'reset-password': 'app-soft-blue-portrait.png',
  };
  test('recovery screens share the original login background', () {
    expect(backgrounds.values.toSet(), hasLength(1));
  });
  setUpAll(() async {
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final entry in <String, Widget Function()>{
    'register-otp': () =>
        const RegisterOtpPage(fullName: 'Huy', email: 'huy@example.com'),
    'reset-otp': () => const OtpVerificationPage(email: 'huy@example.com'),
    'forgot-password': () => const ForgotPasswordPage(),
    'reset-password': () =>
        const ResetPasswordPage(email: 'huy@example.com', otpCode: '123456'),
  }.entries) {
    testWidgets(
      '${entry.key} uses the shared login artwork at full artwork opacity',
      (t) async {
        t.view.physicalSize = const Size(780, 1688);
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: RepaintBoundary(
              key: const ValueKey('pilot-preview'),
              child: entry.value(),
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 200));
        expect(find.byType(DashEntryPage), findsOneWidget);
        expect(
          t.widget<DashEntryPage>(find.byType(DashEntryPage)).plainBackground,
          isFalse,
        );
        expect(
          t.widget<DashEntryPage>(find.byType(DashEntryPage)).background,
          backgrounds[entry.key],
        );
        {
          final surface = find.byKey(const ValueKey('auth-fullwidth-surface'));
          expect(t.getTopLeft(surface).dx, 0);
          expect(t.getSize(surface).width, 390);
          expect(
            find.byKey(
              ValueKey(
                (entry.key == 'register-otp' ||
                        entry.key == 'reset-otp' ||
                        entry.key == 'forgot-password' ||
                        entry.key == 'reset-password')
                    ? 'entry-background-tint'
                    : 'entry-background-image',
              ),
            ),
            findsOneWidget,
          );
          expect(
            t
                .widget<ColoredBox>(
                  find.byKey(const ValueKey('auth-body-background')),
                )
                .color,
            Colors.transparent,
          );
          expect(t.getTopLeft(find.byType(TextField).first).dx, 24);
        }
        expect(t.takeException(), isNull);
        for (final button in t.widgetList<ElevatedButton>(
          find.byType(ElevatedButton),
        )) {
          expect(
            button.style!.shape!.resolve({}),
            const RoundedRectangleBorder(
              borderRadius: WayFloTokens.radiusControl,
            ),
          );
        }
        if (const bool.fromEnvironment('DASH_ENTRY_PREVIEWS')) {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('pilot-preview')),
          );
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final output = File('build/dash-entry-preview/${entry.key}.png');
            await output.parent.create(recursive: true);
            await output.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await t.pumpWidget(const SizedBox());
      },
    );
  }

  for (final page in <Widget>[
    const RegisterOtpPage(fullName: 'Huy', email: 'huy@example.com'),
    const OtpVerificationPage(email: 'huy@example.com'),
  ]) {
    testWidgets('${page.runtimeType} preserves OTP retry and countdown', (
      t,
    ) async {
      await t.pumpWidget(MaterialApp(theme: AppTheme.light, home: page));
      await t.pump();
      if (page is RegisterOtpPage || page is OtpVerificationPage) {
        expect(find.text('Gửi lại mã sau 01:00'), findsOneWidget);
        expect(find.text('Chưa nhận được mã?'), findsNothing);
        expect(find.textContaining('Còn 3 lượt gửi lại'), findsNothing);
      } else {
        expect(find.text('Chưa nhận được mã?'), findsOneWidget);
        expect(find.text('Gửi lại sau 01:00'), findsOneWidget);
        expect(find.textContaining('Còn 3 lượt gửi lại'), findsOneWidget);
      }
      await t.enterText(find.byType(TextField).first, '12345');
      await t.tap(find.text('Xác nhận'));
      await t.pump(const Duration(milliseconds: 150));
      await t.pump(const Duration(milliseconds: 250));
      expect(find.text('Vui lòng nhập đầy đủ 6 số'), findsOneWidget);
      expect(
        t.widget<Dialog>(find.byType(Dialog)).shape,
        const RoundedRectangleBorder(borderRadius: WayFloTokens.radiusControl),
      );
      await t.tap(find.text('Nhập lại'));
      await t.pump(const Duration(milliseconds: 250));
      expect(
        t
            .widgetList<TextField>(find.byType(TextField))
            .every((field) => field.controller!.text.isEmpty),
        isTrue,
      );
      await t.pump(const Duration(seconds: 61));
      expect(find.text('Gửi lại mã'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets('forgot password validates locally and keeps initial email', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const ForgotPasswordPage(initialEmail: ' huy@example.com '),
      ),
    );
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      'huy@example.com',
    );
    await t.enterText(find.byType(TextField), '');
    await t.tap(find.text('Gửi mã xác nhận'));
    await t.pump();
    expect(find.text('Vui lòng nhập email'), findsOneWidget);
  });
  testWidgets(
    'reset password keeps independent visibility and validity gating',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const ResetPasswordPage(
            email: 'huy@example.com',
            otpCode: '123456',
          ),
        ),
      );
      final fields = find.byType(TextField);
      expect(
        t.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );
      await t.enterText(fields.first, 'ValidPass1');
      await t.enterText(fields.last, 'ValidPass1');
      await t.pump();
      expect(
        t.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNotNull,
      );
      await t.tap(find.byTooltip('Hiện mật khẩu').first);
      await t.pump();
      expect(t.widget<TextField>(fields.first).obscureText, isFalse);
      expect(t.widget<TextField>(fields.last).obscureText, isTrue);
    },
  );
}
