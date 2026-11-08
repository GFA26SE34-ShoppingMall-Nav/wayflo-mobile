import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets(
    'shared glass back has consistent dimensions and preserves callback and disabled state',
    (t) async {
      t.view.physicalSize = const Size(240, 160);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var calls = 0;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RepaintBoundary(
              key: const ValueKey('back-preview'),
              child: ColoredBox(
                color: WayFloTokens.selectedFill,
                child: Center(child: AppBackButton(onPressed: () => calls++)),
              ),
            ),
          ),
        ),
      );
      final icon = t.widget<Icon>(
        find.byIcon(Icons.arrow_back_ios_new_rounded),
      );
      expect(icon.size, 20);
      expect(t.getSize(find.byType(IconButton)), const Size(48, 48));
      expect(find.byType(LiquidGlassSurface), findsOneWidget);
      await t.tap(find.byTooltip('Quay lại'));
      expect(calls, 1);
      final boundary = t.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('back-preview')),
      );
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final capture = await boundary.toImage(pixelRatio: 2);
        final bytes = await capture.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'build/back-button-preview.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        capture.dispose();
      });
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppBackButton(enabled: false, onPressed: () => calls++),
          ),
        ),
      );
      expect(t.widget<IconButton>(find.byType(IconButton)).onPressed, isNull);
      expect(calls, 1);
    },
  );
  testWidgets('default back pops the current route', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: AppBackButton()),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Quay lại'));
    await t.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(find.byType(AppBackButton), findsNothing);
  });
}
