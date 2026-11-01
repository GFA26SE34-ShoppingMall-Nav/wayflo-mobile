import 'package:dio/dio.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_poi_detail_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_shift_pages.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'staff_ui_test.dart' as fixtures;

const poi = BuildingPoi(
  id: 'p',
  name: 'Cửa hàng A',
  floorId: 'f',
  categoryId: 'c',
  spaceId: 's',
  placed: true,
  status: 'VISIBLE',
  description: 'Mô tả A',
  googleMapsUrl: 'https://maps.google.com/?q=test',
);

class FakePois extends BuildingPoiSource {
  bool failList = false, failSave = false;
  int lists = 0, details = 0, writes = 0, statuses = 0;
  String? lastKeyword, lastFloor;
  int? lastPage;
  Map<String, dynamic>? changes;
  BuildingPoi current = poi;
  @override
  Future<BuildingPoiPage> list(
    String buildingId, {
    int page = 0,
    int size = 20,
    String keyword = '',
    String? floorId,
    String? categoryId,
    String? status,
  }) async {
    lists++;
    lastPage = page;
    lastKeyword = keyword;
    lastFloor = floorId;
    if (failList) throw const PoiApiException('Lỗi tải POI');
    return BuildingPoiPage(
      page == 0
          ? [current]
          : [
              current,
              const BuildingPoi(id: 'p2', name: 'Cửa hàng B', floorId: 'f'),
            ],
      page == 0,
      2,
    );
  }

  @override
  Future<List<PoiOption>> floors(String id) async => [
    const PoiOption('f', 'Tầng 1'),
  ];
  @override
  Future<List<PoiOption>> categories() async => [
    const PoiOption('c', 'Ẩm thực'),
  ];
  @override
  Future<BuildingPoi> detail(String b, String id) async {
    details++;
    return current;
  }

  @override
  Future<BuildingPoi> update(
    String b,
    String id,
    Map<String, dynamic> value,
  ) async {
    writes++;
    changes = value;
    if (failSave) {
      throw const PoiApiException('Lưu thất bại, giữ nội dung để thử lại.');
    }
    return BuildingPoi(
      id: 'p',
      name: value['poiName'] as String,
      floorId: 'f',
      description: value['description'] as String,
    );
  }

  @override
  Future<BuildingPoi> setStatus(String b, String id, String status) async {
    statuses++;
    current = BuildingPoi(
      id: 'p',
      name: current.name,
      floorId: 'f',
      status: status,
      placed: true,
      spaceId: 's',
    );
    return current;
  }
}

class FreshShift extends fixtures.FakeStaff {
  bool unavailable = false;
  @override
  Future<StaffShift> detail(
    String id, {
    required String buildingId,
    required String staffId,
  }) async {
    if (unavailable) throw const StaffApiException('Chưa tải được ca');
    return fixtures.shift(id, status: 'COMPLETED');
  }
}

class DelayedPois extends FakePois {
  final pending = Completer<BuildingPoiPage>();
  @override
  Future<BuildingPoiPage> list(
    String buildingId, {
    int page = 0,
    int size = 20,
    String keyword = '',
    String? floorId,
    String? categoryId,
    String? status,
  }) async {
    if (keyword == 'alpha') return pending.future;
    if (keyword == 'beta') {
      return const BuildingPoiPage(
        [BuildingPoi(id: 'beta', name: 'Kết quả mới', floorId: 'f')],
        false,
        1,
      );
    }
    return super.list(
      buildingId,
      page: page,
      keyword: keyword,
      floorId: floorId,
      categoryId: categoryId,
      status: status,
    );
  }
}

Future<void> tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  late List<Interceptor> originalInterceptors;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final dio = AppDependencies.dioClient.dio;
    originalInterceptors = dio.interceptors.toList();
    // These are supplemental read-only sections of the Visitor detail, not the
    // FakePois API under test. Never depend on a live backend for their completion.
    dio.interceptors.insert(
      0,
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.method != 'GET') {
            handler.reject(
              DioException(
                requestOptions: request,
                error: 'Unexpected mutation in read-only UI fixture',
              ),
            );
            return;
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {'success': true, 'data': <String, dynamic>{}},
            ),
          );
        },
      ),
    );
  });
  tearDown(() {
    AppDependencies.dioClient.dio.interceptors
      ..clear(keepImplyContentTypeInterceptor: false)
      ..addAll(originalInterceptors);
  });
  testWidgets(
    'Visitor server search and floor reset pagination; clearing search reloads',
    (t) async {
      final source = FakePois();
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: BuildingPoiListPage(
            building: fixtures.testBuilding,
            source: source,
          ),
        ),
      );
      await t.pumpAndSettle();
      await tapVisible(t, find.text('Xem thêm địa điểm'));
      expect(source.lastPage, 1);
      await t.enterText(find.byType(TextField), 'Cửa hàng');
      await t.pump(const Duration(milliseconds: 350));
      await t.pumpAndSettle();
      expect(source.lastKeyword, 'Cửa hàng');
      expect(source.lastPage, 0);
      await tapVisible(t, find.widgetWithText(ChoiceChip, 'Tầng 1'));
      expect(source.lastFloor, 'f');
      expect(source.lastPage, 0);
      await tapVisible(t, find.byTooltip('Xóa tìm kiếm'));
      await t.pump(const Duration(milliseconds: 350));
      await t.pumpAndSettle();
      expect(source.lastKeyword, '');
    },
  );
  testWidgets('Old POI search response cannot replace current filter results', (
    t,
  ) async {
    final source = DelayedPois();
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BuildingPoiListPage(
          building: fixtures.testBuilding,
          staff: true,
          source: source,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'alpha');
    await t.pump(const Duration(milliseconds: 350));
    await t.enterText(find.byType(TextField), 'beta');
    await t.pump(const Duration(milliseconds: 350));
    await t.pumpAndSettle();
    source.pending.complete(
      const BuildingPoiPage(
        [BuildingPoi(id: 'alpha', name: 'Kết quả cũ', floorId: 'f')],
        false,
        1,
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Kết quả mới'), findsOneWidget);
    expect(find.text('Kết quả cũ'), findsNothing);
  });
  testWidgets('Unplaced POI has disabled 3D location action', (t) async {
    final source = FakePois()
      ..current = const BuildingPoi(
        id: 'p',
        name: 'Chưa gắn',
        floorId: 'f',
        status: 'HIDDEN',
      );
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StaffPoiDetailPage(
          building: fixtures.testBuilding,
          poiId: 'p',
          source: source,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Định vị POI trên bản đồ 3D'), 250);
    await tapVisible(t, find.text('Định vị POI trên bản đồ 3D'));
    expect(
      t
          .widget<FilledButton>(
            find
                .ancestor(
                  of: find.text('Định vị POI trên bản đồ 3D'),
                  matching: find.byWidgetPredicate((w) => w is FilledButton),
                )
                .first,
          )
          .onPressed,
      isNull,
    );
    expect(source.statuses, 0);
    expect(find.byType(AlertDialog), findsNothing);
  });
  testWidgets(
    'Visitor list paginates without duplicates and provides known building context',
    (t) async {
      final source = FakePois();
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: BuildingPoiListPage(
            building: fixtures.testBuilding,
            source: source,
          ),
        ),
      );
      await t.pumpAndSettle();
      await tapVisible(t, find.text('Xem thêm địa điểm'));
      expect(find.text('Cửa hàng A'), findsOneWidget);
      expect(find.text('Cửa hàng B'), findsOneWidget);
      await tapVisible(t, find.text('Cửa hàng A'));
      final detail = t.widget<VisitorPoiDetailPage>(
        find.byType(VisitorPoiDetailPage),
      );
      expect(detail.building?.id, 'b');
      expect(detail.poi.buildingName, 'Tòa nhà A');
      expect(detail.poi.floorName, 'Tầng 1');
      expect(source.writes, 0);
    },
  );
  testWidgets(
    'Failed list retries and staff name search uses debounced request',
    (t) async {
      final source = FakePois()..failList = true;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: BuildingPoiListPage(
            building: fixtures.testBuilding,
            staff: true,
            source: source,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Lỗi tải POI'), findsOneWidget);
      source.failList = false;
      await tapVisible(t, find.text('Thử lại'));
      await t.enterText(find.byType(TextField), 'Cửa hàng');
      await t.pump(const Duration(milliseconds: 350));
      await t.pumpAndSettle();
      expect(source.lastKeyword, 'Cửa hàng');
    },
  );
  testWidgets('Staff detail has no POI editing action', (t) async {
    final source = FakePois();
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StaffPoiDetailPage(
          building: fixtures.testBuilding,
          poiId: 'p',
          source: source,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Định vị POI trên bản đồ 3D'), 200);
    expect(find.text('Sửa thông tin POI'), findsNothing);
    expect(find.text('Google Maps'), findsNothing);
    expect(find.text(poi.googleMapsUrl), findsNothing);
    expect(find.text('Trạng thái hiển thị'), findsNothing);
    expect(find.text('Ẩn POI'), findsNothing);
    expect(find.text('Hiển thị'), findsNothing);
    expect(source.statuses, 0);
    expect(find.byType(TextFormField), findsNothing);
    expect(source.writes, 0);
  });
  testWidgets('Compact filters apply and clear the server query', (t) async {
    final source = FakePois();
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BuildingPoiListPage(
          building: fixtures.testBuilding,
          staff: true,
          source: source,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    await t.tap(find.byTooltip('Lọc theo tầng'));
    await t.pumpAndSettle();
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is CheckedPopupMenuItem<String> && w.value == 'f',
      ),
    );
    await t.pumpAndSettle();
    expect(source.lastFloor, 'f');
    expect(find.text('Xóa bộ lọc'), findsOneWidget);
    await t.tap(find.text('Xóa bộ lọc'));
    await t.pumpAndSettle();
    expect(source.lastFloor, isNull);
    expect(find.text('Xóa bộ lọc'), findsNothing);
  });
  testWidgets(
    'Shift detail fetches fresh state and disables outdated action on failure',
    (t) async {
      final source = FreshShift()..unavailable = true;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StaffShiftDetailPage(
            shift: fixtures.shift('a'),
            buildingName: 'Tòa nhà A',
            source: source,
            accountId: 'me',
          ),
        ),
      );
      await t.pumpAndSettle();
      await tapVisible(t, find.text('Bắt đầu ca'));
      expect(source.starts, 0);
      expect(find.byType(AlertDialog), findsNothing);
      source.unavailable = false;
      await tapVisible(t, find.text('Tải lại chi tiết ca'));
      expect(find.text('Đã hoàn thành'), findsOneWidget);
      expect(find.text('Bắt đầu ca'), findsNothing);
    },
  );
  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('POI list/detail fit $size with large text', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      for (final page in [
        BuildingPoiListPage(
          building: fixtures.testBuilding,
          source: FakePois(),
        ),
        BuildingPoiListPage(
          building: fixtures.testBuilding,
          staff: true,
          source: FakePois(),
        ),
        StaffPoiDetailPage(
          building: fixtures.testBuilding,
          poiId: 'p',
          source: FakePois(),
        ),
      ]) {
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(
                ctx,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: page,
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
    });
  }
}
