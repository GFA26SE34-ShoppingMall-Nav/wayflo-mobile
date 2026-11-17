import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';

class Recorder implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Object? data = {'content': <Object>[]};
  int status = 200;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(
        status == 200
            ? {'success': true, 'data': data}
            : {
                'success': false,
                'error': {
                  'code': 'BUSINESS_RULE_VIOLATION',
                  'message': 'Already accepted',
                },
              },
      ),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Recorder recorder;
  late ApiIncidentSource source;
  setUp(() {
    recorder = Recorder();
    source = ApiIncidentSource(
      Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = recorder,
    );
  });
  test('list requests own reports with pagination', () async {
    await source.mine(page: 2, size: 20);
    final request = recorder.requests.single;
    expect(request.path, '/api/v1/accounts/me/incident-reports');
    expect(request.queryParameters, {'page': 2, 'size': 20});
  });
  test('detail and cancel use own endpoints, not staff operations', () async {
    recorder.data = {'incidentReportId': 'r1'};
    await source.detail('r1');
    await source.cancel('r1');
    expect(recorder.requests.map((r) => (r.method, r.path)), [
      ('GET', '/api/v1/accounts/me/incident-reports/r1'),
      ('POST', '/api/v1/accounts/me/incident-reports/r1/cancel'),
    ]);
  });
  test('malformed page is an error rather than an empty history', () async {
    recorder.data = {'unexpected': []};
    await expectLater(source.mine(), throwsA(isA<ServerException>()));
  });
  test('cancel failure is propagated to UI', () async {
    recorder.status = 409;
    await expectLater(source.cancel('r1'), throwsA(isA<AppException>()));
  });

  test(
    'point-only creation sends raw coordinates and no poiId field',
    () async {
      recorder.data = {'incidentReportId': 'r1'};
      await source.create(
        'b1',
        const IncidentCreateInput(
          category: 'SAFETY',
          description: 'Sàn trơn',
          floorId: 'f2',
          x: 0,
          y: -150.25,
        ),
      );
      final request = recorder.requests.single;
      expect(request.path, '/api/v1/buildings/b1/incident-reports');
      final fields = Map.fromEntries((request.data as FormData).fields);
      expect(fields['floorId'], 'f2');
      expect(fields['x'], '0.0');
      expect(fields['y'], '-150.25');
      expect(fields.containsKey('poiId'), isFalse);
    },
  );
}
