import 'support/fake_route_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'building_poi_ui_test.dart' show FakePois;
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';

import 'support/fake_map_source.dart';
import 'support/fake_search_source.dart';
import 'support/indoor_directory_action.dart';

const _building = BuildingModel(
  id: 'test-building',
  name: 'Vincom Mega Mall Thảo Điền',
  address: '161 Xa lộ Hà Nội',
  latitude: 10.8,
  longitude: 106.7,
);

/// The fake map's room "c" on floor 1 is a restroom, "s" a staff restroom.
class _CatalogFloors extends FakePois {
  @override
  Future<List<PoiOption>> floors(String id) async => const [
    PoiOption('f1', 'Tầng 1'),
    PoiOption('f2', 'Tầng 2'),
  ];
}

class _AmenityMapSource extends FakeMapSource {
  @override
  Future<List<MapSpace>> getSpaces(String buildingId, MapFloor floor) async {
    final rooms = await super.getSpaces(buildingId, floor);
    if (floor.floorId != 'f1') return rooms;
    MapSpace amenity(String id, {String? name, bool routable = true}) =>
        MapSpace(
          spaceId: id,
          engineKey: 'space:$id',
          floorId: floor.floorId,
          geometry: const {},
          anchorX: 0,
          anchorY: 0,
          category: 'restroom',
          amenityKind: 'RESTROOM',
          amenityName: name,
          amenityNote: routable ? 'Có bàn thay tã' : null,
          routable: routable,
        );
    return [
      ...rooms.where((r) => r.spaceId != 'c'),
      amenity('c'),
      amenity('s', name: 'WC nhân viên', routable: false),
    ];
  }
}

SearchItem _restroom() => const SearchItem(
  type: SearchResultType.amenity,
  id: 'c',
  name: 'Nhà vệ sinh',
  subtitle: 'Tầng 1',
  buildingId: 'test-building',
  floorId: 'f1',
  spaceId: 'c',
  floorName: 'Tầng 1',
  amenity: 'RESTROOM',
  note: 'Có bàn thay tã',
);

SearchItem _internalLift() => const SearchItem(
  type: SearchResultType.amenity,
  id: 'stop-2',
  name: 'Thang máy nội bộ',
  subtitle: 'Tầng 2',
  buildingId: 'test-building',
  floorId: 'f2',
  floorName: 'Tầng 2',
  amenity: 'ELEVATOR',
  connectorStopId: 'stop-2',
  routable: false,
);

SearchResult _withAmenities(String query, List<SearchItem> amenities) =>
    SearchResult(
      query: query,
      sections: [
        const SearchSection(SearchResultType.poi, 0, []),
        SearchSection(SearchResultType.amenity, amenities.length, amenities),
      ],
    );

Widget _app(
  FakeMapSource source,
  FakeSearchSource search, {
  void Function(void Function(String?) onTap)? onMap,
  FakeRouteSource? routes,
}) => MaterialApp(
  home: Building3DPage(
    building: _building,
    dataSource: source,
    routeDataSource: routes,
    defaultRouteMode: routes == null ? null : RouteMode.fastest,
    searchSource: search,
    mapBuilder: (context, controller, onTap) {
      onMap?.call(onTap);
      return const ColoredBox(color: Colors.white, child: Text('map-surface'));
    },
  ),
);

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Types in the search box of the map's catalog (the directory sheet).
Future<void> _search(WidgetTester tester, String text) async {
  await openIndoorDirectory(tester);
  await tester.enterText(find.byType(TextField).first, text);
  await tester.pump(const Duration(milliseconds: 400));
  await pumpIndoorTransition(tester);
}

void main() {
  group('amenity results', () {
    test(
      'an AMENITY section is read with its kind, stop, note and routable',
      () {
        final result = SearchResult.fromJson({
          'query': 'thang',
          'sections': [
            {
              'type': 'AMENITY',
              'total': 2,
              'items': [
                {
                  'type': 'AMENITY',
                  'id': 'wc-1',
                  'name': 'Nhà vệ sinh',
                  'spaceId': 'wc-1',
                  'floorId': 'f1',
                  'amenity': 'RESTROOM',
                  'note': 'Có bàn thay tã',
                },
                {
                  'type': 'AMENITY',
                  'id': 'stop-9',
                  'name': 'Thang máy A',
                  'floorId': 'f2',
                  'amenity': 'ELEVATOR',
                  'connectorStopId': 'stop-9',
                  'routable': false,
                },
              ],
            },
            {'type': 'SOMETHING_NEW', 'total': 1, 'items': []},
          ],
        });

        final items = result.items(SearchResultType.amenity);
        expect(items, hasLength(2));
        expect(items[0].amenity, 'RESTROOM');
        expect(items[0].note, 'Có bàn thay tã');
        expect(items[0].isLift, isFalse);
        expect(items[0].routable, isTrue);
        expect(items[1].isLift, isTrue);
        expect(items[1].connectorStopId, 'stop-9');
        expect(items[1].routable, isFalse);
        expect(
          result.sections,
          hasLength(1),
          reason: 'an unknown kind is skipped',
        );
      },
    );

    test('a room of the map knows the amenity it is and is named by it', () {
      final room = MapSpace.fromJson({
        'spaceId': 'r1',
        'engineKey': 'L1:space:space:3',
        'name': 'L1 WC',
        'category': 'restroom',
        'amenityKind': 'RESTROOM',
        'routable': true,
      }, 'f1');
      expect(room.isAmenity, isTrue);
      expect(
        room.title,
        'Nhà vệ sinh',
        reason: 'not the drawing\'s layer label',
      );

      final named = MapSpace.fromJson({
        'spaceId': 'r2',
        'engineKey': 'k',
        'amenityKind': 'BABY_CARE',
        'amenityName': 'Phòng mẹ và bé khu B',
      }, 'f1');
      expect(named.title, 'Phòng mẹ và bé khu B');

      final atm = MapSpace.fromJson({
        'spaceId': 'r5',
        'engineKey': 'k',
        'amenityKind': 'ATM',
        'routable': true,
      }, 'f1');
      expect(atm.isAmenity, isTrue);
      expect(atm.title, 'ATM');

      final staff = MapSpace.fromJson({
        'spaceId': 'r3',
        'engineKey': 'k',
        'amenityKind': 'RESTROOM',
        'routable': false,
      }, 'f1');
      expect(staff.isAmenity, isFalse, reason: 'no way-finding to it');

      final shop = MapSpace.fromJson({
        'spaceId': 'r4',
        'engineKey': 'k',
        'poiId': 'p',
        'poiName': 'Zara',
      }, 'f1');
      expect(shop.isAmenity, isFalse);
      expect(shop.title, 'Zara');
    });
  });

  group('the map catalog search', () {
    testWidgets('amenity error is visible without results and can retry', (
      tester,
    ) async {
      _tallScreen(tester);
      var fail = true;
      final search = FakeSearchSource(
        respond: (call) async {
          if (fail) throw const ServerException('Không tải được tiện ích');
          return _withAmenities(call.query, [_restroom()]);
        },
      );
      await tester.pumpWidget(_app(_AmenityMapSource(), search));
      await tester.pumpAndSettle();
      await _search(tester, 'nhà vệ sinh');
      expect(find.text('Không tải được tiện ích'), findsOneWidget);
      expect(find.text('Chưa có địa điểm phù hợp'), findsNothing);
      fail = false;
      await tester.drag(find.text('Địa điểm'), const Offset(0, -400));
      await pumpIndoorTransition(tester);
      await tester.ensureVisible(find.text('Thử lại tiện ích'));
      await tester.tap(find.text('Thử lại tiện ích'));
      await pumpIndoorTransition(tester);
      expect(
        find.byKey(const ValueKey('utility-group:RESTROOM')),
        findsOneWidget,
      );
      expect(find.text('Không tải được tiện ích'), findsNothing);
    });

    testWidgets('floor menu filters amenities and clearing restores all', (
      tester,
    ) async {
      _tallScreen(tester);
      final search = FakeSearchSource(
        respond: (call) async =>
            _withAmenities(call.query, [_restroom(), _internalLift()]),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BuildingPoiListPage(
              building: _building,
              embedded: true,
              source: _CatalogFloors(),
              amenitySource: search,
              onSelectAmenity: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _search(tester, 'thang');
      await tester.tap(find.byTooltip('Lọc theo tầng'));
      await pumpIndoorTransition(tester);
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<String>, 'Tầng 2'),
      );
      await pumpIndoorTransition(tester);
      expect(find.text('Tầng: 2'), findsOneWidget);
      expect(find.textContaining('cửa hàng · 1 tiện ích'), findsOneWidget);
      expect(find.byKey(const ValueKey('amenity-row:c')), findsNothing);
      expect(find.byKey(const ValueKey('amenity-row:stop-2')), findsOneWidget);
      await tester.tap(find.byTooltip('Lọc theo tầng'));
      await pumpIndoorTransition(tester);
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<String>, 'Tất cả'),
      );
      await pumpIndoorTransition(tester);
      expect(find.byKey(const ValueKey('amenity-row:c')), findsOneWidget);
    });
    testWidgets('search groups distinct utility kinds above stores', (
      tester,
    ) async {
      _tallScreen(tester);
      final search = FakeSearchSource(
        respond: (call) async =>
            _withAmenities(call.query, [_restroom(), _internalLift()]),
      );
      await tester.pumpWidget(_app(_AmenityMapSource(), search));
      await tester.pumpAndSettle();
      await _search(tester, 'thang');
      expect(search.calls.last.types, [
        SearchResultType.poi,
        SearchResultType.amenity,
        SearchResultType.kiosk,
      ]);
      expect(
        find.byKey(const ValueKey('utility-group:RESTROOM')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('utility-group:ELEVATOR')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('amenity-row:c')), findsNothing);
      expect(find.textContaining('cửa hàng · 2 tiện ích'), findsOneWidget);
    });

    testWidgets('group opens floor choices then map with original restroom', (
      tester,
    ) async {
      _tallScreen(tester);
      final search = FakeSearchSource(
        respond: (call) async => _withAmenities(call.query, [_restroom()]),
      );
      await tester.pumpWidget(_app(_AmenityMapSource(), search));
      await tester.pumpAndSettle();
      await _search(tester, 'nha ve sinh');
      await tester.drag(find.text('Địa điểm'), const Offset(0, -400));
      await pumpIndoorTransition(tester);
      await tester.ensureVisible(
        find.byKey(const ValueKey('utility-group:RESTROOM')),
      );
      await tester.tap(find.byKey(const ValueKey('utility-group:RESTROOM')));
      await tester.pumpAndSettle();
      expect(find.text('Chọn tầng để xem vị trí'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('utility-floor:f1')));
      await tester.pumpAndSettle();
      final position = find.byKey(const ValueKey('utility-position:AMENITY:c'));
      expect(position, findsOneWidget);
      await tester.tap(position);
      await tester.pumpAndSettle();
      expect(find.textContaining('Có bàn thay tã'), findsOneWidget);
      expect(find.text('Chỉ đường'), findsOneWidget);
    });

    testWidgets('internal lift keeps its warning in the grouped map picker', (
      tester,
    ) async {
      _tallScreen(tester);
      final routes = FakeRouteSource();
      final search = FakeSearchSource(
        respond: (call) async => _withAmenities(call.query, [_internalLift()]),
      );
      await tester.pumpWidget(
        _app(_AmenityMapSource(), search, routes: routes),
      );
      await tester.pumpAndSettle();
      await _search(tester, 'thang may');
      await tester.drag(find.text('Địa điểm'), const Offset(0, -400));
      await pumpIndoorTransition(tester);
      await tester.ensureVisible(
        find.byKey(const ValueKey('utility-group:ELEVATOR')),
      );
      await tester.tap(find.byKey(const ValueKey('utility-group:ELEVATOR')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('utility-floor:f2')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Thang nội bộ'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('utility-position:AMENITY:stop-2')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('utility-position:AMENITY:stop-2')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chỉ đường'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chọn điểm bắt đầu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zara'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem lộ trình'));
      await tester.pumpAndSettle();
      expect(routes.asked.single.to.toJson(), {'connectorStopId': 'stop-2'});
    });

    testWidgets(
      'a restroom tapped on the map opens its sheet; a staff one does not',
      (tester) async {
        _tallScreen(tester);
        late void Function(String?) tap;
        await tester.pumpWidget(
          _app(
            _AmenityMapSource(),
            FakeSearchSource(),
            onMap: (onTap) => tap = onTap,
          ),
        );
        await tester.pumpAndSettle();

        tap('s');
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('amenity-name')), findsNothing);

        tap('c');
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('amenity-name')), findsOneWidget);
        expect(find.text('Nhà vệ sinh'), findsWidgets);

        await tester.tap(find.byTooltip('Đóng').last);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('amenity-name')), findsNothing);
      },
    );
  });
}
