import 'support/indoor_directory_action.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'building_3d_page_test.dart' show building;
import 'support/fake_map_source.dart';
import 'support/fake_search_source.dart';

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
    (const Size(320, 740), 2.0),
    (const Size(740, 360), 1.0),
  ]) {
    testWidgets('compact indoor explorer fits ${config.$1} at ${config.$2}', (
      t,
    ) async {
      t.view.physicalSize = config.$1;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      late Building3DController controller;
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
            key: const ValueKey('indoor-preview'),
            child: Building3DPage(
              building: building,
              dataSource: FakeMapSource(),
              searchSource: FakeSearchSource(),
              mapBuilder: (_, c, _) {
                controller = c;
                // Placeholder only: this test checks Flutter chrome, not WebGL.
                return const ColoredBox(color: Color(0xFFEDF4FC));
              },
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text(building.address), findsNothing);
      expect(find.text('Định vị 3D'), findsNothing);
      expect(find.byTooltip('Vừa màn hình'), findsOneWidget);
      expect(t.takeException(), isNull);
      if (config.$2 == 1 && config.$1.width == 393) {
        await t.tap(find.byKey(const ValueKey('map-display-control')));
        await t.pumpAndSettle();
        await t.tap(find.text('1'));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Đóng'));
        await t.pumpAndSettle();
        await openIndoorDirectory(t);
        expect(find.text('Địa điểm tầng 1'), findsOneWidget);
        final panel = find.byKey(const ValueKey('building-3d-explore-sheet'));
        final height = t.getSize(panel).height;
        await t.tap(find.byKey(const ValueKey('indoor-explore-all')));
        await t.pumpAndSettle();
        expect(t.getSize(panel).height, greaterThan(height));
        await t.tap(find.byKey(const ValueKey('indoor-explore-all')));
        await t.pumpAndSettle();
        expect(t.getSize(panel).height, height);
        final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('indoor-preview')),
        );
        await t.runAsync(() async {
          final screenshot = await boundary.toImage(pixelRatio: 2);
          final bytes = await screenshot.toByteData(
            format: ui.ImageByteFormat.png,
          );
          final file = File('build/indoor-explore-redesign.png');
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          screenshot.dispose();
        });
        final fit = controller.fitCount;
        await t.tap(find.byTooltip('Vừa màn hình'));
        await t.pumpAndSettle();
        expect(controller.selectedFloorId, 'f1');
        expect(controller.fitCount, greaterThan(fit));
        await t.tap(find.byKey(const ValueKey('map-display-control')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('display-sheet-2d')));
        await t.pumpAndSettle();
        expect(controller.view2D, true);
        await t.tap(find.byKey(const ValueKey('display-sheet-3d')));
        await t.pumpAndSettle();
        expect(controller.view2D, false);
        expect(controller.selectedFloorId, isNull);
        await t.tap(find.byTooltip('Đóng'));
        await t.pumpAndSettle();
        expect(find.text('Địa điểm'), findsOneWidget);
        expect(find.text('3 địa điểm'), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('map-display-control')));
        await t.pumpAndSettle();
        await t.tap(find.text('2'));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Đóng'));
        await t.pumpAndSettle();
        expect(controller.selectedFloorId, 'f2');
        expect(find.text('Địa điểm tầng 2'), findsOneWidget);
        expect(find.text('1 địa điểm'), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    });
  }
}
