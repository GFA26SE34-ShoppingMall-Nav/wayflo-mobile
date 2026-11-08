import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';

/// Inspect bytes instead of trusting a renamed gallery filename.
String? reviewPhotoExtension(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff) {
    return 'jpg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4e &&
      bytes[3] == 0x47 &&
      bytes[4] == 13 &&
      bytes[5] == 10 &&
      bytes[6] == 26 &&
      bytes[7] == 10) {
    return 'png';
  }
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
      String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP') {
    return 'webp';
  }
  return null;
}

class ReviewWriteInput {
  const ReviewWriteInput({
    required this.rating,
    this.content,
    this.photos = const [],
    this.keepPhotoIds,
  });

  final int rating;
  final String? content;
  final List<Uint8List> photos;
  final List<String>? keepPhotoIds;
}

abstract interface class ReviewSource {
  Future<Map<String, dynamic>> detail(String reviewId);
  Future<BuildingReviewCollection> buildingReviews(
    String buildingId, {
    int page = 0,
    int size = 20,
  });
  Future<BuildingReviewCollection> poiReviews(
    String buildingId,
    String poiId, {
    int page = 0,
    int size = 20,
  });
  Future<Map<String, dynamic>> poiSummary(String buildingId, String poiId);
  Future<Map<String, dynamic>> buildingSummary(String buildingId);
  Future<Map<String, dynamic>> createBuilding(
    String buildingId,
    ReviewWriteInput input,
  );
  Future<Map<String, dynamic>> createPoi(
    String buildingId,
    String poiId,
    ReviewWriteInput input,
  );
  Future<List<Map<String, dynamic>>> mine({int page = 0, int size = 20});
  Future<List<Map<String, dynamic>>> myReports({int page = 0, int size = 20});
  Future<Map<String, dynamic>> update(String reviewId, ReviewWriteInput input);
  Future<void> delete(String reviewId);
  Future<void> report(String reviewId, {required String reason, String? note});
}

class ApiReviewSource implements ReviewSource {
  const ApiReviewSource(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> detail(String reviewId) async {
    final data = await _value(
      () =>
          _dio.get<Object?>('/api/v1/reviews/${Uri.encodeComponent(reviewId)}'),
      'Không thể tải đánh giá.',
    );
    final map = ApiResponseDecoder.tryDecodeMap(data);
    if (map == null) throw const ServerException('Đánh giá không hợp lệ.');
    return map;
  }

  @override
  Future<BuildingReviewCollection> buildingReviews(
    String buildingId, {
    int page = 0,
    int size = 20,
  }) async {
    final results = await Future.wait<Object>([
      _reviews(
        '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/reviews',
        page,
        size,
      ),
      buildingSummary(buildingId),
    ]);
    final reviews = results[0] as BuildingReviewCollection;
    final summary = results[1] as Map<String, dynamic>;
    final mine = ApiResponseDecoder.tryDecodeMap(summary['myReview']);
    return BuildingReviewCollection(
      items: reviews.items,
      isMock: false,
      totalCount:
          (summary['ratingCount'] as num?)?.toInt() ?? reviews.totalCount,
      ratingAverage: (summary['ratingAvg'] as num?)?.toDouble() ?? 0,
      myReview: mine == null ? null : _review(mine),
      loadNext: reviews.loadNext,
    );
  }

  @override
  Future<Map<String, dynamic>> buildingSummary(String buildingId) async {
    final data = await _value(
      () => _dio.get<Object?>(
        '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/reviews/summary',
      ),
      'Không thể tải tổng quan đánh giá tòa nhà.',
    );
    final map = ApiResponseDecoder.tryDecodeMap(data);
    if (map == null) {
      throw const ServerException('Tổng quan đánh giá không hợp lệ.');
    }
    return map;
  }

  @override
  Future<BuildingReviewCollection> poiReviews(
    String buildingId,
    String poiId, {
    int page = 0,
    int size = 20,
  }) => _reviews(
    '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/pois/${Uri.encodeComponent(poiId)}/reviews',
    page,
    size,
  );

  @override
  Future<Map<String, dynamic>> poiSummary(
    String buildingId,
    String poiId,
  ) async {
    final data = await _value(
      () => _dio.get<Object?>(
        '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/pois/${Uri.encodeComponent(poiId)}/reviews/summary',
      ),
      'Không thể tải tổng quan đánh giá.',
    );
    final map = ApiResponseDecoder.tryDecodeMap(data);
    if (map == null) {
      throw const ServerException('Tổng quan đánh giá không hợp lệ.');
    }
    return map;
  }

  @override
  Future<Map<String, dynamic>> createBuilding(
    String buildingId,
    ReviewWriteInput input,
  ) => _write(
    '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/reviews',
    input,
    post: true,
  );

  @override
  Future<Map<String, dynamic>> createPoi(
    String buildingId,
    String poiId,
    ReviewWriteInput input,
  ) => _write(
    '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/pois/${Uri.encodeComponent(poiId)}/reviews',
    input,
    post: true,
  );

  @override
  Future<List<Map<String, dynamic>>> mine({int page = 0, int size = 20}) async {
    final data = await _value(
      () => _dio.get<Object?>(
        '/api/v1/accounts/me/reviews',
        queryParameters: {'page': page, 'size': size},
      ),
      'Không thể tải đánh giá của bạn.',
    );
    final map = ApiResponseDecoder.tryDecodeMap(data);
    final content = map?['content'];
    if (content is! List) {
      throw const ServerException('Danh sách đánh giá không hợp lệ.');
    }
    return [
      for (final item in content)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  @override
  Future<Map<String, dynamic>> update(
    String reviewId,
    ReviewWriteInput input,
  ) => _write(
    '/api/v1/accounts/me/reviews/${Uri.encodeComponent(reviewId)}',
    input,
    post: false,
  );

  @override
  Future<void> delete(String reviewId) async {
    await _value(
      () => _dio.delete<Object?>(
        '/api/v1/accounts/me/reviews/${Uri.encodeComponent(reviewId)}',
      ),
      'Không thể xóa đánh giá.',
    );
  }

  @override
  Future<void> report(
    String reviewId, {
    required String reason,
    String? note,
  }) async {
    await _value(() async {
      try {
        return await _dio.post<Object?>(
          '/api/v1/reviews/${Uri.encodeComponent(reviewId)}/reports',
          data: {'reason': reason, 'note': ?note},
        );
      } on DioException catch (error) {
        final body = ApiResponseDecoder.tryDecodeMap(error.response?.data);
        final failure = body?['error'];
        if (error.response?.statusCode == 409 &&
            failure is Map &&
            failure['code'] == 'BUSINESS_RULE_VIOLATION') {
          final details = failure['details'];
          final reason = details is Map ? details['code'] : null;
          switch (reason ?? failure['message']) {
            case 'REVIEW_REPORT_ALREADY_SENT':
            case 'You already reported this review':
              throw const ServerException('Bạn đã báo cáo đánh giá này rồi.');
            case 'REVIEW_REPORT_OWN_REVIEW':
            case 'You cannot report your own review':
              throw const ServerException(
                'Bạn không thể báo cáo đánh giá của chính mình.',
              );
          }
        }
        rethrow;
      }
    }, 'Không thể báo cáo đánh giá.');
  }

  @override
  Future<List<Map<String, dynamic>>> myReports({
    int page = 0,
    int size = 20,
  }) async {
    final data = await _value(
      () => _dio.get<Object?>(
        '/api/v1/accounts/me/review-reports',
        queryParameters: {'page': page, 'size': size},
      ),
      'Không thể tải báo cáo đánh giá.',
    );
    final content = ApiResponseDecoder.tryDecodeMap(data)?['content'];
    if (content is! List) {
      throw const ServerException('Dữ liệu danh sách báo cáo không hợp lệ.');
    }
    return [
      for (final item in content)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<BuildingReviewCollection> _reviews(
    String path,
    int page,
    int size,
  ) async {
    final data = await _value(
      () => _dio.get<Object?>(
        path,
        queryParameters: {'page': page, 'size': size},
      ),
      'Không thể tải đánh giá.',
    );
    final map = ApiResponseDecoder.tryDecodeMap(data);
    final content = map?['content'] is List
        ? map!['content'] as List
        : const [];
    return BuildingReviewCollection(
      isMock: false,
      totalCount: (map?['totalElements'] as num?)?.toInt(),
      ratingAverage: (map?['ratingAvg'] as num?)?.toDouble(),
      loadNext: map?['last'] == false
          ? () => _reviews(path, page + 1, size)
          : null,
      items: [
        for (final raw in content)
          if (raw is Map) _review(Map<String, dynamic>.from(raw)),
      ],
    );
  }

  BuildingReview _review(Map<String, dynamic> json) {
    final reply = ApiResponseDecoder.tryDecodeMap(json['reply']);
    final author = ApiResponseDecoder.tryDecodeMap(json['author']);
    final name =
        author?['displayName']?.toString() ??
        author?['name']?.toString() ??
        'Khách WayFlo';
    final photos = json['photos'] is List ? json['photos'] as List : const [];
    return BuildingReview(
      id: json['reviewId']?.toString(),
      name: name,
      avatarUrl: author?['avatarUrl']?.toString(),
      initials: _initials(name),
      dateLabel: _dateLabel(json['createdAt']?.toString()),
      stars: (json['rating'] as num?)?.round() ?? 0,
      comment: json['content']?.toString() ?? '',
      poiId: json['poiId']?.toString(),
      poiName: json['poiName']?.toString(),
      replyContent: reply?['content']?.toString(),
      replyBy: reply?['by']?.toString(),
      replyDateLabel: reply == null
          ? null
          : _dateLabel((reply['updatedAt'] ?? reply['repliedAt'])?.toString()),
      replyToEarlierVersion: reply?['toEarlierVersion'] == true,
      photos: [
        for (final raw in photos)
          if (raw is Map && raw['url'] != null)
            BuildingPhoto(raw['url'].toString()),
      ],
    );
  }

  Future<Map<String, dynamic>> _write(
    String path,
    ReviewWriteInput input, {
    required bool post,
  }) async {
    final form = FormData.fromMap({
      'rating': input.rating,
      'content': ?input.content,
      'keepPhotoIds': ?input.keepPhotoIds,
      'photos': [
        for (var i = 0; i < input.photos.length; i++)
          MultipartFile.fromBytes(
            input.photos[i],
            filename:
                'review-${i + 1}.${reviewPhotoExtension(input.photos[i]) ?? 'jpg'}',
            contentType: DioMediaType.parse(switch (reviewPhotoExtension(
              input.photos[i],
            )) {
              'png' => 'image/png',
              'webp' => 'image/webp',
              _ => 'image/jpeg',
            }),
          ),
      ],
    });
    final data = await _value(
      () => post
          ? _dio.post<Object?>(path, data: form)
          : _dio.put<Object?>(path, data: form),
      'Không thể lưu đánh giá.',
    );
    final map = ApiResponseDecoder.tryDecodeMap(data);
    if (map == null) {
      throw const ServerException('Đánh giá trả về không hợp lệ.');
    }
    return map;
  }

  Future<Object?> _value(
    Future<Response<Object?>> Function() call,
    String fallback,
  ) async {
    try {
      final response = await call();
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] == false) throw ServerException(fallback);
      return body?['data'];
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: fallback,
      );
    }
  }

  String _initials(String value) => value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();

  String _dateLabel(String? value) {
    final date = DateTime.tryParse(value ?? '');
    if (date == null) return '';
    final days = DateTime.now().difference(date.toLocal()).inDays;
    if (days <= 0) return 'Hôm nay';
    if (days == 1) return 'Hôm qua';
    if (days < 7) return '$days ngày trước';
    return '${date.day}/${date.month}/${date.year}';
  }
}
