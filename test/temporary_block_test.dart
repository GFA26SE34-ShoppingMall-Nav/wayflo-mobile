import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/blocks/data/models/block_models.dart';
import 'package:wayflo_mobile/features/blocks/presentation/controllers/staff_block_controller.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_operations_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/route_remote_data_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';

import 'support/fake_block_source.dart';
import 'support/fake_map_source.dart';
import 'support/fake_route_source.dart';

final _now = DateTime(2026, 10, 10, 10);

StaffBlockController _staff(FakeBlockSource blocks) => StaffBlockController(
  buildingId: 'b1',
  accountId: 'me',
  blocks: blocks,
  map: FakeMapSource(),
  clock: () => _now,
);

/// Answers every request with a canned status and body.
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

  group('staff closing things', () {
    test('lists only blocks in force and knows which are theirs', () async {
      final source = FakeBlockSource(
        blocks: [
          block(id: 'mine'),
          block(id: 'theirs', createdBy: 'boss'),
          block(id: 'old', phase: BlockPhase.cancelled),
        ],
      );
      final c = _staff(source);

      await c.load();

      expect(c.status, StaffBlockStatus.ready);
      expect(c.blocks.map((b) => b.blockId), ['mine', 'theirs']);
      expect(c.isMine(c.blocks[0]), isTrue);
      expect(c.isMine(c.blocks[1]), isFalse);
      expect(c.connectors, hasLength(1));
      expect(c.floors, hasLength(2));
    });

    test(
      'a shop alone is closed as its POI, the whole room as its space',
      () async {
        final source = FakeBlockSource();
        final c = _staff(source);
        await c.load();
        final spaces = await c.spacesOf(c.floors.first);
        final shop = spaces.firstWhere((s) => s.poiId == 'Zara');

        await c.closeRoom(
          shop,
          reason: BlockReason.cleaning,
          duration: BlockDuration.oneHour,
        );
        await c.closeRoom(
          shop,
          reason: BlockReason.cleaning,
          duration: BlockDuration.oneHour,
          wholeRoom: true,
        );

        expect(source.created[0].target, BlockTarget.poi);
        expect(source.created[0].targetId, 'Zara');
        expect(source.created[1].target, BlockTarget.space);
        expect(source.created[1].targetId, 'b');
        expect(source.created[0].endTime, _now.add(const Duration(hours: 1)));
      },
    );

    test('only rooms with a name or a shop are offered', () async {
      final c = _staff(FakeBlockSource());
      await c.load();

      final spaces = await c.spacesOf(c.floors.first);

      expect(spaces.map((s) => s.title), ['Highlands Coffee', 'Zara']);
    });

    test('a lift is closed whole or at one floor', () async {
      final source = FakeBlockSource();
      final c = _staff(source);
      await c.load();

      await c.closeConnector(
        FakeBlockSource.lift,
        reason: BlockReason.maintenance,
        duration: BlockDuration.fourHours,
      );
      await c.closeConnector(
        FakeBlockSource.lift,
        stop: FakeBlockSource.lift.stops.last,
        reason: BlockReason.maintenance,
        duration: BlockDuration.fourHours,
      );

      expect(source.created[0].target, BlockTarget.connector);
      expect(source.created[0].targetId, 'c1');
      expect(source.created[1].target, BlockTarget.connectorStop);
      expect(source.created[1].targetId, 's2');
    });

    test(
      'lifting and extending go through, and the list is read again',
      () async {
        final source = FakeBlockSource(blocks: [block(id: 'mine')]);
        final c = _staff(source);
        await c.load();

        expect(
          await c.extend(c.blocks.single, const Duration(hours: 1)),
          isNull,
        );
        expect(source.extended.single.endTime, DateTime(2026, 10, 10, 16, 30));

        expect(await c.lift(c.blocks.single), isNull);
        expect(source.cancelled, ['mine']);
        expect(c.blocks, isEmpty);
      },
    );

    test(
      'an extension of a block that is nearly over counts from now',
      () async {
        final source = FakeBlockSource(
          blocks: [
            block(
              id: 'mine',
              endTime: _now.subtract(const Duration(minutes: 5)),
            ),
          ],
        );
        final c = _staff(source);
        await c.load();

        await c.extend(c.blocks.single, const Duration(hours: 1));

        expect(
          source.extended.single.endTime,
          _now.add(const Duration(hours: 1)),
        );
      },
    );

    test('says what went wrong instead of throwing', () async {
      final source = FakeBlockSource()
        ..failWith = const ServerException('Không được.');
      final c = _staff(source);
      source.failWith = null;
      await c.load();
      source.failWith = const ServerException('Không được.');

      expect(
        await c.closeConnector(
          FakeBlockSource.lift,
          reason: BlockReason.other,
          duration: BlockDuration.halfHour,
        ),
        'Không được.',
      );
    });

    test('a failed load is shown and can be retried', () async {
      final source = FakeBlockSource()..failWith = const NetworkException();
      final c = _staff(source);

      await c.load();
      expect(c.status, StaffBlockStatus.error);

      source.failWith = null;
      await c.load();
      expect(c.status, StaffBlockStatus.ready);
    });
  });

  group('staff screen', () {
    testWidgets('shows what is closed and lets staff lift only their own', (
      tester,
    ) async {
      final source = FakeBlockSource(
        blocks: [
          block(id: 'mine', label: 'Thang máy L1–L3'),
          block(
            id: 'theirs',
            label: 'Phở 24',
            target: BlockTarget.poi,
            createdBy: 'boss',
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: StaffOperationsPage(
            building: const BuildingModel(
              id: 'b1',
              name: 'Vincom',
              address: '',
              latitude: 10,
              longitude: 106,
            ),
            accountId: 'me',
            onMap: () {},
            blocks: source,
            map: FakeMapSource(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Thang máy L1–L3'), findsOneWidget);
      expect(find.text('Phở 24'), findsOneWidget);
      expect(find.text('Chặn phòng / thang'), findsOneWidget);

      // Somebody else's block has no lift button.
      await tester.ensureVisible(find.text('Phở 24'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Phở 24'));
      await tester.pumpAndSettle();
      expect(find.text('Gỡ chặn'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Của tôi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Của tôi'));
      await tester.pumpAndSettle();
      expect(find.text('Phở 24'), findsNothing);

      await tester.ensureVisible(find.text('Thang máy L1–L3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thang máy L1–L3'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Gỡ chặn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gỡ chặn'));
      await tester.pumpAndSettle();

      expect(source.cancelled, ['mine']);
      expect(find.text('Thang máy L1–L3'), findsNothing);
    });

    testWidgets('closes a lift from the quick sheet', (tester) async {
      final source = FakeBlockSource();
      await tester.pumpWidget(
        MaterialApp(
          home: StaffOperationsPage(
            building: const BuildingModel(
              id: 'b1',
              name: 'Vincom',
              address: '',
              latitude: 10,
              longitude: 106,
            ),
            accountId: 'me',
            onMap: () {},
            blocks: source,
            map: FakeMapSource(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa có lối nào đang bị chặn'), findsOneWidget);

      await tester.tap(find.text('Chặn phòng / thang'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thang'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thang máy L1–L3'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Chặn ngay'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Chặn ngay'));
      await tester.pumpAndSettle();

      expect(source.created.single.target, BlockTarget.connector);
      expect(source.created.single.targetId, 'c1');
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
