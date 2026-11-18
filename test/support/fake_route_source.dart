import 'dart:async';

import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/route_remote_data_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';

/// A route over two floors: walk on f1, take the elevator, walk on f2.
RouteResult twoFloorRoute({
  String from = 'Zara',
  String to = 'Haidilao',
  String arrival = 'inside',
  List<RouteNotice> notices = const [],
  Set<RouteMode>? availableModes,
}) => RouteResult(
  from: from,
  to: to,
  arrival: arrival,
  notices: notices,
  availableModes: availableModes,
  distanceM: 120,
  durationS: 200,
  legs: const [
    RouteLeg(
      floorId: 'f1',
      distanceM: 80,
      coordinates: [
        [0, 0],
        [10, 0],
        [10, 5],
      ],
    ),
    RouteLeg(
      floorId: 'f2',
      distanceM: 40,
      coordinates: [
        [10, 5],
        [20, 5],
      ],
    ),
  ],
  transitions: const [
    RouteTransition(
      type: 'elevator',
      fromFloorId: 'f1',
      toFloorId: 'f2',
      afterLeg: 0,
    ),
  ],
  steps: const [
    RouteStep(
      kind: RouteStepKind.walk,
      text: 'Đi 80 m tại Tầng 1',
      floorId: 'f1',
      distanceM: 80,
    ),
    RouteStep(
      kind: RouteStepKind.vertical,
      text: 'Dùng thang máy lên Tầng 2',
      floorId: 'f1',
      rideType: 'elevator',
    ),
    RouteStep(
      kind: RouteStepKind.walk,
      text: 'Đi 40 m tại Tầng 2',
      floorId: 'f2',
      distanceM: 40,
    ),
    RouteStep(kind: RouteStepKind.arrive, text: 'Đến Haidilao', floorId: 'f2'),
  ],
);

/// Answers every route with [result], or fails with [failWith]; remembers what it was asked.
class FakeRouteSource extends RouteRemoteDataSource {
  FakeRouteSource({RouteResult? result, this.failWith})
    : result = result ?? twoFloorRoute(),
      super(Dio());

  final RouteResult result;

  /// Answers the next requests with this instead of [result] (a block started, say).
  RouteResult? next;
  AppException? failWith;

  final byMode = <RouteMode, Object>{};

  final holds = <RouteMode, Completer<void>>{};
  final asked =
      <
        ({
          String buildingId,
          RouteEndpoint from,
          RouteEndpoint to,
          RouteMode mode,
        })
      >[];

  @override
  Future<RouteResult> findRoute(
    String buildingId, {
    required RouteEndpoint from,
    required RouteEndpoint to,
    RouteMode mode = RouteMode.fastest,
  }) async {
    asked.add((buildingId: buildingId, from: from, to: to, mode: mode));
    final hold = holds[mode];
    if (hold != null) await hold.future;
    final answer = byMode[mode];
    if (answer is AppException) throw answer;
    if (answer is RouteResult) return answer;
    if (failWith != null) throw failWith!;
    return next ?? result;
  }
}

RouteController idleRouteController() => RouteController(
  buildingId: 'b',
  destination: const RouteDestination(poiId: 'p', name: 'Haidilao'),
  dataSource: FakeRouteSource(),
);
