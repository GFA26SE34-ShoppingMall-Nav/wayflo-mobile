import 'dart:async';

import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';

/// The search box of the app: one call for buildings, POIs and categories. The
/// server logs a visitor's searches itself; the app only says why it calls
/// ([SearchTrigger]) and which result was picked ([select]).
abstract class SearchSource {
  Future<SearchResult> search(
    String query, {
    required SearchTrigger trigger,
    String? buildingId,
    List<SearchResultType>? types,
    int page = 0,
    int? size,
    CancelToken? cancelToken,
  });

  /// Reports the result picked from search [searchId]. Never throws: a lost
  /// report must not stop the visitor from opening what they picked.
  Future<void> select(String searchId, SearchResultType type, String id);

  Future<List<RecentSearch>> recent({int limit = 10});

  Future<void> hideRecent(String queryNormalized);

  Future<void> clearRecent();
}

class ApiSearchSource implements SearchSource {
  const ApiSearchSource(this.dio);
  final Dio dio;

  static const _search = '/api/v1/search';
  static const _recent = '/api/v1/accounts/me/recent-searches';

  @override
  Future<SearchResult> search(
    String query, {
    required SearchTrigger trigger,
    String? buildingId,
    List<SearchResultType>? types,
    int page = 0,
    int? size,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await dio.get<Object?>(
        _search,
        queryParameters: {
          'q': query,
          'trigger': trigger.wire,
          'buildingId': ?buildingId,
          if (types != null && types.isNotEmpty)
            'types': types.map((t) => t.wire).join(','),
          if (page > 0) 'page': page,
          'size': ?size,
        },
        cancelToken: cancelToken,
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] != true) {
        throw const ServerException('Không thể tìm kiếm lúc này.');
      }
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      if (data == null) {
        throw const ServerException('Kết quả tìm kiếm không đúng định dạng.');
      }
      return SearchResult.fromJson(data);
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không thể tìm kiếm. Kiểm tra kết nối và thử lại.',
      );
    }
  }

  @override
  Future<void> select(String searchId, SearchResultType type, String id) async {
    try {
      await dio.post<Object?>(
        '$_search/${Uri.encodeComponent(searchId)}/selection',
        data: {'type': type.wire, 'id': id},
      );
    } on Object {
      // only a log line is lost
    }
  }

  @override
  Future<List<RecentSearch>> recent({int limit = 10}) async {
    try {
      final response = await dio.get<Object?>(
        _recent,
        queryParameters: {'limit': limit},
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = body?['data'];
      if (body?['success'] != true || data is! List) {
        throw const ServerException('Lịch sử tìm kiếm không đúng định dạng.');
      }
      return data
          .whereType<Map>()
          .map((v) => RecentSearch.fromJson(Map<String, dynamic>.from(v)))
          .whereType<RecentSearch>()
          .toList();
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không tải được tìm kiếm gần đây.',
      );
    }
  }

  @override
  Future<void> hideRecent(String queryNormalized) =>
      _delete({'query': queryNormalized});

  @override
  Future<void> clearRecent() => _delete(const {});

  Future<void> _delete(Map<String, Object> query) async {
    try {
      final response = await dio.delete<Object?>(
        _recent,
        queryParameters: query,
      );
      if (response.statusCode != 204 &&
          ApiResponseDecoder.tryDecodeMap(response.data)?['success'] != true) {
        throw const ServerException('Chưa xóa được lịch sử. Vui lòng thử lại.');
      }
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Không xóa được, thử lại.',
      );
    }
  }
}
