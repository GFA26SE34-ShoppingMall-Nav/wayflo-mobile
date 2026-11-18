import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/route_remote_data_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';

import 'support/fake_route_source.dart';

const _start = StartPoint(
  endpoint: PoiEndpoint('zara'),
  title: 'Zara',
  subtitle: 'Tầng 1',
);

RouteController _controller(FakeRouteSource source) => RouteController(
  buildingId: 'b1',
  destination: const RouteDestination(poiId: 'haidilao', name: 'Haidilao'),
  dataSource: source,
);

void main() {
  test('shows the route while the block snapshot is still pending', () async {
    final snapshot = Completer<String?>();
    final source = FakeRouteSource();
    final controller = RouteController(
      buildingId: 'b1',
      destination: const RouteDestination(poiId: 'haidilao', name: 'Haidilao'),
      dataSource: source,
      blocksVersion: (_) => snapshot.future,
    )..setStart(_start);
    addTearDown(controller.dispose);

    final route = controller.findRoute();
    await Future<void>.delayed(Duration.zero);
    try {
      expect(controller.phase, RoutePhase.overview);
      expect(source.asked, hasLength(1));
    } finally {
      snapshot.complete('v1');
    }
    expect(await route, isTrue);
  });

  test('swapping sends the previous destination as the new start', () async {
    final source = FakeRouteSource();
    final controller = _controller(source)..setStart(_start);
    addTearDown(controller.dispose);
    controller.swapEndpoints();

    expect(controller.start?.title, 'Haidilao');
    expect(controller.destination.poiId, 'zara');
    expect(await controller.findRoute(), isTrue);
    expect(source.asked.single.from.toJson(), {'poiId': 'haidilao'});
    expect(source.asked.single.to.toJson(), {'poiId': 'zara'});
  });

  test('cannot search before a start is chosen', () async {
    final source = FakeRouteSource();
    final controller = _controller(source);

    expect(controller.canSearch, isFalse);
    expect(await controller.findRoute(), isFalse);
    expect(source.asked, isEmpty);
  });

  test(
    'asks for the route from the start to the destination in the chosen mode',
    () async {
      final source = FakeRouteSource();
      final controller = _controller(source)
        ..setStart(_start)
        ..setMode(RouteMode.accessible);

      expect(await controller.findRoute(), isTrue);

      final asked = source.asked.single;
      expect(asked.buildingId, 'b1');
      expect((asked.from as PoiEndpoint).poiId, 'zara');
      expect((asked.to as PoiEndpoint).poiId, 'haidilao');
      expect(asked.mode, RouteMode.accessible);
      expect(controller.status, RouteStatus.ready);
      expect(controller.phase, RoutePhase.overview);
      expect(controller.result, isNotNull);
    },
  );

  test('keeps the reason when there is no route', () async {
    final source = FakeRouteSource(
      failWith: const RouteException(
        'ROUTE_NOT_FOUND',
        'Không tìm thấy đường đi.',
      ),
    );
    final controller = _controller(source)..setStart(_start);

    expect(await controller.findRoute(), isFalse);

    expect(controller.status, RouteStatus.error);
    expect(controller.errorMessage, 'Không tìm thấy đường đi.');
    expect(controller.result, isNull);
    source.failWith = null;
    expect(await controller.findRoute(), isTrue);
    expect(controller.errorMessage, isNull);
  });

  test(
    'a start or a mode changed afterwards drops the route that was for the old one',
    () async {
      final controller = _controller(FakeRouteSource())..setStart(_start);
      await controller.findRoute();

      controller.setMode(RouteMode.avoidStairs);

      expect(controller.result, isNull);
      expect(controller.phase, RoutePhase.setup);
      expect(controller.status, RouteStatus.idle);
    },
  );

  test(
    'an answer that comes after the visitor changed their mind is ignored',
    () async {
      final controller = _controller(FakeRouteSource())..setStart(_start);

      final pending = controller.findRoute();
      controller.setMode(RouteMode.accessible);

      expect(await pending, isFalse);
      expect(controller.result, isNull);
      expect(controller.status, RouteStatus.idle);
    },
  );

  group('following the route', () {
    late RouteController controller;

    setUp(() async {
      controller = _controller(FakeRouteSource())..setStart(_start);
      await controller.findRoute();
    });

    test('goes step by step to the arrival', () {
      controller.begin();
      expect(controller.phase, RoutePhase.guidance);
      expect(controller.stepIndex, 0);
      expect(controller.stepCount, 4);
      expect(controller.currentStep!.kind, RouteStepKind.walk);

      controller
        ..next()
        ..next();
      expect(controller.currentStep!.text, 'Đi 40 m tại Tầng 2');
      expect(controller.onLastStep, isFalse);

      controller.next();
      expect(controller.currentStep!.kind, RouteStepKind.arrive);
      expect(controller.onLastStep, isTrue);

      controller.next();
      expect(controller.phase, RoutePhase.arrived);
    });

    test('goes back a step, and back from the arrival', () {
      controller
        ..begin()
        ..next()
        ..previous();
      expect(controller.stepIndex, 0);

      controller.previous(); // nothing before the first step
      expect(controller.stepIndex, 0);
      expect(controller.phase, RoutePhase.guidance);

      for (var i = 0; i < 4; i++) {
        controller.next();
      }
      expect(controller.phase, RoutePhase.arrived);
      controller.previous();
      expect(controller.phase, RoutePhase.guidance);
      expect(controller.onLastStep, isTrue);
    });

    test('returns to the overview', () {
      controller
        ..begin()
        ..next()
        ..backToOverview();

      expect(controller.phase, RoutePhase.overview);
      expect(controller.stepIndex, 0);
    });

    test('does not step before it has begun', () {
      controller.next();

      expect(controller.phase, RoutePhase.overview);
      expect(controller.stepIndex, 0);
    });
  });

  test('a route to a room asks for the room and logs nothing', () async {
    final source = FakeRouteSource();
    final controller =
        RouteController(
          buildingId: 'b1',
          destination: const RouteDestination(
            name: 'Nhà vệ sinh',
            to: SpaceEndpoint('wc-2'),
          ),
          dataSource: source,
        )..setStart(
          const StartPoint(endpoint: PoiEndpoint('katinat'), title: 'Katinat'),
        );

    expect(await controller.findRoute(), isTrue);
    expect((source.asked.single.to as SpaceEndpoint).spaceId, 'wc-2');
    controller.begin();
    expect(controller.phase, RoutePhase.guidance);
  });

  test('a route to a lift asks for its stop on that floor', () async {
    final source = FakeRouteSource();
    final controller =
        RouteController(
          buildingId: 'b1',
          destination: const RouteDestination(
            name: 'Thang máy A',
            floorTitle: 'Tầng 2',
            to: ConnectorStopEndpoint('stop-2'),
          ),
          dataSource: source,
        )..setStart(
          const StartPoint(endpoint: PoiEndpoint('katinat'), title: 'Katinat'),
        );

    expect(await controller.findRoute(), isTrue);
    final to = source.asked.single.to;
    expect(to, isA<ConnectorStopEndpoint>());
    expect(to.toJson(), {'connectorStopId': 'stop-2'});
  });

  group('switching the mode on the overview', () {
    const wheelchairOnly = {RouteMode.fastest, RouteMode.avoidStairs};

    Future<RouteController> onOverview(FakeRouteSource source) async {
      final controller = _controller(source)..setStart(_start);
      addTearDown(controller.dispose);
      expect(await controller.findRoute(), isTrue);
      return controller;
    }

    test('without the list every mode can be picked', () async {
      final controller = await onOverview(FakeRouteSource());

      expect(RouteMode.values.every(controller.isModeAvailable), isTrue);
    });

    test('another mode finds its route and stays on the overview', () async {
      final source = FakeRouteSource();
      final controller = await onOverview(source);
      final first = controller.result;
      final revision = controller.revision;
      source.byMode[RouteMode.avoidStairs] = twoFloorRoute(to: 'Lotteria');

      expect(await controller.switchMode(RouteMode.avoidStairs), isTrue);

      expect(source.asked.last.mode, RouteMode.avoidStairs);
      expect(controller.mode, RouteMode.avoidStairs);
      expect(controller.phase, RoutePhase.overview);
      expect(controller.result, isNot(same(first)));
      expect(controller.result!.to, 'Lotteria');
      expect(controller.revision, revision + 1);
      expect(controller.switchingTo, isNull);
    });

    test('a failure keeps the route and the mode it had', () async {
      final source = FakeRouteSource();
      final controller = await onOverview(source);
      final first = controller.result;
      source.byMode[RouteMode.avoidStairs] = const NetworkException();

      expect(await controller.switchMode(RouteMode.avoidStairs), isFalse);

      expect(controller.mode, RouteMode.fastest);
      expect(controller.result, same(first));
      expect(controller.phase, RoutePhase.overview);
      expect(controller.modeError, const NetworkException().message);
    });

    test('a mode found to have no route is greyed out', () async {
      final source = FakeRouteSource();
      final controller = await onOverview(source);
      source.byMode[RouteMode.accessible] = const RouteModeUnavailableException(
        'Không có đường chỉ dùng thang máy tới đây.',
        availableModes: wheelchairOnly,
      );

      expect(await controller.switchMode(RouteMode.accessible), isFalse);

      expect(controller.isModeAvailable(RouteMode.accessible), isFalse);
      expect(controller.mode, RouteMode.fastest);
      expect(controller.modeError, contains('thang máy'));
    });

    test('only the last mode tapped is kept', () async {
      final source = FakeRouteSource();
      final controller = await onOverview(source);
      final hold = source.holds[RouteMode.avoidStairs] = Completer<void>();
      source.byMode[RouteMode.accessible] = twoFloorRoute(to: 'Thang máy');

      final first = controller.switchMode(RouteMode.avoidStairs);
      expect(await controller.switchMode(RouteMode.accessible), isTrue);
      hold.complete();

      expect(await first, isFalse);
      expect(controller.mode, RouteMode.accessible);
      expect(controller.result!.to, 'Thang máy');
    });

    test('tapping the current mode again cancels the search', () async {
      final source = FakeRouteSource();
      final controller = await onOverview(source);
      final hold = source.holds[RouteMode.avoidStairs] = Completer<void>();

      final switching = controller.switchMode(RouteMode.avoidStairs);
      await controller.switchMode(RouteMode.fastest);
      expect(controller.switchingTo, isNull);
      hold.complete();

      expect(await switching, isFalse);
      expect(controller.mode, RouteMode.fastest);
    });

    test('setting off drops a mode still being looked for', () async {
      final source = FakeRouteSource();
      final controller = await onOverview(source);
      final first = controller.result;
      final hold = source.holds[RouteMode.avoidStairs] = Completer<void>();

      final switching = controller.switchMode(RouteMode.avoidStairs);
      controller.begin();
      hold.complete();

      expect(await switching, isFalse);
      expect(controller.phase, RoutePhase.guidance);
      expect(controller.result, same(first));
      expect(controller.mode, RouteMode.fastest);
    });

    test(
      'on setup, a mode with no route is greyed until the start changes',
      () async {
        final source = FakeRouteSource()
          ..byMode[RouteMode.accessible] = const RouteModeUnavailableException(
            'Không có đường chỉ dùng thang máy tới đây.',
            availableModes: wheelchairOnly,
          );
        final controller = _controller(source)
          ..setStart(_start)
          ..setMode(RouteMode.accessible);
        addTearDown(controller.dispose);

        expect(await controller.findRoute(), isFalse);
        expect(controller.errorMessage, contains('thang máy'));
        expect(controller.isModeAvailable(RouteMode.accessible), isFalse);

        controller.setMode(RouteMode.fastest);
        expect(controller.isModeAvailable(RouteMode.accessible), isFalse);

        controller.setStart(
          const StartPoint(endpoint: PoiEndpoint('katinat'), title: 'Katinat'),
        );
        expect(controller.isModeAvailable(RouteMode.accessible), isTrue);
      },
    );
  });
}
