import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';

void main() {
  testWidgets('Login keeps visitor actions without staff activation link', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    expect(find.text('Kích hoạt tài khoản nhân viên'), findsNothing);
    expect(find.text('Đăng nhập'), findsWidgets);
    expect(find.text('Tiếp tục với Google'), findsOneWidget);
    expect(find.text('Đăng ký'), findsOneWidget);
    expect(find.text('Quên mật khẩu?'), findsOneWidget);
  });
}
