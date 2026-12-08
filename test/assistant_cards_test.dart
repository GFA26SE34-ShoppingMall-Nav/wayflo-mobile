import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/presentation/assistant_cards.dart';
import 'package:wayflo_mobile/features/assistant/presentation/markdown_text.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// A host for tiles taller than the screen of a test.
Widget _scrollHost(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

const _routeJson = {
  'type': 'ROUTE',
  'routeId': 'wc-2',
  'buildingId': 'b1',
  'from': {'poiId': 'katinat', 'spaceId': null, 'point': null},
  'fromLabel': 'cạnh Katinat, tầng 2',
  'to': {'poiId': null, 'spaceId': 'wc-2', 'point': null},
  'toLabel': 'Nhà vệ sinh',
  'toPoiId': null,
  'toFloorName': 'Tầng 2',
  'mode': 'ACCESSIBLE',
  'distanceM': 96,
  'minutes': 2,
  'floors': 1,
  'rides': <String>[],
  'steps': [
    'Ra khỏi Katinat, rẽ phải, đi 20 m',
    'Rẽ trái, đi 30 m',
    'Đi thẳng 40 m',
    'Rẽ phải, đi 6 m',
    'Đến Nhà vệ sinh',
  ],
  'arrival': 'inside',
  'warnings': ['Thang cuốn A'],
};

void main() {
  group('MarkdownText', () {
    const style = TextStyle(fontSize: 14);

    test(
      'bold pairs become bold spans and an unpaired marker stays as written',
      () {
        final spans = MarkdownText.inline(
          'Mình thấy **Cộng Cà Phê** nè',
          style,
        );
        expect(spans.map((s) => (s as TextSpan).text), [
          'Mình thấy ',
          'Cộng Cà Phê',
          ' nè',
        ]);
        expect((spans[1] as TextSpan).style!.fontWeight, FontWeight.w700);
        final unpaired = MarkdownText.inline('a **b', style);
        expect((unpaired.single as TextSpan).text, 'a **b');
      },
    );

    test('plain drops the markers for chips', () {
      expect(
        MarkdownText.plain('Mình muốn tới **Katinat**'),
        'Mình muốn tới Katinat',
      );
    });

    testWidgets('strips leaked trailing json block from rendered reply', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const MarkdownText(
            'Trong mall có:\n- **Gong Cha** · Tầng 1\njson\n{\n  "reply": "Trong mall...',
            style: style,
          ),
        ),
      );
      expect(find.text('Gong Cha · Tầng 1'), findsOneWidget);
      expect(find.textContaining('"reply"'), findsNothing);
    });

    testWidgets('draws bullets, numbers and paragraphs', (tester) async {
      await tester.pumpWidget(
        _host(
          const MarkdownText(
            'Có hai quán nè:\n- **Highlands** · tầng 3\n- **Cộng** · tầng 1\n1. Đi thẳng\nBạn chọn quán nào?',
            style: style,
          ),
        ),
      );
      expect(find.text('Có hai quán nè:'), findsOneWidget);
      expect(find.text('Highlands · tầng 3'), findsOneWidget);
      expect(find.text('•'), findsNWidgets(2));
      expect(find.text('1.'), findsOneWidget);
      expect(find.text('Bạn chọn quán nào?'), findsOneWidget);
    });

    testWidgets('never turns text into a link or a picture', (tester) async {
      await tester.pumpWidget(
        _host(
          const MarkdownText(
            'xem [trang](https://x.example) ![a](b)',
            style: style,
          ),
        ),
      );
      expect(find.byType(Image), findsNothing);
      expect(find.textContaining('[trang](https://x.example)'), findsOneWidget);
    });
  });

  group('card parsing', () {
    test('reads the details and ignores pictures that are not https', () {
      final poi =
          AssistantCard.fromJson({
                'type': 'POI',
                'poiId': 'p',
                'title': 'Katinat',
                'buildingName': 'Wayflo Demo Mall',
                'floorName': 'Tầng 2',
                'imageUrl': 'http://insecure.example/a.png',
                'hoursToday': '08:00-22:00',
              })!
              as AssistantPoiCard;
      expect(poi.imageUrl, isNull);
      expect(poi.floorName, 'Tầng 2');
      expect(poi.hoursToday, '08:00-22:00');

      final event =
          AssistantCard.fromJson({
                'type': 'EVENT',
                'eventId': 'e',
                'title': 'Đại nhạc hội',
                'eventType': 'ENTERTAINMENT',
                'startTime': '2026-10-16T10:00:00+07:00',
                'endTime': '2026-10-16T19:00:00+07:00',
                'live': true,
                'imageUrl': 'https://img.example/a.png',
              })!
              as AssistantEventCard;
      expect(event.startTime, isNotNull);
      expect(event.live, isTrue);
      expect(event.imageUrl, 'https://img.example/a.png');

      final building =
          AssistantCard.fromJson({
                'type': 'BUILDING',
                'buildingId': 'b',
                'title': 'Wayflo Demo Mall',
                'subtitle': 'Thủ Đức',
                'hours': '09:30-22:00',
                'openNow': true,
              })!
              as AssistantBuildingCard;
      expect(building.buildingId, 'b');
      expect(building.hours, '09:30-22:00');
      expect(
        AssistantCard.fromJson({'type': 'BUILDING', 'title': 'x'}),
        isNull,
      );
    });

    test('event time reads on one line for the same day and two for a run', () {
      expect(
        eventTimeText(
          DateTime(2026, 10, 16, 10),
          DateTime(2026, 10, 16, 19, 30),
        ),
        '10:00 – 19:30 · 16/10',
      );
      expect(
        eventTimeText(DateTime(2026, 10, 16, 10), DateTime(2026, 10, 18, 22)),
        '16/10 10:00 – 18/10 22:00',
      );
      expect(eventTimeText(null, DateTime(2026)), isNull);
      expect(eventTypeLabel('SALE'), 'Khuyến mãi');
      expect(eventTypeLabel('ODD'), isNull);
    });
  });

  group('card tiles', () {
    testWidgets(
      'a place shows where it is, whether it is open and today\'s hours',
      (tester) async {
        var tapped = false;
        await tester.pumpWidget(
          _host(
            AssistantCardTile(
              card: const AssistantPoiCard(
                poiId: 'p',
                title: 'Katinat',
                category: 'Cà phê',
                rating: 4.4,
                openNow: true,
                buildingName: 'Wayflo Demo Mall',
                floorName: 'Tầng 2',
                hoursToday: '08:00-22:00',
              ),
              onTap: () => tapped = true,
            ),
          ),
        );
        expect(find.text('Katinat'), findsOneWidget);
        expect(find.text('Cà phê · ★ 4.4'), findsOneWidget);
        expect(find.text('Tầng 2 · Wayflo Demo Mall'), findsOneWidget);
        expect(find.text('Đang mở'), findsOneWidget);
        expect(find.text('08:00-22:00'), findsOneWidget);
        await tester.tap(find.text('Katinat'));
        expect(tapped, isTrue);
      },
    );

    testWidgets('a closed place says so', (tester) async {
      await tester.pumpWidget(
        _host(
          AssistantCardTile(
            card: const AssistantPoiCard(
              poiId: 'p',
              title: 'Cộng',
              subtitle: 'Wayflo Demo Mall · Tầng 1',
              openNow: false,
            ),
            onTap: () {},
          ),
        ),
      );
      expect(find.text('Đã đóng'), findsOneWidget);
      expect(find.text('Wayflo Demo Mall · Tầng 1'), findsOneWidget);
    });

    testWidgets('an event shows its type, state, time and venue', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          AssistantCardTile(
            card: AssistantEventCard(
              eventId: 'e',
              title: 'Đại nhạc hội mùa thu',
              eventType: 'ENTERTAINMENT',
              live: true,
              startTime: DateTime(2026, 10, 16, 10),
              endTime: DateTime(2026, 10, 16, 19),
              venueName: 'Sân khấu ngoài trời',
              buildingName: 'Wayflo Demo Mall',
            ),
            onTap: () {},
          ),
        ),
      );
      expect(find.text('Giải trí'), findsOneWidget);
      expect(find.text('Đang diễn ra'), findsOneWidget);
      expect(find.text('10:00 – 19:00 · 16/10'), findsOneWidget);
      expect(
        find.text('Sân khấu ngoài trời · Wayflo Demo Mall'),
        findsOneWidget,
      );
    });

    testWidgets('a long event fits inside the vertical card shelf', (
      tester,
    ) async {
      await tester.pumpWidget(
        _scrollHost(
          AssistantCardShelf(
            cards: [
              AssistantEventCard(
                eventId: 'long-event',
                title: 'Workshop Nghệ thuật Pha chế Cà phê cuối tuần',
                eventType: 'WORKSHOP',
                live: true,
                startTime: DateTime(2026, 11, 1, 23, 5),
                endTime: DateTime(2026, 11, 17, 23, 5),
                venueName: 'Starbucks',
                buildingName: 'Wayflo Demo Mall',
              ),
              const AssistantPoiCard(
                poiId: 'poi-2',
                title: 'Phúc Long',
                category: 'Cà phê',
                floorName: 'Tầng 1',
                buildingName: 'Wayflo Demo Mall',
                openNow: true,
                hoursToday: '09:00-22:00',
              ),
            ],
            onTap: (_) {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Workshop'), findsOneWidget);
      expect(find.text('Đang diễn ra'), findsOneWidget);
      expect(find.text('Xem'), findsNWidgets(2));
      final firstRect = tester.getRect(
        find.text('Workshop Nghệ thuật Pha chế Cà phê cuối tuần'),
      );
      final secondRect = tester.getRect(find.text('Phúc Long'));
      expect(secondRect.top, greaterThan(firstRect.bottom));
    });

    testWidgets('a building shows its address and opening hours', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          AssistantCardTile(
            card: const AssistantBuildingCard(
              buildingId: 'b',
              title: 'Wayflo Demo Mall',
              subtitle: 'Vincom Mega Mall, TP. Thủ Đức',
              hours: '09:30-22:00',
              openNow: false,
            ),
            onTap: () {},
          ),
        ),
      );
      expect(find.text('Wayflo Demo Mall'), findsOneWidget);
      expect(find.text('Vincom Mega Mall, TP. Thủ Đức'), findsOneWidget);
      expect(find.text('Đã đóng cửa'), findsOneWidget);
      expect(find.text('09:30-22:00'), findsOneWidget);
    });
  });

  group('Route, visit and amenity tiles', () {
    test('a route card is read with where it starts and where it ends', () {
      final card = AssistantCard.fromJson(_routeJson)! as AssistantRouteCard;

      expect(card.title, 'Nhà vệ sinh');
      expect(card.buildingId, 'b1');
      expect((card.from as PoiEndpoint).poiId, 'katinat');
      expect((card.to as SpaceEndpoint).spaceId, 'wc-2');
      expect(card.toPoiId, isNull);
      expect(card.mode, RouteMode.accessible);
      expect(card.minutes, 2);
      expect(card.steps, hasLength(5));
      expect(card.warnings, ['Thang cuốn A']);
    });

    test('a point end is a spot on a floor', () {
      expect(
        AssistantRouteCard.endpoint({
          'point': {'floorId': 'f2', 'x': 1, 'y': 2.5},
        }),
        isA<PointEndpoint>()
            .having((p) => p.floorId, 'floorId', 'f2')
            .having((p) => p.y, 'y', 2.5),
      );
      expect(AssistantRouteCard.endpoint({'poiId': null}), isNull);
    });

    test('a route card without its ends is dropped', () {
      expect(AssistantCard.fromJson({..._routeJson, 'from': null}), isNull);
    });

    testWidgets('the tile shows the walk, the first steps and opens the map', (
      tester,
    ) async {
      var opened = 0;
      final card = AssistantCard.fromJson(_routeJson)! as AssistantRouteCard;
      await tester.pumpWidget(
        _scrollHost(AssistantRouteTile(card: card, onOpen: () => opened++)),
      );

      expect(find.text('Đường tới Nhà vệ sinh'), findsOneWidget);
      expect(find.text('Từ cạnh Katinat, tầng 2'), findsOneWidget);
      expect(find.text('2 phút'), findsOneWidget);
      expect(find.text('Cùng tầng'), findsOneWidget);
      expect(find.text('Ra khỏi Katinat, rẽ phải, đi 20 m'), findsOneWidget);
      expect(find.text('Đến Nhà vệ sinh'), findsNothing);
      expect(find.text('và 1 bước nữa trên bản đồ'), findsOneWidget);
      expect(find.textContaining('Thang cuốn A'), findsOneWidget);

      await tester.tap(find.text('Xem đường đi trên bản đồ'));
      expect(opened, 1);
    });

    testWidgets('a visit lists its stops with times and opens one on tap', (
      tester,
    ) async {
      AssistantItineraryStop? opened;
      const visit = AssistantItineraryCard(
        itineraryId: 'v1',
        title: 'Lộ trình 2 điểm',
        buildingId: 'b1',
        totalMinutes: 125,
        walkMinutes: 4,
        stops: [
          AssistantItineraryStop(
            poiId: 'p1',
            title: 'Tiniworld',
            floorName: 'Tầng trệt',
            purpose: 'cho bé chơi',
            arriveAt: '18:10',
            leaveAt: '19:10',
          ),
          AssistantItineraryStop(poiId: 'p2', title: 'Bếp Cuốn Hà Nội'),
        ],
      );
      await tester.pumpWidget(
        _scrollHost(
          AssistantItineraryTile(card: visit, onOpenStop: (s) => opened = s),
        ),
      );

      expect(find.text('Tổng 2 giờ 5 phút'), findsOneWidget);
      expect(find.text('Đi bộ 4 phút'), findsOneWidget);
      expect(find.text('Tiniworld · Tầng trệt'), findsOneWidget);
      expect(find.text('18:10–19:10 · cho bé chơi'), findsOneWidget);
      await tester.tap(find.text('Bếp Cuốn Hà Nội'));
      expect(opened!.poiId, 'p2');
    });

    testWidgets(
      'a stop that happens at the same time as another says so and keeps its number',
      (tester) async {
        const visit = AssistantItineraryCard(
          itineraryId: 'v2',
          title: 'Lộ trình 2 điểm',
          buildingId: 'b1',
          stops: [
            AssistantItineraryStop(
              poiId: 'p1',
              title: 'Tiniworld',
              stage: 2,
              overlapsStage: 1,
            ),
            AssistantItineraryStop(
              poiId: 'p2',
              title: 'Highlands Coffee',
              stage: 1,
              overlapsStage: 2,
            ),
          ],
        );
        await tester.pumpWidget(
          _scrollHost(AssistantItineraryTile(card: visit, onOpenStop: (_) {})),
        );

        // Time order on the card; the numbers are the ones the chat speaks of.
        expect(find.text('2'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('Cùng lúc với điểm 1'), findsOneWidget);
        expect(find.text('Cùng lúc với điểm 2'), findsOneWidget);
      },
    );

    testWidgets('a stop just added or changed says so', (tester) async {
      const visit = AssistantItineraryCard(
        itineraryId: 'v3',
        title: 'Lộ trình 2 điểm',
        buildingId: 'b1',
        stops: [
          AssistantItineraryStop(
            poiId: 'p1',
            title: 'Kichi Kichi',
            badge: 'CHANGED',
          ),
          AssistantItineraryStop(
            poiId: 'p2',
            title: 'Book Street',
            badge: 'NEW',
          ),
        ],
      );
      await tester.pumpWidget(
        _scrollHost(AssistantItineraryTile(card: visit, onOpenStop: (_) {})),
      );
      expect(find.text('Đã đổi'), findsOneWidget);
      expect(find.text('Mới'), findsOneWidget);
    });

    test('a stop reads its number and the one it overlaps from the reply', () {
      final stop = AssistantItineraryStop.fromJson({
        'poiId': 'p',
        'title': 'Tiniworld',
        'stage': 3,
        'overlapsStage': 2,
      })!;
      expect((stop.stage, stop.overlapsStage), (3, 2));
      final plain = AssistantItineraryStop.fromJson({
        'poiId': 'p',
        'title': 'Zara',
        'stage': 'x',
      })!;
      expect((plain.stage, plain.overlapsStage), (null, null));
    });

    testWidgets('a restroom card says how far it is', (tester) async {
      const wc = AssistantAmenityCard(
        amenityId: 'wc',
        kind: 'RESTROOM',
        title: 'Nhà vệ sinh',
        floorName: 'Tầng 2',
        minutes: 2,
        distanceM: 121,
      );
      await tester.pumpWidget(
        _scrollHost(AssistantCardTile(card: wc, onTap: () {})),
      );

      expect(find.text('Nhà vệ sinh'), findsOneWidget);
      expect(find.text('2 phút đi bộ · 121 m'), findsOneWidget);
      expect(find.byIcon(Icons.wc_rounded), findsOneWidget);
    });
  });
}
