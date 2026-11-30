import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/amenity_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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
  for (final scale in [1.0, 2.0]) {
    testWidgets('amenity sheet shows full content and routes at scale $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(393, 852);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var directions = 0;
      var closed = 0;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: RepaintBoundary(
              key: const ValueKey('preview'),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: Color(0xffe7f1fb)),
                  ),
                  Positioned.fill(
                    child: AmenitySheet(
                      kind: 'RESTROOM',
                      name: 'Nhà vệ sinh',
                      floorTitle: 'Tầng 2',
                      buildingName: 'WayFlo Mall',
                      note: 'Có bàn thay tã và lối vào dành cho xe lăn.',
                      onDirections: () => directions++,
                      onClose: () => closed++,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('WayFlo Mall · Tầng 2'), findsOneWidget);
      if (scale == 1) {
        final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('preview')),
        );
        await t.runAsync(() async {
          final shot = await boundary.toImage(pixelRatio: 1);
          final bytes = await shot.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'build/amenity-sheet-preview.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          shot.dispose();
        });
      }
      await t.ensureVisible(find.byKey(const ValueKey('amenity-directions')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('amenity-directions')));
      expect(directions, 1);
      await t.ensureVisible(find.byTooltip('Đóng'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Đóng'));
      expect(closed, 1);
      expect(t.takeException(), isNull);
    });
  }
}
