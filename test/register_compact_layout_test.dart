import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('RegisterLayoutTest')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('C:/Windows/Fonts/arial.ttf').readAsBytesSync(),
          ),
        ),
      );
    await font.load();
  });
  for (final size in const [Size(390, 844), Size(393, 852), Size(412, 915)]) {
    testWidgets(
      'Register uses the new background and consistent field spacing at $size',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'RegisterLayoutTest'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: const EdgeInsets.only(top: 24, bottom: 16)),
              child: child!,
            ),
            home: const RegisterPage(),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        final scroll = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        // A longer form may scroll; it must not reduce its photo or text to fit.
        expect(scroll.position.maxScrollExtent, greaterThan(0));
        final registerArt = tester.widget<DashEntryPage>(
          find.byType(DashEntryPage),
        );
        expect(registerArt.background, 'app-soft-blue-portrait.png');
        final registerTitle = tester.widget<Text>(find.text('Tạo tài khoản'));
        expect(registerTitle.style, WfDashType.pageTitle);
        final fields = find.byType(TextFormField);
        final labels = ['Họ và tên', 'Email', 'Mật khẩu', 'Nhập lại mật khẩu'];
        for (var i = 0; i < labels.length; i++) {
          expect(
            tester.getTopLeft(fields.at(i)).dy -
                tester.getBottomLeft(find.text(labels[i]).first).dy,
            closeTo(6, 0.01),
          );
          if (i > 0) {
            expect(
              tester.getTopLeft(find.text(labels[i]).first).dy -
                  tester.getBottomLeft(fields.at(i - 1)).dy,
              closeTo(8, 0.01),
            );
          }
        }
        final rules = [
          'Tối thiểu 8 ký tự',
          'Bao gồm cả chữ in hoa và in thường',
          'Có ít nhất 1 chữ số hoặc ký tự đặc biệt',
        ].map((text) => tester.getTopLeft(find.text(text))).toList();
        expect(rules[0].dx, rules[1].dx);
        expect(rules[1].dx, rules[2].dx);
        expect(rules[0].dy, lessThan(rules[1].dy));
        expect(rules[1].dy, lessThan(rules[2].dy));
        await tester.ensureVisible(
          find.widgetWithText(TextButton, 'Đăng nhập'),
        );
        await tester.pump();
        expect(
          find.widgetWithText(TextButton, 'Đăng nhập').hitTestable(),
          findsOneWidget,
        );
        expect(
          tester.getSize(find.byType(ElevatedButton)).height,
          greaterThanOrEqualTo(48),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'RegisterLayoutTest'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: const EdgeInsets.only(top: 24, bottom: 16)),
              child: child!,
            ),
            home: const LoginPage(),
          ),
        );
        await tester.pump();
        expect(
          tester.widget<DashEntryPage>(find.byType(DashEntryPage)).background,
        'app-soft-blue-portrait.png',
        );
      },
    );
  }
  testWidgets('Register still validates all four fields before calling API', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Vui lòng nhập họ và tên'), findsOneWidget);
    expect(find.text('Vui lòng nhập email'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
    expect(find.text('Vui lòng nhập lại mật khẩu'), findsOneWidget);
  });
}
