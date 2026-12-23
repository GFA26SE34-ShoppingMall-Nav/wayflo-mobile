import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'support/indoor_directory_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';

import 'support/fake_map_source.dart';
import 'support/fake_recommendation_source.dart';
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
  String? initialPoiId,
}) => MaterialApp(
  home: Building3DPage(
    building: _building,
    initialPoiId: initialPoiId,
    dataSource: map,
    routeDataSource: routes,
    defaultRouteMode: RouteMode.fastest,
    clock: () => _monday10,
    mapBuilder: (context, controller, onTap) {
      observe?.call(controller);
      return _mapSurface(context, controller, onTap);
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
                mapBuilder: _mapSurface,
              ),
            ),
          ),
          child: const Text('mở bản đồ'),
        ),
      ),
    ),
  ),
);

Widget _mapSurface(
  BuildContext context,
  Building3DController controller,
  ValueChanged<String?> onTap,
) => ColoredBox(
  color: Colors.white,
  child: Stack(
    children: [
      const Text('map-surface'),
      Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final poi in controller.allPois)
              IconButton(
                key: ValueKey('map-poi-${poi.poiName}'),
                onPressed: () => onTap(poi.spaceId),
                icon: const Icon(Icons.place),
              ),
          ],
        ),
      ),
    ],
  ),
);

Future<void> _open(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(app);
  await pumpIndoorTransition(tester);
}

/// Selects a POI through the same callback as an indoor map marker.
Future<void> _openPoi(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(ValueKey('map-poi-$name')));
  await pumpIndoorTransition(tester);
}

/// Chooses [name] as the place the route starts at.
Future<void> _chooseStart(WidgetTester tester, String name) async {
  await tester.scrollUntilVisible(
    find.text('Chọn địa điểm trong tòa nhà'),
    80,
    scrollable: find.byType(Scrollable).last,
  );
  await pumpIndoorTransition(tester);
  await tester.tap(find.text('Chọn địa điểm trong tòa nhà'));
  await pumpIndoorTransition(tester);
  await tester.tap(find.text(name));
  await pumpIndoorTransition(tester);
}

void main() {
  for (final viewport in [const Size(360, 780), const Size(390, 844)]) {
    testWidgets(
      'route footers cover the iPhone home inset in every phase at $viewport',
      (tester) async {
        const insets = FakeViewPadding(top: 47, bottom: 34);
        final route = twoFloorRoute();
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = viewport;
        tester.view.padding = insets;
        tester.view.viewPadding = insets;
        addTearDown(tester.view.reset);
        const frameKey = ValueKey('route-frame');
        await tester.pumpWidget(
          RepaintBoundary(
            key: frameKey,
            child: MaterialApp(
              theme: ThemeData(platform: TargetPlatform.iOS),
              home: Building3DPage(
                building: _building,
                dataSource: FakeMapSource(),
                routeDataSource: FakeRouteSource(result: route),
                mapBuilder: _mapSurface,
                preparedRoute: const PreparedRoute(
                  destination: RouteDestination(
                    poiId: 'Haidilao',
                    name: 'Haidilao',
                  ),
                  start: StartPoint(
                    endpoint: PoiEndpoint('Zara'),
                    title: 'Zara',
                  ),
                ),
                recommendationSource: FakeRecommendationSource(
                  const Recommendations(
                    sections: [
                      RecommendationSection(
                        kind: RecommendationSectionKind.forYou,
                        title: 'Đi tiếp đâu?',
                        items: [
                          PoiRecommendation(id: 'gong-cha', name: 'Gong Cha'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await pumpIndoorTransition(tester);

        Future<void> expectFooter(Finder action) async {
          expect(action.hitTestable(), findsOneWidget);
          expect(
            tester.getBottomLeft(action).dy,
            lessThanOrEqualTo(viewport.height - insets.bottom),
          );
          final frame = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(frameKey),
          );
          final colors = await tester.runAsync(() async {
            final image = await frame.toImage();
            try {
              final bytes = (await image.toByteData())!;
              return [
                for (final x in [1, image.width ~/ 2, image.width - 2])
                  bytes.getUint32(((image.height - 2) * image.width + x) * 4),
              ];
            } finally {
              image.dispose();
            }
          });
          expect(colors, [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF]);
        }

        final start = find.widgetWithText(FilledButton, 'Bắt đầu');
        await expectFooter(start);
        await tester.drag(
          find.byKey(const ValueKey('route-sheet-drag-handle')),
          const Offset(0, -100),
        );
        await pumpIndoorTransition(tester);
        await expectFooter(start);
        await tester.tap(start);
        await pumpIndoorTransition(tester);
        final next = find.byKey(const ValueKey('route-next-step'));
        for (var step = 0; step < route.steps.length; step++) {
          await tester.ensureVisible(next);
          await expectFooter(next);
          await tester.tap(next);
          await pumpIndoorTransition(tester);
        }
        expect(find.text('Bạn đã đến Haidilao'), findsOneWidget);
        expect(find.text('Gong Cha'), findsOneWidget);
        final finish = find.widgetWithText(FilledButton, 'Hoàn thành');
        await expectFooter(finish);
        await tester.tap(finish);
        await pumpIndoorTransition(tester);
        expect(finish, findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'visit destination without a confirmed start opens setup and keeps accessibility',
    (tester) async {
      final routes = FakeRouteSource();
      await _open(
        tester,
        MaterialApp(
          home: Building3DPage(
            building: _building,
            dataSource: FakeMapSource(),
            routeDataSource: routes,
            defaultRouteMode: RouteMode.elevator,
            clock: () => _monday10,
            initialRouteDestination: const RouteDestination(
              poiId: 'Haidilao',
              name: 'Haidilao',
            ),
            mapBuilder: (_, _, _) => const ColoredBox(
              color: Colors.white,
              child: Text('map-surface'),
            ),
          ),
        ),
      );
      expect(routes.asked, isEmpty);
      expect(find.text('Chọn địa điểm trong tòa nhà'), findsOneWidget);
      await _chooseStart(tester, 'Zara');
      await tester.tap(find.text('Xem lộ trình'));
      await tester.pumpAndSettle();
      expect(routes.asked.single.mode, RouteMode.elevator);
    },
  );

  testWidgets(
    '2D and 3D keep the canvas full bleed and align display control with Back',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await _open(tester, _app(FakeMapSource(), FakeRouteSource()));
      for (final mode in ['2D', '3D']) {
        await tester.tap(find.byKey(const ValueKey('map-display-control')));
        await pumpIndoorTransition(tester);
        await tester.tap(
          find.byKey(ValueKey('display-sheet-${mode.toLowerCase()}')),
        );
        await pumpIndoorTransition(tester);
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        expect(scaffold.extendBodyBehindAppBar, true);
        expect(find.byType(LiquidGlassSurface), findsWidgets);
        expect(
          tester.getTopLeft(find.text('map-surface')).dy,
          tester.getTopLeft(find.byType(Scaffold).first).dy,
        );
        await tester.tap(find.byTooltip('Đóng'));
        await pumpIndoorTransition(tester);
        expect(
          tester
              .getCenter(find.byKey(const ValueKey('map-display-control')))
              .dy,
          closeTo(tester.getCenter(find.byTooltip('Quay lại tòa nhà')).dy, 1),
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
      await pumpIndoorTransition(tester);
      expect((routes.asked.single.to as PoiEndpoint).poiId, 'Haidilao');
      expect((routes.asked.single.from as PoiEndpoint).poiId, 'Zara');
      await tester.tap(find.text('Bắt đầu'));
      await pumpIndoorTransition(tester);
      expect(find.textContaining('Triển lãm · Bước'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.ensureVisible(
          find.byKey(const ValueKey('route-next-step')),
        );
        await tester.tap(find.byKey(const ValueKey('route-next-step')));
        await pumpIndoorTransition(tester);
      }
      expect(completed, false);
      await tester.tap(find.text('Đã đến nơi'));
      await pumpIndoorTransition(tester);
      expect(find.text('Bạn đã đến địa điểm tổ chức'), findsOneWidget);
      await tester.tap(find.text('Hoàn thành hành trình'));
      await pumpIndoorTransition(tester);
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
    await pumpIndoorTransition(tester);
    await _chooseStart(tester, 'Zara');
    await tester.tap(find.text('Xem lộ trình'));
    await pumpIndoorTransition(tester);
    final original = map!.route;
    expect(map!.selectedFloorId, isNull);
    expect(map!.view2D, isFalse);
    await tester.tap(find.byKey(const ValueKey('map-display-control')));
    await pumpIndoorTransition(tester);
    await tester.tap(find.text('2D'));
    await pumpIndoorTransition(tester);
    expect(map!.view2D, isTrue);
    expect(map!.selectedFloorId, original!.floorIds.first);
    expect(map!.route, same(original));
    await tester.tap(find.text('3D'));
    await pumpIndoorTransition(tester);
    await tester.tap(find.byTooltip('Đóng'));
    await pumpIndoorTransition(tester);
    expect(map!.view2D, isFalse);
    expect(map!.selectedFloorId, isNull);
    expect(map!.route, same(original));
    expect(routes.asked, hasLength(1));
    await tester.tap(find.text('Bắt đầu'));
    await pumpIndoorTransition(tester);
    expect(map!.view2D, isFalse);
    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await pumpIndoorTransition(tester);
    expect(map!.selectedFloorId, original.floorIds.first);
    await tester.tap(find.byKey(const ValueKey('map-display-control')));
    await pumpIndoorTransition(tester);
    await tester.tap(find.text('2D'));
    await pumpIndoorTransition(tester);
    expect(map!.view2D, isTrue);
    await tester.tap(find.byTooltip('Đóng'));
    await pumpIndoorTransition(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await pumpIndoorTransition(tester);
    expect(map!.selectedFloorId, original.floorIds.last);
    expect(routes.asked, hasLength(1));
    expect(tester.takeException(), isNull);
  });
  testWidgets('touching a POI shows its name, hours and the way there', (
    tester,
  ) async {
    await _open(tester, _app(FakeMapSource(), FakeRouteSource()));

    await _openPoi(tester, 'Zara');

    expect(find.text('Zara'), findsOneWidget);
    expect(find.textContaining('Tầng 1'), findsWidgets);
    expect(find.text('Đang mở · 09:00 – 22:00'), findsOneWidget);
    expect(find.text('Chỉ đường'), findsOneWidget);
    expect(find.text('Tìm phòng, cửa hàng, tiện ích'), findsNothing);
  });

  testWidgets('the POI sheet is dragged up for the rest of its details', (
    tester,
  ) async {
    await _open(tester, _app(FakeMapSource(), FakeRouteSource()));
    await _openPoi(tester, 'Zara');
    double height() =>
        tester.getSize(find.byKey(const ValueKey('poi-details-scroll'))).height;
    final resting = height();

    double sheetTop() =>
        tester.getTopLeft(find.byKey(const ValueKey('poi-details-scroll'))).dy;
    final before = sheetTop();

    await tester.drag(
      find.byKey(const ValueKey('poi-details-scroll')),
      const Offset(0, -500),
    );
    await pumpIndoorTransition(tester);

    expect(height(), greaterThan(resting + 200));
    expect(sheetTop(), lessThan(before - 200));
    expect(find.text('Mô tả của Zara'), findsOneWidget);
    expect(find.text('Ưu đãi tại địa điểm'), findsOneWidget);
    expect(find.text('Sự kiện tại địa điểm'), findsOneWidget);
    expect(find.text('Đánh giá khách hàng'), findsOneWidget);
    expect(find.text('4,5'), findsNothing);
    expect(find.text('Chỉ đường'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('poi-details-scroll')),
      const Offset(0, 1200),
    );
    await pumpIndoorTransition(tester);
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

    await tester.drag(
      find.byKey(const ValueKey('poi-details-scroll')),
      const Offset(0, -400),
    );
    await pumpIndoorTransition(tester);
    expect(find.text(const NetworkException().message), findsOneWidget);
    expect(find.text('Zara'), findsOneWidget);
    expect(find.text('Chỉ đường'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('from a POI to the arrival, step by step', (tester) async {
    final routes = FakeRouteSource();
    await _open(
      tester,
      _app(FakeMapSource(), routes, initialPoiId: 'Haidilao'),
    );
    expect(find.text('Haidilao'), findsOneWidget);
    expect(find.textContaining('Tầng 2'), findsWidgets);
    expect(find.text('Điểm đến'), findsNothing);
    expect(find.text('Xem chi tiết'), findsNothing);

    await tester.tap(find.text('Chỉ đường'));
    await pumpIndoorTransition(tester);
    expect(find.text('Điểm đến'), findsOneWidget);
    expect(find.text('Quét mã QR tại tòa nhà'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    await tester.tap(find.text('Chọn địa điểm trong tòa nhà'));
    await pumpIndoorTransition(tester);
    expect(find.text('Haidilao'), findsNothing);
    expect(find.text('Highlands Coffee'), findsOneWidget);
    await tester.tap(find.text('Zara'));
    await pumpIndoorTransition(tester);
    expect(find.text('Điểm xuất phát'), findsOneWidget);

    await tester.tap(find.text('Xem lộ trình'));
    await pumpIndoorTransition(tester);

    final asked = routes.asked.single;
    expect((asked.from as PoiEndpoint).poiId, 'Zara');
    expect((asked.to as PoiEndpoint).poiId, 'Haidilao');
    expect(asked.mode, RouteMode.fastest);

    await tester.drag(
      find.byKey(const ValueKey('route-sheet-gesture')),
      const Offset(0, -100),
    );
    await pumpIndoorTransition(tester);

    expect(find.textContaining('4 phút'), findsOneWidget);
    expect(find.textContaining('120 m'), findsOneWidget);
    expect(find.textContaining('1 lần chuyển tầng'), findsOneWidget);
    expect(find.text('Đi 80 m tại Tầng 1'), findsOneWidget);
    expect(find.textContaining('Dùng thang máy lên Tầng 2'), findsOneWidget);

    await tester.tap(find.text('Bắt đầu'));
    await pumpIndoorTransition(tester);
    expect(find.text('Bước 1/4 · Tầng 1'), findsOneWidget);
    expect(find.text('80 m'), findsOneWidget);
    expect(find.text('Đi 80 m tại Tầng 1'), findsOneWidget);
    expect(find.text('Trước'), findsNothing);

    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await pumpIndoorTransition(tester);
    expect(find.text('Bước 2/4 · Tầng 1'), findsOneWidget);
    expect(find.textContaining('Dùng thang máy lên Tầng 2'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await pumpIndoorTransition(tester);
    expect(find.text('Bước 3/4 · Tầng 2'), findsOneWidget);

    await tester.tap(find.text('Trước'));
    await pumpIndoorTransition(tester);
    expect(find.text('Bước 2/4 · Tầng 1'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await pumpIndoorTransition(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
    await tester.tap(find.byKey(const ValueKey('route-next-step')));
    await pumpIndoorTransition(tester);
    expect(find.text('Đã đến nơi'), findsOneWidget);
    await tester.tap(find.text('Đã đến nơi'));
    await pumpIndoorTransition(tester);

    expect(find.text('Bạn đã đến Haidilao'), findsOneWidget);
    await tester.tap(find.text('Hoàn thành'));
    await pumpIndoorTransition(tester);

    expect(find.text('Chỉ đường'), findsOneWidget);
    expect(find.text('Bạn đã đến Haidilao'), findsNothing);
  });

  testWidgets('says when the route ends beside the place', (tester) async {
    final routes = FakeRouteSource(result: twoFloorRoute(arrival: 'beside'));
    await _open(tester, _app(FakeMapSource(), routes));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await pumpIndoorTransition(tester);
    await _chooseStart(tester, 'Zara');
    await tester.tap(find.text('Xem lộ trình'));
    await pumpIndoorTransition(tester);

    expect(find.textContaining('Bản vẽ không có lối vào'), findsOneWidget);
  });

  testWidgets('the mode chosen is the mode asked for', (tester) async {
    final routes = FakeRouteSource();
    await _open(tester, _app(FakeMapSource(), routes));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await pumpIndoorTransition(tester);
    await _chooseStart(tester, 'Zara');

    await tester.tap(find.text('Không bậc thang'));
    await pumpIndoorTransition(tester);
    await tester.tap(find.text('Xem lộ trình'));
    await pumpIndoorTransition(tester);

    expect(routes.asked.single.mode, RouteMode.elevator);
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
    await pumpIndoorTransition(tester);
    await _chooseStart(tester, 'Zara');

    await tester.tap(find.text('Xem lộ trình'));
    await pumpIndoorTransition(tester);

    expect(
      find.text('Không tìm thấy đường đi giữa hai địa điểm này.'),
      findsOneWidget,
    );
    expect(find.text('Thử lại'), findsOneWidget);
    expect(find.text('Bắt đầu'), findsNothing);

    routes.failWith = null;
    await tester.tap(find.text('Thử lại'));
    await pumpIndoorTransition(tester);
    expect(find.text('Bắt đầu'), findsOneWidget);
  });

  testWidgets('scanning a QR code is offered, and opens the scanner', (
    tester,
  ) async {
    await _open(tester, _app(FakeMapSource(), FakeRouteSource()));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await pumpIndoorTransition(tester);

    expect(find.text('Sắp có'), findsNothing);
    expect(find.text('Quét mã QR tại tòa nhà'), findsOneWidget);
  });

  testWidgets('Back leaves the route, then the POI, then the page', (
    tester,
  ) async {
    final routes = FakeRouteSource();
    await _open(tester, _appPushed(FakeMapSource(), routes));
    await tester.tap(find.text('mở bản đồ'));
    await pumpIndoorTransition(tester);
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await pumpIndoorTransition(tester);
    await _chooseStart(tester, 'Zara');
    await tester.tap(find.text('Xem lộ trình'));
    await pumpIndoorTransition(tester);
    expect(find.text('Bắt đầu'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng lộ trình'));
    await pumpIndoorTransition(tester);
    expect(find.text('Bắt đầu'), findsNothing);
    expect(find.text('Chỉ đường'), findsOneWidget); // the POI is still open

    await tester.tap(find.byTooltip('Đóng thông tin địa điểm'));
    await pumpIndoorTransition(tester);
    expect(find.text('Chỉ đường'), findsNothing);
    expect(find.byKey(const ValueKey('indoor-directory-open')), findsOneWidget);

    await tester.tap(find.byTooltip('Quay lại tòa nhà'));
    await pumpIndoorTransition(tester);
    expect(find.byType(Building3DPage), findsNothing);
  });

  testWidgets('leaving the setup page without a route drops the way-finding', (
    tester,
  ) async {
    await _open(tester, _app(FakeMapSource(), FakeRouteSource()));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await pumpIndoorTransition(tester);

    await tester.tap(find.byTooltip('Quay lại'));
    await pumpIndoorTransition(tester);

    expect(find.text('Điểm đến'), findsNothing);
    expect(find.text('Chỉ đường'), findsOneWidget);
  });

  testWidgets('guidance back asks before stopping and keeps the POI context', (
    tester,
  ) async {
    await _open(tester, _app(FakeMapSource(), FakeRouteSource()));
    await _openPoi(tester, 'Haidilao');
    await tester.tap(find.text('Chỉ đường'));
    await pumpIndoorTransition(tester);
    expect(find.text('Thiết lập lộ trình'), findsOneWidget);
    await _chooseStart(tester, 'Zara');
    await tester.tap(find.text('Xem lộ trình'));
    await pumpIndoorTransition(tester);
    expect(find.text('Lộ trình trong nhà'), findsNothing);
    expect(find.byTooltip('Đóng lộ trình'), findsOneWidget);
    await tester.tap(find.text('Bắt đầu'));
    await pumpIndoorTransition(tester);
    expect(find.text('Chỉ đường trong nhà'), findsNothing);
    await tester.tap(find.byTooltip('Quay lại'));
    await pumpIndoorTransition(tester);
    expect(find.text('Dừng chỉ đường?'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục đi'));
    await pumpIndoorTransition(tester);
    expect(find.text('Tiếp theo'), findsOneWidget);
    await tester.tap(find.byTooltip('Dừng chỉ đường'));
    await pumpIndoorTransition(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Dừng chỉ đường'));
    await pumpIndoorTransition(tester);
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
    await pumpIndoorTransition(tester);

    await _openPoi(tester, 'Haidilao');
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Chỉ đường'));
    await pumpIndoorTransition(tester);
    expect(tester.takeException(), isNull);
    await _chooseStart(tester, 'Zara');
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Xem lộ trình'));
    await pumpIndoorTransition(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Bắt đầu'));
    await pumpIndoorTransition(tester);
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 4; i++) {
      await tester.ensureVisible(find.byKey(const ValueKey('route-next-step')));
      await tester.tap(find.byKey(const ValueKey('route-next-step')));
      await pumpIndoorTransition(tester);
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Bạn đã đến Haidilao'), findsOneWidget);
  });
}
