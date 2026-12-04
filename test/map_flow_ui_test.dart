import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';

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
  for (final size in [
    const Size(320, 640),
    const Size(393, 820),
    const Size(740, 360),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'outdoor panel remains readable and stop accessible $size text=$scale',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          var stops = 0;
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(fontFamily: 'Geist'),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Builder(
                builder: (context) => RepaintBoundary(
                  key: const ValueKey('flow-preview'),
                  child: Scaffold(
                    appBar: MapFlowAppBar(
                      title: 'Chỉ đường ngoài trời',
                      subtitle: 'Wayflo Demo Mall',
                      height: MapFlowAppBar.heightFor(context),
                      onBack: () {},
                    ),
                    body: LayoutBuilder(
                      builder: (context, box) => Stack(
                        children: [
                          const Positioned.fill(
                            child: ColoredBox(color: Color(0xFFD7E9E5)),
                          ),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: SizedBox(
                              height: outdoorRoutePanelHeight(
                                context,
                                box.maxHeight,
                              ),
                              child: OutdoorRoutePanel(
                                destination: 'Wayflo Demo Mall',
                                duration: '4 giờ 13 phút',
                                distance: '166,63 km',
                                arrival: 'Đến lúc 02:42',
                                onStop: () => stops++,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Dừng').hitTestable(), findsOneWidget);
          expect(find.byTooltip('Dừng chỉ đường'), findsOneWidget);
          expect(find.text('Đến lúc 02:42'), findsOneWidget);
          expect(find.byType(OutlinedButton), findsNothing);
          await tester.tap(find.text('Dừng'));
          await tester.pumpAndSettle();
          expect(stops, 1);
          if (const bool.fromEnvironment('MAP_FLOW_PREVIEW') &&
              size.width == 393 &&
              scale == 1) {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('flow-preview')),
            );
            await tester.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 2);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final output = File('build/map-flow-preview/outdoor.png');
              output.parent.createSync(recursive: true);
              output.writeAsBytesSync(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
        },
      );
    }
  }
  for (final size in [
    const Size(320, 640),
    const Size(393, 852),
    const Size(740, 360),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('route preview start stays reachable $size text=$scale', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var starts = 0;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: outdoorRoutePanelHeight(context, size.height - 100),
                    child: OutdoorRoutePanel(
                      destination: 'Wayflo Demo Mall',
                      distance: '7.00 km',
                      duration: '24 phút',
                      onStop: () {},
                      onStart: () => starts++,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Bắt đầu').hitTestable(), findsOneWidget);
        expect(find.text('Wayflo Demo Mall'), findsOneWidget);
        expect(find.byIcon(Icons.directions_car), findsNothing);
        await tester.tap(find.text('Bắt đầu'));
        expect(starts, 1);
      });
    }
  }
  testWidgets(
    'stop confirmation uses one red action and keeps cancellation safe',
    (tester) async {
      bool? stopped;
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final previewKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) =>
              RepaintBoundary(key: previewKey, child: child!),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async =>
                    stopped = await confirmStopDirections(context),
                child: const Text('stop'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('stop'));
      await tester.pumpAndSettle();
      final stop = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Dừng chỉ đường'),
      );
      expect(find.byType(FilledButton), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Tiếp tục đi'),
        findsOneWidget,
      );
      expect(stop.style!.backgroundColor!.resolve({}), WayFloTokens.dangerText);
      final background = stop.style!.backgroundBuilder!(
        tester.element(find.text('Dừng chỉ đường')),
        {},
        const Text('label'),
      );
      expect(background, isA<Text>());
      expect(
        tester
            .getSize(find.widgetWithText(FilledButton, 'Dừng chỉ đường'))
            .width,
        greaterThan(200),
      );
      final boundary =
          previewKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'build/stop-dialog-fixed.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await tester.tap(find.text('Tiếp tục đi'));
      await tester.pumpAndSettle();
      expect(stopped, false);
      await tester.tap(find.text('stop'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dừng chỉ đường'));
      await tester.pumpAndSettle();
      expect(stopped, true);
    },
  );
}
