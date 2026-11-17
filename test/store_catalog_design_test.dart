import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/store_catalog_backdrop.dart';
import 'building_poi_ui_test.dart' show FakePois;
import 'support/fake_recommendation_source.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';

class _CatalogSource extends FakePois {
  @override
  Future<List<PoiOption>> floors(String id) async => const [
    PoiOption('g', 'Ground Floor'),
    PoiOption('1', 'First Floor'),
    PoiOption('2', 'Second Floor'),
    PoiOption('3', 'Third Floor'),
  ];
  @override
  Future<List<PoiOption>> categories() async => const [
    PoiOption('coffee', 'Cà phê'),
    PoiOption('fashion', 'Thời trang'),
  ];
  @override
  Future<BuildingPoiPage> list(
    String buildingId, {
    int page = 0,
    int size = 20,
    String keyword = '',
    String? floorId,
    String? categoryId,
  }) async => const BuildingPoiPage(
    [
      BuildingPoi(
        id: '1',
        name: 'Trung Nguyên Legend',
        floorId: '2',
        categoryId: 'coffee',
      ),
      BuildingPoi(
        id: '2',
        name: 'Sổ Ta Bút',
        floorId: 'g',
        categoryId: 'coffee',
      ),
      BuildingPoi(
        id: '3',
        name: '% Arabica',
        floorId: '3',
        categoryId: 'coffee',
      ),
      BuildingPoi(id: '4', name: 'Adidas', floorId: '1', categoryId: 'fashion'),
      BuildingPoi(id: '5', name: 'UNIQLO', floorId: '1', categoryId: 'fashion'),
      BuildingPoi(id: '6', name: 'Zara', floorId: '2', categoryId: 'fashion'),
    ],
    false,
    6,
  );
}

class _LongCategorySource extends _CatalogSource {
  @override
  Future<List<PoiOption>> categories() async => [
    for (var index = 1; index <= 12; index++)
      PoiOption('category-$index', 'Danh mục $index'),
  ];
}

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'embedded directory keeps controls and POI reachable at scale $scale',
      (t) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        String? selected;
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
              body: Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  height: 320,
                  child: BuildingPoiListPage(
                    embedded: true,
                    building: const BuildingModel(
                      id: 'b',
                      name: 'Mall',
                      address: '',
                      latitude: 0,
                      longitude: 0,
                    ),
                    source: _CatalogSource(),
                    recommendationSource: FakeRecommendationSource(),
                    onSelectOnMap: (poi, _) async {
                      selected = poi;
                      return true;
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('Địa điểm'), findsOneWidget);
        expect(find.text('6 địa điểm'), findsOneWidget);
        if (scale == 1) {
          final header = find.text('Địa điểm');
          final headerTop = t.getTopLeft(header);
          final scrollable = find.byType(Scrollable).first;
          await t.dragFrom(
            t.getBottomLeft(scrollable) + const Offset(100, -20),
            const Offset(0, -60),
          );
          await t.pumpAndSettle();
          expect(
            t.state<ScrollableState>(scrollable).position.pixels,
            greaterThan(0),
          );
          expect(t.getTopLeft(header).dy, lessThan(headerTop.dy));
          t.state<ScrollableState>(scrollable).position.jumpTo(0);
          await t.pumpAndSettle();
        } else {
          await t.scrollUntilVisible(
            find.byTooltip('Lọc theo tầng'),
            100,
            scrollable: find.byType(Scrollable).first,
          );
          await t.pumpAndSettle();
        }
        expect(find.byTooltip('Lọc theo tầng').hitTestable(), findsOneWidget);
        await t.tap(find.byTooltip('Lọc theo tầng'));
        await t.pumpAndSettle();
        expect(find.text('Tầng G'), findsWidgets);
        await t.tapAt(const Offset(8, 8));
        await t.pumpAndSettle();
        if (scale != 1) {
          await t.scrollUntilVisible(
            find.text('Sổ Ta Bút'),
            180,
            scrollable: find.byType(Scrollable).first,
          );
        }
        if (scale == 1 &&
            find.text('Sổ Ta Bút').hitTestable().evaluate().isEmpty) {
          final scrollable = find.byType(Scrollable).first;
          await t.timedDragFrom(
            t.getBottomLeft(scrollable) + const Offset(100, -12),
            const Offset(0, -48),
            const Duration(milliseconds: 400),
          );
          await t.pumpAndSettle();
        }
        expect(find.text('Sổ Ta Bút').hitTestable(), findsOneWidget);
        await t.tap(find.text('Sổ Ta Bút'));
        await t.pumpAndSettle();
        expect(selected, '2');
        expect(t.takeException(), isNull);
      },
    );
  }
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

  test('floor labels are localized without guessing custom names or IDs', () {
    expect(catalogFloorLabel('Second Floor'), 'Tầng 2');
    expect(catalogFloorLabel('Ground Floor'), 'Tầng G');
    expect(catalogFloorLabel('Lầu lửng A'), 'Lầu lửng A');
  });

  testWidgets('long category menu scrolls within six visible rows', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: BuildingPoiListPage(
          building: const BuildingModel(
            id: 'preview',
            name: 'Mall',
            address: '',
            latitude: 0,
            longitude: 0,
          ),
          source: _LongCategorySource(),
          recommendationSource: FakeRecommendationSource(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Lọc theo danh mục'));
    await t.pumpAndSettle();
    final last = find.byWidgetPredicate(
      (widget) =>
          widget is CheckedPopupMenuItem<String> &&
          widget.value == 'category-12',
    );
    final menuScroll = find
        .ancestor(of: last, matching: find.byType(Scrollable))
        .first;
    expect(t.getSize(menuScroll).height, lessThanOrEqualTo(304));
    expect(last.hitTestable(), findsNothing);
    await t.scrollUntilVisible(last, 160, scrollable: menuScroll);
    await t.pumpAndSettle();
    await Scrollable.ensureVisible(t.element(last), alignment: .5);
    await t.pumpAndSettle();
    expect(last.hitTestable(), findsOneWidget);
    await t.tap(last);
    await t.pumpAndSettle();
    expect(find.text('Danh mục: Danh mục 12'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('popular empty state supports floor selection and reset', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(393, 850);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RepaintBoundary(
          key: const ValueKey('empty-catalog-preview'),
          child: BuildingPoiListPage(
            building: const BuildingModel(
              id: 'preview',
              name: 'Wayflo Demo Mall',
              address: '',
              latitude: 0,
              longitude: 0,
            ),
            source: _CatalogSource(),
            recommendationSource: FakeRecommendationSource(),
            initialTab: 2,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Lọc theo tầng'));
    await t.pumpAndSettle();
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is CheckedPopupMenuItem<String> && w.value == 'g',
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Tầng: G'), findsOneWidget);
    expect(
      find.text('Chưa tìm thấy gợi ý phù hợp').hitTestable(),
      findsOneWidget,
    );
    if (const bool.fromEnvironment('STORE_CATALOG_PREVIEW')) {
      final boundary = t.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('empty-catalog-preview')),
      );
      await t.runAsync(() async {
        final frame = await boundary.toImage(pixelRatio: 2);
        final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'build/store-catalog-empty-preview.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        frame.dispose();
      });
    }
    await t.tap(find.text('Xóa bộ lọc'));
    await t.pumpAndSettle();
    expect(find.text('Tầng: Tất cả'), findsOneWidget);
    expect(find.text('Xóa bộ lọc'), findsNothing);
    expect(t.takeException(), isNull);
  });

  for (final large in [false, true]) {
    testWidgets('approved compact directory fits large=$large', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = large ? const Size(320, 640) : const Size(393, 850);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
            child: child!,
          ),
          home: RepaintBoundary(
            key: const ValueKey('catalog-preview'),
            child: BuildingPoiListPage(
              source: _CatalogSource(),
              building: const BuildingModel(
                id: 'preview',
                name: 'Wayflo Demo Mall',
                address: '',
                latitude: 0,
                longitude: 0,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(StoreCatalogBackdrop), findsOneWidget);
      expect(find.text('Chưa có ảnh'), findsNothing);
      expect(find.byTooltip('Lọc theo tầng'), findsOneWidget);
      expect(
        t.getSize(find.byTooltip('Lọc theo danh mục')).height,
        greaterThanOrEqualTo(44),
      );
      await t.scrollUntilVisible(
        find.text('Trung Nguyên Legend'),
        140,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('catalog-view:0')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Cà phê · Tầng 2'), findsOneWidget);
      expect(
        t
            .widgetList<FlowPoiRow>(find.byType(FlowPoiRow))
            .every((r) => r.catalog),
        isTrue,
      );
      expect(t.takeException(), isNull);
      if (!large && const bool.fromEnvironment('STORE_CATALOG_PREVIEW')) {
        await t.runAsync(() async {
          final context = t.element(
            find.byKey(const ValueKey('catalog-preview')),
          );
          for (final image in t.widgetList<Image>(find.byType(Image))) {
            await precacheImage(image.image, context);
          }
        });
        await t.pumpAndSettle();
        await t.runAsync(() async {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('catalog-preview')),
          );
          final frame = await boundary.toImage(pixelRatio: 2);
          final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
          final output = File('build/store-catalog-preview.png');
          await output.writeAsBytes(bytes!.buffer.asUint8List());
          frame.dispose();
        });
      }
    });
  }
}
