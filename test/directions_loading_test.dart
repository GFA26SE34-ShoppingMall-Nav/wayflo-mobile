import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:dio/dio.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/directions_loading_view.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/route_setup_page.dart';
import 'building_3d_page_test.dart' show building;
import 'support/fake_map_source.dart';
import 'support/indoor_directory_action.dart';

class _DelayedMap extends FakeMapSource {
  final ready = Completer<void>();
  @override
  Future<BuildingMap> getMap(String buildingId, {ViewSource? source}) async {
    await ready.future;
    return super.getMap(buildingId);
  }
}

void main() {
  testWidgets('initial overlay has a deadline while map data is pending', (
    tester,
  ) async {
    final source = _DelayedMap();
    await tester.pumpWidget(
      MaterialApp(
        home: Building3DPage(
          building: building,
          dataSource: source,
          initialPoiId: 'Haidilao',
          prepareInitialPoi: true,
          mapBuilder: (_, _, _) => const SizedBox.expand(),
        ),
      ),
    );
    expect(find.byType(DirectionsLoadingView), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
    expect(find.byType(DirectionsLoadingView), findsNothing);
    expect(find.text('Đang tải bản đồ 3D…'), findsOneWidget);
  });

  testWidgets(
    'directions shows loading then previews POI before start selection',
    (tester) async {
      final reviewsReady = Completer<void>();
      final dio = AppDependencies.dioClient.dio;
      final interceptor = InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.path.contains('reviews')) {
            unawaited(
              reviewsReady.future.then((_) {
                handler.reject(DioException(requestOptions: request));
              }),
            );
          } else {
            handler.reject(DioException(requestOptions: request));
          }
        },
      );
      dio.interceptors.insert(0, interceptor);
      addTearDown(() => dio.interceptors.remove(interceptor));
      final source = _DelayedMap();
      await tester.pumpWidget(
        MaterialApp(
          home: Building3DPage(
            building: building,
            dataSource: source,
            initialPoiId: 'Haidilao',
            prepareInitialPoi: true,
            mapBuilder: (_, _, _) => const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(DirectionsLoadingView), findsOneWidget);
      expect(find.text('Đang chuẩn bị bản đồ'), findsNothing);
      expect(find.text('Thông tin điểm đến'), findsNothing);
      expect(find.byType(WayFloLoading), findsWidgets);
      expect(find.text('Tìm gian hàng, tiện ích…').hitTestable(), findsNothing);
      source.ready.complete();
      await pumpIndoorTransition(tester);
      await pumpIndoorTransition(tester);
      expect(find.byType(DirectionsLoadingView), findsOneWidget);
      reviewsReady.complete();
      await pumpIndoorTransition(tester);
      await pumpIndoorTransition(tester);
      expect(find.byType(DirectionsLoadingView), findsNothing);
      expect(find.byType(RouteSetupPage), findsNothing);
      expect(find.byKey(const ValueKey('poi-details-scroll')), findsOneWidget);
      await tester.tap(find.text('Chỉ đường'));
      await pumpIndoorTransition(tester);
      expect(find.byType(RouteSetupPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
