import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/search/presentation/search_poi_result.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';

void main() {
  testWidgets(
    'search API logo survives conversion and is shown before photos',
    (t) async {
      final item = SearchItem.fromJson(SearchResultType.poi, {
        'id': 'p',
        'name': 'Store',
        'brandLogoUrl': 'https://example.com/logo.png',
        'images': ['https://example.com/store.jpg'],
      })!;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SearchPoiResult(
              poi: item.toVisitorPoi(),
              promotions: Future.value(const []),
              photo: Future.value('https://example.com/detail.jpg'),
              onTap: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        t.widget<AppImageThumbnail>(find.byType(AppImageThumbnail)).url,
        'https://example.com/logo.png',
      );
    },
  );
  const poi = VisitorPoi(
    id: 'p',
    name: 'Store',
    buildingId: 'b',
    buildingName: 'Mall',
    floorName: 'Tầng 1',
  );
  StorePromotion offer(String building, String id, String phase) =>
      StorePromotion(
        id: 'offer',
        title: 'Mua 1 tặng 1',
        description: '',
        poiId: id,
        buildingId: building,
        phase: phase,
      );
  for (final scale in [1.0, 1.6, 2.0]) {
    testWidgets('only exact ongoing offer, readable and tappable $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(320, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var tapped = false;
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: SearchPoiResult(
                poi: poi,
                promotions: Future.value([
                  offer('other', 'p', 'ONGOING'),
                  offer('b', 'other', 'ONGOING'),
                  offer('b', 'p', 'UPCOMING'),
                  offer('b', 'p', 'ONGOING'),
                ]),
                photo: Future.value(null),
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Có ưu đãi'), findsNothing);
      expect(find.text('Mua 1 tặng 1'), findsOneWidget);
      expect(find.text('Mall'), findsOneWidget);
      expect(find.text('Tầng 1'), findsOneWidget);
      expect(find.byIcon(Icons.storefront_outlined), findsOneWidget);
      await t.tap(find.text('Store'));
      expect(tapped, isTrue);
      await t.tap(find.text('Mua 1 tặng 1'));
      await t.pumpAndSettle();
      expect(find.text('Chi tiết ưu đãi'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('supplementary failures keep store usable, no false badge', (
    t,
  ) async {
    final offers = Completer<List<StorePromotion>>();
    final photo = Completer<String?>();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchPoiResult(
            poi: poi,
            promotions: offers.future,
            photo: photo.future,
            onTap: () {},
          ),
        ),
      ),
    );
    offers.completeError(StateError('offline'));
    photo.completeError(StateError('offline'));
    await t.pumpAndSettle();
    expect(find.text('Store'), findsOneWidget);
    expect(find.text('Có ưu đãi'), findsNothing);
    expect(find.text('Mua 1 tặng 1'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets('upcoming or foreign offers do not label store', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchPoiResult(
            poi: poi,
            promotions: Future.value([
              offer('other', 'p', 'ONGOING'),
              offer('b', 'p', 'UPCOMING'),
            ]),
            photo: Future.value(null),
            onTap: () {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Có ưu đãi'), findsNothing);
    expect(find.text('Mua 1 tặng 1'), findsNothing);
  });
}
