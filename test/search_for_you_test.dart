import 'package:wayflo_mobile/features/recommendation/presentation/home_recommendations_page.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/home_recommendation_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_block.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'support/fake_recommendation_source.dart';
import 'support/fake_search_source.dart';

class _NoEvents implements VisitorEventSource {
  @override
  Future<List<VisitorEvent>> live(BuildingModel building) async => [];
}

void main() {
  testWidgets('quick destinations and recent search remain actionable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final search = FakeSearchSource(
      recent: [const RecentSearch('Cà phê gần đây', 'ca phe gan day')],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: BuildingSearchPage(
          initialBuildings: const [
            BuildingModel(
              id: 'mall-1',
              name: 'WayFlo Mall',
              address: 'Quận 1',
              latitude: null,
              longitude: null,
            ),
          ],
          isLoading: false,
          hasLoadError: false,
          distanceForBuilding: (_) => null,
          categoryLoader: () async => [],
          searchSource: search,
          recommendationSource: FakeRecommendationSource(),
          eventSource: _NoEvents(),
          promotionSearchLoader: (_) async =>
              const PromotionFeedPage([], false),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Tòa nhà'), findsOneWidget);
    expect(find.text('Ưu đãi'), findsOneWidget);
    expect(find.text('Sự kiện'), findsOneWidget);
    await tester.tap(find.text('Tòa nhà'));
    await tester.pump();
    expect(find.text('WayFlo Mall'), findsOneWidget);
    await tester.tap(find.text('Ưu đãi'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Ưu đãi nổi bật'), findsOneWidget);
    await tester.tap(find.text('Sự kiện'));
    await tester.pump();
    expect(find.text('Sự kiện sắp tới'), findsOneWidget);
    await tester.ensureVisible(find.text('Cà phê gần đây'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Cà phê gần đây'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(search.calls.last.query, 'Cà phê gần đây');
    expect(search.calls.last.trigger, SearchTrigger.suggestion);
  });

  testWidgets(
    'Personalized recommendations live in empty search, not results',
    (tester) async {
      final recommendations = FakeRecommendationSource(
        const Recommendations(
          sections: [
            RecommendationSection(
              kind: RecommendationSectionKind.forYou,
              title: 'Dành cho bạn',
              items: [
                PoiRecommendation(
                  id: 'cgv',
                  name: 'CGV Cinemas',
                  subtitle: 'Wayflo Demo Mall · Third Floor',
                ),
              ],
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: BuildingSearchPage(
            initialBuildings: const [],
            isLoading: false,
            hasLoadError: false,
            distanceForBuilding: (_) => null,
            categoryLoader: () async => [],
            searchSource: FakeSearchSource(),
            recommendationSource: recommendations,
            eventSource: _NoEvents(),
            promotionSearchLoader: (_) async =>
                const PromotionFeedPage([], false),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
        Colors.transparent,
      );
      expect(find.text('Dành cho bạn'), findsOneWidget);
      expect(find.text('CGV Cinemas'), findsOneWidget);
      final personalizedBlock = find.byWidgetPredicate(
        (w) =>
            w is RecommendationBlock && w.surface == RecommendationSurface.home,
      );
      final block = tester.widget<RecommendationBlock>(personalizedBlock);
      expect(block.layout, RecommendationLayout.photoStrip);
      expect(
        recommendations.fetches.single.surface,
        RecommendationSurface.home,
      );

      await tester.ensureVisible(find.text('Xem tất cả'));
      await tester.tap(find.text('Xem tất cả'));
      await tester.pumpAndSettle();
      expect(find.text('Tìm kiếm'), findsNothing);
      expect(find.text('Thu gọn'), findsNothing);
      expect(find.byType(HomeRecommendationsPage), findsOneWidget);
      expect(find.byType(HomeRecommendationCard), findsOneWidget);
      expect(find.text('Gợi ý cho bạn'), findsOneWidget);
      expect(find.text('Nổi bật'), findsOneWidget);
      expect(find.text('CGV Cinemas'), findsOneWidget);
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await tester.pumpAndSettle();
      expect(find.text('Tìm kiếm'), findsOneWidget);
      expect(
        tester.widget<RecommendationBlock>(personalizedBlock).layout,
        RecommendationLayout.photoStrip,
      );

      await tester.enterText(find.byType(TextField), 'Vincom');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Dành cho bạn'), findsNothing);
      expect(personalizedBlock, findsNothing);

      await tester.tap(find.byTooltip('Xóa tìm kiếm'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Dành cho bạn'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
