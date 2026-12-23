import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'building_poi_ui_test.dart' show FakePois;
import 'support/fake_search_source.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/utility_map_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/utility_catalog.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/utility_group.dart';
import 'support/fake_map_source.dart';

const _building = BuildingModel(
  id: 'b',
  name: 'WayFlo Mall',
  address: '',
  latitude: 0,
  longitude: 0,
);
const _first = SearchItem(
  type: SearchResultType.amenity,
  id: 'stop1',
  name: 'Thang máy 1–3',
  floorId: 'f1',
  floorName: 'Tầng 1',
  amenity: 'ELEVATOR',
  connectorStopId: 'stop1',
);
const _second = SearchItem(
  type: SearchResultType.amenity,
  id: 'stop2',
  name: 'Thang máy 1–3',
  floorId: 'f2',
  floorName: 'Tầng 2',
  amenity: 'ELEVATOR',
  connectorStopId: 'stop2',
  routable: false,
);

class _StopsMap extends FakeMapSource {
  @override
  Future<BuildingMap> getMap(String buildingId, {ViewSource? source}) async =>
      BuildingMap(
        buildingId: buildingId,
        floors: [
          const MapFloor(
            floorId: 'f1',
            floorVersionId: 'v1',
            name: 'Tầng 1',
            number: '1',
            displayOrder: 1,
            offsetX: 100,
            offsetY: -50,
          ),
          floors.last,
        ],
        utilityStops: const [
          MapUtilityStop(
            id: 'stop1',
            floorId: 'f1',
            kind: 'ELEVATOR',
            name: 'Thang máy 1–3',
            x: 4,
            y: 8,
          ),
          MapUtilityStop(
            id: 'stop2',
            floorId: 'f2',
            kind: 'ELEVATOR',
            name: 'Thang máy 1–3',
            x: 5,
            y: 9,
            routable: false,
          ),
        ],
      );
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  test(
    'groups kinds, not names; preserves separate stops and namespaces IDs',
    () {
      final groups = UtilityGroup.of([
        _first,
        _first,
        _second,
        const SearchItem(
          type: SearchResultType.kiosk,
          id: 'stop1',
          name: 'Kiosk',
          floorId: 'f1',
        ),
      ]);
      expect(groups.length, 2);
      expect(groups.first.items.map((i) => i.connectorStopId), [
        'stop1',
        'stop2',
      ]);
      expect(groups.first.floorIds, {'f1', 'f2'});
      expect(groups.last.items.single.type, SearchResultType.kiosk);
    },
  );

  test(
    'published connector parser rejects missing coordinates and preserves internal stop',
    () {
      final stops = MapUtilityStop.fromConnectors([
        {
          'type': 'elevator',
          'displayName': 'Thang riêng',
          'routable': false,
          'stops': [
            {'connectorStopId': 'good', 'floorId': 'f1', 'x': 1, 'y': 2},
            {'connectorStopId': 'bad', 'floorId': 'f1'},
          ],
        },
      ]);
      expect(stops.single.id, 'good');
      expect(stops.single.name, 'Thang riêng');
      expect(stops.single.routable, isFalse);
    },
  );

  test('escalator spaces at the upper stop of their connector are tops', () {
    final map = BuildingMap.fromJson({
      'buildingId': 'b',
      'floors': [
        {'floorId': 't3', 'floorVersionId': 'v3', 'displayOrder': 3},
        {'floorId': 't1', 'floorVersionId': 'v1', 'displayOrder': 1},
        {'floorId': 't2', 'floorVersionId': 'v2', 'displayOrder': 2},
      ],
      'connectors': [
        {
          'type': 'ESCALATOR',
          'stops': [
            {'floorId': 't2', 'spaceId': 't2-top', 'x': 0, 'y': 0},
            {'floorId': 't1', 'spaceId': 't1-foot', 'x': 0, 'y': 0},
          ],
        },
        {
          'type': 'ESCALATOR',
          'stops': [
            {'floorId': 't2', 'spaceId': 't2-foot', 'x': 0, 'y': 0},
            {'floorId': 't3', 'spaceId': 't3-top', 'x': 0, 'y': 0},
          ],
        },
        {
          'type': 'ELEVATOR',
          'stops': [
            {'floorId': 't1', 'spaceId': 'lift-1', 'x': 0, 'y': 0},
            {'floorId': 't2', 'spaceId': 'lift-2', 'x': 0, 'y': 0},
          ],
        },
      ],
    });
    expect(map.escalatorTops, {'t2-top', 't3-top'});
  });

  test(
    'pins use the actual stop and floor offset, never a made-up position',
    () async {
      final controller = Building3DController(
        buildingId: 'b',
        anchor: const GeoAnchor(0, 0),
        dataSource: _StopsMap(),
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.utilityPin(_first), containsPair('x', 104.0));
      expect(controller.utilityPin(_first), containsPair('y', -42.0));
      expect(
        controller.utilityItems
            .where((i) => i.connectorStopId == 'stop2')
            .single
            .routable,
        isFalse,
      );
      expect(
        controller.utilityPin(
          const SearchItem(
            type: SearchResultType.amenity,
            id: 'unknown',
            name: 'WC',
            floorId: 'f1',
          ),
        ),
        isNull,
      );
    },
  );

  testWidgets(
    'floor chooser follows published floor order and returns original IDs',
    (t) async {
      List<SearchItem>? selected;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                selected = await Navigator.push<List<SearchItem>>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const UtilityFloorPage(
                      group: UtilityGroup('ELEVATOR', [_first, _second]),
                      buildingName: 'WayFlo Mall',
                      floorOrder: ['f2', 'f1'],
                    ),
                  ),
                );
              },
              child: const Text('Mở'),
            ),
          ),
        ),
      );
      await t.tap(find.text('Mở'));
      await t.pumpAndSettle();
      expect(
        t.getTopLeft(find.byKey(const ValueKey('utility-floor:f2'))).dy,
        lessThan(
          t.getTopLeft(find.byKey(const ValueKey('utility-floor:f1'))).dy,
        ),
      );
      await t.tap(find.byKey(const ValueKey('utility-floor:f2')));
      await t.pumpAndSettle();
      expect(selected!.single, same(_second));
    },
  );

  testWidgets(
    'utility category browses real map items without a fabricated search query',
    (t) async {
      t.view.physicalSize = const Size(393, 852);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final search = FakeSearchSource();
      UtilityGroup? chosen;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: BuildingPoiListPage(
            building: _building,
            source: FakePois(),
            amenitySource: search,
            onSelectAmenity: (_) {},
            utilityItems: const [_first, _second],
            onSelectUtilityGroup: (group) => chosen = group,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Lọc theo danh mục'));
      await t.pumpAndSettle();
      await t.tap(
        find.widgetWithText(CheckedPopupMenuItem<String>, 'Tiện ích'),
      );
      await t.pumpAndSettle();
      expect(find.text('Có ở 2 tầng'), findsOneWidget);
      expect(search.calls, isEmpty);
      await t.tap(find.byKey(const ValueKey('utility-group:ELEVATOR')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('utility-floor:f2')));
      await t.pumpAndSettle();
      expect(chosen!.items.single, same(_second));
    },
  );

  testWidgets('utility overlay receives the home inset from the building map', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
        home: Building3DPage(
          building: _building,
          initialCatalogTab: 0,
          catalogSource: FakePois(),
          dataSource: _StopsMap(),
          searchSource: FakeSearchSource(),
          mapBuilder: (_, _, _) => const ColoredBox(color: Colors.white),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Lọc theo danh mục'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Tiện ích'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('utility-group:ELEVATOR')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('utility-floor:f2')));
    await tester.pumpAndSettle();
    final page = find.byType(UtilityMapPage);
    final sheet = find.descendant(
      of: page,
      matching: find.byType(IndoorMapSheetBackground),
    );
    expect(tester.getRect(sheet).bottom, 844);
    expect(
      tester.getRect(find.byKey(const ValueKey('utility-directions'))).bottom,
      798,
    );
    expect(tester.takeException(), isNull);
  });

  const restroom = SearchItem(
    type: SearchResultType.amenity,
    id: 'wc1',
    name: 'Nhà vệ sinh',
    floorId: 'f1',
    floorName: 'Tầng 1',
    amenity: 'RESTROOM',
  );
  for (final (kind, item, scale) in [
    ('ELEVATOR', _second, 1.0),
    ('ELEVATOR', _second, 2.0),
    ('RESTROOM', restroom, 1.0),
    ('RESTROOM', restroom, 2.0),
  ]) {
    testWidgets(
      '$kind map sheet covers the iOS bottom inset at text scale $scale',
      (t) async {
        final size = scale == 1 ? const Size(390, 844) : const Size(360, 780);
        const bottomInset = 34.0;
        t.view.physicalSize = size;
        t.view.padding = const FakeViewPadding(top: 47, bottom: bottomInset);
        addTearDown(t.view.resetPadding);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final controller = Building3DController(
          buildingId: 'b',
          anchor: const GeoAnchor(0, 0),
          dataSource: _StopsMap(),
        );
        await controller.load();
        addTearDown(controller.dispose);
        SearchItem? selected;
        final capture = GlobalKey();
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: RepaintBoundary(key: capture, child: child!),
            ),
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  selected = await Navigator.push<SearchItem>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => UtilityMapPage(
                        controller: controller,
                        building: _building,
                        group: UtilityGroup(kind, [item]),
                        mapBuilder: (_, _, _) => const ColoredBox(
                          color: Color(0xFFEDF5FE),
                          child: Center(child: Text('Bản đồ · Tầng 2')),
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Mở'),
              ),
            ),
          ),
        );
        await t.tap(find.text('Mở'));
        await t.pumpAndSettle();
        expect(
          t
              .widget<WayFloButton>(
                find.byKey(const ValueKey('utility-directions')),
              )
              .onPressed,
          isNull,
        );
        final position = find.byKey(
          ValueKey('utility-position:AMENITY:${item.id}'),
        );
        await t.scrollUntilVisible(
          position,
          100,
          scrollable: find
              .descendant(
                of: find.byType(UtilityMapPage),
                matching: find.byType(Scrollable),
              )
              .last,
        );
        await t.drag(
          find
              .descendant(
                of: find.byType(UtilityMapPage),
                matching: find.byType(Scrollable),
              )
              .last,
          const Offset(0, -500),
        );
        await t.pumpAndSettle();
        await t.tap(position);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final background = find.byType(IndoorMapSheetBackground);
        final directions = find.byKey(const ValueKey('utility-directions'));
        expect(t.getRect(background).bottom, closeTo(size.height, .1));
        expect(
          t.getRect(directions).bottom,
          closeTo(size.height - bottomInset - 12, .1),
        );
        expect(directions.hitTestable(), findsOneWidget);
        expect(
          t
              .widget<WayFloButton>(
                find.byKey(const ValueKey('utility-directions')),
              )
              .onPressed,
          isNotNull,
        );
        if (kind == 'ELEVATOR' && scale == 1) {
          await t.runAsync(() async {
            final boundary =
                capture.currentContext!.findRenderObject()
                    as RenderRepaintBoundary;
            final shot = await boundary.toImage(pixelRatio: 2);
            final bytes = await shot.toByteData(format: ui.ImageByteFormat.png);
            await File(
              'build/utility-map-picker.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            shot.dispose();
          });
        }
        await t.tap(find.text('Chỉ đường'));
        await t.pumpAndSettle();
        expect(selected, same(item));
      },
    );
  }
}
