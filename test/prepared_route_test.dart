import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';

import 'support/fake_map_source.dart';
import 'support/fake_route_source.dart';

const _building = BuildingModel(
  id: 'test-building',
  name: 'Vincom Mega Mall',
  address: '161 Xa lộ Hà Nội',
  latitude: 10.8,
  longitude: 106.7,
);

/// What the assistant hands over: the visitor stands at Zara and goes to Haidilao, by lift.
const _prepared = PreparedRoute(
  destination: RouteDestination(
    poiId: 'Haidilao',
    name: 'Haidilao',
    floorTitle: 'Tầng 2',
  ),
  start: StartPoint(endpoint: PoiEndpoint('Zara'), title: 'cạnh Zara'),
  mode: RouteMode.accessible,
);

Future<Building3DController?> _open(
  WidgetTester tester,
  FakeRouteSource routes,
) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  Building3DController? map;
  await tester.pumpWidget(
    MaterialApp(
      home: Building3DPage(
        building: _building,
        dataSource: FakeMapSource(),
        routeDataSource: routes,
        preparedRoute: _prepared,
        clock: () => DateTime(2026, 10, 5, 10),
        mapBuilder: (context, controller, onTap) {
          map = controller;
          return const ColoredBox(
            color: Colors.white,
            child: Text('map-surface'),
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return map;
}

void main() {
  testWidgets(
    'a route worked out in chat opens drawn on the map, without the setup page',
    (tester) async {
      final routes = FakeRouteSource();
      final map = await _open(tester, routes);

      final asked = routes.asked.single;
      expect((asked.from as PoiEndpoint).poiId, 'Zara');
      expect((asked.to as PoiEndpoint).poiId, 'Haidilao');
      expect(asked.mode, RouteMode.accessible);
      expect(map!.route, isNotNull);
      expect(find.text('Chọn địa điểm trong tòa nhà'), findsNothing);
      expect(find.text('Bắt đầu'), findsWidgets);
    },
  );

  testWidgets('when the route cannot be found now the setup page opens', (
    tester,
  ) async {
    final routes = FakeRouteSource(
      failWith: const RouteException(
        'ROUTE_NOT_FOUND',
        'Không tìm thấy đường đi.',
      ),
    );
    final map = await _open(tester, routes);

    expect(routes.asked, hasLength(1));
    expect(map!.route, isNull);
    expect(find.text('Chọn địa điểm trong tòa nhà'), findsOneWidget);
  });
}
