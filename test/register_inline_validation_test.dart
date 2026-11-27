import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';

Future<void> open(WidgetTester t) async {
  await t.pumpWidget(const MaterialApp(home: RegisterPage()));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('moving to another field trims visible trailing spaces', (
    t,
  ) async {
    await open(t);
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), '  Trần Nhật Huy   ');
    await t.tap(fields.at(1));
    await t.pumpAndSettle();
    expect(
      t.widget<TextFormField>(fields.at(0)).controller!.text,
      'Trần Nhật Huy',
    );
    await t.enterText(fields.at(2), '  ValidPass!   ');
    await t.ensureVisible(fields.at(3));
    await t.tap(fields.at(3));
    await t.pumpAndSettle();
    expect(
      t.widget<TextFormField>(fields.at(2)).controller!.text,
      'ValidPass!',
    );
  });

  testWidgets(
    'pristine fields stay quiet; invalid typed email reports inline without submit',
    (t) async {
      await open(t);
      expect(find.text('Vui lòng nhập email'), findsNothing);
      final fields = find.byType(TextFormField);
      await t.enterText(fields.at(1), 'wrong-email');
      await t.pump();
      expect(find.text('Email không hợp lệ, ví dụ: ten@example.com.'), findsOneWidget);
      expect(find.text('Vui lòng nhập họ và tên'), findsNothing);
      expect(find.text('Vui lòng nhập mật khẩu'), findsNothing);
      await t.enterText(fields.at(1), 'huy@example.com');
      await t.pump();
      expect(find.text('Email không hợp lệ, ví dụ: ten@example.com.'), findsNothing);
      await t.enterText(fields.at(1), 'huy@example.123');
      await t.pump();
      expect(find.text('Email không hợp lệ, ví dụ: ten@example.com.'), findsOneWidget);
    },
  );
  testWidgets('blur validates only the visited empty field', (t) async {
    await open(t);
    final fields = find.byType(TextFormField);
    await t.tap(fields.at(0));
    await t.pump();
    await t.tap(fields.at(1));
    await t.pump();
    expect(find.text('Vui lòng nhập họ và tên'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu'), findsNothing);
  });
  testWidgets('name length is bounded without rejecting Vietnamese names', (
    t,
  ) async {
    await open(t);
    final name = find.byType(TextFormField).at(0);
    await t.enterText(name, 'A');
    await t.pump();
    expect(find.text('Họ và tên phải có từ 2 đến 50 ký tự'), findsOneWidget);
    await t.enterText(name, List.filled(51, 'a').join());
    await t.pump();
    expect(find.text('Họ và tên phải có từ 2 đến 50 ký tự'), findsOneWidget);
    await t.enterText(name, 'Trần Nhật Huy');
    await t.pump();
    expect(find.text('Họ và tên phải có từ 2 đến 50 ký tự'), findsNothing);
  });
  testWidgets('password edge whitespace is trimmed in validation and on blur', (
    t,
  ) async {
    await open(t);
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(2), '  ValidPass!  ');
    await t.pump();
    expect(find.text('Mật khẩu không được chứa khoảng trắng'), findsNothing);
    await t.enterText(fields.at(3), ' ValidPass! ');
    await t.pump();
    expect(find.text('Mật khẩu nhập lại không khớp.'), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pump();
    expect(
      t.widget<TextFormField>(fields.at(2)).controller!.text,
      'ValidPass!',
    );
    expect(
      t.widget<TextFormField>(fields.at(3)).controller!.text,
      'ValidPass!',
    );
    await t.enterText(fields.at(2), '   ');
    await t.pump();
    expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
  });
  testWidgets('whitespace is handled consistently for every register field', (
    t,
  ) async {
    await open(t);
    final fields = find.byType(TextFormField);

    await t.enterText(fields.at(0), '   ');
    await t.pump();
    expect(find.text('Vui lòng nhập họ và tên'), findsOneWidget);

    await t.enterText(fields.at(1), ' huy @example.com ');
    await t.pump();
    expect(
      (t.widget<TextFormField>(fields.at(1)).controller!).text,
      'huy@example.com',
    );

    await t.enterText(fields.at(2), 'Valid Pass!');
    await t.pump();
    expect(find.text('Mật khẩu không được chứa khoảng trắng'), findsOneWidget);

    await t.enterText(fields.at(2), 'ValidPass!');
    await t.enterText(fields.at(3), 'Valid Pass!');
    await t.pump();
    expect(find.text('Mật khẩu không được chứa khoảng trắng'), findsOneWidget);
  });
  testWidgets(
    'password errors appear immediately and confirm follows password edits',
    (t) async {
      await open(t);
      final fields = find.byType(TextFormField);
      await t.enterText(fields.at(2), 'short');
      await t.pump();
      expect(find.text('Mật khẩu chưa đáp ứng các yêu cầu bên dưới.'), findsOneWidget);
      await t.enterText(fields.at(2), 'ValidPass!');
      await t.enterText(fields.at(3), 'ValidPass!');
      await t.pump();
      expect(find.text('Mật khẩu nhập lại không khớp.'), findsNothing);
      await t.enterText(fields.at(2), 'OtherPass!');
      await t.pump();
      expect(find.text('Mật khẩu nhập lại không khớp.'), findsOneWidget);
      await t.enterText(fields.at(3), 'OtherPass!');
      await t.pump();
      expect(find.text('Mật khẩu nhập lại không khớp.'), findsNothing);
      await t.enterText(fields.at(2), '');
      await t.pump();
      expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
      expect(find.text('Mật khẩu nhập lại không khớp.'), findsOneWidget);
    },
  );
  testWidgets('oversized passwords show the backend size limit at that field', (
    t,
  ) async {
    await open(t);
    await t.enterText(
      find.byType(TextFormField).at(2),
      "Aa1${List.filled(253, 'x').join()}",
    );
    await t.pump();
    expect(find.text('Mật khẩu tối đa 255 ký tự'), findsOneWidget);
  });
  testWidgets('field errors fit compact large text with keyboard space', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(2),
            viewInsets: const EdgeInsets.only(bottom: 250),
          ),
          child: child!,
        ),
        home: const RegisterPage(),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).at(2), 'a');
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
