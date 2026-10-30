import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// The async preferences API has a separate in-memory platform implementation.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/home/presentation/widgets/home_map_toolbar.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'support/fake_search_source.dart';
import 'support/fake_recommendation_source.dart';

class _NoEvents implements VisitorEventSource {
  @override
  Future<List<VisitorEvent>> live(BuildingModel building) async => [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Interceptor api;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/geolocator'),
          (call) async => call.method == 'isLocationServiceEnabled' ? false : 0,
        );
    api = InterceptorsWrapper(
      onRequest: (r, h) {
        h.resolve(
          Response(
            requestOptions: r,
            data: {
              'success': true,
              'data': {
                'buildingIds': [],
                'poiIds': [],
                'items': [],
                'recommendations': [],
              },
            },
          ),
        );
      },
    );
    AppDependencies.dioClient.dio.interceptors.insert(0, api);
  });
  tearDown(() {
    AppDependencies.dioClient.dio.interceptors.remove(api);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/geolocator'),
          null,
        );
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'search opens standalone details and directions returns to it, text=$scale',
      (tester) async {
        tester.view.physicalSize = const Size(393, 820);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final buildings = List.generate(
          12,
          (i) => BuildingModel(
            id: 'b$i',
            name: 'Mall $i',
            address: 'Địa chỉ tòa nhà $i',
            latitude: 10,
            longitude: 106,
            description: List.filled(
              10,
              'Thông tin giới thiệu tòa nhà.',
            ).join(' '),
          ),
        );
        final source = FakeSearchSource(
          respond: (call) async => searchResult(
            call.query,
            buildings: [for (final b in buildings) buildingItem(b.id, b.name)],
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Builder(
              builder: (context) {
                return BuildingSearchPage(
                  initialBuildings: buildings,
                  isLoading: false,
                  hasLoadError: false,
                  distanceForBuilding: (_) => null,
                  searchSource: source,
                  categoryLoader: () async => [],
                  eventSource: _NoEvents(),
                  recommendationSource: FakeRecommendationSource(),
                  onOpenBuilding: (building, query) {
                    return Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => BuildingDetailsPage(
                          building: building,
                          backLabel: 'Về kết quả tìm kiếm',
                          recommendationSource: FakeRecommendationSource(),
                          onStartDirections: () {
                            Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => HomePage.buildingPreview(
                                  building: building,
                                  startDirections: true,
                                  previewBackLabel: 'Quay lại chi tiết',
                                  mapBuilder: (_) => const ColoredBox(
                                    color: Color(0xFFD0F4DE),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'wa');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ChoiceChip, 'Tòa nhà'));
        await tester.pumpAndSettle();
        final list = tester.widget<ListView>(
          find.byKey(const ValueKey('place-search-scroll')),
        );
        await tester.scrollUntilVisible(
          find.text('Mall 4'),
          120,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('place-search-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        final offset = list.controller!.offset;
        final searchState = tester.state(find.byType(BuildingSearchPage));
        await tester.tap(find.text('Mall 4'));
        await tester.pumpAndSettle();
        expect(find.text('Chi tiết tòa nhà'), findsOneWidget);
        expect(find.byType(HomePage), findsNothing);
        expect(find.byType(DraggableScrollableSheet), findsNothing);
        expect(find.text('Địa chỉ tòa nhà 4'), findsOneWidget);
        expect(find.text('Chưa cập nhật hotline'), findsNothing);
        expect(find.text('Khám phá tòa nhà').hitTestable(), findsOneWidget);
        expect(find.text('Đến đây').hitTestable(), findsOneWidget);
        final detailState = tester.state(find.byType(BuildingDetailsSheet));
        await tester.tap(find.text('Đến đây'));
        await tester.pumpAndSettle();
        expect(find.text('Chỉ đường ngoài trời'), findsOneWidget);
        expect(
          find.text('Chưa thể tạo lộ trình'),
          findsOneWidget,
        ); // GPS disabled in fixture
        await tester.tap(find.byTooltip('Quay lại chi tiết'));
        await tester.pumpAndSettle();
        expect(
          tester.state(find.byType(BuildingDetailsSheet)),
          same(detailState),
        );
        expect(find.text('Chi tiết tòa nhà'), findsOneWidget);
        if (scale == 1) {
          await tester.binding.handlePopRoute();
        } else {
          await tester.tap(find.byTooltip('Về kết quả tìm kiếm'));
        }
        await tester.pumpAndSettle();
        expect(
          tester.state(find.byType(BuildingSearchPage)),
          same(searchState),
        );
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'wa',
        );
        expect(list.controller!.offset, closeTo(offset, .01));
        expect(source.calls, hasLength(1));
        expect(source.picks, hasLength(1));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  }

  for (final scale in [1.0, 2.0]) {
    for (final androidBack in [false, true]) {
      testWidgets(
        'preview details then back preserves search and scroll, Android=$androidBack, text=$scale',
        (tester) async {
          tester.view.physicalSize = const Size(393, 820);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final buildings = List.generate(
            12,
            (i) => BuildingModel(
              id: 'b$i',
              name: 'Mall $i',
              address: 'Địa chỉ tòa nhà $i',
              latitude: null,
              longitude: null,
              description: 'Giới thiệu tòa nhà $i',
            ),
          );
          final source = FakeSearchSource(
            respond: (call) async => searchResult(
              call.query,
              buildings: [
                for (final b in buildings) buildingItem(b.id, b.name),
              ],
            ),
          );
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Builder(
                builder: (context) => BuildingSearchPage(
                  initialBuildings: buildings,
                  isLoading: false,
                  hasLoadError: false,
                  distanceForBuilding: (_) => null,
                  searchSource: source,
                  categoryLoader: () async => [],
                  eventSource: _NoEvents(),
                  recommendationSource: FakeRecommendationSource(),
                  onOpenBuilding: (building, query) =>
                      Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => HomePage.searchPreview(
                            building: building,
                            query: query,
                            mapBuilder: (_) =>
                                const ColoredBox(color: Color(0xFFD0F4DE)),
                          ),
                        ),
                      ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'wa');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(ChoiceChip, 'Tòa nhà'));
          await tester.pumpAndSettle();
          final list = tester.widget<ListView>(find.byType(ListView).first);
          list.controller!.jumpTo(260);
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Mall 4'),
            120,
            scrollable: find
                .descendant(
                  of: find.byKey(const ValueKey('place-search-scroll')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
          final offset = list.controller!.offset;
          final searchState = tester.state(find.byType(BuildingSearchPage));
          await tester.tap(find.text('Mall 4'));
          await tester.pumpAndSettle();
          expect(find.text('Tòa nhà'), findsWidgets);
          expect(find.text('Mall 4'), findsWidgets);
          expect(find.text('Kết quả tìm kiếm'), findsNothing);
          expect(find.byType(HomeMapToolbar), findsNothing);
          expect(find.text('Trợ lý'), findsNothing);
          expect(find.byTooltip('Đóng tòa nhà'), findsNothing);
          final sheet = tester.widget<DraggableScrollableSheet>(
            find.byType(DraggableScrollableSheet),
          );
          final resting = sheet.controller!.size;
          await tester.ensureVisible(find.byTooltip('Xem chi tiết tòa nhà'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Xem chi tiết tòa nhà'));
          await tester.pumpAndSettle();
          expect(sheet.controller!.size, greaterThan(resting));
          await tester.scrollUntilVisible(
            find.text('Giới thiệu'),
            160,
            scrollable: find
                .descendant(
                  of: find.byKey(const ValueKey('building-details-scroll')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          expect(find.text('Giới thiệu'), findsOneWidget);

          Future<void> back() async {
            if (androidBack) {
              await tester.binding.handlePopRoute();
            } else {
              await tester.tap(find.byTooltip('Về kết quả tìm kiếm'));
            }
            await tester.pumpAndSettle();
          }

          await back();
          expect(find.byType(HomePage), findsOneWidget);
          expect(sheet.controller!.size, closeTo(resting, .01));
          expect(find.text('Giới thiệu'), findsNothing);
          await back();
          expect(find.byType(HomePage), findsNothing);
          expect(
            tester.state(find.byType(BuildingSearchPage)),
            same(searchState),
          );
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'wa',
          );
          expect(list.controller!.offset, closeTo(offset, .01));
          expect(source.calls, hasLength(1));
          expect(source.picks, hasLength(1));
          // Pick another building without restarting search.
          list.controller!.jumpTo(0);
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Mall 3'),
            120,
            scrollable: find
                .descendant(
                  of: find.byKey(const ValueKey('place-search-scroll')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Mall 3'));
          await tester.pumpAndSettle();
          expect(find.byType(BuildingDetailsSheet), findsOneWidget);
          expect(
            tester
                .widget<BuildingDetailsSheet>(find.byType(BuildingDetailsSheet))
                .building
                .id,
            'b3',
          );
          await back();
          expect(source.calls, hasLength(1));
          expect(source.picks, hasLength(2));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        },
      );
    }
  }
}
