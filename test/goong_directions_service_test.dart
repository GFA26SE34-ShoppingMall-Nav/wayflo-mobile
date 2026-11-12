import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/core/location/goong_directions_service.dart';

void main() {
  test(
    'live car and bike profiles parse separate demo-mall routes',
    () async {
      final service = GoongDirectionsService();
      final routes = <String, RouteInfo>{};
      for (final vehicle in ['car', 'bike']) {
        final route = await service.getDirections(
          origin: const LatLng(10.7769, 106.7009),
          destination: const LatLng(10.8433015, 106.8425105),
          vehicle: vehicle,
        );
        expect(route, isNotNull, reason: '$vehicle route unavailable');
        expect(route!.points.length, greaterThan(1));
        expect(route.distanceMeters, greaterThan(0));
        expect(route.durationSeconds, greaterThan(0));
        expect(
          route.steps,
          isNotEmpty,
          reason: '$vehicle must parse street-level guidance',
        );
        routes[vehicle] = route;
        // Public sample totals only; never print requests, keys or GPS.
        // ignore: avoid_print
        print(
          '$vehicle: ${route.distanceMeters}m, '
          '${route.durationSeconds}s, ${route.steps.length} steps',
        );
      }
      expect(
        routes['car']!.distanceMeters,
        isNot(routes['bike']!.distanceMeters),
      );
    },
    skip: !const bool.fromEnvironment('GOONG_VEHICLE_LIVE_PROBE'),
  );
  test('bike profile survives V2 fallback without switching to car', () async {
    final dio = Dio();
    final paths = <String>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          paths.add(options.path);
          expect(options.queryParameters['vehicle'], 'bike');
          if (options.path.contains('/v2/')) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
              ),
            );
          } else {
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'routes': [
                    {
                      'overview_polyline': {'points': '_c`|@_wemSgE?gE?'},
                      'legs': [
                        {
                          'distance': {'value': 220, 'text': '220 m'},
                          'duration': {'value': 120, 'text': '2 phút'},
                        },
                      ],
                    },
                  ],
                },
              ),
            );
          }
        },
      ),
    );
    final route = await GoongDirectionsService(dio: dio).getDirections(
      origin: const LatLng(10, 106),
      destination: const LatLng(10.002, 106),
      vehicle: 'bike',
    );
    expect(paths.length, 2);
    expect(route, isNotNull);
    expect(route!.points.length, greaterThan(1));
  });
  test(
    'live V2 response parses actual street instructions',
    () async {
      final route = await GoongDirectionsService().getDirections(
        origin: const LatLng(10.7769, 106.7009),
        destination: const LatLng(10.7845, 106.705),
      );
      expect(route, isNotNull);
      expect(route!.steps, isNotEmpty);
      expect(
        route.steps.every(
          (s) => s.instruction.isNotEmpty && s.points.length >= 2,
        ),
        isTrue,
      );
    },
    skip: !const bool.fromEnvironment('GOONG_LIVE_PROBE'),
  );
  Map<String, dynamic> data({bool broken = false}) => {
    'overview_polyline': {'points': '_c`|@_wemSgE?gE?'},
    'legs': [
      {
        'distance': {'value': 220, 'text': '220 m'},
        'duration': {'value': 120, 'text': '2 phút'},
        'steps': [
          {
            'html_instructions': 'Đi thẳng vào <b>Đường A</b>',
            'maneuver': 'straight',
            'polyline': {'points': '_c`|@_wemSgE?'},
            'distance': {'value': 111},
            'duration': {'value': 60},
          },
          {
            'html_instructions': 'Rẽ trái vào Đường B',
            'maneuver': 'left',
            'polyline': {'points': broken ? '' : 'gj`|@_wemSgE?'},
            'distance': {'value': 109},
            'duration': {'value': 60},
          },
          {
            'html_instructions': 'Bạn đã đến điểm đích',
            'maneuver': 'right',
            'polyline': {'points': 'or`|@_wemS'},
            'distance': {'value': 0},
            'duration': {'value': 0},
          },
        ],
      },
    ],
  };
  RouteInfo parse(Map<String, dynamic> route) =>
      GoongDirectionsService.parseRoute(
        route,
        distanceText: '220 m',
        durationText: '2 phút',
        distanceMeters: 220,
        durationSeconds: 120,
      );
  test(
    'V2 parses real instructions and ignores terminal one-point arrival step',
    () {
      final route = parse(data());
      expect(route.steps.length, 2);
      expect(route.steps.first.instruction, 'Đi thẳng vào Đường A');
      expect(route.steps.last.maneuver, 'left');
      expect(route.steps.first.points.length, 2);
    },
  );
  test(
    'one malformed maneuver disables step guidance instead of skipping a turn',
    () {
      expect(parse(data(broken: true)).steps, isEmpty);
      expect(parse(data(broken: true)).points, isNotEmpty);
    },
  );
  test('uses V2 contract without extra requests on success', () async {
    final dio = Dio();
    final paths = <String>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          paths.add(o.path);
          h.resolve(
            Response(
              requestOptions: o,
              data: {
                'routes': [data()],
              },
            ),
          );
        },
      ),
    );
    final route = await GoongDirectionsService(dio: dio).getDirections(
      origin: const LatLng(10, 106),
      destination: const LatLng(10.002, 106),
    );
    expect(paths.single, 'https://rsapi.goong.io/v2/direction');
    expect(route!.steps.length, 2);
  });
  test(
    'V2 unavailable falls back to overview, never fabricates instructions',
    () async {
      final dio = Dio();
      final paths = <String>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            paths.add(o.path);
            if (o.path.contains('/v2/')) {
              h.reject(
                DioException(
                  requestOptions: o,
                  type: DioExceptionType.connectionError,
                ),
              );
            } else {
              final response = data();
              (response['legs'] as List).first['steps'] = [];
              h.resolve(
                Response(
                  requestOptions: o,
                  data: {
                    'routes': [response],
                  },
                ),
              );
            }
          },
        ),
      );
      final route = await GoongDirectionsService(dio: dio).getDirections(
        origin: const LatLng(10, 106),
        destination: const LatLng(10.002, 106),
      );
      expect(paths.length, 2);
      expect(route!.steps, isEmpty);
      expect(route.points, isNotEmpty);
    },
  );
  group('GoongDirectionsService', () {
    test('RouteInfo model holds properties correctly', () {
      const route = RouteInfo(
        distanceText: '1.5 km',
        durationText: '5 phút',
        distanceMeters: 1500,
        durationSeconds: 300,
        points: [LatLng(38.5, -120.2), LatLng(40.7, -120.95)],
      );

      expect(route.distanceText, equals('1.5 km'));
      expect(route.durationText, equals('5 phút'));
      expect(route.points.length, equals(2));
      expect(route.points.first.latitude, equals(38.5));
    });
  });
}
