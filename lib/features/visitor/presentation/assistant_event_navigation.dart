import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';

import '../data/visitor_event.dart';

/// Converts an assistant card into the canonical event model shared by every
/// visitor entry point. Detail data wins when the enrichment request succeeds.
VisitorEvent visitorEventFromAssistant(
  AssistantEventCard card, {
  Map<String, dynamic>? detail,
}) {
  final poi = detail?['poi'];
  final poiMap = poi is Map ? poi : null;
  final start =
      DateTime.tryParse(detail?['startTime']?.toString() ?? '')?.toLocal() ??
      card.startTime?.toLocal();
  final end =
      DateTime.tryParse(detail?['endTime']?.toString() ?? '')?.toLocal() ??
      card.endTime?.toLocal();
  final venue = [
    poiMap?['poiName']?.toString(),
    poiMap?['floorName']?.toString(),
  ].whereType<String>().where((value) => value.trim().isNotEmpty).join(' · ');

  return VisitorEvent(
    id: card.eventId,
    buildingId: card.buildingId,
    poiId: poiMap?['poiId']?.toString() ?? card.poiId,
    title: detail?['title']?.toString() ?? card.title,
    building: detail?['buildingName']?.toString() ?? card.buildingName ?? '',
    location: venue.isNotEmpty ? venue : card.venueName ?? 'Tại tòa nhà',
    schedule: _eventSchedule(start, end),
    description: detail?['description']?.toString() ?? '',
    bannerUrl: detail?['bannerUrl']?.toString() ?? card.imageUrl,
    scope: detail?['eventScope']?.toString(),
    type: detail?['eventType']?.toString() ?? card.eventType,
    startTime: start,
    endTime: end,
    isOngoing: detail?['phase'] == 'ONGOING' || card.live == true,
    icon: Icons.event_outlined,
  );
}

String _eventSchedule(DateTime? start, DateTime? end) {
  if (start == null || end == null) return 'Lịch đang cập nhật';
  String two(int value) => value.toString().padLeft(2, '0');
  String value(DateTime date) =>
      '${two(date.day)}/${two(date.month)}/${date.year} · '
      '${two(date.hour)}:${two(date.minute)}';
  return '${value(start)} – ${value(end)}';
}
