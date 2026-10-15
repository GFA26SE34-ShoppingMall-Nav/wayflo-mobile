import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_block.dart';
import 'support/fake_recommendation_source.dart';
import 'support/fake_search_source.dart';

void main() {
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
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dành cho bạn'), findsOneWidget);
      expect(find.text('CGV Cinemas'), findsOneWidget);
      final personalizedBlock = find.byWidgetPredicate(
        (w) =>
            w is RecommendationBlock &&
            w.surface == RecommendationSurface.searchEmpty,
      );
      final block = tester.widget<RecommendationBlock>(personalizedBlock);
      expect(block.layout, RecommendationLayout.list);

      await tester.enterText(find.byType(TextField), 'Vincom');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Dành cho bạn'), findsNothing);
      expect(personalizedBlock, findsNothing);

      await tester.tap(find.byTooltip('Xóa tìm kiếm'));
      await tester.pumpAndSettle();
      expect(find.text('Dành cho bạn'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
