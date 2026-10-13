import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/navigation_log_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';

import 'support/fake_route_source.dart';

const _start = StartPoint(endpoint: PoiEndpoint('zara'), title: 'Zara');

/// Records the way-findings the controller logs; answers [id] to a start.
class _FakeLog implements NavigationLogSource {
  _FakeLog({this.id = 'N1'});

  String? id;
  final starts =
      <
        ({
          String buildingId,
          RouteEndpoint from,
          String destinationPoiId,
          RouteMode mode,
          double? distanceM,
          int? durationS,
          String? recommendationId,
        })
      >[];
  final ends = <(String, NavigationEnd)>[];

  @override
  Future<String?> start(
    String buildingId, {
    required RouteEndpoint from,
    required String destinationPoiId,
    required RouteMode mode,
    double? distanceM,
    int? durationS,
    String? recommendationId,
  }) async {
    starts.add((
      buildingId: buildingId,
      from: from,
      destinationPoiId: destinationPoiId,
      mode: mode,
      distanceM: distanceM,
      durationS: durationS,
      recommendationId: recommendationId,
    ));
    return id;
  }

  @override
  Future<void> end(String navigationLogId, NavigationEnd how) async {
    ends.add((navigationLogId, how));
  }
}

Future<RouteController> _onRoute(
  NavigationLogSource log, {
  FakeRouteSource? source,
  Future<String?> Function(String)? blocksVersion,
}) async {
  final controller = RouteController(
    buildingId: 'b1',
    destination: const RouteDestination(poiId: 'haidilao', name: 'Haidilao'),
    dataSource: source ?? FakeRouteSource(),
    navigationLog: log,
    blocksVersion: blocksVersion,
  )..setStart(_start);
  await controller.findRoute();
  return controller;
}

/// Walks every step to the last: the visitor has arrived.
void _walkToTheEnd(RouteController controller) {
  for (var i = 0; i < controller.stepCount; i++) {
    controller.next();
  }
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('RouteController logs the way-finding', () {
    test('nothing is logged before the guidance begins', () async {
      final log = _FakeLog();
      final controller = await _onRoute(log);
      controller.dispose();
      await _settle();

      expect(log.starts, isEmpty);
      expect(log.ends, isEmpty);
    });

    test('beginning opens it with the route the visitor saw', () async {
      final log = _FakeLog();
      final controller = await _onRoute(log)
        ..setMode(RouteMode.accessible);
      await controller.findRoute();

      controller.begin();
      await _settle();

      final started = log.starts.single;
      expect(started.buildingId, 'b1');
      expect((started.from as PoiEndpoint).poiId, 'zara');
      expect(started.destinationPoiId, 'haidilao');
      expect(started.mode, RouteMode.accessible);
      expect(started.distanceM, controller.result!.distanceM);
      expect(started.durationS, controller.result!.durationS);
    });

    test('arriving completes it', () async {
      final log = _FakeLog();
      final controller = await _onRoute(log)
        ..begin();

      _walkToTheEnd(controller);
      await _settle();

      expect(controller.phase, RoutePhase.arrived);
      expect(log.ends, [('N1', NavigationEnd.completed)]);
    });

    test('leaving after arriving closes nothing more', () async {
      final log = _FakeLog();
      final controller = await _onRoute(log)
        ..begin();
      _walkToTheEnd(controller);

      controller.previous();
      controller.dispose();
      await _settle();

      expect(log.ends, [('N1', NavigationEnd.completed)]);
    });

    test('leaving the screen during the guidance cancels it', () async {
      final log = _FakeLog();
      final controller = await _onRoute(log)
        ..begin();
      controller.next();

      controller.dispose();
      await _settle();

      expect(log.ends, [('N1', NavigationEnd.cancelled)]);
    });

    test(
      'back to the overview and beginning again is the same way-finding',
      () async {
        final log = _FakeLog();
        final controller = await _onRoute(log)
          ..begin();

        controller.backToOverview();
        controller.begin();
        _walkToTheEnd(controller);
        await _settle();

        expect(log.starts, hasLength(1));
        expect(log.ends, [('N1', NavigationEnd.completed)]);
      },
    );

    test(
      'another start cancels it, and the next guidance is a new one',
      () async {
        final log = _FakeLog();
        final controller = await _onRoute(log)
          ..begin();

        controller.setStart(
          const StartPoint(endpoint: PoiEndpoint('nike'), title: 'Nike'),
        );
        await _settle();
        expect(log.ends, [('N1', NavigationEnd.cancelled)]);

        log.id = 'N2';
        await controller.findRoute();
        controller.begin();
        _walkToTheEnd(controller);
        await _settle();

        expect(log.starts, hasLength(2));
        expect((log.starts.last.from as PoiEndpoint).poiId, 'nike');
        expect(log.ends.last, ('N2', NavigationEnd.completed));
      },
    );

    test('another mode cancels it', () async {
      final log = _FakeLog();
      final controller = await _onRoute(log)
        ..begin();

      controller.setMode(RouteMode.fewestTransfers);
      await _settle();

      expect(log.ends, [('N1', NavigationEnd.cancelled)]);
    });

    test('the same mode again changes nothing', () async {
      final log = _FakeLog();
      final controller = await _onRoute(log)
        ..begin();

      controller.setMode(controller.mode);
      await _settle();

      expect(log.ends, isEmpty);
    });

    test('a route remade around a new block is the same way-finding', () async {
      final log = _FakeLog();
      var version = 'v1';
      final source = FakeRouteSource();
      final controller =
          await _onRoute(
              log,
              source: source,
              blocksVersion: (_) async => version,
            )
            ..begin();

      version = 'v2';
      await controller.checkBlocks();
      await _settle();

      expect(controller.revision, 2);
      expect(log.ends, isEmpty);
      controller.dispose();
    });

    test('a route closed while walking cancels it', () async {
      final log = _FakeLog();
      var version = 'v1';
      final source = FakeRouteSource();
      final controller =
          await _onRoute(
              log,
              source: source,
              blocksVersion: (_) async => version,
            )
            ..begin();

      version = 'v2';
      source.failWith = const RouteException('ROUTE_BLOCKED', 'Đường đã đóng.');
      await controller.checkBlocks();
      await _settle();

      expect(controller.status, RouteStatus.error);
      expect(log.ends, [('N1', NavigationEnd.cancelled)]);
      controller.dispose();
    });

    test('nothing to close when the server logged nothing', () async {
      final log = _FakeLog(id: null);
      final controller = await _onRoute(log)
        ..begin();

      _walkToTheEnd(controller);
      controller.dispose();
      await _settle();

      expect(log.starts, hasLength(1));
      expect(log.ends, isEmpty);
    });

    test('closes after a slow start answers', () async {
      final answer = Completer<String?>();
      final log = _SlowLog(answer.future);
      final slow = await _onRoute(log)
        ..begin();

      slow.dispose();
      await _settle();
      expect(log.ends, isEmpty, reason: 'the id is not known yet');

      answer.complete('N9');
      await _settle();
      expect(log.ends, [('N9', NavigationEnd.cancelled)]);
    });

    test('without a log source nothing is sent', () async {
      final controller = RouteController(
        buildingId: 'b1',
        destination: const RouteDestination(
          poiId: 'haidilao',
          name: 'Haidilao',
        ),
        dataSource: FakeRouteSource(),
      )..setStart(_start);
      await controller.findRoute();

      controller.begin();
      _walkToTheEnd(controller);
      controller.dispose();

      expect(controller.phase, RoutePhase.arrived);
    });
  });

  group('ApiNavigationLogSource', () {
    late Dio dio;
    late List<RequestOptions> requests;
    late (int, Object?) Function(RequestOptions) reply;

    setUp(() {
      dio = Dio();
      requests = [];
      reply = (_) => (
        200,
        {
          'success': true,
          'data': {'navigationLogId': 'N1'},
        },
      );
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            final (status, body) = reply(options);
            if (status >= 400) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.badResponse,
                  response: Response(
                    requestOptions: options,
                    statusCode: status,
                    data: body,
                  ),
                ),
              );
            } else {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: status,
                  data: body,
                ),
              );
            }
          },
        ),
      );
    });

    tearDown(() => dio.close());

    test(
      'starts with where from, to which POI, how and the estimates',
      () async {
        final id = await ApiNavigationLogSource(dio).start(
          'b 1',
          from: const PointEndpoint(floorId: 'f1', x: 1.5, y: 2),
          destinationPoiId: 'haidilao',
          mode: RouteMode.accessible,
          distanceM: 120.5,
          durationS: 90,
        );

        expect(id, 'N1');
        final request = requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/api/v1/buildings/b%201/navigation-logs');
        expect(request.data, {
          'from': {
            'point': {'floorId': 'f1', 'x': 1.5, 'y': 2.0},
          },
          'destinationPoiId': 'haidilao',
          'mode': 'ACCESSIBLE',
          'distanceM': 120.5,
          'durationS': 90,
        });
      },
    );

    test('leaves out the estimates it does not have', () async {
      await ApiNavigationLogSource(dio).start(
        'b1',
        from: const PoiEndpoint('zara'),
        destinationPoiId: 'haidilao',
        mode: RouteMode.fastest,
      );

      expect(requests.single.data, {
        'from': {'poiId': 'zara'},
        'destinationPoiId': 'haidilao',
        'mode': 'FASTEST',
      });
    });

    test('no id when the server logged nothing', () async {
      reply = (_) => (
        200,
        {
          'success': true,
          'data': {'navigationLogId': null},
        },
      );

      expect(
        await ApiNavigationLogSource(dio).start(
          'b1',
          from: const PoiEndpoint('zara'),
          destinationPoiId: 'haidilao',
          mode: RouteMode.fastest,
        ),
        isNull,
      );
    });

    for (final status in [400, 401, 403, 404, 500]) {
      test('a start refused with $status gives no id and no error', () async {
        reply = (_) => (status, null);

        expect(
          await ApiNavigationLogSource(dio).start(
            'b1',
            from: const PoiEndpoint('zara'),
            destinationPoiId: 'haidilao',
            mode: RouteMode.fastest,
          ),
          isNull,
        );
      });
    }

    test('ends with how it ended', () async {
      await ApiNavigationLogSource(dio).end('N 1', NavigationEnd.completed);
      await ApiNavigationLogSource(dio).end('N2', NavigationEnd.cancelled);

      expect(requests[0].method, 'PATCH');
      expect(requests[0].path, '/api/v1/navigation-logs/N%201');
      expect(requests[0].data, {'status': 'COMPLETED'});
      expect(requests[1].data, {'status': 'CANCELLED'});
    });

    for (final status in [404, 409, 500]) {
      test('an end refused with $status throws nothing', () async {
        reply = (_) => (status, null);

        await ApiNavigationLogSource(dio).end('N1', NavigationEnd.completed);
      });
    }
  });
}

/// A log whose start answers when the test says.
class _SlowLog extends _FakeLog {
  _SlowLog(this.answer);
  final Future<String?> answer;

  @override
  Future<String?> start(
    String buildingId, {
    required RouteEndpoint from,
    required String destinationPoiId,
    required RouteMode mode,
    double? distanceM,
    int? durationS,
    String? recommendationId,
  }) => answer;
}
