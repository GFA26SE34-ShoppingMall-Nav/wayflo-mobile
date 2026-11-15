import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_photo_gallery.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
  });
  for (final count in [1, 2, 3, 5]) {
    testWidgets('album with $count photos opens correct photo and all photos', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final photos = List.generate(
        count,
        (_) => const BuildingPhoto('assets/images/onboarding_2.jpg'),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Geist'),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: RepaintBoundary(
                key: const ValueKey('album-preview'),
                child: BuildingPhotoGallery(photos: photos),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('+2 ảnh'), count == 5 ? findsOneWidget : findsNothing);
      if (count == 3 && const bool.fromEnvironment('ALBUM_PREVIEW')) {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('album-preview')),
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/building-details-preview/album.png');
          file.parent.createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      final selected = count > 2 ? 3 : count;
      await tester.tap(
        find.bySemanticsLabel(RegExp('Xem ảnh tòa nhà $selected')),
      );
      await tester.pumpAndSettle();
      expect(find.text('$selected / $count'), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng ảnh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem tất cả'));
      await tester.pumpAndSettle();
      expect(find.text('1 / $count'), findsOneWidget);
    });
  }
}
