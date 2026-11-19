import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets('shared back is smaller than the shortcut with matching glass', (
    t,
  ) async {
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  AppBackButton(onPressed: () => calls++),
                  SearchCategoryShortcut(
                    label: 'Ăn uống',
                    icon: Icons.restaurant_outlined,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final icon = t.widget<Icon>(find.byIcon(Icons.arrow_back_ios_new_rounded));
    expect(icon.size, 20);
    expect(t.getSize(find.byType(IconButton)), const Size(48, 48));
    final glass = find.descendant(
      of: find.byType(AppBackButton),
      matching: find.byType(LiquidGlassSurface),
    );
    expect(t.getSize(glass), const Size(48, 48));
    expect(
      t.getSize(_circularSurface(SearchCategoryShortcut)),
      const Size(56, 56),
    );
    expect(t.widget<LiquidGlassSurface>(glass).blurSigma, 22);
    final target = t.getRect(find.byType(IconButton));
    await t.tapAt(Offset(target.left + 2, target.center.dy));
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
  });
  testWidgets('default back pops the current route', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(appBar: WayFloAppBar()),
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
    final face = find.descendant(
      of: find.byType(AppBackButton),
      matching: find.byType(LiquidGlassSurface),
    );
    expect(t.getSize(face), const Size(48, 48));
    expect(t.getTopLeft(face).dx, WayFloTokens.pageInset);
    await t.tap(find.byTooltip('Quay lại'));
    await t.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(find.byType(AppBackButton), findsNothing);
  });
}

Finder _circularSurface(Type control) => find.descendant(
  of: find.byType(control),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
        (widget.decoration as BoxDecoration).color == WayFloTokens.glassTint,
  ),
);
