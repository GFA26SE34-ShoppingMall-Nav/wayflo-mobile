import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'building_poi_ui_test.dart' show FakePois;
import 'support/fake_recommendation_source.dart';

class _ManyPois extends FakePois {
  @override
  Future<BuildingPoiPage> list(
    String buildingId, {
    int page = 0,
    int size = 20,
    String keyword = '',
    String? floorId,
    String? categoryId,
  }) async => BuildingPoiPage(
    List.generate(
      150,
      (i) => BuildingPoi(id: 'all-$i', name: 'Cửa hàng $i', floorId: 'f'),
    ),
    false,
    150,
  );
}

void main() {
  testWidgets('catalog thumbnails decode for their small display size', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlowPoiRow(
            catalog: true,
            title: 'Photo',
            subtitle: 'Tầng 1',
            onTap: () {},
            imageUrl: 'https://example.invalid/store.jpg',
          ),
        ),
      ),
    );
    expect(
      t.widget<AppImageThumbnail>(find.byType(AppImageThumbnail)).decodeWidth,
      192,
    );
    expect(const AppImageThumbnail().decodeWidth, 400);
    await t.pumpAndSettle();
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
  testWidgets(
    'directory builds only viewport rows when switching ranked tabs',
    (t) async {
      t.view.physicalSize = const Size(393, 850);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final recs = FakeRecommendationSource(
        Recommendations(
          sections: [
            for (final kind in [
              RecommendationSectionKind.forYou,
              RecommendationSectionKind.popular,
            ])
              RecommendationSection(
                kind: kind,
                title: kind.name,
                items: List.generate(
                  150,
                  (i) => PoiRecommendation(
                    id: '${kind.name}-$i',
                    name: '${kind.name} $i',
                    buildingId: 'b',
                    floorId: 'f',
                  ),
                ),
              ),
          ],
        ),
      );
      await t.pumpWidget(
        MaterialApp(
          home: BuildingPoiListPage(
            building: const BuildingModel(
              id: 'b',
              name: 'Mall',
              address: '',
              latitude: 0,
              longitude: 0,
            ),
            source: _ManyPois(),
            recommendationSource: recs,
          ),
        ),
      );
      await t.pumpAndSettle();
      final all = find.byType(FlowPoiRow).evaluate().length;
      debugPrint('catalog mounted rows: all=$all');
      expect(all, inInclusiveRange(1, 15));
      for (final index in [1, 2, 0, 1, 2]) {
        final tab = find.byKey(ValueKey('catalog-tab-$index'));
        await t.ensureVisible(tab);
        await t.pumpAndSettle();
        expect(tab.hitTestable(), findsOneWidget);
        await t.tap(tab);
        await t.pumpAndSettle();
        final count = index == 0
            ? find.byType(FlowPoiRow).evaluate().length
            : find
                  .byWidgetPredicate((widget) {
                    final key = widget.key;
                    return key is ValueKey<String> &&
                        key.value.startsWith(
                          index == 1 ? 'forYou:' : 'popular:',
                        );
                  })
                  .evaluate()
                  .length;
        debugPrint('catalog mounted rows: tab=$index rows=$count');
        expect(count, inInclusiveRange(1, 15));
        expect(
          find.text(
            index == 0
                ? 'Cửa hàng 0'
                : index == 1
                ? 'forYou 0'
                : 'popular 0',
          ),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
      }
      expect(recs.fetches.length, 1);
      await t.scrollUntilVisible(
        find.text('popular 7'),
        550,
        maxScrolls: 40,
        scrollable: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      );
      expect(find.text('popular 7'), findsOneWidget);
      expect(find.text('popular 8'), findsNothing);
      expect(
        find
            .byWidgetPredicate((widget) {
              final key = widget.key;
              return key is ValueKey<String> &&
                  key.value.startsWith('popular:');
            })
            .evaluate()
            .length,
        inInclusiveRange(1, 15),
      );
      expect(recs.fetches.length, 1);
    },
  );
}
