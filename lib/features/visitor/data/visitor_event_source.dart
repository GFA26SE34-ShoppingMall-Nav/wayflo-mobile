import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'visitor_event.dart';
export 'visitor_event.dart';

abstract class VisitorEventSource {
  Future<List<VisitorEvent>> live(BuildingModel building);
}

class ApiVisitorEventSource implements VisitorEventSource {
  const ApiVisitorEventSource(this.dio);
  final Dio dio;
  @override
  Future<List<VisitorEvent>> live(
    BuildingModel building, {
    String? scope,
    String? poiId,
    String? type,
  }) async {
    try {
      final response = await dio.get<Object?>(
        '/api/v1/buildings/${Uri.encodeComponent(building.id)}/events/live',
        queryParameters: {'scope': ?scope, 'poiId': ?poiId, 'type': ?type},
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] != true || body?['data'] is! List) {
        throw const ServerException('Dữ liệu sự kiện chưa hợp lệ.');
      }
      final result = <VisitorEvent>[];
      for (final item in (body!['data'] as List).whereType<Map>()) {
        if (item['eventId'] == null || item['eventId'].toString().isEmpty) {
          continue;
        }
        if (item['status'] != null && item['status'] != 'APPROVED') continue;
        if (item['phase'] != 'ONGOING' && item['phase'] != 'UPCOMING') continue;
        final rawPois = item['pois'];
        final pois = (rawPois is List ? rawPois : const []).whereType<Map>();
        final legacyPoi = item['poi'];
        final poi = pois.firstOrNull ?? (legacyPoi is Map ? legacyPoi : null);
        final rawPlace = item['place'];
        final place =
            rawPlace is Map &&
                rawPlace['spaceId'] is String &&
                (rawPlace['spaceId'] as String).isNotEmpty
            ? VisitorEventPlace(
                spaceId: rawPlace['spaceId'] as String,
                floorId: rawPlace['floorId']?.toString(),
                floorName: rawPlace['floorName']?.toString(),
                spaceName: rawPlace['spaceName']?.toString(),
              )
            : null;
        final start = DateTime.tryParse(
          item['startTime']?.toString() ?? '',
        )?.toLocal();
        final end = DateTime.tryParse(
          item['endTime']?.toString() ?? '',
        )?.toLocal();
        String date(DateTime d) =>
            '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
        result.add(
          VisitorEvent(
            id: item['eventId']?.toString(),
            buildingId: building.id,
            place: place,
            status: item['status']?.toString(),
            title: item['title']?.toString() ?? 'Sự kiện',
            building: building.name,
            location: place != null && place.label.isNotEmpty
                ? place.label
                : poi is Map
                ? [
                    poi['poiName'],
                    poi['floorName'],
                  ].whereType<String>().where((s) => s.isNotEmpty).join(' · ')
                : 'Tại tòa nhà',
            poiId: poi?['poiId']?.toString(),
            poiIds: [
              for (final store in pois)
                if (store['poiId'] case final String id when id.isNotEmpty) id,
            ],
            description: item['description']?.toString() ?? '',
            bannerUrl: item['bannerUrl']?.toString(),
            scope: item['eventScope']?.toString(),
            type: item['eventType']?.toString(),
            startTime: start,
            endTime: end,
            schedule: start == null || end == null
                ? 'Lịch đang cập nhật'
                : '${date(start)} – ${date(end)}',
            isOngoing: item['phase'] == 'ONGOING',
            icon: Icons.event_outlined,
          ),
        );
      }
      return result;
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Chưa tải được sự kiện. Vui lòng thử lại.',
      );
    }
  }
}

class VisitorEventFeed {
  const VisitorEventFeed(this.events, this.failedBuildings);
  final List<VisitorEvent> events;
  final List<BuildingModel> failedBuildings;
}

/// Bounded reads, no demo fallback; keep successful buildings if one fails.
Future<VisitorEventFeed> loadVisitorEventFeed(
  VisitorEventSource source,
  List<BuildingModel> buildings,
) async {
  final unique = {
    for (final b in buildings)
      if (b.id.isNotEmpty) b.id: b,
  }.values.toList();
  final events = <VisitorEvent>[];
  final failed = <BuildingModel>[];
  for (var offset = 0; offset < unique.length; offset += 4) {
    await Future.wait(
      unique.skip(offset).take(4).map((building) async {
        try {
          events.addAll(await source.live(building));
        } catch (_) {
          failed.add(building);
        }
      }),
    );
  }
  final result =
      {
        for (final e in events) '${e.buildingId}:${e.id ?? e.title}': e,
      }.values.toList()..sort((a, b) {
        if (a.isOngoing != b.isOngoing) return a.isOngoing ? -1 : 1;
        return (a.startTime ?? DateTime(9999)).compareTo(
          b.startTime ?? DateTime(9999),
        );
      });
  return VisitorEventFeed(result, failed);
}
