import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/legal/data/legal_content.dart';
import 'package:wayflo_mobile/features/legal/presentation/legal_document_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';

void main() {
  setUpAll(() async {
    for (final family in ['Geist', 'Roboto']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final privacy in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'legal page privacy=$privacy text=$scale fits and navigates contents',
        (t) async {
          t.view.physicalSize = scale == 1
              ? const Size(393, 852)
              : const Size(320, 640);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final capture = GlobalKey();
          await t.pumpWidget(
            MaterialApp(
              theme: ThemeData(fontFamily: 'Geist'),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: RepaintBoundary(key: capture, child: child!),
              ),
              home: LegalDocumentPage(privacy: privacy),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          expect(
            find.text(
              privacy ? 'Chính sách quyền riêng tư' : 'Điều khoản dịch vụ',
            ),
            findsOneWidget,
          );
          expect(
            find.text(legalSections.first.paragraphs.first),
            privacy ? findsNothing : findsOneWidget,
          );
          if (scale == 1) {
            final boundary =
                capture.currentContext!.findRenderObject()
                    as RenderRepaintBoundary;
            await t.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 2);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await Directory('dist').create(recursive: true);
              await File(
                'dist/legal-${privacy ? 'privacy' : 'terms'}.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
          await t.ensureVisible(find.text('Trong trang này'));
          await t.tap(find.text('Trong trang này'));
          await t.pumpAndSettle();
          final entry = find.widgetWithText(ListTile, 'Liên hệ và hỗ trợ');
          await t.ensureVisible(entry);
          await t.pumpAndSettle();
          await t.tap(entry);
          await t.pumpAndSettle();
          expect(
            find.text('Liên hệ và hỗ trợ').last.hitTestable(),
            findsOneWidget,
          );
          await t.ensureVisible(find.text('staff@wayflo.vn'));
          await t.pumpAndSettle();
          expect(find.text('staff@wayflo.vn').hitTestable(), findsOneWidget);
          await t.ensureVisible(find.text('Về đầu trang'));
          await t.tap(find.text('Về đầu trang'));
          await t.pumpAndSettle();
          expect(
            find.text('ĐỒNG HÀNH CÙNG WAYFLO').hitTestable(),
            findsOneWidget,
          );
          expect(t.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'both register links open public content and preserve the form and consent',
    (t) async {
      await t.pumpWidget(const MaterialApp(home: RegisterPage()));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField).first, 'Trần Nhật Huy');
      for (final privacy in [false, true]) {
        final rich = t.widget<RichText>(
          find.byWidgetPredicate(
            (w) =>
                w is RichText &&
                w.text.toPlainText().startsWith('Tôi đồng ý với '),
          ),
        );
        final span = (rich.text as TextSpan).children!
            .whereType<TextSpan>()
            .firstWhere(
              (s) =>
                  s.text ==
                  (privacy
                      ? 'Chính sách quyền riêng tư'
                      : 'Điều khoản dịch vụ'),
            );
        (span.recognizer! as TapGestureRecognizer).onTap!();
        await t.pumpAndSettle();
        expect(
          t.widget<LegalDocumentPage>(find.byType(LegalDocumentPage)).privacy,
          privacy,
        );
        await t.tap(find.byTooltip('Quay lại'));
        await t.pumpAndSettle();
        expect(
          t
              .widget<TextFormField>(find.byType(TextFormField).first)
              .controller!
              .text,
          'Trần Nhật Huy',
        );
        expect(t.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
      }
    },
  );
}
