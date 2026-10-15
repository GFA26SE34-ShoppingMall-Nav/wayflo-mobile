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
  Future<List<VisitorEvent>> live(BuildingModel building) async {
    try {
      final response = await dio.get<Object?>(
        '/api/v1/buildings/${Uri.encodeComponent(building.id)}/events/live',
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] != true || body?['data'] is! List) {
        throw const ServerException('Dữ liệu sự kiện chưa hợp lệ.');
      }
      final result = <VisitorEvent>[];
      for (final item in (body!['data'] as List).whereType<Map>()) {
        if (item['phase'] != 'ONGOING' && item['phase'] != 'UPCOMING') continue;
        final poi = item['poi'];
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
            title: item['title']?.toString() ?? 'Sự kiện',
            building: building.name,
            location: poi is Map
                ? [
                    poi['poiName'],
                    poi['floorName'],
                  ].whereType<String>().where((s) => s.isNotEmpty).join(' · ')
                : 'Tại tòa nhà',
            poiId: poi is Map ? poi['poiId']?.toString() : null,
            description: item['description']?.toString() ?? '',
            bannerUrl: item['bannerUrl']?.toString(),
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
