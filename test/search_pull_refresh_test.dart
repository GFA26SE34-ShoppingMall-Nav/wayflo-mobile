import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'support/fake_search_source.dart';
import 'support/fake_recommendation_source.dart';

void main() {
  testWidgets('Pull refresh works with short content and reloads suggestions', (
    tester,
  ) async {
    var categoryLoads = 0;
    final recommendations = FakeRecommendationSource();
    await tester.pumpWidget(
      MaterialApp(
        home: BuildingSearchPage(
          initialBuildings: const [],
          isLoading: false,
          hasLoadError: false,
          distanceForBuilding: (_) => null,
          searchSource: FakeSearchSource(),
          recommendationSource: recommendations,
          categoryLoader: () async {
            categoryLoads++;
            return [];
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(recommendations.fetches.length, 1);
    await tester.drag(
      find.byKey(const ValueKey('place-search-scroll')),
      const Offset(0, -150),
    );
    await tester.pumpAndSettle();
    expect(categoryLoads, 1);
    expect(recommendations.fetches.length, 1);
    expect(find.bySemanticsLabel('Đang làm mới'), findsNothing);
    // An upward scroll may leave the header; return before a fresh pull.
    tester
        .widget<ListView>(find.byKey(const ValueKey('place-search-scroll')))
        .controller!
        .jumpTo(0);
    await tester.pump();
    await tester.drag(
      find.byKey(const ValueKey('place-search-scroll')),
      const Offset(0, 350),
    );
    await tester.pumpAndSettle();
    expect(categoryLoads, 2);
    expect(recommendations.fetches.length, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Refresh retains the keyword and reloads page zero', (
    tester,
  ) async {
    final source = FakeSearchSource();
    await tester.pumpWidget(
      MaterialApp(
        home: BuildingSearchPage(
          initialBuildings: const [],
          isLoading: false,
          hasLoadError: false,
          distanceForBuilding: (_) => null,
          searchSource: source,
          recommendationSource: FakeRecommendationSource(),
          categoryLoader: () async => [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Vincom');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    final before = source.calls.length;
    await tester.drag(
      find.byKey(const ValueKey('place-search-scroll')),
      const Offset(0, 350),
    );
    await tester.pumpAndSettle();
    expect(source.calls.length, before + 1);
    expect(source.calls.last.query, 'Vincom');
    expect(source.calls.last.page, 0);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Vincom',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Refresh preserves the selected category', (tester) async {
    var loads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: BuildingSearchPage(
          initialBuildings: const [],
          isLoading: false,
          hasLoadError: false,
          distanceForBuilding: (_) => null,
          searchSource: FakeSearchSource(),
          recommendationSource: FakeRecommendationSource(),
          categoryLoader: () async => const [
            PoiCategoryModel(categoryId: 'food', name: 'Ăn uống'),
          ],
          poiLoader: (query, page) async {
            loads++;
            return const VisitorPoiPage([], false);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ăn uống'));
    // Let the initial category search debounce finish before measuring refresh.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    final before = loads;
    await tester.drag(
      find.byKey(const ValueKey('place-search-scroll')),
      const Offset(0, 350),
    );
    await tester.pumpAndSettle();
    expect(loads, before + 1);
    expect(
      find.descendant(
        of: find.byTooltip('Mở danh mục'),
        matching: find.text('Ăn uống'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Bỏ lọc'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
