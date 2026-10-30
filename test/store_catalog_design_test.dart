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
    String? status,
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

  test('floor labels are localized without guessing custom names or IDs', () {
    expect(catalogFloorLabel('Second Floor'), 'Tầng 2');
    expect(catalogFloorLabel('Ground Floor'), 'Tầng G');
    expect(catalogFloorLabel('Lầu lửng A'), 'Lầu lửng A');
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
      expect(find.widgetWithText(ChoiceChip, 'Tất cả'), findsOneWidget);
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
