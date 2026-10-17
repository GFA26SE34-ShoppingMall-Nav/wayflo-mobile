import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/blocks/data/datasources/block_remote_data_source.dart';
import 'package:wayflo_mobile/features/blocks/presentation/controllers/staff_block_controller.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/navigation_log_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/home_recommendations_page.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';
import 'support/fake_block_source.dart';
import 'support/fake_map_source.dart';
import 'support/fake_recommendation_source.dart';
import 'support/fake_route_source.dart';

Dio failure(String code) => Dio()
  ..interceptors.add(
    InterceptorsWrapper(
      onRequest: (r, h) => h.reject(
        DioException(
          requestOptions: r,
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: r,
            statusCode: 403,
            data: {
              'success': false,
              'error': {'code': code},
            },
          ),
        ),
      ),
    ),
  );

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
  for (final code in [
    'FEATURE_NOT_IN_PACKAGE',
    'QUOTA_EXCEEDED',
    'TENANT_SUSPENDED',
  ]) {
    test(
      'Staff and blocks preserve entitlement reason $code, not generic permission',
      () async {
        final expected = code == 'FEATURE_NOT_IN_PACKAGE'
            ? 'chưa có tính năng'
            : code == 'QUOTA_EXCEEDED'
            ? 'vượt quá giới hạn'
            : 'tạm ngừng';
        await expectLater(
          ApiStaffSource(failure(code)).start('s'),
          throwsA(
            isA<StaffApiException>().having(
              (e) => e.message,
              'message',
              contains(expected),
            ),
          ),
        );
        await expectLater(
          BlockRemoteDataSource(failure(code)).list('b'),
          throwsA(
            isA<ServerException>().having(
              (e) => e.message,
              'message',
              contains(expected),
            ),
          ),
        );
      },
    );
  }
  test('unrelated shift detail cannot be used for current staff', () async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) => h.resolve(
            Response(
              requestOptions: r,
              data: {
                'success': true,
                'data': {
                  'shiftId': 's',
                  'buildingId': 'b',
                  'staffId': 'other',
                  'shiftName': 'MORNING',
                  'startTime': '2026-10-17T01:00:00Z',
                  'endTime': '2026-10-17T09:00:00Z',
                  'status': 'SCHEDULED',
                },
              },
            ),
          ),
        ),
      );
    await expectLater(
      ApiStaffSource(dio).detail('s', buildingId: 'b', staffId: 'me'),
      throwsA(isA<StaffApiException>()),
    );
  });
  test(
    'block controller rejects another author and excessive extension before HTTP',
    () async {
      final blocks = FakeBlockSource();
      final now = DateTime(2026, 10, 17, 10);
      final c = StaffBlockController(
        buildingId: 'b',
        accountId: 'me',
        blocks: blocks,
        map: FakeMapSource(),
        clock: () => now,
      );
      expect(await c.lift(block(createdBy: 'other')), contains('do mình tạo'));
      expect(
        await c.extend(block(createdBy: 'other'), const Duration(hours: 1)),
        contains('do mình tạo'),
      );
      expect(
        await c.extend(
          block(endTime: now.add(const Duration(hours: 23))),
          const Duration(hours: 2),
        ),
        contains('24 giờ'),
      );
      expect(blocks.cancelled, isEmpty);
      expect(blocks.extended, isEmpty);
      c.dispose();
    },
  );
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
