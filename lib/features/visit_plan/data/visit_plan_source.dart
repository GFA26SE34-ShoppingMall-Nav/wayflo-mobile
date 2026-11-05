import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'visit_plan_models.dart';

abstract interface class VisitPlanSource {
  Future<List<VisitPlan>> list();
  Future<VisitPlan> get(String id);
  Future<List<VisitStop>> alternatives(String id, String stopId);
  Future<VisitProposal> preview(
    String id,
    int version,
    Map<String, dynamic> operation,
  );
  Future<VisitProposal> proposal(String id, String proposalId);
  Future<VisitPlan> commit(String id, String proposalId);
  Future<VisitPlan> progress(
    String id,
    int version,
    String operationId,
    String action, {
    String? stopId,
  });
  Future<void> delete(String id);
}

class ApiVisitPlanSource implements VisitPlanSource {
  const ApiVisitPlanSource(this._dio);
  final Dio _dio;
  static const path = '/api/v1/assistant/visit-plans';

  @override
  Future<List<VisitStop>> alternatives(String id, String stopId) async {
    final rows = await _request('GET', '$path/$id/stops/$stopId/alternatives');
    return [for (final row in rows as List) VisitStop(visitMap(row))];
  }

  Future<Object?> _request(
    String method,
    String url, [
    Map<String, dynamic>? data,
  ]) async {
    try {
      final response = await _dio.request<Object?>(
        url,
        data: data,
        options: Options(
          method: method,
          receiveTimeout: const Duration(seconds: 50),
        ),
      );
      final body = visitMap(response.data);
      if (body['success'] != true) {
        throw const ServerException('Chưa xử lý được buổi đi.');
      }
      return body['data'];
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Chưa kết nối được. Kế hoạch hiện tại chưa đổi.',
      );
    }
  }

  @override
  Future<List<VisitPlan>> list() async {
    final data = await _request('GET', path);
    return [
      for (final row in data is List ? data : const [])
        VisitPlan(visitMap(row)),
    ];
  }

  @override
  Future<VisitPlan> get(String id) async =>
      VisitPlan(visitMap(await _request('GET', '$path/$id')));
  @override
  Future<VisitProposal> preview(
    String id,
    int version,
    Map<String, dynamic> operation,
  ) async => VisitProposal(
    visitMap(
      await _request('POST', '$path/$id/proposals', {
        'version': version,
        'operation': operation,
      }),
    ),
  );
  @override
  Future<VisitProposal> proposal(String id, String proposalId) async =>
      VisitProposal(
        visitMap(await _request('GET', '$path/$id/proposals/$proposalId')),
      );
  @override
  Future<VisitPlan> commit(String id, String proposalId) async => VisitPlan(
    visitMap(await _request('POST', '$path/$id/proposals/$proposalId/commit')),
  );
  @override
  Future<VisitPlan> progress(
    String id,
    int version,
    String operationId,
    String action, {
    String? stopId,
  }) async => VisitPlan(
    visitMap(
      await _request('POST', '$path/$id/progress', {
        'version': version,
        'operationId': operationId,
        'action': action,
        'stopId': ?stopId,
      }),
    ),
  );
  @override
  Future<void> delete(String id) async {
    await _request('DELETE', '$path/$id');
  }
}
