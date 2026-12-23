import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/core/widgets/directions_loading_view.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'building_poi_ui_test.dart' show FakePois;
import 'support/fake_map_source.dart';
import 'support/fake_route_source.dart';
import 'support/fake_search_source.dart';

const building = BuildingModel(
  id: 'test-building',
  name: 'Vincom Mega Mall Thảo Điền',
  address: '161 Xa lộ Hà Nội, Thảo Điền, TP. Hồ Chí Minh',
  latitude: 10.8,
  longitude: 106.7,
);

class _PendingMapSource extends FakeMapSource {
  final _map = Completer<BuildingMap>();

  @override
  Future<BuildingMap> getMap(String buildingId, {ViewSource? source}) =>
      _map.future;
}

Widget _app(
  FakeMapSource source, {
  FakeSearchSource? search,
  int? initialCatalogTab,
}) => MaterialApp(
  home: Building3DPage(
    building: building,
    initialCatalogTab: initialCatalogTab,
    catalogSource: initialCatalogTab == null ? null : FakePois(),
    dataSource: source,
    searchSource: search ?? FakeSearchSource(),
    mapBuilder: (context, controller, onTap) =>
        const ColoredBox(color: Colors.white, child: Text('map-surface')),
  ),
);

void main() {
  testWidgets('compact directory fills the iPhone bottom inset', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(FakeMapSource()));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('indoor-directory-open'));
    expect(tester.getRect(card).bottom, 810);

    final whiteSurfaces = find.byWidgetPredicate(
      (widget) =>
          widget is ColoredBox && widget.color == WayFloTokens.bgPrimary,
    );
    final coveredInset = Rect.fromLTWH(0, 810, 390, 34);
    expect(
      tester
          .widgetList<ColoredBox>(whiteSurfaces)
          .any(
            (surface) => tester.getRect(find.byWidget(surface)) == coveredInset,
          ),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a same-floor route keeps only its floor in the 3D overview', (
    tester,
  ) async {
    late Building3DController map;
    await tester.pumpWidget(
      MaterialApp(
        home: Building3DPage(
          building: building,
          dataSource: FakeMapSource(),
          searchSource: FakeSearchSource(),
          mapBuilder: (_, controller, _) {
            map = controller;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final original = twoFloorRoute();
    final sameFloor = RouteResult(
      from: original.from,
      to: original.to,
      arrival: original.arrival,
      distanceM: original.legs.first.distanceM,
      durationS: 100,
      legs: [original.legs.first],
      transitions: const [],
      steps: [original.steps.first],
    );
    await map.showRoute(sameFloor, wholeBuilding: true);
    await tester.pumpAndSettle();
    expect(find.text('3D · Tầng 1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('map-display-control')));
    await tester.pumpAndSettle();
    expect(find.text('Tất cả'), findsNothing);
    expect(find.byKey(const ValueKey('display-floor-f2')), findsNothing);
    expect(find.byKey(const ValueKey('display-floor-f1')), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    await map.showRoute(original, wholeBuilding: true);
    await tester.pumpAndSettle();
    expect(find.text('3D · Tất cả'), findsOneWidget);
  });

  testWidgets(
    'iPhone POI grab handle expands, collapses and closes without changing the map',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.reset);
      final interceptors = AppDependencies.dioClient.dio.interceptors;
      final mockFeeds = InterceptorsWrapper(
        onRequest: (request, handler) => handler.resolve(
          Response(
            requestOptions: request,
            statusCode: 200,
            data: {'success': true, 'data': <Object>[]},
          ),
        ),
      );
      interceptors.insert(0, mockFeeds);
      addTearDown(() => interceptors.remove(mockFeeds));
      Building3DController? controller;
      const surfaceKey = ValueKey('stable-native-map-surface');
      const frameKey = ValueKey('building-map-frame');
      await tester.pumpWidget(
        RepaintBoundary(
          key: frameKey,
          child: MaterialApp(
            theme: ThemeData(platform: TargetPlatform.iOS),
            home: Building3DPage(
              building: building,
              dataSource: FakeMapSource(),
              searchSource: FakeSearchSource(),
              mapBuilder: (context, current, onTap) {
                controller = current;
                return const ColoredBox(
                  key: surfaceKey,
                  color: Color(0xFF63B7C4),
                );
              },
            ),
          ),
        ),
      );
      Future<int?> visibleMapPixel() => tester.runAsync(() async {
        final frame = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(frameKey),
        );
        final image = await frame.toImage();
        try {
          const sampleX = 190;
          const sampleY = 290;
          final pixelOffset = (sampleY * image.width + sampleX) * 4;
          return (await image.toByteData())!.getUint32(pixelOffset);
        } finally {
          image.dispose();
        }
      });
      await tester.pumpAndSettle();
      final surface = find.byKey(surfaceKey);
      final size = tester.getSize(surface);
      final element = tester.element(surface);
      final originalPixel = await visibleMapPixel();
      expect(originalPixel, 0x63B7C4FF);
      await controller!.openPoi(controller!.spaceById('a')!);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(controller!.detailPoiId, isNotNull);
      expect(tester.getSize(surface), size);
      expect(tester.element(surface), same(element));
      expect(await visibleMapPixel(), originalPixel);
      final directions = find.widgetWithText(FilledButton, 'Chỉ đường');
      expect(directions.hitTestable(), findsOneWidget);
      final buttonBottom = tester.getRect(directions).bottom;
      expect(844 - buttonBottom, inInclusiveRange(34, 56));

      final detail = find.byType(VisitorPoiDetailPage);
      final handle = find.descendant(
        of: detail,
        matching: find.byType(AppSheetHandle),
      );
      final sheet = tester.widget<DraggableScrollableSheet>(
        find.byType(DraggableScrollableSheet),
      );
      final extent = sheet.controller!;
      const dragDuration = Duration(milliseconds: 700);
      await tester.timedDrag(handle, const Offset(0, -440), dragDuration);
      await tester.pumpAndSettle();
      expect(extent.size, 1);

      final scroll = tester.widget<CustomScrollView>(
        find.byKey(const ValueKey('poi-details-scroll')),
      );
      final scrollPosition = scroll.controller!.position;
      await tester.timedDrag(
        find.byKey(const ValueKey('poi-details-scroll')),
        const Offset(0, -180),
        dragDuration,
      );
      await tester.pumpAndSettle();
      expect(scrollPosition.pixels, greaterThan(70));
      await tester.timedDrag(handle, const Offset(0, 70), dragDuration);
      await tester.pumpAndSettle();
      expect(extent.size, closeTo(sheet.initialChildSize, .01));
      expect(directions.hitTestable(), findsOneWidget);

      await tester.timedDrag(handle, const Offset(0, 70), dragDuration);
      await tester.pumpAndSettle();
      expect(controller!.detailPoiId, isNull);
      expect(tester.getSize(surface), size);
      expect(tester.element(surface), same(element));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('switching POI while its sheet is open keeps one sheet', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Building3DController? controller;
    await tester.pumpWidget(
      MaterialApp(
        home: Building3DPage(
          building: building,
          dataSource: FakeMapSource(),
          searchSource: FakeSearchSource(),
          mapBuilder: (context, current, onTap) {
            controller = current;
            return const ColoredBox(color: Colors.white);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await controller!.openPoi(controller!.spaceById('a')!);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await controller!.openPoi(controller!.spaceById('b')!);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(controller!.detailPoiId, 'Zara');
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
  });

  for (final (tab, size) in [
    (0, const Size(320, 740)),
    (1, const Size(412, 915)),
  ]) {
    testWidgets('catalog tab $tab opens with a full blue map loader', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Building3DPage(
            building: building,
            initialCatalogTab: tab,
            dataSource: _PendingMapSource(),
          ),
        ),
      );

      final label = find.text('Đang tải bản đồ 3D…');
      final blueSurface = find.ancestor(
        of: label,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is ColoredBox && widget.color == WayFloTokens.mapCanvas,
        ),
      );
      expect(blueSurface, findsOneWidget);
      expect(tester.getRect(blueSurface), Offset.zero & size);
      expect(tester.getCenter(label).dx, size.width / 2);
      expect(find.byTooltip('Quét QR điểm xuất phát'), findsNothing);
      expect(find.text('Tìm gian hàng, tiện ích…'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('map has no left camera buttons and keeps reset and floors', (
    tester,
  ) async {
    await tester.pumpWidget(_app(FakeMapSource()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('map-rotate-mode-toggle')), findsNothing);
    expect(find.byTooltip('Xoay trái'), findsNothing);
    expect(find.byTooltip('Xoay phải'), findsNothing);
    expect(find.byTooltip('Nghiêng thêm'), findsNothing);
    expect(find.byTooltip('Quay về hướng bắc'), findsNothing);
    expect(find.byTooltip('Vừa màn hình'), findsOneWidget);
    expect(find.byKey(const ValueKey('map-display-control')), findsOneWidget);
    expect(find.text('3D · Tất cả'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final size in [const Size(320, 740), const Size(740, 360)]) {
    testWidgets('3D page fits $size and lists the real POIs', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(FakeMapSource()));
      await tester.pumpAndSettle();

      expect(find.text(building.name), findsOneWidget);
      expect(find.text('map-surface'), findsOneWidget);
      // Floors come from the server, not from a fixed list.
      await tester.tap(find.byKey(const ValueKey('map-display-control')));
      await tester.pumpAndSettle();
      expect(find.text('Tất cả'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('B1'), findsNothing);
      await tester.tap(find.byTooltip('Đóng'));
      await tester.pumpAndSettle();
      // A room without a POI is not a search result.
      expect(find.text('3 địa điểm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('swiping the compact card opens the full directory with QR', (
    tester,
  ) async {
    await tester.pumpWidget(_app(FakeMapSource()));
    await tester.pumpAndSettle();

    final qr = find.byTooltip('Quét QR điểm xuất phát');
    expect(qr, findsNothing);
    await tester.drag(
      find.byKey(const ValueKey('indoor-directory-open')),
      const Offset(0, -120),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final directory = find.byKey(const ValueKey('building-3d-explore-sheet'));
    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(tester.getSize(directory).height, closeTo(screenHeight, 1));

    final search = find.byType(TextField).hitTestable();
    expect(search, findsOneWidget);
    expect(qr.hitTestable(), findsOneWidget);
    expect(tester.getRect(search).contains(tester.getCenter(qr)), isTrue);
    expect(tester.getCenter(qr).dy, closeTo(tester.getCenter(search).dy, 1));
    await tester.tap(qr);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Định vị bằng QR'), findsOneWidget);
  });

  testWidgets('the all-places entry opens expanded and can still collapse', (
    tester,
  ) async {
    await tester.pumpWidget(_app(FakeMapSource(), initialCatalogTab: 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final directory = find.byKey(const ValueKey('building-3d-explore-sheet'));
    final expandedHeight = tester.getSize(directory).height;
    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(expandedHeight, closeTo(screenHeight, 1));
    expect(find.text('Nhiều người ghé').hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Đổi chiều cao danh sách'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getSize(directory).height, closeTo(expandedHeight / 2, 1));
  });

  testWidgets('one downward swipe from full returns to the compact card', (
    tester,
  ) async {
    await tester.pumpWidget(_app(FakeMapSource(), initialCatalogTab: 0));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byTooltip('Đổi chiều cao danh sách'),
      const Offset(0, 120),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('building-3d-explore-sheet')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('indoor-directory-open')), findsOneWidget);
  });

  testWidgets('a building without a published map says so', (tester) async {
    await tester.pumpWidget(_app(FakeMapSource(floors: const [])));
    await tester.pumpAndSettle();
    expect(find.text('Tòa nhà chưa có bản đồ 3D'), findsOneWidget);
    expect(find.text('map-surface'), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a failed load shows the reason and can retry', (tester) async {
    await tester.pumpWidget(
      _app(FakeMapSource(failWith: const NetworkException())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa thể tải bản đồ'), findsOneWidget);
    expect(find.text(const NetworkException().message), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets(
    '3D button shows the selected building loader and Back returns to sheet',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final mapRequest = Completer<void>();
      final interceptors = AppDependencies.dioClient.dio.interceptors;
      final holdMap = InterceptorsWrapper(
        onRequest: (request, handler) async {
          if (!request.uri.path.endsWith('/buildings/${building.id}/map')) {
            handler.next(request);
            return;
          }
          await mapRequest.future;
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'success': true,
                'data': {'buildingId': building.id, 'floors': <Object>[]},
              },
            ),
          );
        },
      );
      interceptors.insert(0, holdMap);
      addTearDown(() => interceptors.remove(holdMap));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BuildingDetailsSheet(building: building, onClose: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem 3D'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(Building3DPage), findsOneWidget);
      expect(
        tester.widget<Building3DPage>(find.byType(Building3DPage)).building.id,
        building.id,
      );
      final loading = find.byType(DirectionsLoadingView);
      expect(loading, findsOneWidget);
      await tester.tap(
        find.descendant(of: loading, matching: find.byTooltip('Quay lại')),
      );
      await tester.pump();
      mapRequest.complete();
      await tester.pumpAndSettle();
      expect(find.byType(Building3DPage), findsNothing);
      expect(find.byType(BuildingDetailsSheet), findsOneWidget);
    },
  );
}
