import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_events_section.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_events_section.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';

const building = BuildingModel(
  id: 'mall',
  name: 'Mall',
  address: '',
  latitude: null,
  longitude: null,
);

class Events implements VisitorEventSource {
  int calls = 0;
  bool fail = false;
  List<VisitorEvent> items = [];
  @override
  Future<List<VisitorEvent>> live(BuildingModel b) async {
    calls++;
    if (fail) throw Exception('offline');
    return items;
  }
}

VisitorEvent event(int i) => VisitorEvent(
  id: '$i',
  buildingId: 'mall',
  title: 'Event $i',
  building: 'Mall',
  location: 'Sảnh',
  schedule: '22/10/2026',
  description: 'Nội dung $i',
  isOngoing: true,
  icon: Icons.event,
);
void main() {
  testWidgets('POI event badge uses a calendar icon and opens the event', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: Scaffold(
          body: SafeArea(
            child: PoiEventsSection(
              building: building,
              poiId: 'highlands',
              initialFeed: Future.value([event(1)]),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final badge = find.text('Sự kiện');
    final row = find.ancestor(of: badge, matching: find.byType(Row)).first;
    expect(
      find.descendant(of: row, matching: find.byIcon(Icons.event_outlined)),
      findsOneWidget,
    );
    await tester.tap(badge);
    await tester.pumpAndSettle();
    expect(find.text('Nội dung 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'empty event feed is not reloaded when scrolling past its sliver',
    (tester) async {
      final source = Events();
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              controller: scroll,
              cacheExtent: 0,
              slivers: [
                SliverList.list(
                  children: [
                    const SizedBox(height: 900),
                    BuildingEventsSection(building: building, source: source),
                    const SizedBox(height: 2400),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      for (var i = 0; i < 4; i++) {
        scroll.jumpTo(700);
        for (var frame = 0; frame < 8; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        scroll.jumpTo(1900);
        await tester.pump();
      }
      expect(
        source.calls,
        1,
        reason: 'Empty event sliver must retain its loaded state',
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final scale in [1.0, 1.6]) {
    testWidgets('event shelf swipes at 320px and text scale $scale', (t) async {
      t.view.physicalSize = const Size(320, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final source = Events()..items = [event(1), event(2)];
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: BuildingEventsSection(building: building, source: source),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final shelf = find.byKey(const ValueKey('building-events-carousel'));
      expect(t.widget<ListView>(shelf).scrollDirection, Axis.horizontal);
      await t.drag(shelf, const Offset(-270, 0));
      await t.pumpAndSettle();
      await t.tap(find.text('Event 2'));
      await t.pumpAndSettle();
      expect(find.text('Nội dung 2'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'empty hides, errors retry, carousel opens details and full list',
    (t) async {
      final source = Events();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BuildingEventsSection(building: building, source: source),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Sự kiện'), findsNothing);
      await t.pumpWidget(const SizedBox());
      source.fail = true;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BuildingEventsSection(building: building, source: source),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Chưa tải được sự kiện.'), findsOneWidget);
      source.fail = false;
      source.items = [event(1), event(2), event(3)];
      await t.tap(find.text('Tải lại sự kiện'));
      await t.pumpAndSettle();
      expect(find.text('Event 1'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('building-events-carousel')),
        findsOneWidget,
      );
      await t.tap(find.text('Event 1'));
      await t.pumpAndSettle();
      expect(find.text('Nội dung 1'), findsOneWidget);
      Navigator.of(t.element(find.text('Nội dung 1'))).pop();
      await t.pumpAndSettle();
      await t.tap(find.text('Xem tất cả'));
      await t.pumpAndSettle();
      expect(find.byType(VisitorEventsPage), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Event 3'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(find.text('Event 3'), findsOneWidget);
    },
  );
}
