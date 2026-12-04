import 'package:wayflo_mobile/features/visitor/presentation/visitor_event_building_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event.dart';
import 'package:wayflo_mobile/features/visitor/presentation/event_journey_page.dart';

const mall = BuildingModel(
  id: 'mall',
  name: 'Mall',
  address: 'Address',
  latitude: 10.8,
  longitude: 106.7,
);
VisitorEvent event({String? poi = 'poi'}) => VisitorEvent(
  id: 'event',
  title: 'Triển lãm',
  buildingId: 'mall',
  poiId: poi,
  building: 'Mall',
  location: 'Phòng tranh · Tầng 2',
  schedule: 'Schedule',
  description: 'Description',
  isOngoing: true,
  icon: Icons.event,
);

class MemoryJourneyStore implements EventJourneyStore {
  final values = <String, bool>{};
  @override
  Future<bool> reachedBuilding(String key) async => values[key] ?? false;
  @override
  Future<void> save(String key, bool reached) async {
    values[key] = reached;
  }
}

Widget step(String title, VoidCallback done) => Scaffold(
  appBar: AppBar(title: Text(title)),
  body: FilledButton(onPressed: done, child: const Text('Tiếp tục')),
);

void main() {
  testWidgets('hall event arrival opens indoor route to its published space', (
    t,
  ) async {
    final store = MemoryJourneyStore()
      ..values['mall/hall-space/hall-event'] = true;
    await t.pumpWidget(
      MaterialApp(
        home: EventJourneyPage(
          event: const VisitorEvent(
            id: 'hall-event',
            title: 'Hall event',
            buildingId: 'mall',
            building: 'Mall',
            location: 'Atrium',
            schedule: '',
            description: '',
            isOngoing: true,
            icon: Icons.event,
            place: VisitorEventPlace(spaceId: 'hall-space', floorId: 'f2'),
          ),
          store: store,
          buildingLoader: (_) async => mall,
        ),
      ),
    );
    await t.pump();
    final page = t.widget<VisitorEventBuildingPage>(
      find.byType(VisitorEventBuildingPage),
    );
    expect(page.place!.spaceId, 'hall-space');
    expect(page.poiId, isNull);
    expect(page.openDirections, isTrue);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });

  testWidgets(
    'building arrival hands off to exact POI, only indoor arrival completes journey',
    (t) async {
      final store = MemoryJourneyStore();
      await t.pumpWidget(
        MaterialApp(
          home: EventJourneyPage(
            event: event(),
            store: store,
            buildingLoader: (id) async {
              expect(id, 'mall');
              return mall;
            },
            outdoorBuilder: (b, done) {
              expect(b.id, 'mall');
              return step('Outdoor', done);
            },
            poiBuilder: (b, done) => step('POI details', done),
            indoorBuilder: (b, done) => step('Indoor', done),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Chỉ đường đến tòa nhà'));
      await t.pumpAndSettle();
      expect(find.text('Outdoor'), findsOneWidget);
      expect(store.values.values.any((v) => v), false);
      await t.tap(find.text('Tiếp tục'));
      await t.pumpAndSettle();
      expect(find.text('POI details'), findsOneWidget);
      expect(store.values['mall/poi/event'], true);
      expect(find.textContaining('Đã hoàn thành'), findsNothing);
      await t.tap(find.text('Tiếp tục'));
      await t.pumpAndSettle();
      expect(find.text('Indoor'), findsOneWidget);
      await t.tap(find.text('Tiếp tục'));
      await t.pumpAndSettle();
      expect(find.textContaining('Đã hoàn thành'), findsOneWidget);
      expect(store.values['mall/poi/event'], false);
      expect(find.text('Xem thông tin sự kiện'), findsOneWidget);
    },
  );
  testWidgets(
    'cancelled indoor route retains POI stage and reopening resumes',
    (t) async {
      final store = MemoryJourneyStore()..values['mall/poi/event'] = true;
      Widget app() => MaterialApp(
        home: EventJourneyPage(
          event: event(),
          store: store,
          buildingLoader: (_) async => mall,
          poiBuilder: (_, done) => step('Resume POI', done),
          indoorBuilder: (_, done) => step('Choose indoor start', done),
        ),
      );
      await t.pumpWidget(app());
      await t.pumpAndSettle();
      expect(find.text('Resume POI'), findsOneWidget);
      await t.tap(find.text('Tiếp tục'));
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Resume POI'), findsOneWidget);
      expect(store.values['mall/poi/event'], true);
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(app());
      await t.pumpAndSettle();
      expect(find.text('Resume POI'), findsOneWidget);
    },
  );
  for (final scale in [1.0, 1.6]) {
    testWidgets(
      'mall-only event never invents POI route, compact layout $scale',
      (t) async {
        t.view.physicalSize = const Size(320, 700);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => EventJourneyPage(
                          event: event(poi: null),
                          store: MemoryJourneyStore(),
                          buildingLoader: (_) async => mall,
                          poiBuilder: (_, _) =>
                              throw StateError('Must not open POI'),
                        ),
                      ),
                    ),
                    child: const Text('Event detail'),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.tap(find.text('Event detail'));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('Tôi đã ở trong tòa nhà'));
        await t.tap(find.text('Tôi đã ở trong tòa nhà'));
        await t.pumpAndSettle();
        await t.tap(find.text('Tôi đã ở đây'));
        await t.pumpAndSettle();
        expect(find.text('Event detail'), findsOneWidget);
        expect(find.byType(EventJourneyPage), findsNothing);
        expect(find.textContaining('Đã hoàn thành'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('wrong building is rejected, retry works', (t) async {
    var fail = true;
    await t.pumpWidget(
      MaterialApp(
        home: EventJourneyPage(
          event: event(),
          store: MemoryJourneyStore(),
          buildingLoader: (_) async => fail
              ? const BuildingModel(
                  id: 'wrong',
                  name: 'Wrong',
                  address: '',
                  latitude: null,
                  longitude: null,
                )
              : mall,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Chưa tải được tòa nhà tổ chức.'), findsOneWidget);
    fail = false;
    await t.tap(find.text('Thử lại'));
    await t.pumpAndSettle();
    expect(find.text('Chỉ đường đến tòa nhà'), findsOneWidget);
  });
}
