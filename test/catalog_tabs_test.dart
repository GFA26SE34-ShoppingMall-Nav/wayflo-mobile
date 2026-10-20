import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:io';
import 'dart:async';
import 'package:wayflo_mobile/features/building/presentation/widgets/catalog_list_skeleton.dart';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'support/fake_favorites_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/catalog_recommendations.dart';
import 'building_poi_ui_test.dart' show FakePois;
import 'support/fake_recommendation_source.dart';

const _building = BuildingModel(
  id: 'b',
  name: 'Wayflo Demo Mall',
  address: '',
  latitude: 0,
  longitude: 0,
);
const _data = Recommendations(
  recommendationId: 'rank',
  personalized: true,
  sections: [
    RecommendationSection(
      kind: RecommendationSectionKind.forYou,
      title: 'Dành cho bạn',
      items: [
        PoiRecommendation(
          id: 'a',
          name: 'Quán cho bạn',
          buildingId: 'b',
          floorId: 'f',
          categoryId: 'c',
        ),
        PoiRecommendation(
          id: 'foreign',
          name: 'Quán tòa nhà khác',
          buildingId: 'other',
        ),
      ],
    ),
    RecommendationSection(
      kind: RecommendationSectionKind.popular,
      title: 'Nhiều người ghé',
      items: [
        PoiRecommendation(
          id: 'popular',
          name: 'Quán phổ biến',
          buildingId: 'b',
          floorId: 'f',
          categoryId: 'c',
        ),
      ],
    ),
  ],
);

class _DelayedRecommendations extends FakeRecommendationSource {
  _DelayedRecommendations() : super(_data);
  Completer<void>? gate = Completer<void>();
  @override
  Future<Recommendations> fetch(
    RecommendationSurface surface, {
    String? buildingId,
    String? floorId,
    String? poiId,
    int? limit,
  }) async {
    final result = await super.fetch(
      surface,
      buildingId: buildingId,
      floorId: floorId,
      poiId: poiId,
      limit: limit,
    );
    await gate?.future;
    return result;
  }
}

void main() {
  testWidgets(
    'real loading pulses; returning to cached tabs makes no new request',
    (t) async {
      final recs = _DelayedRecommendations();
      await t.pumpWidget(
        MaterialApp(
          home: BuildingPoiListPage(
            building: _building,
            source: FakePois(),
            recommendationSource: recs,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('catalog-tab-1')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(CatalogListSkeleton), findsOneWidget);
      expect(recs.fetches.length, 1);
      final fade = find.descendant(
        of: find.byType(CatalogListSkeleton),
        matching: find.byType(FadeTransition),
      );
      final opacity = t.widget<FadeTransition>(fade).opacity.value;
      await t.pump(const Duration(milliseconds: 200));
      expect(t.widget<FadeTransition>(fade).opacity.value, isNot(opacity));
      await t.tap(find.byKey(const ValueKey('catalog-tab-2')));
      await t.pump();
      expect(recs.fetches.length, 1);
      recs.gate!.complete();
      await t.pumpAndSettle();
      expect(find.text('Quán phổ biến'), findsOneWidget);
      expect(find.byType(CatalogListSkeleton), findsNothing);
      for (final tab in [1, 0, 2, 1]) {
        await t.tap(find.byKey(ValueKey('catalog-tab-$tab')));
        await t.pumpAndSettle();
        expect(find.byType(CatalogListSkeleton), findsNothing);
      }
      expect(recs.fetches.length, 1);
      recs.gate = Completer<void>();
      final refresh = t
          .state<RefreshIndicatorState>(find.byType(RefreshIndicator))
          .show();
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 200));
      expect(recs.fetches.length, 2);
      expect(find.byType(CatalogListSkeleton), findsOneWidget);
      recs.gate!.complete();
      await t.pumpAndSettle();
      await refresh;
      expect(find.text('Quán cho bạn'), findsOneWidget);
      expect(find.byType(CatalogListSkeleton), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('reduced motion keeps skeleton static', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: CatalogListSkeleton()),
        ),
      ),
    );
    await t.pumpAndSettle();
    final fade = find.descendant(
      of: find.byType(CatalogListSkeleton),
      matching: find.byType(FadeTransition),
    );
    expect(t.widget<FadeTransition>(fade).opacity.value, 1);
    await t.pump(const Duration(seconds: 2));
    expect(t.widget<FadeTransition>(fade).opacity.value, 1);
    expect(t.binding.hasScheduledFrame, isFalse);
    expect(t.takeException(), isNull);
  });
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
  for (final large in [false, true]) {
    testWidgets('recommendation catalog remains readable large=$large', (
      t,
    ) async {
      t.view.physicalSize = large ? const Size(320, 640) : const Size(393, 850);
      t.view.devicePixelRatio = 1;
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
            key: const ValueKey('catalog-tabs-preview'),
            child: BuildingPoiListPage(
              building: _building,
              source: FakePois(),
              initialTab: 1,
              recommendationSource: FakeRecommendationSource(
                const Recommendations(
                  personalized: true,
                  sections: [
                    RecommendationSection(
                      kind: RecommendationSectionKind.forYou,
                      title: 'Dành cho bạn',
                      items: [
                        PoiRecommendation(
                          id: '1',
                          name: 'Book Street',
                          floorName: 'First Floor',
                        ),
                        PoiRecommendation(
                          id: '2',
                          name: 'CGV Cinemas',
                          floorName: 'Third Floor',
                        ),
                        PoiRecommendation(
                          id: '3',
                          name: 'Cộng Cà Phê',
                          floorName: 'First Floor',
                        ),
                        PoiRecommendation(
                          id: '4',
                          name: 'Highlands Coffee',
                          floorName: 'Third Floor',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      if (!large && const bool.fromEnvironment('CATALOG_TABS_PREVIEW')) {
        await t.runAsync(() async {
          for (final image in t.widgetList<Image>(find.byType(Image))) {
            await precacheImage(
              image.image,
              t.element(find.byKey(const ValueKey('catalog-tabs-preview'))),
            );
          }
        });
        await t.pumpAndSettle();
        await t.runAsync(() async {
          final frame = await t
              .renderObject<RenderRepaintBoundary>(
                find.byKey(const ValueKey('catalog-tabs-preview')),
              )
              .toImage(pixelRatio: 2);
          final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'build/catalog-tabs-preview.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          frame.dispose();
        });
      }
      await t.scrollUntilVisible(
        find.text('Highlands Coffee'),
        150,
        scrollable: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      );
      expect(find.text('Highlands Coffee'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('building detail no longer embeds long recommendation lists', (
    t,
  ) async {
    final source = FakeRecommendationSource(_data);
    await t.pumpWidget(
      MaterialApp(
        home: BuildingDetailsPage(
          building: _building,
          favorites: FakeFavoritesSource(),
          recommendationSource: source,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(source.fetches, isEmpty);
    expect(find.text('Quán cho bạn'), findsNothing);
    expect(find.text('Quán phổ biến'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'recommended POI opens actual detail and keeps click attribution',
    (t) async {
      final recs = FakeRecommendationSource(_data);
      final pois = FakePois()
        ..current = const BuildingPoi(
          id: 'a',
          name: 'Quán cho bạn',
          floorId: 'f',
        );
      await t.pumpWidget(
        MaterialApp(
          home: BuildingPoiListPage(
            building: _building,
            source: pois,
            recommendationSource: recs,
            initialTab: 1,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Quán cho bạn'));
      await t.pumpAndSettle();
      expect(find.byType(VisitorPoiDetailPage), findsOneWidget);
      expect(pois.details, 1);
      expect(recs.clicks, [('rank', 'a')]);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Gợi ý theo sở thích'), findsOneWidget);
      expect(recs.fetches.length, 1);
    },
  );
  testWidgets(
    'local tabs isolate real recommendation sections and filter results',
    (t) async {
      final recs = FakeRecommendationSource(_data);
      await t.pumpWidget(
        MaterialApp(
          home: BuildingPoiListPage(
            building: _building,
            source: FakePois(),
            recommendationSource: recs,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(recs.fetches, isEmpty);
      await t.tap(find.byKey(const ValueKey('catalog-tab-1')));
      await t.pumpAndSettle();
      expect(find.text('Quán cho bạn'), findsOneWidget);
      expect(find.text('Quán phổ biến'), findsNothing);
      expect(find.text('Quán tòa nhà khác'), findsNothing);
      expect(recs.fetches.single.surface, RecommendationSurface.building);
      expect(recs.fetches.single.buildingId, 'b');
      await t.enterText(find.byType(TextField), 'không khớp');
      await t.pumpAndSettle();
      expect(find.text('Quán cho bạn'), findsNothing);
      expect(find.textContaining('Chưa có gợi ý phù hợp'), findsOneWidget);
      await t.enterText(find.byType(TextField), '');
      await t.tap(find.byKey(const ValueKey('catalog-tab-2')));
      await t.pumpAndSettle();
      expect(find.text('Quán phổ biến'), findsOneWidget);
      expect(find.text('Quán cho bạn'), findsNothing);
      await t.tap(find.byTooltip('Lọc theo tầng'));
      await t.pumpAndSettle();
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is CheckedPopupMenuItem<String> && w.value == 'f',
        ),
      );
      await t.pumpAndSettle();
      expect(recs.fetches.last.floorId, 'f');
      expect(find.text('Quán phổ biến'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('recommendation failure retries without blocking all stores', (
    t,
  ) async {
    final recs = FakeRecommendationSource(_data)
      ..failure = Exception('offline');
    await t.pumpWidget(
      MaterialApp(
        home: BuildingPoiListPage(
          building: _building,
          source: FakePois(),
          recommendationSource: recs,
          initialTab: 1,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('Chưa tải được gợi ý'), findsOneWidget);
    recs.failure = null;
    await t.tap(find.text('Tải lại gợi ý'));
    await t.pumpAndSettle();
    expect(find.text('Quán cho bạn'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('catalog-tab-0')));
    await t.pumpAndSettle();
    expect(find.byType(CatalogRecommendations), findsNothing);
    expect(find.text('Cửa hàng A'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Staff directory keeps status controls, without Visitor tabs', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: BuildingPoiListPage(
          building: _building,
          staff: true,
          source: FakePois(),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('catalog-tab-1')), findsNothing);
    expect(find.byTooltip('Lọc theo trạng thái'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
