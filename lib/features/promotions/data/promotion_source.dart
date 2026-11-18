import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';

Map<String, dynamic>? promotionStore(
  Object? pois, {
  String? buildingId,
  String? poiId,
}) {
  if (pois is! List) return null;
  for (final raw in pois) {
    final store = ApiResponseDecoder.tryDecodeMap(raw);
    if (store == null) continue;
    final matches = poiId != null
        ? store['poiId'] == poiId
        : buildingId == null || store['buildingId'] == buildingId;
    if (matches) return store;
  }
  return null;
}

class StorePromotion {
  const StorePromotion({
    required this.id,
    required this.title,
    required this.description,
    required this.poiId,
    required this.buildingId,
    required this.phase,
    this.bannerUrl,
    this.imageUrls = const [],
    this.startTime,
    this.endTime,
    this.poiName = '',
    this.buildingName = '',
  });
  final String id, title, description, poiId, buildingId, phase;
  final String? bannerUrl;
  final List<String> imageUrls;
  final String poiName;
  final String buildingName;
  final DateTime? startTime, endTime;
  factory StorePromotion.fromJson(
    Map<String, dynamic> j, {
    String? buildingId,
    String? poiId,
  }) {
    final poi =
        promotionStore(j['pois'], buildingId: buildingId, poiId: poiId) ??
        const <String, dynamic>{};
    return StorePromotion(
      id: j['promotionId']?.toString() ?? '',
      title: j['title']?.toString() ?? '',
      description: j['description']?.toString() ?? '',
      poiId: poi['poiId']?.toString() ?? '',
      poiName: poi['poiName']?.toString() ?? '',
      buildingName: poi['buildingName']?.toString() ?? '',
      buildingId: poi['buildingId']?.toString() ?? '',
      phase: j['phase']?.toString() ?? '',
      bannerUrl: j['bannerUrl']?.toString(),
      imageUrls: switch (j['imageUrls']) {
        final List images => images.whereType<String>().toList(),
        _ => const [],
      },
      startTime: DateTime.tryParse(j['startTime']?.toString() ?? ''),
      endTime: DateTime.tryParse(j['endTime']?.toString() ?? ''),
    );
  }
  String get phaseLabel => phase == 'ONGOING' ? 'Đang diễn ra' : 'Sắp diễn ra';
  String get dates {
    String date(DateTime? d) => d == null
        ? ''
        : '${d.toLocal().day.toString().padLeft(2, '0')}/${d.toLocal().month.toString().padLeft(2, '0')}/${d.toLocal().year}';
    return [
      date(startTime),
      date(endTime),
    ].where((s) => s.isNotEmpty).join(' – ');
  }
}

abstract class PromotionSource {
  Future<List<StorePromotion>> forPoi(String buildingId, String poiId);
}

class ApiPromotionSource implements PromotionSource {
  const ApiPromotionSource(this.dio);
  final Dio dio;
  Future<PromotionFeedPage> discover({int page = 0, String? buildingId}) async {
    final response = await dio.get<Object?>(
      '/api/v1/promotions/live',
      queryParameters: {
        'page': page,
        'size': 20,
        'sort': 'NEWEST',
        'buildingId': ?buildingId,
      },
    );
    final body = ApiResponseDecoder.tryDecodeMap(response.data);
    final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
    if (body?['success'] != true || data?['content'] is! List) {
      throw StateError('Invalid promotion feed');
    }
    return PromotionFeedPage(
      [
            for (final raw in data!['content'] as List)
              if (raw is Map)
                StorePromotion.fromJson(
                  Map<String, dynamic>.from(raw),
                  buildingId: buildingId,
                ),
          ]
          .where(
            (p) =>
                p.id.isNotEmpty &&
                p.poiId.isNotEmpty &&
                p.buildingId.isNotEmpty &&
                (buildingId == null || p.buildingId == buildingId) &&
                p.title.trim().isNotEmpty &&
                p.phase == 'ONGOING',
          )
          .toList(),
      data['last'] == false,
    );
  }

  @override
  Future<List<StorePromotion>> forPoi(String buildingId, String poiId) =>
      _live(buildingId, poiId: poiId);

  Future<List<StorePromotion>> forBuilding(String buildingId) =>
      _live(buildingId);

  Future<List<StorePromotion>> _live(String buildingId, {String? poiId}) async {
    final response = await dio.get<Object?>(
      '/api/v1/promotions/live',
      queryParameters: {
        'buildingId': buildingId,
        'poiId': ?poiId,
        'sort': 'NEWEST',
        'size': 100,
      },
    );
    final body = ApiResponseDecoder.tryDecodeMap(response.data);
    final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
    if (body?['success'] != true || data?['content'] is! List) {
      throw StateError('Invalid promotion feed');
    }
    return [
          for (final raw in data!['content'] as List)
            if (raw is Map)
              StorePromotion.fromJson(
                Map<String, dynamic>.from(raw),
                buildingId: buildingId,
                poiId: poiId,
              ),
        ]
        .where(
          (p) =>
              p.id.isNotEmpty &&
              p.title.trim().isNotEmpty &&
              p.poiId.isNotEmpty &&
              (poiId == null || p.poiId == poiId) &&
              p.buildingId == buildingId &&
              (p.phase == 'ONGOING' || p.phase == 'UPCOMING'),
        )
        .toList();
  }
}

class PromotionFeedPage {
  const PromotionFeedPage(this.items, this.hasMore);
  final List<StorePromotion> items;
  final bool hasMore;
}
