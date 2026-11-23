import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/route_setup_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/start_point_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/start_point/data/start_point_remote_data_source.dart';
import 'support/fake_route_source.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Roboto',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final config in [
    (const Size(393, 852), 1.0),
    (const Size(320, 640), 2.0),
  ]) {
    testWidgets('route setup layout and mode selection $config', (t) async {
      t.view.physicalSize = config.$1;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = RouteController(
        buildingId: 'b',
        destination: const RouteDestination(
          poiId: 'p',
          name: 'Pizza 4P’s',
          floorTitle: 'Tầng 3',
        ),
        dataSource: FakeRouteSource(),
      );
      addTearDown(c.dispose);
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(config.$2)),
            child: child!,
          ),
          home: RepaintBoundary(
            key: const ValueKey('setup-preview'),
            child: RouteSetupPage(
              controller: c,
              sources: [
                const PoiStartSource(pois: [], floors: []),
                QrStartSource(
                  buildingId: 'b',
                  dataSource: StartPointRemoteDataSource(Dio()),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Quét QR'), findsNothing);
      expect(find.byTooltip('Quét QR điểm xuất phát'), findsOneWidget);
      expect(find.byIcon(Icons.info_outline_rounded), findsNothing);
      expect(
        t.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      if (config.$2 == 1) {
        final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('setup-preview')),
        );
        await t.runAsync(() async {
          final capture = await boundary.toImage(pixelRatio: 2);
          final bytes = await capture.toByteData(
            format: ui.ImageByteFormat.png,
          );
          await File(
            'build/route-setup-preview.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          capture.dispose();
        });
      }
      await t.scrollUntilVisible(find.text('Chỉ dùng thang máy'), 100);
      await Scrollable.ensureVisible(
        t.element(find.text('Chỉ dùng thang máy')),
        alignment: 0.5,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Chỉ dùng thang máy'));
      await t.pumpAndSettle();
      expect(c.mode, RouteMode.accessible);
      c.setStart(const StartPoint(endpoint: PoiEndpoint('z'), title: 'Zara'));
      await t.pumpAndSettle();
      expect(
        t.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      await t.scrollUntilVisible(find.byTooltip('Đổi chiều lộ trình'), -150);
      await Scrollable.ensureVisible(
        t.element(find.byTooltip('Đổi chiều lộ trình')),
        alignment: 0.5,
      );
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Đổi chiều lộ trình'));
      await t.pumpAndSettle();
      expect(c.destination.name, 'Zara');
      expect(t.takeException(), isNull);
    });
  }
}
