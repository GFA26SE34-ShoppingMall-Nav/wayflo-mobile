import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'support/fake_search_source.dart';
import 'support/fake_recommendation_source.dart';

const categories = [
  PoiCategoryModel(categoryId: 'be-food-7', name: 'Ăn uống'),
  PoiCategoryModel(categoryId: 'be-coffee-9', name: 'Cà phê'),
  PoiCategoryModel(categoryId: 'be-fashion-4', name: 'Thời trang'),
  PoiCategoryModel(categoryId: 'be-electronics-2', name: 'Điện tử & Công nghệ'),
  PoiCategoryModel(categoryId: 'be-beauty-8', name: 'Làm đẹp & Mỹ phẩm'),
  PoiCategoryModel(categoryId: 'be-books-6', name: 'Nhà sách'),
];

class NoEvents implements VisitorEventSource {
  @override
  Future<List<VisitorEvent>> live(BuildingModel building) async => [];
}

Widget page({
  FakeSearchSource? source,
  Future<List<PoiCategoryModel>> Function()? loader,
  double scale = 1,
}) => MaterialApp(
  theme: ThemeData(platform: TargetPlatform.iOS),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: RepaintBoundary(
      key: const ValueKey('search-app-preview'),
      child: child!,
    ),
  ),
  home: RepaintBoundary(
    key: const ValueKey('search-redesign-preview'),
    child: BuildingSearchPage(
      initialBuildings: const [
        BuildingModel(
          id: 'b',
          name: 'Mall',
          address: '',
          latitude: null,
          longitude: null,
        ),
      ],
      isLoading: false,
      hasLoadError: false,
      distanceForBuilding: (_) => null,
      categoryLoader: loader ?? () async => categories,
      searchSource:
          source ??
          FakeSearchSource(
            recent: [
              const RecentSearch('Wayflo Demo Mall', 'wayflo demo mall'),
              const RecentSearch('Cà phê', 'ca phe'),
              const RecentSearch('Nhà sách', 'nha sach'),
            ],
          ),
      recommendationSource: FakeRecommendationSource(),
      eventSource: NoEvents(),
    ),
  ),
);
void main() {
  setUpAll(() async {
    if (!const bool.fromEnvironment('SEARCH_REDESIGN_PREVIEW')) return;
    await (FontLoader('Geist')..addFont(
          Future.value(
            ByteData.sublistView(
              File('assets/fonts/Geist-Regular.ttf').readAsBytesSync(),
            ),
          ),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets(
    'all categories filters by BE ID, marks selection, closes and clears',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      addTearDown(tester.view.reset);
      final requests = <RequestOptions>[];
      final interceptor = InterceptorsWrapper(
        onRequest: (r, h) {
          if (r.path == '/api/v1/pois') {
            requests.add(r);
            h.resolve(
              Response(
                requestOptions: r,
                data: {
                  'success': true,
                  'data': {'content': [], 'last': true},
                },
              ),
            );
          } else {
            h.next(r);
          }
        },
      );
      AppDependencies.dioClient.dio.interceptors.insert(0, interceptor);
      addTearDown(
        () => AppDependencies.dioClient.dio.interceptors.remove(interceptor),
      );
      await tester.pumpWidget(page(source: FakeSearchSource()));
      await tester.pumpAndSettle();
      expect(find.byType(SearchCategoryShortcut), findsNWidgets(4));
      expect(find.text('Điện tử & Công nghệ'), findsNothing);
      await tester.ensureVisible(find.text('Tất cả'));
      await tester.scrollUntilVisible(
        find.text('Tất cả'),
        180,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('place-search-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Tất cả'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchCategorySheet), findsOneWidget);
      await tester.tap(find.text('Điện tử & Công nghệ'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchCategorySheet), findsNothing);
      expect(requests.single.queryParameters['categoryId'], 'be-electronics-2');
      await tester.tap(find.byTooltip('Mở danh mục'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SearchCategoryShortcut>(
              find.descendant(
                of: find.byType(SearchCategorySheet),
                matching: find.widgetWithText(
                  SearchCategoryShortcut,
                  'Điện tử & Công nghệ',
                ),
              ),
            )
            .selected,
        isTrue,
      );
      final sheet = find.byType(BottomSheet);
      final handle = find.descendant(
        of: sheet,
        matching: find.byType(AppSheetHandle),
      );
      expect(handle.hitTestable(), findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.byTooltip('Đóng')),
        findsNothing,
      );
      await tester.timedDrag(
        handle,
        const Offset(0, 320),
        const Duration(milliseconds: 250),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SearchCategorySheet), findsNothing);
      expect(find.text('Điện tử & Công nghệ'), findsOneWidget);
      await tester.tap(find.byTooltip('Mở danh mục'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bỏ lọc'));
      await tester.pumpAndSettle();
      expect(find.text('Điện tử & Công nghệ'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('category sheet retries failures without fabricated categories', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      page(
        loader: () async {
          if (++attempts < 3) throw StateError('offline');
          return categories;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Tất cả').hitTestable(),
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('place-search-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Tất cả'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa tải được danh mục.'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Điện tử & Công nghệ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('search layout and sheet fit compact phone with text=$scale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(page(scale: scale));
      await tester.pumpAndSettle();
      expect(find.byType(SearchDiscoveryBackground), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      final border = field.decoration!.enabledBorder! as OutlineInputBorder;
      expect(border.borderRadius.topLeft.x, greaterThanOrEqualTo(48));
      expect(border.borderSide, BorderSide.none);
      expect(tester.takeException(), isNull);
      if (scale == 1) await capture(tester, 'search');
      if (scale == 2) return;
      await tester.ensureVisible(find.text('Tất cả'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tất cả'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SearchCategorySheet), findsNothing);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpWidget(const SizedBox());
    });
    testWidgets(
      'compact results and category rows fit with keyboard, scale=$scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final source = FakeSearchSource(
          respond: (call) async => searchResult(
            call.query,
            buildings: [
              buildingItem(
                'demo',
                'Wayflo Demo Mall',
                address: 'Nguyễn Xiển, Long Thạnh Mỹ, TP. Thủ Đức',
              ),
            ],
          ),
        );
        await tester.pumpWidget(page(source: source, scale: scale));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'way');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(find.byType(SearchCategoryShortcut), findsNothing);
        // At large text sizes the lazy result card may start below the viewport.
        await tester.scrollUntilVisible(
          find.byType(SearchBuildingResult),
          100,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('place-search-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(SearchBuildingResult), findsOneWidget);
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        if (scale == 1) await capture(tester, 'results');
        tester
            .widget<ListView>(find.byKey(const ValueKey('place-search-scroll')))
            .controller!
            .jumpTo(0);
        await tester.pumpAndSettle();
        expect(find.byType(SearchBuildingResult), findsOneWidget);
        expect(find.byTooltip('Mở bộ lọc'), findsNothing);
        expect(find.text('Bộ lọc'), findsNothing);
        expect(find.text('Tìm theo'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}

Future<void> capture(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('SEARCH_REDESIGN_PREVIEW')) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('search-app-preview')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/search-redesign-preview/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
