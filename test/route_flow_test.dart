import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/indoor_map_ui.dart';
import 'support/indoor_directory_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

import 'support/fake_map_source.dart';
import 'support/fake_route_source.dart';

const _building = BuildingModel(
  id: 'test-building',
  name: 'Vincom Mega Mall',
  address: '161 Xa lộ Hà Nội',
  latitude: 10.8,
  longitude: 106.7,
);

// A Monday at ten: the fake POIs are open from 09:00 to 22:00 every day.
final _monday10 = DateTime(2026, 10, 5, 10);

Widget _app(
  FakeMapSource map,
  FakeRouteSource routes, {
  ValueChanged<Building3DController>? observe,
}) => MaterialApp(
  home: Building3DPage(
    building: _building,
    dataSource: map,
    routeDataSource: routes,
    defaultRouteMode: RouteMode.fastest,
    clock: () => _monday10,
    mapBuilder: (context, controller, onTap) {
      observe?.call(controller);
      return const ColoredBox(color: Colors.white, child: Text('map-surface'));
    },
  ),
);

/// The page opened over another one, so that leaving it can be seen.
Widget _appPushed(FakeMapSource map, FakeRouteSource routes) => MaterialApp(
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Building3DPage(
                building: _building,
                dataSource: map,
                routeDataSource: routes,
                defaultRouteMode: RouteMode.fastest,
                clock: () => _monday10,
                mapBuilder: (context, controller, onTap) => const ColoredBox(
                  color: Colors.white,
                  child: Text('map-surface'),
                ),
              ),
            ),
          ),
          child: const Text('mở bản đồ'),
        ),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

/// Opens the details of a POI from the list under the map.
Future<void> _openPoi(WidgetTester tester, String name) async {
  await openIndoorDirectory(tester);
  await tester.scrollUntilVisible(
    find.text(name),
    80,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

/// Chooses [name] as the place the route starts at.
Future<void> _chooseStart(WidgetTester tester, String name) async {
  await tester.scrollUntilVisible(
    find.text('Chọn địa điểm trong tòa nhà'),
    80,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Chọn địa điểm trong tòa nhà'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    '2D and 3D extend canvas behind transparent header while controls stay below it',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await _open(tester, _app(FakeMapSource(), FakeRouteSource()));
      for (final mode in ['2D', '3D']) {
        await tester.tap(find.byKey(const ValueKey('map-display-control')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(ValueKey('display-sheet-${mode.toLowerCase()}')),
        );
        await tester.pumpAndSettle();
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        expect(scaffold.extendBodyBehindAppBar, true);
        expect(find.byType(LiquidGlassSurface), findsWidgets);
        expect(
          tester.getTopLeft(find.text('map-surface')).dy,
          tester.getTopLeft(find.byType(Scaffold).first).dy,
        );
        await tester.tap(find.byTooltip('Đóng'));
        await tester.pumpAndSettle();
        expect(
          tester
              .getTopLeft(find.byKey(const ValueKey('map-display-control')))
              .dy,
          greaterThanOrEqualTo(
            tester.getBottomLeft(find.byType(IndoorMapHeader)).dy + 8,
          ),
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
  testWidgets(
    'event handoff selects exact POI, requires indoor start and completes only at arrival',
    (tester) async {
      final routes = FakeRouteSource();
      var completed = false;
      await _open(
        tester,
        MaterialApp(
          home: Building3DPage(
            building: _building,
            dataSource: FakeMapSource(),
            routeDataSource: routes,
            defaultRouteMode: RouteMode.fastest,
            initialPoiId: 'Haidilao',
            openDirectionsToInitialPoi: true,
            journeyTitle: 'Triển lãm',
            onJourneyCompleted: () => completed = true,
            mapBuilder: (_, _, _) => const ColoredBox(color: Colors.white),
          ),
        ),
      );
      expect(find.text('Quét mã QR tại tòa nhà'), findsOneWidget);
      expect(routes.asked, isEmpty);
      expect(completed, false);
      await _chooseStart(tester, 'Zara');
      await tester.tap(find.text('Xem lộ trình'));
      await tester.pumpAndSettle();
      expect((routes.asked.single.to as PoiEndpoint).poiId, 'Haidilao');
      expect((routes.asked.single.from as PoiEndpoint).poiId, 'Zara');
      await tester.tap(find.text('Bắt đầu'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Triển lãm · Bước'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.ensureVisible(
          find.byKey(const ValueKey('route-next-step')),
        );
        await tester.tap(find.byKey(const ValueKey('route-next-step')));
        await tester.pumpAndSettle();
      }
      expect(completed, false);
      await tester.tap(find.text('Đã đến nơi'));
      await tester.pumpAndSettle();
      expect(find.text('Bạn đã đến địa điểm tổ chức'), findsOneWidget);
      await tester.tap(find.text('Hoàn thành hành trình'));
      await tester.pumpAndSettle();
      expect(completed, true);
    },
  );
  testWidgets('2D and 3D share the route without making another API request', (
    tester,
  ) async {
    final routes = FakeRouteSource();
    Building3DController? map;
    await _open(tester, _app(FakeMapSource(), routes, observe: (c) => map = c));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    await _chooseStart(tester, 'Zara');
    await tester.tap(find.text('Xem lộ trình'));
    await tester.pumpAndSettle();
    final original = map!.route;
    expect(map!.selectedFloorId, isNull);
    expect(map!.view2D, isFalse);
    await tester.tap(find.byKey(const ValueKey('route-view-2d')));
    await tester.pumpAndSettle();
    expect(map!.view2D, isTrue);
    expect(map!.selectedFloorId, original!.floorIds.first);
    expect(map!.route, same(original));
    await tester.tap(find.byKey(const ValueKey('route-view-3d')));
    await tester.pumpAndSettle();
    expect(map!.view2D, isFalse);
    expect(map!.selectedFloorId, isNull);
    expect(map!.route, same(original));
    expect(routes.asked, hasLength(1));
    await tester.tap(find.text('Bắt đầu'));
    await tester.pumpAndSettle();
    expect(map!.view2D, isFalse);
    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await tester.pumpAndSettle();
    expect(map!.selectedFloorId, original.floorIds.first);
    await tester.tap(find.byKey(const ValueKey('map-display-control')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2D'));
    await tester.pumpAndSettle();
    expect(map!.view2D, isTrue);
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await tester.pumpAndSettle();
    expect(map!.selectedFloorId, original.floorIds.last);
    expect(routes.asked, hasLength(1));
    expect(tester.takeException(), isNull);
  });
  testWidgets('touching a POI shows its name, hours and the way there', (
    tester,
  ) async {
    await _open(tester, _app(FakeMapSource(), FakeRouteSource()));

    await _openPoi(tester, 'Zara');

    expect(find.text('Ẩm thực'), findsOneWidget);
    expect(find.text('Tầng 1'), findsOneWidget);
    expect(find.text('Đang mở cửa'), findsOneWidget);
    expect(find.text('09:00 – 22:00'), findsOneWidget);
    expect(find.text('Chỉ đường'), findsOneWidget);
    expect(find.text('Tìm phòng, cửa hàng, tiện ích'), findsNothing);
  });

  testWidgets('the POI sheet is dragged up for the rest of its details', (
    tester,
  ) async {
    await _open(tester, _app(FakeMapSource(), FakeRouteSource()));
    await _openPoi(tester, 'Zara');
    final sheet = find.byType(DraggableScrollableSheet);
    double height() => tester
        .getSize(find.descendant(of: sheet, matching: find.byType(ListView)))
        .height;
    final resting = height();

    double sheetTop() =>
        tester.getTopLeft(find.byKey(const ValueKey('poi-details-scroll'))).dy;
    final before = sheetTop();

    await tester.drag(
      find.byKey(const ValueKey('poi-details-scroll')),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();

    expect(height(), greaterThan(resting + 200));
    expect(sheetTop(), lessThan(before - 200));
    expect(find.text('Mô tả của Zara'), findsOneWidget);
    expect(find.text('Giờ mở cửa'), findsOneWidget);
    expect(find.textContaining('4.5'), findsOneWidget);
    expect(find.text('Chỉ đường'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('poi-details-scroll')),
      const Offset(0, 1200),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('poi-details-scroll')), findsNothing);
  });

  testWidgets('a POI whose details cannot be read can still be walked to', (
    tester,
  ) async {
    await _open(
      tester,
      _app(
        FakeMapSource(poiFailsWith: const NetworkException()),
        FakeRouteSource(),
      ),
    );

    await _openPoi(tester, 'Zara');

    expect(find.text(const NetworkException().message), findsOneWidget);
    expect(find.text('Zara'), findsOneWidget);
    expect(find.text('Chỉ đường'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('from a POI to the arrival, step by step', (tester) async {
    final routes = FakeRouteSource();
    await _open(tester, _app(FakeMapSource(), routes));
    await _openPoi(tester, 'Haidilao');

    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    expect(find.text('Điểm đến'), findsOneWidget);
    expect(find.text('Quét mã QR tại tòa nhà'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    await tester.tap(find.text('Chọn địa điểm trong tòa nhà'));
    await tester.pumpAndSettle();
    expect(find.text('Haidilao'), findsNothing);
    expect(find.text('Highlands Coffee'), findsOneWidget);
    await tester.tap(find.text('Zara'));
    await tester.pumpAndSettle();
    expect(find.text('Điểm xuất phát'), findsOneWidget);

    await tester.tap(find.text('Xem lộ trình'));
    await tester.pumpAndSettle();

    final asked = routes.asked.single;
    expect((asked.from as PoiEndpoint).poiId, 'Zara');
    expect((asked.to as PoiEndpoint).poiId, 'Haidilao');
    expect(asked.mode, RouteMode.fastest);

    await tester.drag(
      find.byKey(const ValueKey('route-sheet-gesture')),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('4 phút'), findsOneWidget);
    expect(find.textContaining('120 m'), findsOneWidget);
    expect(find.text('· 1 lần đổi tầng'), findsOneWidget);
    expect(find.text('Đi 80 m tại Tầng 1'), findsOneWidget);
    expect(find.textContaining('Dùng thang máy lên Tầng 2'), findsOneWidget);

    await tester.tap(find.text('Bắt đầu'));
    await tester.pumpAndSettle();
    expect(find.text('Bước 1/4 · Tầng 1'), findsOneWidget);
    expect(find.text('80 m'), findsOneWidget);
    expect(find.text('Đi 80 m tại Tầng 1'), findsOneWidget);
    expect(find.text('Trước'), findsNothing);

    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await tester.pumpAndSettle();
    expect(find.text('Bước 2/4 · Tầng 1'), findsOneWidget);
    expect(find.textContaining('Dùng thang máy lên Tầng 2'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await tester.pumpAndSettle();
    expect(find.text('Bước 3/4 · Tầng 2'), findsOneWidget);

    await tester.tap(find.text('Trước'));
    await tester.pumpAndSettle();
    expect(find.text('Bước 2/4 · Tầng 1'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await tester.pumpAndSettle();
    expect(find.text('Đã đến nơi'), findsOneWidget);
    await tester.tap(find.text('Đã đến nơi'));
    await tester.pumpAndSettle();

    expect(find.text('Bạn đã đến Haidilao'), findsOneWidget);
    await tester.tap(find.text('Hoàn thành'));
    await tester.pumpAndSettle();

    expect(find.text('Chỉ đường'), findsOneWidget);
    expect(find.text('Bạn đã đến Haidilao'), findsNothing);
  });

  testWidgets('says when the route ends beside the place', (tester) async {
    final routes = FakeRouteSource(result: twoFloorRoute(arrival: 'beside'));
    await _open(tester, _app(FakeMapSource(), routes));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    await _chooseStart(tester, 'Zara');
    await tester.tap(find.text('Xem lộ trình'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('route-sheet-expand')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bản vẽ không có lối vào'), findsOneWidget);
  });

  testWidgets('the mode chosen is the mode asked for', (tester) async {
    final routes = FakeRouteSource();
    await _open(tester, _app(FakeMapSource(), routes));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    await _chooseStart(tester, 'Zara');

    await tester.tap(find.text('Không bậc thang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem lộ trình'));
    await tester.pumpAndSettle();

    expect(routes.asked.single.mode, RouteMode.accessible);
  });

  testWidgets('a route that cannot be made shows why and can be retried', (
    tester,
  ) async {
    final routes = FakeRouteSource(
      failWith: const RouteException(
        'ROUTE_NOT_FOUND',
        'Không tìm thấy đường đi giữa hai địa điểm này.',
      ),
    );
    await _open(tester, _app(FakeMapSource(), routes));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    await _chooseStart(tester, 'Zara');

    await tester.tap(find.text('Xem lộ trình'));
    await tester.pumpAndSettle();

    expect(
      find.text('Không tìm thấy đường đi giữa hai địa điểm này.'),
      findsOneWidget,
    );
    expect(find.text('Thử lại'), findsOneWidget);
    expect(find.text('Bắt đầu'), findsNothing);

    routes.failWith = null;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Bắt đầu'), findsOneWidget);
  });

  testWidgets('scanning a QR code is offered, and opens the scanner', (
    tester,
  ) async {
    await _open(tester, _app(FakeMapSource(), FakeRouteSource()));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();

    expect(find.text('Sắp có'), findsNothing);
    expect(find.text('Quét mã QR tại tòa nhà'), findsOneWidget);
  });

  testWidgets('Back leaves the route, then the POI, then the page', (
    tester,
  ) async {
    final routes = FakeRouteSource();
    await _open(tester, _appPushed(FakeMapSource(), routes));
    await tester.tap(find.text('mở bản đồ'));
    await tester.pumpAndSettle();
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    await _chooseStart(tester, 'Zara');
    await tester.tap(find.text('Xem lộ trình'));
    await tester.pumpAndSettle();
    expect(find.text('Bắt đầu'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng lộ trình'));
    await tester.pumpAndSettle();
    expect(find.text('Bắt đầu'), findsNothing);
    expect(find.text('Chỉ đường'), findsOneWidget); // the POI is still open

    await tester.tap(find.byTooltip('Đóng thông tin địa điểm'));
    await tester.pumpAndSettle();
    expect(find.text('Chỉ đường'), findsNothing);
    expect(find.text('Tìm cửa hàng, tiện ích'), findsOneWidget);

    await tester.tap(find.byTooltip('Quay lại tòa nhà'));
    await tester.pumpAndSettle();
    expect(find.byType(Building3DPage), findsNothing);
  });

  testWidgets('leaving the setup page without a route drops the way-finding', (
    tester,
  ) async {
    await _open(tester, _app(FakeMapSource(), FakeRouteSource()));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();

    expect(find.text('Điểm đến'), findsNothing);
    expect(find.text('Chỉ đường'), findsOneWidget);
  });

  testWidgets('guidance back asks before stopping and keeps the POI context', (
    tester,
  ) async {
    await _open(tester, _app(FakeMapSource(), FakeRouteSource()));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    expect(find.text('Thiết lập lộ trình'), findsOneWidget);
    await _chooseStart(tester, 'Zara');
    await tester.tap(find.text('Xem lộ trình'));
    await tester.pumpAndSettle();
    expect(find.text('Lộ trình trong nhà'), findsNothing);
    expect(find.byTooltip('Đóng lộ trình'), findsOneWidget);
    await tester.tap(find.text('Bắt đầu'));
    await tester.pumpAndSettle();
    expect(find.text('Chỉ đường trong nhà'), findsNothing);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Dừng chỉ đường?'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục đi'));
    await tester.pumpAndSettle();
    expect(find.text('Tiếp theo'), findsOneWidget);
    await tester.tap(find.text('Dừng'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Dừng chỉ đường'));
    await tester.pumpAndSettle();
    expect(find.text('Tiếp theo'), findsNothing);
    expect(find.text('Chỉ đường'), findsOneWidget);
    expect(find.byType(Building3DPage), findsOneWidget);
  });

  testWidgets('every screen fits a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(FakeMapSource(), FakeRouteSource()));
    await tester.pumpAndSettle();

    await _openPoi(tester, 'Haidilao');
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _chooseStart(tester, 'Zara');
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Xem lộ trình'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Bắt đầu'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 4; i++) {
      await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
      await tester.tap(find.byKey(const ValueKey('route-next-step')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Bạn đã đến Haidilao'), findsOneWidget);
  });
}
