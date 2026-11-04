import 'dart:async';

import 'support/indoor_directory_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'support/fake_map_source.dart';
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
  Future<BuildingMap> getMap(String buildingId) => _map.future;
}

Widget _app(FakeMapSource source, {FakeSearchSource? search}) => MaterialApp(
  home: Building3DPage(
    building: building,
    dataSource: source,
    searchSource: search ?? FakeSearchSource(),
    mapBuilder: (context, controller, onTap) =>
        const ColoredBox(color: Colors.white, child: Text('map-surface')),
  ),
);

Future<void> _selectDisplayFloor(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(const ValueKey('map-display-control')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Đóng'));
  await tester.pumpAndSettle();
}

void main() {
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
      expect(
        find.text('Tìm gian hàng, tiện ích…').hitTestable(),
        findsOneWidget,
      );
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
  testWidgets('external POI selection opens its floor and detail', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Building3DPage(
          building: building,
          initialSpaceId: 'd',
          initialPoiId: 'Haidilao',
          dataSource: FakeMapSource(),
          mapBuilder: (context, controller, onTap) => const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final compactScroll = find.byKey(const ValueKey('poi-details-scroll'));
    final compactTop = tester.getTopLeft(compactScroll).dy;
    expect(compactTop, greaterThan(200));
    expect(compactTop, lessThanOrEqualTo(420));
    expect(find.text('Chỉ đường').hitTestable(), findsOneWidget);
    expect(find.text('Lưu'), findsNothing);
    expect(find.text('Chia sẻ'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('map-display-control')));
    await tester.pumpAndSettle();
    expect(find.text('Chế độ'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('2')).dy,
      greaterThan(tester.getTopLeft(find.text('1')).dy),
    );
    await tester.ensureVisible(find.text('2'));
    await tester.pumpAndSettle();
    expect(find.text('2').hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('poi-details-scroll')),
      const Offset(0, -260),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mô tả của Haidilao'), findsOneWidget);
    final poiScroll = find.byKey(const ValueKey('poi-details-scroll'));
    expect(tester.getTopLeft(poiScroll).dy, closeTo(0, 1));
    expect(find.text('Tìm gian hàng, tiện ích…').hitTestable(), findsNothing);
    await tester.timedDragFrom(
      tester.getTopLeft(poiScroll) + const Offset(160, 20),
      const Offset(0, 240),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(poiScroll).dy, closeTo(compactTop, 1));
    expect(find.text('Tìm gian hàng, tiện ích…').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Chế độ Khách tham quan'), findsNothing);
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

  testWidgets('choosing a floor narrows the POIs and search filters them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final search = FakeSearchSource(
      respond: (call) async => searchResult(
        call.query,
        pois: [
          poiItem('Zara', 'Zara', buildingId: 'test-building', spaceId: 'b'),
        ],
      ),
    );
    await tester.pumpWidget(_app(FakeMapSource(), search: search));
    await tester.pumpAndSettle();

    await _selectDisplayFloor(tester, '2');
    expect(find.text('1 địa điểm'), findsOneWidget);
    await openIndoorDirectory(tester);
    expect(find.text('Haidilao'), findsOneWidget);

    await _selectDisplayFloor(tester, 'Tất cả');
    await openIndoorDirectory(tester);
    await tester.enterText(find.byType(TextField), 'zara');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('1 địa điểm'), findsOneWidget);
    expect(find.text('Zara'), findsOneWidget);
    expect(find.text('Haidilao'), findsNothing);
    expect(search.calls.single.buildingId, 'test-building');
    // the stores and the amenities (restrooms, lifts) of every floor
    expect(search.calls.single.types, [
      SearchResultType.poi,
      SearchResultType.amenity,
    ]);
  });

  testWidgets('the map search finds POIs on every floor and reports the pick', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final search = FakeSearchSource(
      respond: (call) async => searchResult(
        call.query,
        searchId: 'L8',
        pois: [
          poiItem(
            'Haidilao',
            'Haidilao',
            buildingId: 'test-building',
            spaceId: 'd',
          ),
        ],
      ),
    );
    await tester.pumpWidget(_app(FakeMapSource(), search: search));
    await tester.pumpAndSettle();

    // floor 1 is shown, the result is on floor 2
    await _selectDisplayFloor(tester, '1');
    await openIndoorDirectory(tester);
    await tester.enterText(find.byType(TextField), 'hai');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await openIndoorDirectory(tester);
    expect(find.text('Haidilao'), findsOneWidget);

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(search.calls.last.trigger, SearchTrigger.submit);

    await tester.tap(find.text('Haidilao'));
    await tester.pumpAndSettle();
    expect(search.picks, [('L8', SearchResultType.poi, 'Haidilao')]);
    await tester.drag(
      find.byKey(const ValueKey('poi-details-scroll')),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mô tả của Haidilao'), findsOneWidget);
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

  testWidgets('3D button opens selected building and Back returns to sheet', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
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
    await tester.tap(find.byTooltip('Quay lại tòa nhà'));
    await tester.pumpAndSettle();
    expect(find.byType(Building3DPage), findsNothing);
    expect(find.byType(BuildingDetailsSheet), findsOneWidget);
  });
}
