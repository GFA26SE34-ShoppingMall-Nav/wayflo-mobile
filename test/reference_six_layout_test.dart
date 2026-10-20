import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_search_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'building_poi_ui_test.dart' show FakePois;
import 'support/fake_search_source.dart';
import 'support/fake_recommendation_source.dart';
import 'support/fake_favorites_source.dart';

// Test fixtures only. Production screens continue to use the existing APIs.
const building = BuildingModel(
  id: 'test-building',
  name: 'Tòa nhà kiểm thử',
  address: 'Địa chỉ từ API',
  latitude: 10,
  longitude: 106,
  openingTime: '08:00:00',
  closingTime: '22:00:00',
  description: 'Không gian mua sắm, ẩm thực và giải trí trong tòa nhà.',
);
const poi = VisitorPoi(
  id: 'test-poi',
  name: 'Địa điểm kiểm thử',
  buildingId: 'test-building',
  buildingName: 'Tòa nhà kiểm thử',
  floorName: 'Tầng 1',
  spaceId: 'test-space',
  placed: true,
  description: 'Thông tin địa điểm từ tòa nhà.',
);

class FilterAwarePois extends FakePois {
  @override
  Future<BuildingPoiPage> list(
    String buildingId, {
    int page = 0,
    int size = 20,
    String keyword = '',
    String? floorId,
    String? categoryId,
    String? status,
  }) async {
    final result = await super.list(
      buildingId,
      page: page,
      keyword: keyword,
      floorId: floorId,
      categoryId: categoryId,
      status: status,
    );
    return keyword == 'không khớp'
        ? const BuildingPoiPage([], false, 0)
        : result;
  }
}

FakeRecommendationSource recommendations() => FakeRecommendationSource(
  const Recommendations(
    sections: [
      RecommendationSection(
        kind: RecommendationSectionKind.forYou,
        title: 'Dành cho bạn',
        items: [
          PoiRecommendation(
            id: 'test-poi',
            name: 'Địa điểm kiểm thử',
            subtitle: 'Tòa nhà kiểm thử · Tầng 1',
            openNow: true,
            reason: 'Hợp với sở thích của bạn',
          ),
        ],
      ),
    ],
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    final geist = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      geist.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await geist.load();
    for (final entry in {
      'Preview': 'C:/Windows/Fonts/arial.ttf',
      'MaterialIcons':
          'C:/SDK_Flutter_ ADR/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(entry.key)..addFont(
            Future.value(
              ByteData.sublistView(File(entry.value).readAsBytesSync()),
            ),
          ))
          .load();
    }
  });
  final screens = <String, Widget Function()>{
    'search-idle': () => BuildingSearchPage(
      initialBuildings: const [building],
      isLoading: false,
      hasLoadError: false,
      distanceForBuilding: (_) => null,
      categoryLoader: () async => [],
      searchSource: FakeSearchSource(
        recent: const [RecentSearch('Cà phê', 'ca phe')],
      ),
      recommendationSource: recommendations(),
    ),
    'search-results': () => PoiSearchPage(
      initialQuery: 'Cà phê',
      loader: (_, _) async => const VisitorPoiPage([poi, poi], true),
    ),
    'building-shops': () =>
        BuildingPoiListPage(building: building, source: FakePois()),
    'building-expanded': () => BuildingDetailsSheet(
      building: building,
      initiallyExpanded: true,
      onClose: () {},
      favorites: FakeFavoritesSource(),
      recommendationSource: recommendations(),
    ),
    'poi-detail': () => VisitorPoiDetailPage(
      poi: poi,
      detailLoader: (item) async => item,
      favorites: FakeFavoritesSource(),
      hours: '08:00 – 22:00',
      categoryName: 'Cà phê',
    ),
    'home-building-card': () => BuildingDetailsSheet(
      building: building,
      bottomInset: 72,
      onClose: () {},
      favorites: FakeFavoritesSource(),
      recommendationSource: recommendations(),
    ),
  };
  for (final screen in screens.entries) {
    for (final large in [false, true]) {
      testWidgets(
        '${screen.key} layout ${large ? '320px large text' : '390px'}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = large
              ? const Size(320, 740)
              : const Size(390, 844);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(fontFamily: 'Preview'),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
                child: child!,
              ),
              home: Scaffold(
                body: RepaintBoundary(
                  key: const ValueKey('capture'),
                  child: screen.value(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (!large && const bool.fromEnvironment('REFERENCE_PREVIEWS')) {
            await tester.runAsync(() async {
              final context = tester.element(
                find.byKey(const ValueKey('capture')),
              );
              for (final image in tester.widgetList<Image>(
                find.byType(Image),
              )) {
                if (image.image is AssetImage) {
                  await precacheImage(image.image, context);
                }
              }
            });
            await tester.pumpAndSettle();
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('capture')),
            );
            await tester.runAsync(() async {
              final frame = await boundary.toImage(pixelRatio: 2);
              final bytes = await frame.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File(
                'build/reference-six-preview/${screen.key}.png',
              );
              await file.parent.create(recursive: true);
              await file.writeAsBytes(bytes!.buffer.asUint8List());
              frame.dispose();
            });
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        },
      );
    }
  }

  testWidgets(
    'visitor search uses server filtering and clearing reloads page zero',
    (tester) async {
      final source = FilterAwarePois();
      await tester.pumpWidget(
        MaterialApp(
          home: BuildingPoiListPage(building: building, source: source),
        ),
      );
      await tester.pumpAndSettle();
      final calls = source.lists;
      await tester.enterText(find.byType(TextField), 'không khớp');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(source.lists, calls + 1);
      expect(source.lastKeyword, 'không khớp');
      expect(find.text('Chưa có địa điểm phù hợp'), findsOneWidget);
      await tester.tap(find.byTooltip('Xóa tìm kiếm'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('Cửa hàng A'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
