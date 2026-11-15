import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:wayflo_mobile/core/network/wayflo_image_cache.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_photo_gallery.dart';

const photos = [
  BuildingPhoto('assets/backgrounds/entry/atrium-light-landscape.png'),
  BuildingPhoto('assets/images/sky_glass/facade.png'),
  BuildingPhoto('assets/images/sky_glass/coffee.png'),
];

class _UnavailableImageCache extends Fake implements BaseCacheManager {
  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) => Stream<FileResponse>.error(StateError('Image unavailable in fixture'));
}

Future<void> openViewer(
  WidgetTester t, {
  int index = 0,
  double scale = 1,
  List<BuildingPhoto> items = photos,
}) async {
  await t.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => openBuildingPhotos(
              context,
              items,
              initialIndex: index,
              title: 'WayFlo Mall',
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
}

Future<void> capture(WidgetTester t, String name) async {
  if (!const bool.fromEnvironment('BUILDING_PHOTO_PREVIEW')) return;
  final boundary = t.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  await t.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await t.pumpAndSettle();
  await t.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/building-photo-preview/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Roboto',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets('thumbnail, swipe and fullscreen keep the selected photo', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await openViewer(t);
    expect(find.text('1 / 3'), findsOneWidget);
    await capture(t, 'viewer');
    await t.tap(find.byKey(const ValueKey('building-photo-thumbnail-2')));
    await t.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    await t.drag(find.byType(PageView), const Offset(330, 0));
    await t.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('building-photo-expand-1')));
    await t.pumpAndSettle();
    expect(find.byTooltip('Thoát toàn màn hình'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('building-photo-thumbnail-1')),
      findsNothing,
    );
    expect(find.byType(ImageFiltered), findsOneWidget);
    await capture(t, 'fullscreen');
    final viewer = find.byType(InteractiveViewer);
    await t.tap(viewer);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(viewer);
    await t.pumpAndSettle();
    expect(
      t
          .widget<InteractiveViewer>(viewer)
          .transformationController!
          .value
          .getMaxScaleOnAxis(),
      greaterThan(1),
    );
    expect(
      t.widget<PageView>(find.byType(PageView)).physics,
      isA<NeverScrollableScrollPhysics>(),
    );
    await t.tap(viewer);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(viewer);
    await t.pumpAndSettle();
    expect(
      t
          .widget<InteractiveViewer>(viewer)
          .transformationController!
          .value
          .getMaxScaleOnAxis(),
      1,
    );
    await t.tap(viewer);
    await t.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byTooltip('Thoát toàn màn hình'), findsNothing);
    await t.tap(viewer);
    await t.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byTooltip('Thoát toàn màn hình'), findsOneWidget);
    await t.drag(find.byType(PageView), const Offset(-330, 0));
    await t.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.byTooltip('Xem toàn màn hình'), findsWidgets);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('single photo fits $size with large text', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await openViewer(t, scale: 2, items: [photos.first]);
      expect(find.text('1 / 1'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('building-photo-expand-0')).hitTestable(),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('failed photo remains navigable and empty list stays closed', (
    t,
  ) async {
    WayFloImageCache.testManager = _UnavailableImageCache();
    addTearDown(() => WayFloImageCache.testManager = null);
    await openViewer(t, items: const []);
    expect(find.byType(PageView), findsNothing);
    await openViewer(
      t,
      items: const [BuildingPhoto('https://example.com/missing.png')],
    );
    expect(find.text('Không tải được ảnh'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
