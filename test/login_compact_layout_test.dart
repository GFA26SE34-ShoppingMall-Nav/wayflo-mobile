import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('CompactLayoutTest')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('C:/Windows/Fonts/arial.ttf').readAsBytesSync(),
          ),
        ),
      );
    await font.load();
  });
  for (final size in const [
    Size(320, 640),
    Size(360, 640),
    Size(390, 844),
    Size(412, 915),
  ]) {
    testWidgets(
      'Login actions remain reachable at $size without shrinking text',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'CompactLayoutTest'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(top: 24, bottom: 16),
                textScaler: TextScaler.noScaling,
              ),
              child: child!,
            ),
            home: const LoginPage(),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        for (final action in [
          find.widgetWithText(ElevatedButton, 'Đăng nhập'),
          find.widgetWithText(OutlinedButton, 'Tiếp tục với Google'),
        ]) {
          await tester.ensureVisible(action);
          await tester.pump();
          expect(action.hitTestable(), findsOneWidget);
        }
        final register = find.widgetWithText(TextButton, 'Đăng ký');
        await tester.ensureVisible(register);
        await tester.pump();
        expect(register.hitTestable(), findsOneWidget);
        for (final button in [
          find.byType(ElevatedButton),
          find.byType(OutlinedButton),
        ]) {
          expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        }
      },
    );
  }
}
