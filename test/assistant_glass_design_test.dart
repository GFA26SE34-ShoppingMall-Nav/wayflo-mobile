import 'package:wayflo_mobile/features/visit_plan/presentation/visit_plan_entry.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/assistant_glass_ui.dart';

Future<void> capture(WidgetTester t, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  await t.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory('dist').create(recursive: true);
    await File('dist/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Ahem',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final config in [
    (const Size(393, 852), 1.0),
    (const Size(320, 640), 2.0),
    (const Size(740, 360), 1.3),
  ]) {
    testWidgets('visit brief glass fits ${config.$1} scale ${config.$2}', (
      t,
    ) async {
      t.view.physicalSize = config.$1;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final key = GlobalKey();
      VisitBrief? result;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light.copyWith(
            textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Geist'),
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(config.$2)),
            child: RepaintBoundary(key: key, child: child!),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showVisitBrief(context);
                },
                child: const Text('Mở'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Mở'));
      await t.pumpAndSettle();
      expect(find.byType(LiquidGlassSurface), findsWidgets);
      expect(t.takeException(), isNull);
      if (config.$2 == 1) await capture(t, key, 'assistant-visit-brief');
      for (final label in ['Uống cà phê', '180 phút']) {
        final option = find.widgetWithText(WayFloFilterChip, label);
        await t.ensureVisible(option);
        await t.pumpAndSettle();
        await t.tap(option);
        await t.pumpAndSettle();
      }
      final submit = find.widgetWithText(WayFloButton, 'Lên lộ trình');
      await t.ensureVisible(submit);
      await t.pumpAndSettle();
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(result?.message, contains('180 phút'));
      expect(result?.message, contains('uống cà phê'));
      expect(result?.routeMode, 'FASTEST');
      expect(t.takeException(), isNull);
    });
    testWidgets(
      'assistant glass and QR sheet fit ${config.$1} scale ${config.$2}',
      (t) async {
        t.view.physicalSize = config.$1;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final key = GlobalKey();
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light.copyWith(
              textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Geist'),
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(config.$2)),
              child: RepaintBoundary(key: key, child: child!),
            ),
            home: VisitorAssistantPage(sender: (_) async => 'Đã nhận tin nhắn'),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final qr = find.byTooltip('Gửi ảnh mã QR');
        expect(
          find.ancestor(of: qr, matching: find.byType(LiquidGlassSurface)),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.qr_code_2_rounded), findsOneWidget);
        if (config.$2 == 1) await capture(t, key, 'assistant-glass');
        await t.tap(qr);
        await t.pumpAndSettle();
        expect(find.byType(AssistantQrSourceSheet), findsOneWidget);
        expect(t.takeException(), isNull);
        for (final label in [
          'Quét mã QR',
          'Chọn ảnh có sẵn',
          'Nhập mã dưới tem',
        ]) {
          await t.scrollUntilVisible(
            find.text(label),
            100,
            scrollable: find
                .descendant(
                  of: find.byType(AssistantQrSourceSheet),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await t.pumpAndSettle();
          expect(find.text(label), findsOneWidget);
        }
        if (config.$2 == 1) await capture(t, key, 'assistant-qr-sheet');
        final typed = find.text('Nhập mã dưới tem');
        await t.ensureVisible(typed);
        await t.pumpAndSettle();
        await t.tap(typed);
        await t.pumpAndSettle();
        expect(find.byType(AssistantQrSourceSheet), findsNothing);
        expect(
          find.widgetWithText(TextField, 'Gõ mã in dưới tem, ví dụ K7Q2-M9XP'),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
}
