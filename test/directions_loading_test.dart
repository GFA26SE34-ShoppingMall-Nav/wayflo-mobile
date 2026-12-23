import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:dio/dio.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/core/widgets/directions_loading_view.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/route_setup_page.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'building_3d_page_test.dart' show building;
import 'support/fake_favorites_source.dart';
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
  testWidgets(
    'POI shows the 3D loader during both requests and reveals the map state',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.reset);
      final buildingReady = Completer<void>();
      final mapReady = Completer<void>();
      final dio = AppDependencies.dioClient.dio;
      final interceptor = InterceptorsWrapper(
        onRequest: (request, handler) async {
          final path = request.uri.path;
          Object data = <Object>[];
          if (path.endsWith('/buildings/${building.id}')) {
            await buildingReady.future;
            data = {'id': building.id, 'name': building.name};
          } else if (path.endsWith('/buildings/${building.id}/map')) {
            await mapReady.future;
            data = {'buildingId': building.id, 'floors': <Object>[]};
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {'success': true, 'data': data},
            ),
          );
        },
      );
      dio.interceptors.insert(0, interceptor);
      addTearDown(() => dio.interceptors.remove(interceptor));

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: VisitorPoiDetailPage(
            poi: VisitorPoi(
              id: 'Haidilao',
              name: 'Haidilao',
              buildingId: building.id,
              spaceId: 'd',
              placed: true,
            ),
            detailLoader: (poi) async => poi,
            favorites: FakeFavoritesSource(),
            initialReviews: const BuildingReviewCollection(
              items: [],
              isMock: false,
            ),
            directionsLabel: 'Xem 3D',
          ),
        ),
      );
      await pumpIndoorTransition(tester);
      final loader = find.byType(DirectionsLoadingView).hitTestable();
      await tester.tap(find.text('Xem 3D'));
      await pumpIndoorTransition(tester);
      expect(find.byType(Building3DPage), findsNothing);
      expect(tester.getRect(loader), const Rect.fromLTWH(0, 0, 390, 844));
      expect(find.text('Xem 3D').hitTestable(), findsNothing);

      buildingReady.complete();
      await pumpIndoorTransition(tester);
      expect(find.byType(Building3DPage), findsOneWidget);
      expect(tester.getRect(loader), const Rect.fromLTWH(0, 0, 390, 844));

      mapReady.complete();
      await tester.pumpAndSettle();
      expect(loader, findsNothing);
      expect(find.text('Tòa nhà chưa có bản đồ 3D'), findsOneWidget);
      await tester.tap(find.byTooltip('Quay lại tòa nhà'));
      await tester.pumpAndSettle();
      expect(find.text('Xem 3D').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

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
