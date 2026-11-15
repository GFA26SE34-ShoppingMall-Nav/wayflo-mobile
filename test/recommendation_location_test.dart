import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/location/device_location.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';

class _Recorder implements HttpClientAdapter {
  Map<String, dynamic>? query;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    query = options.queryParameters;
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'data': {
          'recommendationId': null,
          'personalized': false,
          'surface': 'HOME',
          'sections': <Object?>[],
        },
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<Map<String, dynamic>?> _queryFor(
  Future<DeviceLocation?> Function()? locate,
) async {
  final recorder = _Recorder();
  final dio = Dio()..httpClientAdapter = recorder;
  await ApiRecommendationSource(
    dio,
    locate: locate,
  ).fetch(RecommendationSurface.home);
  return recorder.query;
}

void main() {
  test('sends the phone position when it is known', () async {
    final query = await _queryFor(
      () async => const DeviceLocation(latitude: 10.7769, longitude: 106.7009),
    );

    expect(query?['lat'], 10.7769);
    expect(query?['lng'], 106.7009);
  });

  test('sends no position when the app has none', () async {
    final noFix = await _queryFor(() async => null);
    final noLocator = await _queryFor(null);

    for (final query in [noFix, noLocator]) {
      expect(query?.containsKey('lat'), isFalse);
      expect(query?.containsKey('lng'), isFalse);
      expect(query?['surface'], 'HOME');
    }
  });

  test('a failing location lookup does not stop the feed', () async {
    final query = await _queryFor(() async => throw StateError('no gps'));

    expect(query?['surface'], 'HOME');
    expect(query?.containsKey('lat'), isFalse);
  });
}
