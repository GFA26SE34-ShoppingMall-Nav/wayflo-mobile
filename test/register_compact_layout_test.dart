import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';

void main() {
  setUpAll(() async {
    for (final family in ['Roboto', 'Geist']) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
        loader.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
      }
      await loader.load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();

    await (FontLoader(
      'Ahem',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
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
        final capture = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'RegisterLayoutTest'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: const EdgeInsets.only(top: 24, bottom: 16)),
              child: RepaintBoundary(key: capture, child: child!),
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
        expect(registerTitle.style, WayFloTypography.title1);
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
              closeTo(16, 0.01),
            );
          }
        }
        final rules = [
          'Từ 8 đến 255 ký tự',
          'Có chữ hoa và chữ thường',
          'Có số hoặc ký tự đặc biệt',
        ].map((text) => tester.getTopLeft(find.text(text))).toList();
        expect(rules[0].dx, rules[1].dx);
        expect(rules[1].dx, rules[2].dx);
        expect(rules[0].dy, lessThan(rules[1].dy));
        expect(rules[1].dy, lessThan(rules[2].dy));
        if (size.width == 393) {
          await tester.enterText(fields.at(0), 'Huy Nhật Trần');
          await tester.enterText(fields.at(1), 'huy@example.com');
          await tester.enterText(fields.at(2), '  Wayflo@123  ');
          await tester.enterText(fields.at(3), 'Wayflo@123');
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          scroll.position.jumpTo(0);
          await tester.pumpAndSettle();
          final boundary =
              capture.currentContext!.findRenderObject()
                  as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await Directory('dist').create(recursive: true);
            await File(
              'dist/register-refined.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
          expect(
            find.text('Mật khẩu không được chứa khoảng trắng'),
            findsNothing,
          );
        }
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
