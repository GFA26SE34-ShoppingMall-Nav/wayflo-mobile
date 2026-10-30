import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/map_load_state.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  const loading = MapLoadState(
    title: 'Đang tìm đường đến tòa nhà',
    message: 'Đang lấy vị trí và tính tuyến đường…',
  );

  for (final size in [
    const Size(320, 640),
    const Size(393, 820),
    const Size(740, 360),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('loading fits $size text=$scale with reduced motion', (
        t,
      ) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: const Scaffold(
              body: RepaintBoundary(
                key: ValueKey('loading-preview'),
                child: loading,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(
          find.byKey(const ValueKey('map-route-fields-skeleton')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('map-route-skeleton')),
          findsOneWidget,
        );
        expect(t.binding.transientCallbackCount, 0);
        expect(t.takeException(), isNull);
        if (const bool.fromEnvironment('MAP_LOADING_PREVIEW') &&
            size.width == 393 &&
            scale == 1) {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('loading-preview')),
          );
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/map-loading-preview/loading.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      });
    }
  }

  testWidgets(
    'skeleton pulses, respects reduce motion and offstage ticker mode',
    (t) async {
      var reduce = false, visible = true;
      late StateSetter update;
      await t.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduce),
                child: TickerMode(
                  enabled: visible,
                  child: const Scaffold(body: loading),
                ),
              );
            },
          ),
        ),
      );
      final mapPaint = find.byKey(const ValueKey('map-loading-skeleton-map'));
      final first = t.widget<CustomPaint>(mapPaint).painter;
      await t.pump(const Duration(milliseconds: 900));
      expect(t.widget<CustomPaint>(mapPaint).painter, isNot(same(first)));
      expect(t.binding.transientCallbackCount, greaterThan(0));
      update(() => reduce = true);
      await t.pumpAndSettle();
      expect(t.binding.transientCallbackCount, 0);
      update(() {
        reduce = false;
        visible = false;
      });
      await t.pumpAndSettle();
      expect(t.binding.transientCallbackCount, 0);
      update(() => visible = true);
      await t.pump();
      expect(t.binding.transientCallbackCount, greaterThan(0));
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('loading stops in background and resumes on foreground', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: loading)));
    await t.pump(const Duration(milliseconds: 50));
    expect(t.binding.transientCallbackCount, greaterThan(0));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    expect(t.binding.transientCallbackCount, 0);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(t.binding.transientCallbackCount, greaterThan(0));
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });

  testWidgets('error replaces animation, keeps message and retry', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: loading)));
    await t.pump(const Duration(milliseconds: 200));
    var retries = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapLoadState(
            title: 'Chưa thể tạo lộ trình',
            message: 'Vui lòng bật GPS.',
            icon: Icons.route_outlined,
            onRetry: () => retries++,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('map-route-fields-skeleton')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('map-route-skeleton')), findsNothing);
    expect(find.text('Vui lòng bật GPS.'), findsOneWidget);
    await t.tap(find.text('Thử lại'));
    await t.pumpAndSettle();
    expect(retries, 1);
    expect(t.binding.transientCallbackCount, 0);
  });
}
