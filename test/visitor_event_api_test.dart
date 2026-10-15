import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';

const building = BuildingModel(
  id: 'b',
  name: 'Tòa nhà thật',
  address: '',
  latitude: 10,
  longitude: 106,
);

class FakeEvents implements VisitorEventSource {
  bool fail = true;
  @override
  Future<List<VisitorEvent>> live(BuildingModel b) async {
    if (fail) throw const NetworkException();
    return [
      VisitorEvent(
        title: 'Sự kiện từ BE',
        building: b.name,
        location: 'Sảnh',
        schedule: 'Lịch thật',
        description: 'Nội dung thật',
        isOngoing: true,
        icon: Icons.event_outlined,
      ),
    ];
  }
}

void main() {
  test('event filtering ignores Vietnamese accents', () {
    expect(normalizeEventQuery('Âm nhạc ở Đồng Khởi'), 'am nhac o dong khoi');
  });
  test(
    'visitor event feed uses live endpoint and keeps published details',
    () async {
      final dio = Dio();
      RequestOptions? asked;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            asked = o;
            h.resolve(
              Response(
                requestOptions: o,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': [
                    {
                      'eventId': 'e',
                      'title': 'Workshop',
                      'description': 'Details',
                      'phase': 'UPCOMING',
                      'startTime': '2026-10-15T12:00:00Z',
                      'endTime': '2026-10-15T14:00:00Z',
                      'poi': {
                        'poiId': 'p',
                        'poiName': 'Store',
                        'floorName': 'L2',
                      },
                    },
                    {'eventId': 'old', 'title': 'Ended', 'phase': 'ENDED'},
                  ],
                },
              ),
            );
          },
        ),
      );
      final events = await ApiVisitorEventSource(dio).live(building);
      expect(asked!.path, '/api/v1/buildings/b/events/live');
      expect(events, hasLength(1));
      expect(events.single.buildingId, 'b');
      expect(events.single.poiId, 'p');
      expect(events.single.location, 'Store · L2');
      expect(events.single.schedule, contains('15/10/2026'));
    },
  );
  testWidgets(
    'event feed shows retry, never falls back to demo, then real detail',
    (tester) async {
      final source = FakeEvents();
      await tester.pumpWidget(
        MaterialApp(
          home: VisitorEventsPage(buildings: const [building], source: source),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thử lại'), findsOneWidget);
      expect(find.text('Cuối tuần âm nhạc'), findsNothing);
      source.fail = false;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.text('Sự kiện từ BE'), findsOneWidget);
      expect(find.textContaining('Dữ liệu sự kiện mẫu'), findsNothing);
      await tester.tap(find.text('Sự kiện từ BE'));
      await tester.pumpAndSettle();
      expect(find.text('Nội dung thật'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
