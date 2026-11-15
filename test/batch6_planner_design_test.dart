import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/route_setup_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/poi_picker_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/start_point_source.dart';
import 'package:wayflo_mobile/features/start_point/presentation/qr_scan_page.dart';
import 'package:wayflo_mobile/features/start_point/data/start_point_remote_data_source.dart';
import 'support/fake_map_source.dart';
import 'support/fake_route_source.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final config in [
    (const Size(393, 852), 1.0),
    (const Size(320, 640), 2.0),
    (const Size(740, 360), 1.0),
  ]) {
    for (final screen in ['setup', 'picker', 'scan']) {
      testWidgets('Batch6 $screen fits ${config.$1} at ${config.$2}', (
        t,
      ) async {
        t.view.physicalSize = config.$1;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final controller = RouteController(
          buildingId: 'b',
          destination: const RouteDestination(
            poiId: 'Haidilao',
            name: 'Haidilao',
            floorTitle: 'Tầng 2',
          ),
          dataSource: FakeRouteSource(),
        );
        addTearDown(controller.dispose);
        final source = FakeMapSource();
        final pois = [
          for (final floor in source.floors)
            ...await source.getSpaces('b', floor),
        ].where((s) => s.poiId != null).toList();
        final child = switch (screen) {
          'setup' => RouteSetupPage(
            controller: controller,
            sources: [
              QrStartSource(buildingId: 'b', dataSource: StartPointRemoteDataSource(Dio())),
              PoiStartSource(
                pois: pois,
                floors: source.floors,
                excludePoiId: 'Haidilao',
              ),
            ],
          ),
          'picker' => PoiPickerPage(
            pois: pois,
            floors: source.floors,
            excludePoiId: 'Haidilao',
          ),
          _ => QrScanPage(
            scannerBuilder: (_, onCode) =>
                const ColoredBox(color: Color(0xFF303844)),
          ),
        };
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(config.$2)),
              child: child!,
            ),
            home: RepaintBoundary(key: const ValueKey('preview'), child: child),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        if (screen == 'setup' && config.$1.width == 393) {
          for (final label in ['Quét mã QR tại tòa nhà', 'Chọn địa điểm trong tòa nhà', 'Nhanh nhất', 'Không bậc thang', 'Ít chuyển tầng']) {
            expect(find.text(label).hitTestable(), findsOneWidget);
          }
        }
        if (config.$1.width == 393) {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('preview')),
          );
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            await File(
              'build/batch6-$screen.png',
            ).writeAsBytes(data!.buffer.asUint8List());
            image.dispose();
          });
        }
        if (screen == 'scan') {
          await t.tap(find.byKey(const ValueKey('qr-manual-open')));
          await t.pumpAndSettle();
          expect(find.byKey(const ValueKey('qr-code-input')), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.tap(find.byTooltip('Đóng'));
          await t.pumpAndSettle();
          expect(find.byType(QrScanPage), findsOneWidget);
        }
      });
    }
  }
}
