import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_controller.dart';
import 'building_poi_ui_test.dart' show FakePois;
import 'support/fake_recommendation_source.dart';

class _PagedPois extends FakePois {
  final pages = <(int, int)>[];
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
    pages.add((page, size));
    final items = List.generate(
      21,
      (i) => BuildingPoi(id: '$i', name: 'Shop $i', floorId: 'f'),
    );
    return BuildingPoiPage(
      items.skip(page * size).take(size).toList(),
      (page + 1) * size < items.length,
      items.length,
    );
  }
}

class _RankedPrefix extends FakeRecommendationSource {
  _RankedPrefix({this.total = 21});
  final int total;
  Completer<void>? gate;
  @override
  Future<Recommendations> fetch(
    RecommendationSurface surface, {
    String? buildingId,
    String? floorId,
    String? poiId,
    int? limit,
  }) async {
    await super.fetch(
      surface,
      buildingId: buildingId,
      floorId: floorId,
      poiId: poiId,
      limit: limit,
    );
    await gate?.future;
    return Recommendations(
      recommendationId: 'rank-$limit',
      sections: [
        for (final kind in [
          RecommendationSectionKind.forYou,
          RecommendationSectionKind.popular,
        ])
          RecommendationSection(
            kind: kind,
            title: kind.name,
            items: List.generate(
              (limit ?? 8).clamp(0, total),
              (i) => PoiRecommendation(
                id: '${kind.name}-$i',
                name: '${kind.name} $i',
                buildingId: 'b',
                floorId: 'f',
              ),
            ),
          ),
      ],
    );
  }
}

Future<void> _more(WidgetTester t) async {
  await t.scrollUntilVisible(
    find.text('Xem thêm địa điểm'),
    260,
    scrollable: find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ),
  );
  await t.pumpAndSettle();
  await Scrollable.ensureVisible(
    t.element(find.text('Xem thêm địa điểm')),
    alignment: .5,
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Xem thêm địa điểm'));
  await t.pumpAndSettle();
}

void main() {
  test(
    'recommendation server cap returns final four and stops load more',
    () async {
      final source = _RankedPrefix(total: 20);
      final controller = RecommendationController(
        source: source,
        surface: RecommendationSurface.building,
        limit: 8,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await controller.loadMore();
      await controller.loadMore();
      for (final kind in [
        RecommendationSectionKind.forYou,
        RecommendationSectionKind.popular,
      ]) {
        final items = controller.data.section(kind)!.items;
        expect(items.length, 20);
        expect(items.map((i) => i.id).toSet().length, 20);
        expect(controller.hasMore(kind), false);
        controller.pick(items.first as PoiRecommendation, kind);
      }
      expect(source.clicks, [
        ('rank-24', 'forYou-0'),
        ('rank-24', 'popular-0'),
      ]);
      expect(source.fetches.map((c) => c.limit), [8, 16, 24]);
    },
  );
  testWidgets(
    'all requests pages of eight and the last five, without skipped IDs',
    (t) async {
      final pois = _PagedPois();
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
            source: pois,
            recommendationSource: _RankedPrefix(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(pois.pages, [(0, 8)]);
      await _more(t);
      expect(pois.pages, [(0, 8), (1, 8)]);
      await _more(t);
      expect(pois.pages, [(0, 8), (1, 8), (2, 8)]);
      await t.scrollUntilVisible(
        find.text('Shop 20'),
        260,
        scrollable: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      );
      expect(find.text('Shop 20'), findsOneWidget);
      expect(find.text('Xem thêm địa điểm'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  for (final tab in [1, 2]) {
    testWidgets(
      'ranked tab $tab shows 8, 16, then final 5; switching keeps its count',
      (t) async {
        final source = _RankedPrefix();
        final kind = tab == 1 ? 'forYou' : 'popular';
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
              source: _PagedPois(),
              recommendationSource: source,
              initialTab: tab,
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(source.fetches.map((c) => c.limit), [8]);
        await _more(t);
        expect(source.fetches.map((c) => c.limit), [8, 16]);
        await _more(t);
        expect(source.fetches.map((c) => c.limit), [8, 16, 24]);
        await t.scrollUntilVisible(
          find.text('$kind 20'),
          260,
          scrollable: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        );
        expect(find.text('$kind 20'), findsOneWidget);
        expect(find.text('Xem thêm địa điểm'), findsNothing);
        final scroll = t.state<ScrollableState>(
          find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        );
        scroll.position.jumpTo(0);
        await t.pumpAndSettle();
        final otherTab = tab == 1 ? 2 : 1;
        await t.tap(find.byKey(ValueKey('catalog-tab-$otherTab')));
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.text('Xem thêm địa điểm'),
          260,
          scrollable: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        );
        expect(
          find.text('${otherTab == 1 ? 'forYou' : 'popular'} 8'),
          findsNothing,
        );
        expect(source.fetches.length, 3);
        expect(t.takeException(), isNull);
      },
    );
  }

  test(
    'load more retains results on failure and ignores double requests',
    () async {
      final source = _RankedPrefix();
      final controller = RecommendationController(
        source: source,
        surface: RecommendationSurface.building,
        limit: 8,
      );
      addTearDown(controller.dispose);
      await controller.load();
      source.failure = StateError('offline');
      await controller.loadMore();
      expect(controller.moreFailed, true);
      expect(
        controller.data.section(RecommendationSectionKind.forYou)!.items.length,
        8,
      );
      source.failure = null;
      source.gate = Completer<void>();
      final pending = controller.loadMore();
      await controller.loadMore();
      expect(source.fetches.map((c) => c.limit), [8, 16, 16]);
      source.gate!.complete();
      await pending;
      expect(
        controller.data.section(RecommendationSectionKind.forYou)!.items.length,
        16,
      );
      expect(controller.moreFailed, false);
      expect(controller.moreLoading, false);
    },
  );
}
