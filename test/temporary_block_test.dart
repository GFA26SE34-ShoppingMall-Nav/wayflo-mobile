import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/route_remote_data_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';

import 'support/fake_route_source.dart';

class _Canned implements HttpClientAdapter {
  _Canned(this.status, this.body);

  final int status;
  final Map<String, dynamic> body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

RouteRemoteDataSource _routes(int status, Map<String, dynamic> body) {
  final dio = Dio(BaseOptions(validateStatus: (_) => true))
    ..httpClientAdapter = _Canned(status, body);
  // The data source turns a failed status into an exception the way the real client does.
  dio.interceptors.add(
    InterceptorsWrapper(
      onResponse: (response, handler) => response.statusCode! >= 400
          ? handler.reject(
              DioException(
                requestOptions: response.requestOptions,
                response: response,
                type: DioExceptionType.badResponse,
              ),
            )
          : handler.next(response),
    ),
  );
  return RouteRemoteDataSource(dio);
}

Map<String, dynamic> _conflict(
  String code,
  List<Map<String, dynamic>> blocks,
) => {
  'success': false,
  'message': 'x',
  'error': {
    'code': 'BUSINESS_RULE_VIOLATION',
    'message': 'x',
    'details': {'code': code, 'blocks': blocks},
  },
};

const _closedLift = {
  'blockId': 'k1',
  'targetType': 'CONNECTOR',
  'label': 'Thang máy L1–L3',
  'reasonCode': 'MAINTENANCE',
  'reason': null,
  'endTime': '2026-10-10T08:30:00Z',
  'detourExtraM': 20.0,
};

void main() {
  group('notices on a route', () {
    test('a route reads the blocks it goes around', () {
      final route = RouteResult.fromJson({
        'from': 'A',
        'to': 'B',
        'notices': [_closedLift],
      });

      expect(route.notices.single.label, 'Thang máy L1–L3');
      expect(route.notices.single.detourExtraM, 20);
      expect(route.notices.single.sentence, contains('đang bảo trì'));
      expect(route.notices.single.sentence, contains('dự kiến mở lại lúc'));
    });

    test('a route with no notices has none', () {
      expect(RouteResult.fromJson({'from': 'A', 'to': 'B'}).notices, isEmpty);
    });

    test('a closed destination is told apart from no route', () async {
      final source = _routes(
        409,
        _conflict('DESTINATION_BLOCKED', [_closedLift]),
      );

      await expectLater(
        source.findRoute(
          'b1',
          from: const PoiEndpoint('a'),
          to: const PoiEndpoint('b'),
        ),
        throwsA(
          isA<RouteBlockedException>()
              .having((e) => e.code, 'code', 'DESTINATION_BLOCKED')
              .having((e) => e.notices.single.blockId, 'block', 'k1'),
        ),
      );
    });

    test('no route in this mode says which modes reach the place', () async {
      final source = _routes(409, {
        'success': false,
        'error': {
          'code': 'BUSINESS_RULE_VIOLATION',
          'message': 'x',
          'details': {
            'code': 'NO_ROUTE_FOR_MODE',
            'blocks': [_closedLift],
            'modes': [
              {'mode': 'FASTEST', 'available': true},
              {'mode': 'AVOID_STAIRS', 'available': false},
              {'mode': 'ACCESSIBLE', 'available': false},
            ],
          },
        },
      });

      await expectLater(
        source.findRoute(
          'b1',
          from: const PoiEndpoint('a'),
          to: const PoiEndpoint('b'),
          mode: RouteMode.accessible,
        ),
        throwsA(
          isA<RouteModeUnavailableException>()
              .having((e) => e.code, 'code', 'NO_ROUTE_FOR_MODE')
              .having((e) => e.availableModes, 'modes', {RouteMode.fastest})
              .having(
                (e) => e.message,
                'message',
                allOf(
                  contains('Thang máy L1–L3'),
                  contains('Không có đường chỉ dùng thang máy tới đây.'),
                ),
              ),
        ),
      );
    });

    test('every way closed reads as route blocked, with the reason', () async {
      final source = _routes(409, _conflict('ROUTE_BLOCKED', [_closedLift]));

      await expectLater(
        source.findRoute(
          'b1',
          from: const PoiEndpoint('a'),
          to: const PoiEndpoint('b'),
        ),
        throwsA(
          isA<RouteBlockedException>().having(
            (e) => e.message,
            'message',
            allOf(contains('Thang máy L1–L3'), contains('Chưa có đường khác')),
          ),
        ),
      );
    });

    test(
      'the code is read where the backend puts it (error.details)',
      () async {
        final source = _routes(409, _conflict('ROUTE_NOT_FOUND', const []));

        await expectLater(
          source.findRoute(
            'b1',
            from: const PoiEndpoint('a'),
            to: const PoiEndpoint('b'),
          ),
          throwsA(
            isA<RouteException>().having(
              (e) => e.code,
              'code',
              'ROUTE_NOT_FOUND',
            ),
          ),
        );
      },
    );
  });

  group('route controller watching blocks', () {
    const start = StartPoint(endpoint: PoiEndpoint('zara'), title: 'Zara');

    RouteController controller(
      FakeRouteSource source,
      String Function() version,
    ) => RouteController(
      buildingId: 'b1',
      destination: const RouteDestination(poiId: 'haidilao', name: 'Haidilao'),
      dataSource: source,
      blocksVersion: (_) async => version(),
      blocksPollEvery: const Duration(hours: 1),
    )..setStart(start);

    test('keeps the route while the blocks stay the same', () async {
      final source = FakeRouteSource();
      final c = controller(source, () => 'v1');
      await c.findRoute();

      await c.checkBlocks();

      expect(source.asked, hasLength(1));
      expect(c.revision, 1);
      c.dispose();
    });

    test('makes the route again when a block started, and says why', () async {
      var version = 'v1';
      final source = FakeRouteSource();
      final c = controller(source, () => version);
      await c.findRoute();
      c.begin();
      source.next = twoFloorRoute(
        notices: [RouteNotice.fromJson(Map<String, dynamic>.from(_closedLift))],
      );
      version = 'v2';

      await c.checkBlocks();

      expect(source.asked, hasLength(2));
      expect(c.revision, 2);
      expect(c.phase, RoutePhase.overview);
      expect(c.notices, hasLength(1));
      expect(c.takeChangeMessage(), contains('Thang máy L1–L3'));
      expect(c.takeChangeMessage(), isNull);
      c.dispose();
    });

    test('stops with the reason when the new blocks leave no way', () async {
      var version = 'v1';
      final source = FakeRouteSource();
      final c = controller(source, () => version);
      await c.findRoute();
      source.failWith = const RouteBlockedException(
        'ROUTE_BLOCKED',
        'Thang máy đang bảo trì. Chưa có đường khác.',
      );
      version = 'v2';

      await c.checkBlocks();

      expect(c.result, isNull);
      expect(c.status, RouteStatus.error);
      expect(c.phase, RoutePhase.setup);
      expect(c.errorMessage, contains('Chưa có đường khác'));
      c.dispose();
    });

    test('does not watch without a way to ask for the blocks', () async {
      final source = FakeRouteSource();
      final c = RouteController(
        buildingId: 'b1',
        destination: const RouteDestination(
          poiId: 'haidilao',
          name: 'Haidilao',
        ),
        dataSource: source,
      )..setStart(start);
      await c.findRoute();

      await c.checkBlocks();

      expect(source.asked, hasLength(1));
      c.dispose();
    });
  });

  group('closed place details', () {
    test('a POI says why it is closed', () {
      final detail = PoiDetail.fromJson({
        'poiId': 'p',
        'poiName': 'Phở 24',
        'closure': {
          'blockId': 'k',
          'reasonCode': 'CLEANING',
          'endTime': '2026-10-10T08:30:00Z',
        },
      });

      expect(detail.closure, isNotNull);
      expect(detail.closure!.sentence, contains('đang vệ sinh'));
      expect(
        PoiDetail.fromJson({'poiId': 'p', 'poiName': 'x'}).closure,
        isNull,
      );
    });
  });
}
