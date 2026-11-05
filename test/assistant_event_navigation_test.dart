import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/visitor/presentation/assistant_event_navigation.dart';

void main() {
  const card = AssistantEventCard(
    eventId: 'event-1',
    buildingId: 'building-1',
    poiId: 'poi-card',
    title: 'Sự kiện từ AI',
    buildingName: 'WayFlo Mall',
    venueName: 'Sảnh chính',
    eventType: 'COMMUNITY',
    live: false,
  );

  test('assistant event keeps a useful fallback without API enrichment', () {
    final event = visitorEventFromAssistant(card);

    expect(event.id, 'event-1');
    expect(event.title, 'Sự kiện từ AI');
    expect(event.building, 'WayFlo Mall');
    expect(event.location, 'Sảnh chính');
    expect(event.schedule, 'Lịch đang cập nhật');
    expect(event.poiId, 'poi-card');
  });

  test('detail API enriches the canonical event model', () {
    final event = visitorEventFromAssistant(
      card,
      detail: {
        'title': 'Sự kiện đầy đủ',
        'description': 'Mô tả từ API',
        'phase': 'ONGOING',
        'eventType': 'WORKSHOP',
        'startTime': '2026-11-06T09:00:00',
        'endTime': '2026-11-06T11:30:00',
        'poi': {'poiId': 'poi-api', 'poiName': 'Atrium', 'floorName': 'Tầng 1'},
      },
    );

    expect(event.title, 'Sự kiện đầy đủ');
    expect(event.description, 'Mô tả từ API');
    expect(event.isOngoing, isTrue);
    expect(event.type, 'WORKSHOP');
    expect(event.poiId, 'poi-api');
    expect(event.location, 'Atrium · Tầng 1');
    expect(event.schedule, contains('09:00'));
    expect(event.schedule, contains('11:30'));
  });
}
