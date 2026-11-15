import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/features/promotions/presentation/poi_promotions_section.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';

class FakePromotions implements PromotionSource {
  bool fail = false;
  List<StorePromotion> items = List.generate(
    3,
    (i) => StorePromotion(
      id: '$i',
      title: 'Ưu đãi $i',
      description: 'Nội dung thật $i',
      poiId: 'p',
      buildingId: 'b',
      phase: i == 0 ? 'ONGOING' : 'UPCOMING',
      startTime: DateTime(2026, 10, 23),
      endTime: DateTime(2026, 10, 30),
    ),
  );
  @override
  Future<List<StorePromotion>> forPoi(String b, String p) async {
    if (fail) throw StateError('offline');
    return items;
  }
}

void main() {
  test(
    'API scopes feed to building and POI and rejects ended/foreign offers',
    () async {
      final dio = Dio();
      RequestOptions? request;
      Map<String, dynamic> row(String id, String poi, String phase) => {
        'promotionId': id,
        'title': 'Offer',
        'phase': phase,
        'pois': [
          {'poiId': poi, 'buildingId': 'b'},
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
                      row('ok', 'p', 'ONGOING'),
                      row('other', 'wrong', 'ONGOING'),
                      row('old', 'p', 'ENDED'),
                    ],
                    'last': true,
                  },
                },
              ),
            );
          },
        ),
      );
      final result = await ApiPromotionSource(dio).forPoi('b', 'p');
      expect(request!.path, '/api/v1/promotions/live');
      expect(request!.queryParameters['buildingId'], 'b');
      expect(request!.queryParameters['poiId'], 'p');
      expect(result.map((p) => p.id), ['ok']);
      expect(
        PoiRecommendation.fromJson('p', 'Store', {
          'activePromotionCount': 3,
        }).activePromotionCount,
        3,
      );
      expect(
        PoiRecommendation.fromJson('p', 'Store', {}).activePromotionCount,
        0,
      );
    },
  );
  for (final scale in [1.0, 1.6]) {
    testWidgets('two previews, full list and detail remain readable $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(320, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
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
                child: PoiPromotionsSection(
                  buildingId: 'b',
                  poiId: 'p',
                  poiName: 'Store',
                  source: FakePromotions(),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Ưu đãi 0'), findsOneWidget);
      expect(find.text('Ưu đãi 2'), findsNothing);
      await t.tap(find.text('Xem tất cả'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Ưu đãi 2'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Ưu đãi 2'), findsOneWidget);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Ưu đãi 2'));
      await t.pumpAndSettle();
      await t.tap(find.text('Ưu đãi 2'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Nội dung thật 2'),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Nội dung thật 2'), findsOneWidget);
      expect(find.text('Chỉ đường đến cửa hàng'), findsOneWidget);
      expect(find.text('Nhận voucher'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('failed feed retries; successful empty feed hides section', (
    t,
  ) async {
    final source = FakePromotions()..fail = true;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PoiPromotionsSection(
            buildingId: 'b',
            poiId: 'p',
            poiName: 'Store',
            source: source,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Chưa tải được ưu đãi.'), findsOneWidget);
    source.fail = false;
    source.items = [];
    await t.tap(find.text('Thử lại ưu đãi'));
    await t.pumpAndSettle();
    expect(find.text('Ưu đãi tại cửa hàng'), findsNothing);
  });
}
