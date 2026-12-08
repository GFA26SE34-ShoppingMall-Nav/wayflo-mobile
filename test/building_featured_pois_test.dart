import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_featured_pois.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'support/fake_recommendation_source.dart';
import 'building_events_section_test.dart' show building;

void main() {
  testWidgets('store cards show photos without popularity text', (t) async {
    const photoUrl = 'https://example.com/storefront.jpg';
    final source = FakeRecommendationSource(
      const Recommendations(
        sections: [
          RecommendationSection(
            kind: RecommendationSectionKind.popular,
            title: 'Popular',
            items: [
              PoiRecommendation(
                id: 'p',
                name: 'Cafe',
                buildingId: 'mall',
                logoUrl: 'https://example.com/logo.png',
                floorName: 'Tầng 1',
                reason: 'Nhiều người ghé ở WayFlo Mall',
              ),
            ],
          ),
        ],
      ),
    );
    var loads = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuildingFeaturedPois(
            building: building,
            source: source,
            splitByKind: true,
            onViewAll: () {},
            photoLoader: (_) async {
              loads++;
              return [photoUrl];
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(loads, 1);
    final image = t.widget<WayFloNetworkImage>(find.byType(WayFloNetworkImage));
    expect(image.url, photoUrl);
    expect(find.text('Cafe'), findsOneWidget);
    expect(find.text('Tầng 1'), findsOneWidget);
    expect(find.textContaining('Nhiều người ghé ở'), findsNothing);
    expect(find.byIcon(Icons.storefront_outlined), findsNothing);
    expect(t.takeException(), isNull);
  });
  for (final scale in [1.0, 1.6]) {
    testWidgets(
      'building POI shelf uses real fields, deduplicates and tracks clicks $scale',
      (t) async {
        t.view.physicalSize = const Size(320, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        const poi = PoiRecommendation(
          id: 'p',
          name: 'Starbucks',
          buildingId: 'mall',
          floorName: 'Tầng 1',
          subtitle: 'Cà phê',
          rating: 4.6,
          reason: 'Nhiều lượt ghé',
          activePromotionCount: 2,
        );
        final source = FakeRecommendationSource(
          const Recommendations(
            sections: [
              RecommendationSection(
                kind: RecommendationSectionKind.popular,
                title: 'Nổi bật',
                items: [
                  poi,
                  PoiRecommendation(
                    id: 'wrong',
                    name: 'Other building',
                    buildingId: 'other',
                  ),
                ],
              ),
              RecommendationSection(
                kind: RecommendationSectionKind.forYou,
                title: 'For you',
                items: [
                  poi,
                  PoiRecommendation(
                    id: 'p2',
                    name: 'Kichi-Kichi',
                    buildingId: 'mall',
                  ),
                ],
              ),
            ],
          ),
        );
        var opened = '';
        var all = false;
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: BuildingFeaturedPois(
                    building: building,
                    source: source,
                    photoLoader: (_) async => [],
                    onViewAll: () => all = true,
                    onOpenPoi: (poi) => opened = poi.id,
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(source.fetches.single.buildingId, 'mall');
        expect(source.fetches.single.surface, RecommendationSurface.building);
        expect(find.text('Starbucks'), findsOneWidget);
        expect(find.text('Nổi bật'), findsOneWidget);
        expect(find.text('Nhiều lượt ghé'), findsOneWidget);
        expect(find.textContaining('Tuần'), findsNothing);
        expect(find.textContaining('Tháng'), findsNothing);
        expect(find.text('Other building'), findsNothing);
        expect(find.text('4,6'), findsOneWidget);
        expect(find.text('Cà phê · Tầng 1'), findsOneWidget);
        await t.tap(find.text('Starbucks'));
        await t.pumpAndSettle();
        expect(opened, 'p');
        await t.tap(find.text('Xem tất cả'));
        expect(all, isTrue);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'empty or failed recommendations retain view all without demo POIs',
    (t) async {
      final source = FakeRecommendationSource()..failure = Exception('offline');
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BuildingFeaturedPois(
              building: building,
              source: source,
              onViewAll: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Xem tất cả'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('building-featured-pois')),
        findsNothing,
      );
    },
  );
}
