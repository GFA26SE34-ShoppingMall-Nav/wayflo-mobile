import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'visitor_offer.dart';

abstract class VisitorOfferSource {
  Future<List<VisitorOffer>> live(BuildingModel building);
}

class ApiVisitorOfferSource implements VisitorOfferSource {
  const ApiVisitorOfferSource(this.dio);
  final Dio dio;

  Future<VisitorOfferFeed> feed(
    List<BuildingModel> buildings, {
    String? query,
    int page = 0,
    int size = 100,
  }) async {
    try {
      final response = await dio.get<Object?>(
        '/api/v1/promotions/live',
        queryParameters: {
          'q': ?query,
          'sort': 'NEWEST',
          'page': page,
          'size': size,
        },
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      final content = data?['content'];
      if (body?['success'] != true || content is! List) {
        throw const ServerException('Dữ liệu ưu đãi chưa hợp lệ.');
      }
      return VisitorOfferFeed(
        [
          for (final raw in content)
            if (raw is Map)
              _offer(Map<String, dynamic>.from(raw), fallback: null),
        ],
        const [],
        hasMore: data?['last'] == false,
      );
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Chưa tải được ưu đãi. Vui lòng thử lại.',
      );
    }
  }

  Future<Map<String, int>> counts(List<String> poiIds) async {
    if (poiIds.isEmpty) return const {};
    try {
      final response = await dio.get<Object?>(
        '/api/v1/promotions/counts',
        queryParameters: {'poiIds': poiIds.join(',')},
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      if (body?['success'] != true || data == null) {
        throw const ServerException('Dữ liệu số ưu đãi chưa hợp lệ.');
      }
      return {
        for (final entry in data.entries)
          if (entry.value is num) entry.key: (entry.value as num).toInt(),
      };
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Chưa tải được số ưu đãi.',
      );
    }
  }

  @override
  Future<List<VisitorOffer>> live(
    BuildingModel building, {
    String? poiId,
  }) async {
    try {
      final response = await dio.get<Object?>(
        '/api/v1/promotions/live',
        queryParameters: {
          'buildingId': building.id,
          'poiId': ?poiId,
          'size': 100,
        },
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      if (body?['success'] != true || data?['content'] is! List) {
        throw const ServerException('Dữ liệu ưu đãi chưa hợp lệ.');
      }
      final offers = <VisitorOffer>[];
      for (final raw in data!['content'] as List) {
        if (raw is! Map) {
          throw const ServerException('Dữ liệu ưu đãi chưa hợp lệ.');
        }
        final map = Map<String, dynamic>.from(raw);
        if (map['phase'] == 'ENDED') continue;
        offers.add(_offer(map, fallback: building, poiId: poiId));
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

  VisitorOffer _offer(
    Map<String, dynamic> raw, {
    required BuildingModel? fallback,
    String? poiId,
  }) {
    final phase = raw['phase'];
    final poi = promotionStore(
      raw['pois'],
      buildingId: fallback?.id,
      poiId: poiId,
    );
    final start = DateTime.tryParse(
      raw['startTime']?.toString() ?? '',
    )?.toLocal();
    final end = DateTime.tryParse(raw['endTime']?.toString() ?? '')?.toLocal();
    if ((phase != 'ONGOING' && phase != 'UPCOMING') ||
        raw['promotionId'] is! String ||
        raw['title'] is! String ||
        poi == null ||
        poi['poiId'] is! String ||
        start == null ||
        end == null ||
        !end.isAfter(start)) {
      throw const ServerException('Dữ liệu ưu đãi chưa hợp lệ.');
    }
    final buildingId = poi['buildingId']?.toString() ?? fallback?.id ?? '';
    final buildingName =
        poi['buildingName']?.toString() ?? fallback?.name ?? '';
    if (buildingId.isEmpty || buildingName.isEmpty) {
      throw const ServerException('Ưu đãi chưa có thông tin tòa nhà.');
    }
    String date(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return VisitorOffer(
      id: raw['promotionId'] as String,
      title: raw['title'] as String,
      description: raw['description']?.toString() ?? '',
      merchantName: poi['poiName']?.toString() ?? 'Cửa hàng',
      buildingName: buildingName,
      buildingId: buildingId,
      poiId: poi['poiId'] as String,
      floorName: poi['floorName']?.toString(),
      bannerUrl: raw['bannerUrl']?.toString(),
      imageUrls: switch (raw['imageUrls']) {
        final List images => images.whereType<String>().toList(),
        _ => const [],
      },
      startTime: start,
      endTime: end,
      isOngoing: phase == 'ONGOING',
      validityLabel: '${date(start)} – ${date(end)}',
      terms: '',
    );
  }
}

class VisitorOfferFeed {
  const VisitorOfferFeed(
    this.offers,
    this.failedBuildings, {
    this.hasMore = false,
  });
  final bool hasMore;
  final List<VisitorOffer> offers;
  final List<BuildingModel> failedBuildings;
}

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
