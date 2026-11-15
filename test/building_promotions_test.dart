import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/features/promotions/presentation/building_promotions_section.dart';

void main() {
  test(
    'building feed omits POI filter and rejects foreign/ended offers',
    () async {
      final dio = Dio();
      RequestOptions? request;
      Map<String, dynamic> row(String id, String b, String phase) => {
        'promotionId': id,
        'title': 'Offer',
        'phase': phase,
        'pois': [
          {'poiId': 'p', 'poiName': 'Starbucks', 'buildingId': b},
        ],
      };
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            request = o;
            h.resolve(
              Response(
                requestOptions: o,
                data: {
                  'success': true,
                  'data': {
                    'content': [
                      row('ok', 'b', 'ONGOING'),
                      row('other', 'else', 'ONGOING'),
                      row('old', 'b', 'ENDED'),
                    ],
                    'last': true,
                  },
                },
              ),
            );
          },
        ),
      );
      final items = await ApiPromotionSource(dio).forBuilding('b');
      expect(request!.path, '/api/v1/promotions/live');
      expect(request!.queryParameters['buildingId'], 'b');
      expect(request!.queryParameters.containsKey('poiId'), isFalse);
      expect(items.map((p) => p.id), ['ok']);
      expect(items.single.poiName, 'Starbucks');
    },
  );
  for (final scale in [1.0, 1.6]) {
    testWidgets('promotion shelf and complete list fit small screen $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(320, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final items = List.generate(
        6,
        (i) => StorePromotion(
          id: '$i',
          title: 'Ưu đãi cửa hàng $i',
          description: 'Nội dung $i',
          poiId: 'p$i',
          poiName: 'Store $i',
          buildingId: 'b',
          phase: 'ONGOING',
          endTime: DateTime(2026, 11, 3),
        ),
      );
      await t.pumpWidget(
        MaterialApp(
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(
              c,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: BuildingPromotionsSection(
                  buildingId: 'b',
                  buildingName: 'Mall',
                  loader: (_) async => items,
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Ưu đãi trong trung tâm'), findsOneWidget);
      expect(find.text('Ưu đãi cửa hàng 0'), findsOneWidget);
      await t.tap(find.text('Ưu đãi cửa hàng 0'));
      await t.pumpAndSettle();
      expect(find.text('Nội dung 0'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.text('Xem tất cả'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Ưu đãi cửa hàng 5'), 200);
      expect(find.text('Ưu đãi cửa hàng 5'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('error retries; empty result hides section', (t) async {
    var fail = true;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuildingPromotionsSection(
            buildingId: 'b',
            buildingName: 'Mall',
            loader: (_) async {
              if (fail) throw StateError('offline');
              return [];
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Thử lại ưu đãi'), findsOneWidget);
    fail = false;
    await t.tap(find.text('Thử lại ưu đãi'));
    await t.pumpAndSettle();
    expect(find.text('Ưu đãi trong trung tâm'), findsNothing);
  });
}
