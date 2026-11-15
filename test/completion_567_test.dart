import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/navigation_log_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/home_recommendations_page.dart';
import 'support/fake_recommendation_source.dart';
import 'support/fake_route_source.dart';

void main() {
  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets(
      'HOME recommendations fetch real surface and retry failure at $size',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final source = FakeRecommendationSource()
          ..failure = const NetworkException();
        await t.pumpWidget(
          MaterialApp(home: HomeRecommendationsPage(source: source)),
        );
        await t.pumpAndSettle();
        expect(source.fetches.single.surface, RecommendationSurface.home);
        expect(
          find.text('Chưa tải được gợi ý. Vui lòng thử lại.'),
          findsOneWidget,
        );
        source.failure = null;
        await t.tap(find.text('Tải lại gợi ý'));
        await t.pumpAndSettle();
        expect(find.text('Chưa có gợi ý phù hợp lúc này.'), findsOneWidget);
        expect(source.fetches, hasLength(2));
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('HOME renders server recommendations, not fixture fallback', (
    t,
  ) async {
    final source = FakeRecommendationSource(
      const Recommendations(
        sections: [
          RecommendationSection(
            kind: RecommendationSectionKind.forYou,
            title: 'Dành cho bạn',
            items: [
              PoiRecommendation(
                id: 'p',
                name: 'Cửa hàng từ BE',
                buildingId: 'b',
                buildingName: 'Tòa nhà',
              ),
            ],
          ),
        ],
      ),
    );
    await t.pumpWidget(
      MaterialApp(home: HomeRecommendationsPage(source: source)),
    );
    await t.pumpAndSettle();
    expect(find.text('Cửa hàng từ BE'), findsOneWidget);
    expect(source.fetches.single.surface, RecommendationSurface.home);
    expect(t.takeException(), isNull);
  });
  test(
    'disposed route ignores pending block/version read and sends no route request',
    () async {
      final version = Completer<String?>();
      final source = FakeRouteSource();
      final c =
          RouteController(
            buildingId: 'b',
            destination: const RouteDestination(poiId: 'p', name: 'P'),
            dataSource: source,
            blocksVersion: (_) => version.future,
          )..setStart(
            const StartPoint(endpoint: PoiEndpoint('start'), title: 'Start'),
          );
      final pending = c.findRoute();
      c.dispose();
      version.complete('v1');
      expect(await pending, isFalse);
      expect(source.asked, isEmpty);
      expect(c.result, isNull);
    },
  );
  test('repeated begin while walking does not reset progress', () async {
    final c =
        RouteController(
          buildingId: 'b',
          destination: const RouteDestination(poiId: 'p', name: 'P'),
          dataSource: FakeRouteSource(),
        )..setStart(
          const StartPoint(endpoint: PoiEndpoint('start'), title: 'Start'),
        );
    await c.findRoute();
    c.begin();
    c.next();
    c.begin();
    expect(c.stepIndex, 1);
    c.dispose();
  });
  test('malformed log success cannot manufacture a navigation id', () async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) => h.resolve(
            Response(
              requestOptions: r,
              data: {
                'success': false,
                'data': {'navigationLogId': 'not-a-success'},
              },
            ),
          ),
        ),
      );
    expect(
      await ApiNavigationLogSource(dio).start(
        'b',
        from: const PoiEndpoint('s'),
        destinationPoiId: 'p',
        mode: RouteMode.fastest,
      ),
      isNull,
    );
  });
  test(
    'malformed recommendation reply is failure rather than empty success',
    () async {
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (r, h) => h.resolve(
              Response(requestOptions: r, data: {'success': true, 'data': {}}),
            ),
          ),
        );
      await expectLater(
        ApiRecommendationSource(dio).fetch(RecommendationSurface.home),
        throwsA(isA<ServerException>()),
      );
    },
  );
}
