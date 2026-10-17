import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'visitor_offer.dart';

abstract class VisitorOfferSource {
  Future<List<VisitorOffer>> live(BuildingModel building);
}

class ApiVisitorOfferSource implements VisitorOfferSource {
  const ApiVisitorOfferSource(this.dio);
  final Dio dio;

  @override
  Future<List<VisitorOffer>> live(
    BuildingModel building, {
    String? poiId,
  }) async {
    try {
      final response = await dio.get<Object?>(
        '/api/v1/buildings/${Uri.encodeComponent(building.id)}/promotions/live',
        queryParameters: {'poiId': ?poiId},
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] != true || body?['data'] is! List) {
        throw const ServerException('Dữ liệu ưu đãi chưa hợp lệ.');
      }
      final offers = <VisitorOffer>[];
      for (final raw in body!['data'] as List) {
        if (raw is! Map) {
          throw const ServerException('Dữ liệu ưu đãi chưa hợp lệ.');
        }
        final phase = raw['phase'];
        if (phase == 'ENDED') continue;
        if (phase != 'ONGOING' && phase != 'UPCOMING') {
          throw const ServerException('Trạng thái ưu đãi chưa hợp lệ.');
        }
        final poi = raw['poi'];
        final id = raw['promotionId'];
        final title = raw['title'];
        final start = DateTime.tryParse(
          raw['startTime']?.toString() ?? '',
        )?.toLocal();
        final end = DateTime.tryParse(
          raw['endTime']?.toString() ?? '',
        )?.toLocal();
        if (id is! String ||
            id.isEmpty ||
            title is! String ||
            title.trim().isEmpty ||
            poi is! Map ||
            poi['poiId'] is! String ||
            (poi['poiId'] as String).isEmpty ||
            start == null ||
            end == null ||
            !end.isAfter(start)) {
          throw const ServerException('Dữ liệu ưu đãi chưa hợp lệ.');
        }
        String date(DateTime d) =>
            '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
        offers.add(
          VisitorOffer(
            id: id,
            title: title,
            description: raw['description']?.toString() ?? '',
            merchantName: poi['poiName']?.toString() ?? 'Cửa hàng',
            buildingName: building.name,
            buildingId: building.id,
            poiId: poi['poiId'] as String,
            floorName: poi['floorName']?.toString(),
            bannerUrl: raw['bannerUrl']?.toString(),
            startTime: start,
            endTime: end,
            isOngoing: phase == 'ONGOING',
            validityLabel: '${date(start)} – ${date(end)}',
            // BE currently provides description, not separate redemption/terms fields.
            terms: '',
          ),
        );
      }
      return offers;
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Chưa tải được ưu đãi. Vui lòng thử lại.',
      );
    }
  }
}

class VisitorOfferFeed {
  const VisitorOfferFeed(this.offers, this.failedBuildings);
  final List<VisitorOffer> offers;
  final List<BuildingModel> failedBuildings;
}

/// Keep successful buildings visible; limit concurrent requests to four.
Future<VisitorOfferFeed> loadVisitorOfferFeed(
  VisitorOfferSource source,
  List<BuildingModel> buildings,
) async {
  final unique = {
    for (final b in buildings)
      if (b.id.isNotEmpty) b.id: b,
  }.values.toList();
  final offers = <VisitorOffer>[];
  final failed = <BuildingModel>[];
  for (var offset = 0; offset < unique.length; offset += 4) {
    await Future.wait(
      unique.skip(offset).take(4).map((b) async {
        try {
          offers.addAll(await source.live(b));
        } catch (_) {
          failed.add(b);
        }
      }),
    );
  }
  final result =
      {for (final o in offers) '${o.buildingId}:${o.id}': o}.values.toList()
        ..sort((a, b) {
          if (a.isOngoing != b.isOngoing) return a.isOngoing ? -1 : 1;
          return (a.startTime ?? DateTime(9999)).compareTo(
            b.startTime ?? DateTime(9999),
          );
        });
  return VisitorOfferFeed(result, failed);
}
